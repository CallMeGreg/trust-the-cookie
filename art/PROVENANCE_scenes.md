# Provenance: scenes, light masks and icons

Made on December 22, 2026 by an AI agent (GitHub Copilot) for `game/assets/scenes/` and `game/assets/icons/`.

**Disclosure.** Every picture here except `boot_mark.png` and the two `*monochrome_432.png` files contains AI-generated image content, so it needs disclosing on Steam. The generator was Copilot's `image_generation` tool at quality "high"; the tool does not report the model behind it. The approved paintings in `art/scenes/` and the sprites in `art/sprites/`, used below as sources and references, were also made with an image generator (see the art mockups document). No person painted or retouched anything by hand: all edits are the Python scripts in `tools/art/scenes_*.py`.

## Files

| File | Generated source | Done by script |
| --- | --- | --- |
| `table_portrait.jpg`, `table_landscape.jpg` | The wood is the approved `art/scenes/table_top.png`. Only the mug rings come from new generations. | `scenes_table.py`: glare cropped off, light and contrast evened, extended with its own half-turn along a hidden seam, enlarged 1.5x, stroke filter, color ramp, rings lifted from the ring plates, scratches and grain drawn |
| `light_lamp_*.png`, `light_window_*.png` | None directly; their streaks follow the grain of the table wood | `scenes_light.py`: light shapes computed, edges dragged along the grain |
| `diner_rain.jpg` | Repaint of `art/scenes/diner_exterior.png` | `scenes_diner.py`: two figure-like shapes on the far pavement replaced with wall and hedge |
| `diner_fog.jpg` | Repaint of the rain painting, then one edit pass | `scenes_diner.py`: aligned to the rain painting; near street lamp raised and enlarged, with its head taken from the rain painting |
| `diner_storm.jpg`, `diner_clear.jpg` | Repaints of the rain painting | `scenes_diner.py`: aligned to the rain painting; same far-pavement repair |
| `title_landscape.jpg`, `victory_landscape.jpg` | Recompositions of `key_art.png` and `victory_dawn.png` | Saved as JPEG; from the title `scenes_title.py` then removed the painted steam, which the game draws in motion |
| `title_portrait.jpg`, `victory_portrait.jpg` | The approved painting in the middle, a generated extension above and below | `scenes_portrait.py`: aligned, tone-matched, joined along hidden seams, enlarged 1.18x, grain; the title is also darkened at top and bottom, and `scenes_title.py` removed its painted steam |
| `title_*_mask.png` | None | Outlines of the window glass and the fortune, written in `scenes_title.py` |
| `icon_1024.png`, `icon_macos_1024.png`, `icon.ico`, `icon_foreground_432.png`, `icon_background_432.png` | Cookie and burgundy ground | `scenes_icons.py`: composited; glow, rim light and shadow added; masks and sizes |
| `icon_test_*` (except monochrome) | Same cookie, ivory paper ground | `scenes_icons.py`: composited; the tape in the corner of the generated ground is replaced with plain paper |
| `boot_mark.png`, `icon_monochrome_432.png`, `icon_test_monochrome_432.png` | None | Vector outlines written in `scenes_icons.py`, following the painted cookie |
| `manifest.json` | None | `scenes_manifest.py` |

Sixteen generations are used, listed below. Eleven more were rejected: five tables, two storms and four icon cookies.

The raw generator output is not in the repository. The owner keeps it in `trust-the-cookie-source-art.zip`, folder `images/`, under the names below. The scripts need those files to be run again:

