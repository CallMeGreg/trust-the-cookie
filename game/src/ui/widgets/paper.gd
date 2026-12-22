class_name Paper
extends Control
## A slip of paper lying on the table, with its shadow to the lower right, an optional rarity band and an optional ring.
## Rings carry meaning: jade is lucky, gold is chosen.

const BANDS := {"": "ui/paper_slip.png", "common": "ui/paper_slip_tan.png", "rare": "ui/paper_slip_burgundy.png", "ancient": "ui/paper_slip_gold.png"}
const TEXEL := 1.0 / 3.0

var band := "":
	set(v):
		band = v
		queue_redraw()
var ring := Color.TRANSPARENT:
	set(v):
		if ring != v:
			ring = v
			queue_redraw()
var ring_width := 3.0
var lift := 0.0:  # 0 on the table, 1 held up
	set(v):
		lift = v
		queue_redraw()
var tint := Color.WHITE:
	set(v):
		tint = v
		queue_redraw()


func _init(band_ := "") -> void:
	band = band_
	mouse_filter = MOUSE_FILTER_IGNORE


static func band_for(rarity: int) -> String:
	return ["common", "rare", "ancient"][rarity]


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var drop := Vector2(3, 4) + Vector2(5, 9) * lift
	var spread := 9.0 + 8.0 * lift
	Draw.nine(self, Style.texture("ui/paper_shadow.png"), Rect2(drop - Vector2.ONE * spread, size + Vector2.ONE * spread * 2.0),
			Vector4(80, 80, 80, 80), (spread * 2.2) / 80.0, Color(0, 0, 0, 0.55 - 0.12 * lift))
	if ring.a > 0.0:
		draw_style_box(_ring_box(ring, 4.0), r.grow(ring_width))
	Draw.nine(self, Style.texture(BANDS[band]), r, Vector4(48, 48, 48, 48), TEXEL, tint)


static func _ring_box(color: Color, radius: float) -> StyleBoxFlat:
	var s := Style.box(color, Color.TRANSPARENT, 0.0, radius)
	s.shadow_color = Color(color, 0.42)
	s.shadow_size = 5
	return s
