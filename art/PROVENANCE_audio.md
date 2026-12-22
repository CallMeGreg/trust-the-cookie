# Audio provenance

All 77 files in `game/assets/audio/` were made for this game by the scripts in `tools/audio/`. The compositions are original; no existing tune is quoted. They were written, arranged and mixed by an AI coding agent (GitHub Copilot) as Python code. No generative audio model produced any sound: every sound is a recording listed below or plain synthesis (oscillators, filtered noise). An audio-text model (CLAP) was used only to check results and is not part of the build.

**License summary:** every recording is CC0 1.0 (public domain dedication). No attribution is required. The build uses 610 source files. `tools/audio/sources.json` lists each one with its pinned revision and SHA-256; `tools/audio/fetch_sources.py` downloads and verifies them. Source recordings are not committed.

## Libraries

| Key | Library | Files used | Source | License evidence |
|---|---|---|---|---|
| VCSL | Versilian Community Sample Library (VCSL) | 75 | https://github.com/sgossner/VCSL @ `c1ea7bcc3c` | LICENSE: CC0 1.0 Universal; README: "open CC0 general-purpose sample library" |
| VSCO | Versilian Studios Chamber Orchestra 2: Community Edition | 77 | https://github.com/sgossner/VSCO-2-CE @ `440300901d` | LICENSE: CC0 1.0 Universal |
| Osiris | Osiris Piano (Versilian Studios, Karoryfer Samples) | 102 | https://github.com/sfzinstruments/Osiris_Piano @ `18c6afccb6` | LICENSE: CC0 1.0 Universal |
| Sneakybass | Sneakybass upright bass (D. Smolken / Karoryfer Samples) | 79 | https://github.com/sfzinstruments/karoryfer.sneakybass @ `cc1a67e5c9` | LICENSE: CC0 1.0 Universal; readme: "CC-0 license" |
| Swirly | Swirly Drums brush kit (Karoryfer Samples) | 180 | https://github.com/sfzinstruments/karoryfer.swirly-drums @ `c40dafe001` | license: CC0 1.0 Universal |
| Body | Body Percussion (Karoryfer Samples) | 12 | https://github.com/sfzinstruments/body_percussion @ `4ac9d89666` | LICENSE: CC0 1.0 Universal; readme: "CC 0 license" |
| Kenney | Kenney audio packs: Impact Sounds, RPG Audio, Casino Audio (paper and card slides only) | 22 | https://github.com/Mcamento8/open-game-sfx-index @ `34bbe8b525` | CC0 per the License.txt inside each pack and per kenney.nl; unmodified mirror on GitHub |
| FS | Freesound clips, taken from FSD50K (individual clips marked CC0) | 63 | https://huggingface.co/datasets/Fhrozen/FSD50k @ `ccf1acaff1` | per-clip license field in dev/eval_clips_info_FSD50K.json: http://creativecommons.org/publicdomain/zero/1.0/ |