```sh
RAW=<unpacked archive>/images  SCENES=game/assets/scenes  ICONS=game/assets/icons
python tools/art/scenes_table.py art/scenes/table_top.png $RAW/image-672a16274c0450db.png $RAW/image-ac1c7fa278fa45f8.png $SCENES
python tools/art/scenes_light.py art/scenes/table_top.png $SCENES
python tools/art/scenes_diner.py $RAW/image-c2028c853ca6e7ea.png $RAW/image-85e593b20da76018.png $RAW/image-e3cbd6499941d092.png $RAW/image-87bddda2f12c4f2b.png $SCENES
python tools/art/scenes_portrait.py title art/scenes/key_art.png $RAW/image-a6e90e32586dffe1.png $RAW/image-cab475ab9cbd15d5.png $SCENES/title_portrait.jpg
python tools/art/scenes_title.py portrait $SCENES/title_portrait.jpg $SCENES/title_portrait.jpg $SCENES/title_portrait_mask.png
python tools/art/scenes_title.py landscape $SCENES/title_landscape.jpg $SCENES/title_landscape.jpg $SCENES/title_landscape_mask.png
python tools/art/scenes_portrait.py victory art/scenes/victory_dawn.png $RAW/image-44ffe85f6344c29e.png $RAW/image-5f61445fd92327fe.png $SCENES/victory_portrait.jpg
python tools/art/scenes_icons.py $RAW/image-bc3fa6c3b87ffa87.png $RAW/image-2e132e21b896f568.png $RAW/image-fca9d27acd0145a9.png $ICONS
python tools/art/scenes_manifest.py $SCENES $ICONS
```

## Prompts

### Mug rings, portrait table

`image-672a16274c0450db.png`, 1024x1536. Reference: approved `art/scenes/table_top.png` with its glare cropped off, rings painted out and light evened by script.

> Repaint this exact mahogany wood as a finished, hand-painted game background: the top of a polished dark mahogany diner table seen exactly straight down from above (flat orthographic overhead view, no perspective, no table edge visible, wood fills the frame edge to edge).
>
> Keep the reference's brushwork: gouache on paper grain, chunky broken horizontal brush facets with crisp irregular edges, long wood grain flowing left to right with a gentle natural waver, layered strokes of deep red-brown mahogany, burnt umber, dark wine and a few quiet copper-brown streaks. Painterly and hand-made, not a photograph, not smooth vector wood, not fabric.
>
> LIGHT: perfectly even, soft, diffuse. Corners, edges and center all have exactly the same brightness. No hot spot, no glare, no reflection, no beam, no vignette, no gradient.
>
> Values: mid-dark, rich red-brown mahogany averaging about hex 4a1e12, dark grain about hex 2f130b, lightest quiet streaks about hex 7a3a1e. LOW contrast and calm, so ivory cards and white text read well on top.
>
> Subtle signs of use: three old mug rings, perfect round circles seen from straight above, thin, broken, faint, only slightly lighter than the wood, painted with dry-brush, different sizes, placed asymmetrically: one in the upper right, one at the left edge partly cut off by the frame, one small in the lower right. Plus four or five very fine, short, faint hairline scratches at different angles.
>
> No objects, no text, no letters, no numbers, no signature, no border.

### Mug rings, landscape table

`image-ac1c7fa278fa45f8.png`, 1536x1024. Reference: approved `art/scenes/table_top.png` with its glare cropped off, rings painted out and light evened by script.

> Repaint this exact mahogany wood as a finished, hand-painted game background in a wide landscape frame: the top of a polished dark mahogany diner table seen exactly straight down from above (flat orthographic overhead view, no perspective, no table edge visible, wood fills the frame edge to edge).
>
> Keep the reference's brushwork: gouache on paper grain, chunky broken horizontal brush facets with crisp irregular edges, long wood grain flowing left to right with a gentle natural waver, layered strokes of deep red-brown mahogany, burnt umber, dark wine and a few quiet copper-brown streaks. Painterly and hand-made, not a photograph, not smooth vector wood, not fabric.
>
> LIGHT: perfectly even, soft, diffuse. Corners, edges and center all have exactly the same brightness. No hot spot, no glare, no reflection, no beam, no vignette, no gradient.
>
> Values: mid-dark, rich red-brown mahogany averaging about hex 4a1e12, dark grain about hex 2f130b, lightest quiet streaks about hex 7a3a1e. LOW contrast and calm, so ivory cards and white text read well on top.
>
> Subtle signs of use: three old mug rings, perfect round circles seen from straight above, thin, broken, faint, only slightly lighter than the wood, painted with dry-brush, different sizes, placed asymmetrically: one in the upper right, one at the lower left partly cut off by the frame, one small right of center near the bottom. Plus four or five very fine, short, faint hairline scratches at different angles.
>
> No objects, no text, no letters, no numbers, no signature, no border.

### Diner, rain

