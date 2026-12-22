// CookieHaptics: the touch feedback the engine cannot make itself (Input.vibrate_handheld is one continuous buzz).
// Godot iOS plugin, reached from GDScript with Engine.get_singleton("CookieHaptics").
//
//   tap(kind)                                 a system feedback: SOFT LIGHT MEDIUM HEAVY RIGID SELECT SUCCESS WARNING
//   transient(intensity, sharpness, delay)    one dry tick, both 0 to 1, after `delay` seconds
//   swell(seconds, intensity)                 a hum that rises and then lets go
//
// Every call is a silent no-op on the simulator and on hardware without haptics (iPads, Macs).

#include "core/config/engine.h"
#include "core/object/class_db.h"

#import <CoreHaptics/CoreHaptics.h>
#import <TargetConditionals.h>
#import <UIKit/UIKit.h>
#import <UIKit/UIGestureRecognizerSubclass.h>

enum TapKind { SOFT, LIGHT, MEDIUM, HEAVY, RIGID, SELECT, SUCCESS, WARNING, KIND_COUNT };

@interface CKHDriver : NSObject
- (void)tap:(int)kind;
- (void)play:(NSArray<CHHapticEvent *> *)events curves:(NSArray<CHHapticParameterCurve *> *)curves;
- (void)warm;
@end

// Sees every touch land and never claims one, so the game still receives all of them. A finger going down is the hint that
// feedback is about to be needed; waking the hardware then is what makes the first tick after a pause arrive on time.
@interface CKHTouchDown : UIGestureRecognizer
@property(nonatomic, weak) CKHDriver *driver;
@end

@implementation CKHTouchDown
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
	[self.driver warm];
	self.state = UIGestureRecognizerStateFailed;
}
@end

@implementation CKHDriver {
	// Main thread only.
	NSArray<UIFeedbackGenerator *> *_generators; // indexed by TapKind
	__weak UIWindow *_window;

	// Core Haptics talks to another process, so everything about it lives on this queue and can never cost a frame.
	dispatch_queue_t _queue;
	BOOL _supported;
	CHHapticEngine *_engine;
	NSMutableArray<id<CHHapticPatternPlayer>> *_playing; // a player that is let go of may stop mid-pattern
	BOOL _running;
}

- (instancetype)init {
	if ((self = [super init])) {
		UINotificationFeedbackGenerator *notice = [UINotificationFeedbackGenerator new];
		_generators = @[
			[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleSoft],
			[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight],
			[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium],
			[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy],
			[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleRigid],
			[UISelectionFeedbackGenerator new],
			notice,
			notice,
		];
		_supported = CHHapticEngine.capabilitiesForHardware.supportsHaptics;
		_playing = [NSMutableArray new];
		_queue = dispatch_queue_create("com.callmegreg.cookie-haptics",
				dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INTERACTIVE, 0));
		[NSNotificationCenter.defaultCenter addObserver:self
											   selector:@selector(watchTouches)
												   name:UIApplicationDidBecomeActiveNotification
												 object:nil];
		[self watchTouches]; // the engine loads plugins while drawing its first frame, when the app is already active
	}
	return self;
}

- (void)dealloc {
	[NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)watchTouches {
	if (_window) {
		return;
	}
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
		UIWindow *window = [scene isKindOfClass:UIWindowScene.class] ? ((UIWindowScene *)scene).windows.firstObject : nil;
		if (window) {
			CKHTouchDown *watcher = [CKHTouchDown new];
			watcher.driver = self;
			watcher.cancelsTouchesInView = NO;
			watcher.delaysTouchesEnded = NO;
			[window addGestureRecognizer:watcher];
			_window = window;
			return;
		}
	}
}

- (void)warm {
	for (UIFeedbackGenerator *generator in _generators) {
		[generator prepare];
	}
	dispatch_async(_queue, ^{
		[self start];
	});
}

- (void)tap:(int)kind {
	UIFeedbackGenerator *generator = _generators[kind];
	switch (kind) {
		case SELECT:
			[(UISelectionFeedbackGenerator *)generator selectionChanged];
			break;
		case SUCCESS:
			[(UINotificationFeedbackGenerator *)generator notificationOccurred:UINotificationFeedbackTypeSuccess];
			break;
		case WARNING:
			[(UINotificationFeedbackGenerator *)generator notificationOccurred:UINotificationFeedbackTypeWarning];
			break;
		default:
			[(UIImpactFeedbackGenerator *)generator impactOccurred];
	}
	[generator prepare];
}

- (void)play:(NSArray<CHHapticEvent *> *)events curves:(NSArray<CHHapticParameterCurve *> *)curves {
	dispatch_async(_queue, ^{
		if (![self start]) {
			return;
		}
		CHHapticPattern *pattern = [[CHHapticPattern alloc] initWithEvents:events parameterCurves:curves error:nil];
		id<CHHapticPatternPlayer> player = pattern ? [self->_engine createPlayerWithPattern:pattern error:nil] : nil;
		if (!player) {
			return;
		}
		if (![player startAtTime:CHHapticTimeImmediate error:nil]) {
			self->_running = NO; // stopped without telling us; the next call starts it again
			return;
		}
		if (self->_playing.count == 8) {
			[self->_playing removeObjectAtIndex:0];
		}
		[self->_playing addObject:player];
	});
}