Notes
- Kenney: the packs come from kenney.nl (https://kenney.nl/assets/impact-sounds, /rpg-audio, /casino-audio). They were read from a GitHub mirror. One file (impactWood_light_000) was compared with a second mirror of the official zip and was byte-identical.
- FSD50K as a curated dataset is CC BY 4.0, but each clip keeps the license its author chose on Freesound. Only clips whose license field is CC0 are used, and none of the dataset's labels or annotations. The license field dates from the FSD50K release (2020); CC0 cannot be revoked.
- Room and plate reverbs are synthesized (decaying noise), no impulse-response recordings.

## Freesound clips

| ID | Title | Author | Link |
|---|---|---|---|
| 10419 | rustle.paper_Tear_10.aif | batchku | https://freesound.org/s/10419/ |
| 10420 | rustle.paper_Tear_11.aif | batchku | https://freesound.org/s/10420/ |
| 10428 | rustle.paper_Tear_9.aif | batchku | https://freesound.org/s/10428/ |
| 54964 | rain on window.wav | Northern Rebel | https://freesound.org/s/54964/ |
| 60471 | teasounds_click.05.wav | thumpmonk | https://freesound.org/s/60471/ |
| 60473 | teasounds_click.07.wav | thumpmonk | https://freesound.org/s/60473/ |
| 60475 | teasounds_trans.02.wav | thumpmonk | https://freesound.org/s/60475/ |
| 82383 | paper scrape 1.wav | gynation | https://freesound.org/s/82383/ |
| 99630 | foghorn.wav | tec studios | https://freesound.org/s/99630/ |
| 137258 | Oil sizzle.wav | xenognosis | https://freesound.org/s/137258/ |
| 144948 | Knock_2b.wav | Adam_N | https://freesound.org/s/144948/ |
| 148155 | Birdsong at Equity Road, Leicester 29.04.11.wav | LeicesterSoundmap | https://freesound.org/s/148155/ |
| 149268 | ding 3.wav | organicmanpl | https://freesound.org/s/149268/ |
| 149270 | ding 1.wav | organicmanpl | https://freesound.org/s/149270/ |
| 156625 | fir-cone | martats | https://freesound.org/s/156625/ |
| 156628 | cone_short_2.wav | martats | https://freesound.org/s/156628/ |
| 164472 | Crack of branch 3.wav | Adam_N | https://freesound.org/s/164472/ |
| 183450 | Wood Crack 5 | corkscr3w | https://freesound.org/s/183450/ |
| 183453 | Wood Crack 1 | corkscr3w | https://freesound.org/s/183453/ |
| 200978 | Freezer hum.wav | NHumphrey | https://freesound.org/s/200978/ |
| 211246 | PageRustle | Tomoyo Ichijouji | https://freesound.org/s/211246/ |
| 212146 | 120307_ManhattanWide01.wav | blaukreuz | https://freesound.org/s/212146/ |
| 214186 | ceramicCups2.wav | kikuchiyo | https://freesound.org/s/214186/ |
| 214188 | ceramicCups6.wav | kikuchiyo | https://freesound.org/s/214188/ |
| 214190 | ceramicCups4.wav | kikuchiyo | https://freesound.org/s/214190/ |
| 236292 | Rain on window.wav | mffm | https://freesound.org/s/236292/ |
| 241195 | Heavy Rain Short | presidentevil4zombie | https://freesound.org/s/241195/ |
| 265003 | two knocks.wav | sethlind | https://freesound.org/s/265003/ |
| 278113 | Aluminum Foil Crunch.wav | gmodeath | https://freesound.org/s/278113/ |
| 316643 | dishes clearing.aiff | benjaminharveydesign | https://freesound.org/s/316643/ |
| 319230 | Stick Snap 2.wav | worthahep88 | https://freesound.org/s/319230/ |
| 319231 | Stick Snap 1.wav | worthahep88 | https://freesound.org/s/319231/ |
| 322404 | Stacking Plates 03.wav | Glitchedtones | https://freesound.org/s/322404/ |
| 322405 | Stacking Plates 02.wav | Glitchedtones | https://freesound.org/s/322405/ |
| 334214 | Cardboard Box with Tape | Sethroph | https://freesound.org/s/334214/ |
| 335519 | writing-short-9 | newagesoup | https://freesound.org/s/335519/ |
| 337520 | tinfoil 04.wav | Anthousai | https://freesound.org/s/337520/ |
| 344573 | City_Ambience_Cars_Night.wav | kmyers1316 | https://freesound.org/s/344573/ |
| 352419 | skylight_rain.aif | joseph.larralde | https://freesound.org/s/352419/ |
| 354102 | single small branch snapping, close up, high frequency, H6.wav | Bini_trns | https://freesound.org/s/354102/ |
| 354103 | few small branches snapping, close up, high frequency,H6.wav | Bini_trns | https://freesound.org/s/354103/ |
| 360297 | Thunder_in_the_distance.wav | ivolipa | https://freesound.org/s/360297/ |
| 364739 | quick-rip-tear-cardboard-box.wav | newagesoup | https://freesound.org/s/364739/ |
| 378287 | cracling of stick.wav | 13GPanska_Langerova_Lucie | https://freesound.org/s/378287/ |
| 382582 | Heavy rain close up | macdaddyno1 | https://freesound.org/s/382582/ |
| 389465 | Ripping_Paper.wav | lzmraul | https://freesound.org/s/389465/ |
| 390876 | PaperRipped02.wav | nickyg11p | https://freesound.org/s/390876/ |
| 398764 | chips - crunch - short.wav | Anthousai | https://freesound.org/s/398764/ |
| 398768 | chips - crunch - wide.wav | Anthousai | https://freesound.org/s/398768/ |
| 398774 | chips - crunch - with plate rattle.wav | Anthousai | https://freesound.org/s/398774/ |
| 400653 | Wood panel small snap crack prise | LampEight | https://freesound.org/s/400653/ |
| 402549 | 01_light_rain_against_closed_windows_indoors.wav | DrMaysta | https://freesound.org/s/402549/ |
| 403642 | Wood_Bones_Break_Quick_Dry - 04.wav | LamaMakesMusic | https://freesound.org/s/403642/ |
| 403643 | Wood_Bones_Break_Quick_Dry - 03.wav | LamaMakesMusic | https://freesound.org/s/403643/ |
| 407012 | Wind_Arctic_Storm_Breeze-002.wav | erothebest | https://freesound.org/s/407012/ |
| 413566 | Refrigerator Hum | p0lter | https://freesound.org/s/413566/ |
| 418513 | displacement_a_plate.wav | 14FPanskaKremenakova_Marie | https://freesound.org/s/418513/ |
| 418523 | put_down_a_plate.wav | 14FPanskaKremenakova_Marie | https://freesound.org/s/418523/ |
| 419469 | 11 - coins on a table.wav | 14G_Panska_Vagnerova_Adela | https://freesound.org/s/419469/ |
| 427549 | Rain knocking on the window sill - downpour .wav | crazyadamos | https://freesound.org/s/427549/ |
| 431746 | bird_4.wav | 0b111 | https://freesound.org/s/431746/ |
| 431751 | bird_5.wav | 0b111 | https://freesound.org/s/431751/ |
| 434352 | 2 distant thunder claps.wav | mattoad | https://freesound.org/s/434352/ |

## What each file is made of

Keys refer to the tables above; numbers after FS are Freesound IDs. Everything was cut, tuned, filtered, layered and levelled by the scripts.

| File | Sources |
|---|---|
| bell_counter.wav | FS 149268, 149270; Kenney impactWood_light_002; VCSL hand chimes |
| big_crack.wav | FS 183453, 214188, 319230, 319231, 354102, 398764, 398768, 398774, 403642, 403643, 60471, 60475; Kenney impactSoft_heavy_000, impactWood_light_000, impactWood_light_001, impactWood_light_002, impactWood_light_003, impactWood_light_004, impactWood_medium_002 |
| big_crack_build.wav | FS 156625, 156628, 354103, 378287, 398768, 400653; Kenney creak3 |
| box_close.wav | FS 364739; Kenney bookClose |
| box_drop.wav | FS 334214, 398774; Kenney impactWood_light_000, impactWood_light_002 |
| box_open.wav | Kenney cards-pack-open-1 |
| button.wav | FS 214190; Kenney impactWood_light_003 |
| button_primary.wav | FS 214190; Kenney impactWood_medium_002; + synthesized electric piano |
| buy.wav | FS 419469; Kenney bookPlace3 |
| cash.wav | FS 419469 |
| charm_use.wav | VCSL kalimbas, glockenspiel, hand chimes |
| count_loop.wav | FS 214190; VCSL woodblock |
| crumble_1.wav | FS 214188, 398764, 398774, 60475 |
| crumble_2.wav | FS 398764, 398768, 60471 |
| crumble_3.wav | FS 398768, 60471, 60475 |
| curse_sting.wav | VCSL glockenspiel, hand chimes, bowed vibraphone; VSCO cellos, contrabass, violas |
| day_lost.wav | Kenney impactPlank_medium_001, impactSoft_heavy_002, impactWood_medium_003; Osiris; Swirly soft kick; VCSL Knight upright piano; + synthesized hum and air |
| denied.wav | FS 144948; Kenney impactSoft_medium_000 |
| deselect.wav | FS 214186; Kenney impactWood_light_001 |
| foil_tear.wav | FS 10428, 278113, 337520; VCSL glockenspiel, hand chimes |
| heat_up.wav | FS 137258; VCSL hand chimes; + synthesized rising tone |
| hit_1.wav | VCSL glockenspiel, hand chimes; + synthesized bell partials |
| hit_2.wav | VCSL glockenspiel, hand chimes; + synthesized bell partials |
| hit_3.wav | VCSL glockenspiel, hand chimes; + synthesized bell partials |
| hit_4.wav | VCSL glockenspiel, hand chimes; + synthesized bell partials |
| hit_5.wav | VCSL glockenspiel, hand chimes; + synthesized bell partials |
| level_up.wav | VCSL kalimbas, glockenspiel, hand chimes, vibraphone, woodblock; + synthesized electric piano and tine overtone |
| lucky_break.wav | Osiris; VCSL Knight upright piano, wine glasses, glockenspiel, hand chimes, bowed vibraphone, vibraphone; VSCO cellos, harp, violas, violins; + synthesized shimmer bells |
| note_1.wav | VCSL kalimbas, glockenspiel, vibraphone, woodblock; + synthesized electric piano and tine overtone |
| note_2.wav | VCSL kalimbas, glockenspiel, vibraphone, woodblock; + synthesized electric piano and tine overtone |
| note_3.wav | VCSL kalimbas, glockenspiel, vibraphone, woodblock; + synthesized electric piano and tine overtone |
| note_4.wav | VCSL kalimbas, glockenspiel, vibraphone, woodblock; + synthesized electric piano and tine overtone |
| note_5.wav | VCSL kalimbas, glockenspiel, vibraphone, woodblock; + synthesized electric piano and tine overtone |
| on_the_house.wav | FS 149268, 149270; Osiris; VCSL Knight upright piano, vibraphone |
| paper_flip.wav | FS 82383; Kenney card-slide-8 |
| paper_in.wav | FS 10419, 211246; Kenney card-place-1 |
| pen.wav | FS 214190, 335519 |
| plate_in.wav | FS 418513, 418523 |
| plate_out.wav | FS 322404, 322405, 418513 |
| run_won.wav | Osiris; VCSL Knight upright piano, glockenspiel, hand chimes, vibraphone; VSCO cellos, harp, violas, violins |
| score_chord.wav | Osiris; VCSL Knight upright piano, vibraphone; VSCO cellos, violas |
| score_chord_big.wav | Osiris; VCSL Knight upright piano, glockenspiel, vibraphone; VSCO cellos, harp, violas, violins |
| score_tick_1.wav | FS 214190; VCSL kalimbas, glockenspiel, vibraphone, woodblock; + synthesized electric piano and tine overtone |
| score_tick_2.wav | FS 214190; VCSL kalimbas, glockenspiel, vibraphone, woodblock; + synthesized electric piano and tine overtone |
| score_tick_3.wav | FS 214190; VCSL kalimbas, glockenspiel, vibraphone, woodblock; + synthesized electric piano and tine overtone |
| select.wav | FS 214188, 398774; VCSL kalimbas |
| sell.wav | FS 419469; Kenney card-place-1 |
| sendback.wav | FS 214186, 322405, 418513, 60473 |
| slip_land.wav | Kenney card-place-1 |
| slip_slide_1.wav | FS 211246 |
| slip_slide_2.wav | Kenney card-slide-7 |
| slip_slide_3.wav | FS 211246 |
| snap_1.wav | FS 319230, 319231, 354102, 398764, 398774, 403643; Kenney impactWood_light_000, impactWood_light_001, impactWood_light_002, impactWood_light_003, impactWood_light_004 |
| snap_2.wav | FS 319230, 319231, 354102, 398764, 398774, 403643; Kenney impactWood_light_000, impactWood_light_001, impactWood_light_002, impactWood_light_003, impactWood_light_004 |
| snap_3.wav | FS 319230, 319231, 354102, 398764, 398774, 403643; Kenney impactWood_light_000, impactWood_light_001, impactWood_light_002, impactWood_light_003, impactWood_light_004 |
| snap_4.wav | FS 319230, 319231, 354102, 398764, 398774, 403643; Kenney impactWood_light_000, impactWood_light_001, impactWood_light_002, impactWood_light_003, impactWood_light_004 |
| snap_5.wav | FS 319230, 319231, 354102, 398764, 398774, 403643; Kenney impactWood_light_000, impactWood_light_001, impactWood_light_002, impactWood_light_003, impactWood_light_004 |
| stamp.wav | FS 82383; Kenney card-slide-3, impactSoft_medium_001, impactWood_medium_002, bookPlace1 |
| tap.wav | FS 265003 |
| tear.wav | FS 10428, 389465, 390876 |
| wax_break.wav | FS 10420, 164472, 183450, 398764, 398774; Kenney impactWood_light_004; VCSL hand chimes |
| whoosh_soft.wav | Kenney bookFlip2; + filtered noise |
| amb_dawn.ogg | FS 148155, 212146, 431746, 431751; + synthesized leaf noise |
| amb_diner.ogg | FS 200978, 212146, 316643, 413566 |
| amb_fog.ogg | FS 212146, 344573, 352419, 99630 |
| amb_rain_heavy.ogg | FS 241195, 382582, 407012, 427549; + synthesized wind |
| amb_rain_window.ogg | FS 236292, 352419, 402549, 54964 |
| dawn.ogg | Osiris; Sneakybass; Swirly brush stirs; VCSL Knight upright piano, vibraphone; VSCO cellos, harp, violas, violins |
| shop.ogg | Body finger snaps; Osiris; Sneakybass; Swirly soft kick, hi-hat foot, ride, brush hits, brush stirs; VCSL Knight upright piano, glockenspiel, vibraphone; VSCO cellos, violas, violins, clarinet |
| table_bass.ogg | Sneakybass |
| table_drums.ogg | Swirly soft kick, hi-hat foot, ride, brush hits, brush stirs |
| table_keys.ogg | Osiris; VCSL Knight upright piano; + synthesized electric-piano layer |
| table_tension.ogg | VCSL wine glasses, woodblock; VSCO cellos, contrabass, violas, violins |
| table_vibes.ogg | VCSL glockenspiel, vibraphone |
| thunder_1.ogg | FS 434352 |
| thunder_2.ogg | FS 360297 |
| title.ogg | Osiris; Sneakybass; Swirly soft kick, hi-hat foot, ride, brush hits, brush stirs; VCSL Knight upright piano, wine glasses, bowed vibraphone, vibraphone; VSCO cellos, violas, violins |