`image-c2028c853ca6e7ea.png`, 1536x1024. Reference: `art/scenes/diner_exterior.png`.

> Repaint this exact painting with the exact same camera, composition and drawing: every object stays in the identical pixel position and size (corner diner, green awning band, round jade green neon outline sign over the door, door, windows, booths, stools, counter, empty A-frame chalkboard, bicycle leaning on the pole, both street lamps, tree, curb, upstairs windows).
>
> Change only the weather and the paint finish. Same rainy night, but cleaner: remove most of the falling-rain streaks and the speckled noise so the still world is crisp and calm (moving rain will be added later by animation). The wet sidewalk and street keep their long, warm golden vertical reflections and the soft jade green reflection under the sign. Sky: heavy, low, dark blue-gray rain clouds.
>
> Style: gouache on paper grain, visible confident brush facets, dark brown outlines, restrained detail, warm amber interior light, deep mahogany and burgundy brick, dark green facade. Keep the warm-to-dark contrast.
>
> The neon sign stays exactly the same shape, same place, same jade green color. The chalkboard is completely blank. No people, no cars, no text, no letters, no numbers, no signature anywhere.

### Diner, fog, first pass

`image-e7c42a89f7073e43.png`, 1536x1024. Reference: the rain painting above (`image-c2028c853ca6e7ea`).

> Repaint this exact painting with the exact same camera, composition and drawing: every object stays in the identical pixel position and size (corner diner, green fascia, jade green neon outline sign over the door, door, windows, booths, stools, counter, blank A-frame chalkboard, bicycle leaning on the pole, both street lamps, tree, curb, upstairs windows). 
>
> Change only the weather: a THICK LOW NIGHT FOG has rolled in. No rain is falling.
> - Dense soft gray-amber fog banks lie low over the street and drift along the sidewalk and around the base of the building; the fog is thickest at the far left and in the distance.
> - The far street on the left almost disappears: the background row houses become pale, soft, flat silhouettes with only a few blurred window glows; the sky is a flat, starless, milky gray-brown murk with no cloud detail.
> - The tree is a softened, faded silhouette.
> - Every street lamp has a big, round, glowing warm halo in the fog, painted as two or three soft concentric brushy rings. The diner windows spill soft warm haze outward into the fog. A softer jade haze surrounds the neon sign, but the neon tube itself stays crisp, bright, same shape, same place, same jade green.
> - The street is only damp now, not flooded: matte dark asphalt with dim, short, blurred warm reflections, partly veiled by fog.
> - The diner itself, the door, the bicycle and the chalkboard in the foreground stay readable with their dark brown outlines.
>
> Mood: hushed, muffled, uncanny, cozy inside. Overall lower contrast and lifted, misty shadows compared to the reference.
>
> Style: gouache on paper grain, visible confident brush facets, fog painted in broad dry-brush veils with visible brushwork, not a photographic blur, not airbrush. The chalkboard is completely blank. Empty street: no people, no cars, no text, no letters, no numbers, no signature anywhere.

### Diner, fog, final (edit of the first pass)

`image-85e593b20da76018.png`, 1536x1024. Reference: the first fog painting (`image-e7c42a89f7073e43`).

> Edit this painting. Keep the camera and every object in the identical pixel position, shape and size. Make only these changes:
>
> 1) REMOVE the glowing light and its round halo behind the tall dark foreground pole in the upper left. That pole carries no lamp at all. Fill that area with plain, dim, unlit gray-brown night fog that matches the sky around it, so the pole stands dark against calm fog.
>
> 2) The only glowing street lamps on the left are: the lantern on the slim post at the far-left edge of the picture (show a small lantern shape inside a big soft halo of two or three brushy concentric rings), and the few small distant lamps lower down in the street, each with its own round halo.
>
> 3) Paint the fog with visible hand-made gouache brushwork: broad, soft, horizontal dry-brush veils and drifting low banks, thickest along the ground at the left and across the street, curling around the curb and the base of the building; a few layers overlap with visible brush edges. Not an airbrush, not a photographic blur.
>
> 4) A slightly deeper night: the top of the sky a little darker and cooler gray, so it clearly feels like night fog.
>
> Everything else unchanged: warm diner windows with soft light spilling into the fog, crisp jade green neon outline sign in exactly the same shape and place, damp dark street with dim short reflections, bicycle, blank chalkboard. No rain. No people, no cars, no text, no letters, no numbers, no signature.