// On _queue. Makes the engine the first time and starts it again whenever something has stopped it.
- (BOOL)start {
	if (!_supported || _running) {
		return _running;
	}
	if (!_engine) {
		_engine = [[CHHapticEngine alloc] initAndReturnError:nil];
		_engine.playsHapticsOnly = YES; // leaves the game's audio session alone and lowers latency
		_engine.autoShutdownEnabled = YES;
		__weak CKHDriver *weak = self;
		_engine.resetHandler = ^{
			[weak stopped:NO restart:YES];
		};
		_engine.stoppedHandler = ^(CHHapticEngineStoppedReason reason) {
			BOOL gone = reason == CHHapticEngineStoppedReasonSystemError || reason == CHHapticEngineStoppedReasonEngineDestroyed;
			[weak stopped:gone restart:NO]; // idle, interrupted or in the background: the next touch starts it
		};
	}
	_running = [_engine startAndReturnError:nil];
	return _running;
}

// The handlers arrive on a thread of the system's choosing.
- (void)stopped:(BOOL)gone restart:(BOOL)restart {
	dispatch_async(_queue, ^{
		self->_running = NO;
		[self->_playing removeAllObjects];
		if (gone) {
			self->_engine = nil;
		}
		if (restart) {
			[self start];
		}
	});
}

@end

static CKHDriver *driver = nil;

static CHHapticEventParameter *parameter(CHHapticEventParameterID p_id, float p_value) {
	return [[CHHapticEventParameter alloc] initWithParameterID:p_id value:p_value];
}

static CHHapticParameterCurve *curve(CHHapticDynamicParameterID p_id, float p_peak_time, float p_end_time, float p_from, float p_peak, float p_to) {
	return [[CHHapticParameterCurve alloc] initWithParameterID:p_id
												 controlPoints:@[
													 [[CHHapticParameterCurveControlPoint alloc] initWithRelativeTime:0 value:p_from],
													 [[CHHapticParameterCurveControlPoint alloc] initWithRelativeTime:p_peak_time value:p_peak],
													 [[CHHapticParameterCurveControlPoint alloc] initWithRelativeTime:p_end_time value:p_to],
												 ]
												  relativeTime:0];
}

class CookieHaptics : public Object {
	GDCLASS(CookieHaptics, Object);

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("tap", "kind"), &CookieHaptics::tap);
		ClassDB::bind_method(D_METHOD("transient", "intensity", "sharpness", "delay_seconds"), &CookieHaptics::transient);
		ClassDB::bind_method(D_METHOD("swell", "seconds", "intensity"), &CookieHaptics::swell);
	}

public:
	void tap(int p_kind) {
		ERR_FAIL_INDEX(p_kind, KIND_COUNT);
		if (NSThread.isMainThread) {
			[driver tap:p_kind];
		} else {
			dispatch_async(dispatch_get_main_queue(), ^{
				[driver tap:p_kind];
			});
		}
	}

	void transient(float p_intensity, float p_sharpness, float p_delay) {
		if (!driver) {
			return;
		}
		[driver play:@[ [[CHHapticEvent alloc] initWithEventType:CHHapticEventTypeHapticTransient
													  parameters:@[
														  parameter(CHHapticEventParameterIDHapticIntensity, CLAMP(p_intensity, 0.0f, 1.0f)),
														  parameter(CHHapticEventParameterIDHapticSharpness, CLAMP(p_sharpness, 0.0f, 1.0f)),
													  ]
													relativeTime:MAX(p_delay, 0.0f)] ]
				curves:@[]];
	}

	void swell(float p_seconds, float p_intensity) {
		if (!driver) {
			return;
		}
		const float length = CLAMP(p_seconds, 0.05f, 10.0f);
		const float peak = length * 0.7f;
		[driver play:@[ [[CHHapticEvent alloc] initWithEventType:CHHapticEventTypeHapticContinuous
													  parameters:@[
														  parameter(CHHapticEventParameterIDHapticIntensity, CLAMP(p_intensity, 0.0f, 1.0f)),
														  parameter(CHHapticEventParameterIDHapticSharpness, 0.35f),
													  ]
													relativeTime:0
														duration:length] ]
				curves:@[
					curve(CHHapticDynamicParameterIDHapticIntensityControl, peak, length, 0.15f, 1.0f, 0.0f),
					curve(CHHapticDynamicParameterIDHapticSharpnessControl, peak, length, -0.3f, 0.3f, -0.2f),
				]];
	}
};

static CookieHaptics *plugin = nullptr;

void cookie_haptics_init() {
#if !TARGET_OS_SIMULATOR
	driver = [CKHDriver new];
#endif
	plugin = memnew(CookieHaptics);
	Engine::get_singleton()->add_singleton(Engine::Singleton("CookieHaptics", plugin));
}

void cookie_haptics_deinit() {
	Engine::get_singleton()->remove_singleton("CookieHaptics");
	memdelete(plugin);
	plugin = nullptr;
	driver = nil;
}