### Diner, storm

`image-e3cbd6499941d092.png`, 1536x1024. Reference: the rain painting above (`image-c2028c853ca6e7ea`).

> Repaint this exact painting with the exact same camera, composition and drawing: every object stays in the identical pixel position and size (corner diner, green fascia, jade green neon outline sign over the door, door, windows, booths, stools, counter, blank A-frame chalkboard, bicycle leaning on the pole, street lamps, curb, upstairs windows).
>
> Change only the weather: the height of a VIOLENT NIGHT THUNDERSTORM.
>
> SKY (upper left): enormous, low, bruised storm clouds in plum, violet, indigo and slate-black, painted with big sweeping swirling brush strokes. Deep inside the clouds, low behind the rooftops at the left, a broad, soft, pale lilac glow of far-away sheet lightning lights the cloud bellies from within. Soft glow only: absolutely no lightning bolt, no thin white lines.
>
> TREE (left, next to the building): bent hard by the gale, trunk leaning, its whole crown swept to the LEFT, away from the building, branches stretched out like hair in the wind, ragged silhouette against the lit clouds, torn leaves flying.
>
> LIGHT: the street, brick and green facade are clearly darker and more dramatic than in the reference, distant houses almost black with only two or three lit windows. The diner windows glow warm and safe, by far the strongest light.
>
> STREET: flooded. Broad, shallow sheets of standing rainwater lie in the dips of the road and along the gutter. In the flooded areas the water is smooth and glassy, with long, clean, bright reflections of the amber windows, the jade green neon and the violet sky. Between them, islands of rough dark asphalt show almost no reflection. The change from glassy water to rough asphalt is a simple, soft, irregular painted edge: no outlines around the puddles, no beads, no foam, no white rims, no cobblestones. A few round raindrop ripples and small splashes on the water.
>
> Falling rain is almost invisible: only a few very faint slanted strokes.
>
> The neon sign stays exactly the same shape, same place, same bright jade green.
>
> STYLE: gouache on paper grain, broad confident brush facets, dark brown outlines, restrained detail, clean shapes. The chalkboard is completely blank. Empty street: no people, no cars, no text, no letters, no numbers, no signature anywhere.

### Diner, clear

`image-87bddda2f12c4f2b.png`, 1536x1024. Reference: the rain painting above (`image-c2028c853ca6e7ea`).

> Repaint this exact painting with the exact same camera, composition and drawing: every object stays in the identical pixel position and size (corner diner, green fascia, jade green neon outline sign over the door, door, windows, booths, stools, counter, blank A-frame chalkboard, bicycle leaning on the pole, both street lamps, tree, curb, upstairs windows).
>
> Change only the weather and hour: THE RAIN HAS STOPPED, just before dawn, skies clearing.
> - The rain clouds are breaking up and drifting apart in a few soft, torn, blue-gray shreds with faint peach undersides. Between them opens a deep, clear, luminous pre-dawn sky: rich ultramarine and cobalt at the top, softening to teal-free slate blue lower down.
> - A few small stars (six to ten, tiny warm-white dots of paint, unevenly placed) in the clear blue.
> - Low on the horizon at the far left, just above and behind the distant rooftops, a thin warm line of first light: a narrow band of apricot, rose and pale gold.
> - The distant row houses are clean, crisp blue-violet silhouettes with a few warm lit windows and rooftops edged by the first light.
> - The air is clean and still. No falling rain at all, no fog.
> - The street and sidewalk are still wet and calm like a mirror: long smooth warm golden reflections of the windows, the jade green neon reflection, and now patches of deep blue sky reflected in the asphalt.
> - The diner is still lit warmly from inside.
>
> Mood: hopeful, quiet, fresh, a held breath before the first clear morning.
>
> The neon sign stays exactly the same shape, same place, same bright jade green.
>
> Style: gouache on paper grain, visible confident brush facets, dark brown outlines, restrained detail. The chalkboard is completely blank. Empty street: no people, no cars, no birds, no moon, no text, no letters, no numbers, no signature anywhere.

### Title, landscape

`image-42fb419cdf35e350.png`, 1536x1024. Reference: `art/scenes/key_art.png`.

> Recompose this exact painting as a WIDE LANDSCAPE title screen for a cozy video game. Same diner booth table at night, same objects, same drawing, same style, same materials, same warm-dark palette.
>
> COMPOSITION: 
> - The LEFT 40% of the picture is calm, empty, very dark mahogany shadow (near-black red-brown, about hex 160a07 to 1f0e09): only the barely visible dark wall and the dark booth back fading into shadow, and the dark empty table top. No objects, no highlights, no glow, no window there. It is reserved for a logo and menu.
> - All the subjects sit in the RIGHT 60%: in front, the cracked fortune cookie in two halves with its glowing blank paper slip flying up between them and a few crumbs, large, the clear focal point at about two thirds of the width; behind it to the left the ivory paper To-Go Box with its wire handle; behind to the right the ivory diner plate with the burgundy rim and the small jade green tea cup with a wisp of steam; behind them the tufted burgundy vinyl booth; and at the upper right the rainy night window with raindrops and warm amber and teal bokeh lights.
> - The shadow at left melts into the lit area with a soft, brushy transition.
>
> LIGHT: one warm hanging lamp from above, slightly left of the objects, outside the frame. It lights the upper left faces of the box, cookie, plate and cup, casts shadows to the lower right, and leaves warm brushed reflections on the polished mahogany around the cookie. The paper slip glows softly gold.
>
> STYLE: gouache on paper grain, confident dark brown outlines, visible brush facets, restrained detail, exactly like the reference. The cookie halves look exactly like in the reference: golden-brown baked triangular folded pieces with crinkled broken edges. The slip is completely blank.
>
> No text, no letters, no numbers, no logo, no signature, no people, no chopsticks, no extra objects.

### Title, portrait, upper extension

`image-a6e90e32586dffe1.png`, 1024x1536. Reference: `key_art.png` moved down 360 px, the new band filled with a blurred mirror of its top; `art/scenes/key_art.png`.

> Finish this painting. The first image is an unfinished canvas: everything below the top quarter is already final and must stay exactly as it is, in the identical pixel position, size and color (dark wall, night window with rain and bokeh, burgundy booth, To-Go Box, plate, cup, cookie, slip). Only the top quarter is a blurred, smeared underpainting that still has to be painted. The second image shows the finished style.
>
> Paint the top quarter as a natural, seamless continuation upward: the same very dark mahogany diner wall, almost black red-brown (about hex 160a07 to 1f0e09), with faint, quiet, visible gouache brushwork on paper grain. The dark wooden frame of the window continues up a little and ends in shadow; the window glass gets darker toward its top edge and dissolves into the darkness. Remove the vague dark-green blur in the top right corner: it becomes plain dark wall in shadow. 
>
> This area is reserved for a game logo, so it must be calm, even, empty and very dark: no lamp, no lights, no bokeh, no objects, no highlights, no beam, no visible seam or horizontal line.
>
> Gouache on paper grain. No text, no letters, no numbers, no logo, no signature, no people.

### Title, portrait, lower extension

`image-cab475ab9cbd15d5.png`, 1024x1536. Reference: `key_art.png` moved up 400 px, the new band filled with a smear of its last rows; `art/scenes/key_art.png`.

> Finish this painting. The first image is an unfinished canvas: the upper three quarters are already final and must stay exactly as they are, in the identical pixel position, size and color (booth, window, To-Go Box, plate, cup, cracked cookie, glowing slip, crumbs, mahogany table with warm brushed reflections). Only the bottom quarter is a blurred, smeared underpainting that still has to be painted. The second image shows the finished style.
>
> Paint the bottom quarter as a natural, seamless continuation toward the viewer: the polished mahogany table top continues with its fine wood grain, and its rounded front edge runs on diagonally from the left down to the right with one thin, soft, dim warm glint, then drops off into deep shadow. Everything sinks quickly into calm darkness: very dark red-brown mahogany, almost black (about hex 1a0b07) toward the bottom edge of the picture. The warm reflections of the lamp fade out softly just below the finished area.
>
> This area is reserved for game buttons, so it must be calm, even, empty and very dark: no objects, no crumbs, no bright highlights, no visible seam or horizontal line.
>
> Gouache on paper grain, visible brush facets. No text, no letters, no numbers, no logo, no signature, no people.

### Victory, landscape

`image-651dd13a9f770ee5.png`, 1536x1024. Reference: `art/scenes/victory_dawn.png`.

> Recompose this exact painting as a WIDE LANDSCAPE victory screen for a cozy video game. Same diner booth table on the first clear morning, same objects, same drawing, same style, same materials, same golden dawn palette.
>
> COMPOSITION:
> - The LEFT 40% of the picture is calm and nearly empty: a plain sunlit cream-ochre plaster wall with soft, broad, diagonal beams of golden morning light, above the top edge of the burgundy booth and a quiet stretch of polished mahogany table. No objects there, no window there. It is reserved for a title and text, so keep it smooth, even and low in contrast.
> - All the subjects sit in the RIGHT 60%: in front the two halves of the cracked fortune cookie with the blank ivory paper slip lying flat between them, the clear focal point at about two thirds of the width; in front of the slip the black fountain pen with gold trim lying diagonally, its nib pointing left toward the slip; behind the cookie to the left the ivory paper To-Go Box with its wire handle; behind to the right the ivory diner plate with the burgundy rim and the small jade green tea cup; behind them the tufted burgundy vinyl booth; at the upper right the big window with soft morning trees, calm wet street and pale golden sky.
>
> LIGHT: low, warm golden sunrise light from the UPPER LEFT, long soft shadows to the lower right, glowing brushed reflections on the polished mahogany table.
>
> STYLE: gouache on paper grain, confident dark brown outlines, visible brush facets, restrained detail, exactly like the reference. The cookie halves look exactly like in the reference. The slip is completely blank.
>
> No text, no letters, no numbers, no logo, no signature, no people, no extra objects.

### Victory, portrait, upper extension

`image-44ffe85f6344c29e.png`, 1024x1536. Reference: `victory_dawn.png` moved down 400 px, new band as above; `art/scenes/victory_dawn.png`.

> Finish this painting. The first image is an unfinished canvas: everything below the top quarter is already final and must stay exactly as it is, in the identical pixel position, size and color (sunlit plaster wall, window with morning trees, burgundy booth, To-Go Box, plate, cup, cookie). Only the top quarter is a blurred, smeared underpainting that still has to be painted. The second image shows the finished style.
>
> Paint the top quarter as a natural, seamless continuation upward: on the left the same plain cream-ochre plaster wall with the same soft, broad, diagonal beams of golden morning light coming from the upper left, continuing at the same angle; on the right the same tall window: its dark wooden frame runs straight up to the top edge of the picture, and behind the glass the soft tree crown thins out into a pale, clear, light blue and gold early-morning sky.
>
> This area is reserved for a title, so it must be calm, smooth and low in contrast: no objects, no lamp, no picture frames, no birds, no visible seam or horizontal line.
>
> Gouache on paper grain, visible soft brushwork. No text, no letters, no numbers, no logo, no signature, no people.

### Victory, portrait, lower extension

`image-5f61445fd92327fe.png`, 1024x1536. Reference: `victory_dawn.png` moved up 400 px, new band as above; `art/scenes/victory_dawn.png`.

> Finish this painting. The first image is an unfinished canvas: the upper three quarters are already final and must stay exactly as they are, in the identical pixel position, size and color (booth, window, To-Go Box, plate, cup, cookie halves, blank slip, fountain pen, polished mahogany table with golden reflections). Only the bottom quarter is a blurred, smeared underpainting that still has to be painted. The second image shows the finished style.
>
> Paint the bottom quarter as a natural, seamless continuation toward the viewer: the polished mahogany table top continues with its fine wood grain in warm morning light, and its rounded front edge runs on diagonally from the left down to the right with one thin, soft golden glint, then drops off into quiet warm brown shadow. The golden reflections fade out softly; toward the bottom edge the picture settles into a calm, even, deep warm mahogany brown (about hex 3a1a0e).
>
> This area is reserved for a text field and buttons, so it must be calm, even and empty: no objects, no bright highlights, no visible seam or horizontal line.
>
> Gouache on paper grain, visible brush facets. No text, no letters, no numbers, no logo, no signature, no people.

### Icon cookie

`image-bc3fa6c3b87ffa87.png`, 1024x1024. Reference: layout sketch by script: `art/sprites/cookie_common.png` resized, with a crack and a paper strip drawn as flat polygons; `art/sprites/cookie_common.png`; `art/scenes/key_art.png`.

> Finish the first image, a rough layout sketch, as a polished painted hero object for a mobile game app icon. Keep its layout exactly: the same fortune cookie silhouette, size and position, with the broad smooth domed top, the deep fold running down the middle, the two horn tips at the bottom and the notch between them; the same NARROW jagged crack at the top of the fold; the same single paper strip rising out of the crack.
>
> The cookie body looks like the second image: baked golden-tan shell with small pores and toasted spots, a slightly raised rim along the outer edge, gouache on paper grain, visible brush facets. Golden and tan, not orange, not red. The dome stays closed and rounded on both sides of the crack, so it is clearly ONE whole folded fortune cookie that has just cracked, not two separate halves, not a fruit, not a nut.
>
> The crack: clean broken edges of a thin crisp shell with a pale, crumbly, light-golden thickness and four or five chunky teeth per side. Behind them the hollow dark brown inside of the cookie, warmly lit by the slip.
>
> The paper strip looks like the slip in the third image: flat, blank ivory fortune paper with a gentle wave, parallel straight sides, even width, and a clean straight-cut end. It is flat paper, never a stem, never a leaf. It comes out from INSIDE the cookie: the front broken edge overlaps its lower end. It glows: luminous pale gold-white, the brightest thing in the picture, with a soft warm shading where it bends.
>
> Two small chunky crumbs jump up just left of the crack.
>
> Light from the upper left with a bright warm rim light along the upper left edge of the dome; deeper brown form shadow at the lower right of each side. One thick, confident, even, dark brown outline (hex 1d0f0a) around the cookie, the strip and the crumbs. Bold and simple so it reads at 60 pixels.
>
> The background stays perfectly flat, uniform, saturated pure green (hex 00ff00) everywhere: no cast shadow, no ground, no glow on the background, no gradient. At least 8% empty margin on every side. The strip is completely blank. No text, no letters, no numbers, no logo, no signature.

### Icon ground, production

`image-2e132e21b896f568.png`, 1024x1024. Reference: `art/scenes/key_art.png`.

> A plain painted background for a mobile game app icon, full-bleed square, no object at all.
>
> A rich gouache backdrop in the palette and brushwork of the reference painting: deep burgundy (hex 7a1f33) glowing softly in the upper middle, melting outward into dark mahogany (hex 3a160e, then 2a120c at the corners). A broad, soft, warm light, like a lamp glow on burgundy vinyl, sits slightly above the center and fades smoothly. Painted with large, confident, visible brush facets on paper grain, very simple and calm, no detail.
>
> Completely empty: no cookie, no table, no booth, no window, no pattern, no rays, no border, no frame, no rounded corners, no text, no letters, no numbers, no signature.

### Icon ground, test

`image-fca9d27acd0145a9.png`, 1024x1024. Reference: `art/scenes/key_art.png`.

> A plain painted background for a mobile game app icon, full-bleed square, no object at all. Only take the gouache brushwork and paper grain from the reference painting, not its objects and not its darkness.
>
> Warm ivory kraft paper fills the whole square: light, creamy ivory in the middle (hex f2e4c4) drifting softly to a slightly deeper kraft tan toward the edges (hex dcc394). Painted in gouache on paper grain with broad, quiet, visible brush facets. Bright, clean and simple.
>
> Across the UPPER LEFT corner runs one bold, wide, straight diagonal band of hazard tape, from the left edge up to the top edge at 45 degrees, cutting off the corner. The band is about one sixth of the picture wide. It carries thick, even, slanted stripes alternating deep burgundy (hex 7a1f33) and antique gold (hex e8b44f), with a thin confident dark brown outline (hex 1d0f0a) along both long edges. Hand-painted gouache stripes, slightly uneven paint, crisp edges.
>
> Everything else is empty paper: no cookie, no object, no second band, no border, no frame, no rounded corners, no shadow, no text, no letters, no numbers, no signature.
