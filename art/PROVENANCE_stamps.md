# Provenance: stamps, UI textures and fonts

Covers `game/assets/stamps/`, `game/assets/ui/` and `game/assets/fonts/`. Made on 22 December 2026 by an AI agent (GitHub Copilot).

## For the Steam disclosure

| Assets | AI-generated imagery? |
|---|---|
| 45 of the 46 emblems in `game/assets/stamps/` | Yes. Cut by script from generated proof sheets. |
| `stamps/o_double_up.png` | Indirectly. The cookie outline is traced by script from `art/sprites/cookie_common.png`, an existing sprite of this project; check that sprite's own provenance. The cuts and the layout are drawn in code. |
| `ui/wax_seal.png`, `ui/foil_corner.png` and their shadows | Yes. Cut out by script from one generated painting each. |
| Every other file in `game/assets/ui/` | No generated imagery. Computed with numpy by `tools/art/paper_*.py`; an AI agent wrote that code. |
| `game/assets/fonts/` | No. Unmodified open-source fonts. |

Tool for all generated images: the `image_generation` tool of the GitHub Copilot app, quality "high". The tool does not report which
image model it uses. Nobody painted over the results by hand: every correction below was made in code by the agent.

The generated originals are not in the repository. They are on the owner's Mac in
`~/Library/Caches/trust-the-cookie/art-work/art-stamps/` (`sheets/sNN.png`, `ui/*_src.png`). **Copy them somewhere permanent:** they are
needed to rebuild the emblems, and that folder is a cache. The hashes below identify them.

## Rebuild

```
python tools/art/stamps_build.py --sheets <folder with sNN.png> --out game/assets/stamps
python tools/art/stamps_check.py --stamps game/assets/stamps --out <scratch folder>
python tools/art/paper_slips.py && python tools/art/paper_panels.py && python tools/art/paper_weather.py
python tools/art/paper_cutouts.py <folder with *_src.png>
python tools/art/stamps_contact.py <output.jpg>
```

Needs numpy, scipy, opencv-python and pillow. With the library versions used here (numpy 2.5.5, scipy 1.18.1, OpenCV 5.1.0, Pillow 13.0.0)
the scripts reproduce every PNG byte for byte.

## Emblems

For all of them, `tools/art/stamps_build.py` separates the grid cell, thresholds it, removes specks, scales it to the canvas, roughens the ink
edge, adds faint ink mottling and writes white RGB with the ink in the alpha channel. "Thickened" is in pixels at 256.

| File | Fortune, curse or order | Sheet | Column, row | Extra corrections in code |
|---|---|---|---|---|
| `c01` | Good things come in threes | s01 | 1, 1 | none |
| `c02` | Every penny counts | s02 | 1, 1 | none |
| `c03` | The lowly shall rise | s02 | 2, 1 | none |
| `c04` | Odds are in your favor | s01 | 2, 1 | none |
| `c05` | A balanced life | s05 | 3, 2 | fills 89 % instead of 86 % |
| `c06` | A familiar face | s17 | 2, 2 | halves moved 3 % apart |
| `c07` | Seek new horizons | s15 | 1, 2 | none |
| `c08` | Lucky streak | s09 | 1, 1 | none |
| `c09` | A friend in need | s10 | 2, 2 | fills 90 % instead of 86 % |
| `c10` | Silver linings | s16 | 3, 1 | none |
| `c11` | Patience pays | s11 | 2, 1 | thickened by 1.5 px |
| `c12` | Small steps | s13 | 3, 1 | none |
| `c13` | Wish upon a star | s13 | 1, 2 | none |
| `c14` | Opportunity knocks | s03 | 1, 2 | none |
| `r01` | Good company | s16 | 2, 1 | fills 89 % instead of 86 % |
| `r02` | Keep in step | s13 | 2, 2 | none |
| `r03` | Two wrongs make a right | s13 | 3, 2 | none |
| `r04` | Less is more | s09 | 3, 1 | pea enlarged 2.3 times |
| `r05` | History repeats itself | s15 | 3, 1 | fills 90 % instead of 86 % |
| `r06` | A penny saved | s01 | 3, 2 | none |
| `r07` | Life comes full circle | s20 | 3, 1 | thickened by 1.5 px |
| `r08` | A change of heart | s12 | 2, 1 | none |
| `r09` | The early bird | s04 | 2, 2 | segment lines of the worm filled; fills 90 % instead of 86 % |
| `r10` | Money makes money | s16 | 1, 1 | notched blossoms replaced by round coins with a visible edge; stars and stems kept |
| `r11` | Nothing ventured | s05 | 1, 1 | none |
| `r12` | Good things take time | s08 | 3, 2 | fills 84 % instead of 86 % |
| `a01` | Make your own luck | s13 | 1, 1 | none |
| `a02` | Fortune favors the bold | s14 | 1, 2 | none |
| `a03` | Lightning strikes twice | s05 | 1, 2 | none |
| `a04` | All roads lead home | s10 | 1, 1 | none |
| `a05` | The more the merrier | s11 | 3, 1 | none |
| `a06` | The end is the beginning | s10 | 2, 1 | thickened by 1.0 px; fills 90 % instead of 86 % |
| `q_broken_mirror` | Curse: broken mirror | s18 | 3, 1 | none |
| `q_bad_karma` | Curse: bad karma | s18 | 2, 2 | none |
| `q_fate_is_sealed` | Curse: fate is sealed | s16 | 2, 2 | lower fold lines and the dot in the seal filled; fills 84 % instead of 86 % |
| `q_house_divided` | Curse: house divided | s06 | 3, 2 | four small panes per window merged into one opening |
| `q_friday_13` | Curse: friday 13 | s07 | 1, 1 | none |
| `q_mercury` | Curse: mercury | s15 | 2, 1 | fills 90 % instead of 86 % |
| `q_slow_kitchen` | Curse: slow kitchen | s11 | 1, 2 | thickened by 1.0 px; fills 90 % instead of 86 % |
| `q_last_word` | Curse: last word | s07 | 1, 2 | fills 84 % instead of 86 % |
| `q_empty_promises` | Curse: empty promises | s07 | 2, 2 | fills 90 % instead of 86 % |
| `q_unlucky_stars` | Curse: unlucky stars | s15 | 3, 2 | none |
| `o_extra_spicy` | Special order: extra spicy | s08 | 1, 1 | none |
| `o_double_up` | Special order: double up | none | | drawn in code from the outline of `art/sprites/cookie_common.png` |
| `o_86_it` | Special order: 86 it | s12 | 3, 1 | none |
| `o_substitution` | Special order: substitution | s14 | 3, 1 | none |

Two more sheets were generated and nothing from them ships: s00 and s19. The remaining cells of the used sheets are rejected variants.

## Painted UI pieces

| File | Source | Script work |
|---|---|---|
| `wax_seal.png` | `wax_seal_src.png` | green key removed, fringe pulled to the outline color, scaled to 256 with a 6 px margin, light sharpening |
| `foil_corner.png` | `foil_corner_src.png` | the same with a magenta key; pinned to the upper left margin |
| `*_shadow.png` | the finished sprite | blurred alpha at quarter scale |

## Fonts

Downloaded on 22 December 2026 from `github.com/google/fonts`, folder `ofl/`. Contents unmodified, nothing subset; three files were renamed
to the names the game loads. All are under the SIL Open Font License 1.1; each license is next to the fonts.

| File | Original file | Version | SHA-256 | License |
|---|---|---|---|---|
| `Hand.ttf` | `mynerve/Mynerve-Regular.ttf` | 1.000 | `1844706b0020e74f…` | `OFL-Mynerve.txt` |
| `Lato-Black.ttf` | `lato/Lato-Black.ttf` | 2.015 | `808c62839c62dbce…` | `OFL-Lato.txt` |
| `Lato-Bold.ttf` | `lato/Lato-Bold.ttf` | 2.015 | `8a0aace75d33794e…` | `OFL-Lato.txt` |
| `Lato-ExtraBold.ttf` | `lato/Lato-ExtraBold.ttf` | 2.015 | `61018de62bdaf90d…` | `OFL-Lato.txt` |
| `Lato-Italic.ttf` | `lato/Lato-Italic.ttf` | 2.015 | `e399c44efe138710…` | `OFL-Lato.txt` |
| `Lato-Medium.ttf` | `lato/Lato-Medium.ttf` | 2.015 | `d3ac182a6833e005…` | `OFL-Lato.txt` |
| `Lato-Regular.ttf` | `lato/Lato-Regular.ttf` | 2.015 | `d636e4683231f931…` | `OFL-Lato.txt` |
| `Lato-SemiBold.ttf` | `lato/Lato-SemiBold.ttf` | 2.015 | `71b8b7decbe75a88…` | `OFL-Lato.txt` |
| `SourceSerif4-Italic.ttf` | `sourceserif4/SourceSerif4-Italic[opsz,wght].ttf` | 4.004 | `15fbc7e4679489a5…` | `OFL-SourceSerif4.txt` |
| `SourceSerif4.ttf` | `sourceserif4/SourceSerif4[opsz,wght].ttf` | 4.004 | `97b2d4da6e3cb494…` | `OFL-SourceSerif4.txt` |

Last commits that touched those folders at download time: sourceserif4 `b1748ccf964b`, lato `15e8fc68b03a`, mynerve `58d19f3cedbb`.
Google's Lato is version 2.015 and has every weight needed, so nothing was taken from latofonts.com.

**Lato digits** (checked with fontTools): in all upright styles the default digits are tabular, 1160 of 2000 units each, with no kerning
between digits, so no OpenType feature is needed. In the italics the default "6" is 1067 units, 8 % narrower: do not set changing or aligned
numbers in Lato Italic. Source Serif 4 is tabular by default in both files. The handwriting font is not.

**Handwriting.** 18 OFL hands were rendered on the check paper at 17 pt on a 3x screen: Caveat, Kalam, Reenie Beanie, Covered By Your Grace,
Gochi Hand, Shadows Into Light, Nothing You Could Do, Patrick Hand, Mynerve, Nanum Pen Script, Square Peg, Over the Rainbow, Give You Glory, Zeyada,
Mansalva, Waiting for the Sunrise, Beth Ellen and Gloria Hallelujah. Mynerve won: an even ballpoint line, uneven quick letters, an x-height of 7.7 pt
at 17 pt, and all common Latin accents. Runners-up: Reenie Beanie is the most believable scrawl but too small and light at 17 pt, Covered By Your Grace looks
like a felt pen, and Nothing You Could Do runs too wide for one line.

## Prompts

Verbatim. "Sheet" references are earlier generated sheets that were passed in to keep the hand consistent.

### s01

Ships as `c01`, `c04`, `r06`. 1536 x 1024 px, quality high. Reference images: none. SHA-256 `41237154f7b39109…`

```text
A printmaker's proof sheet: six separate hand-carved LINOCUT stamp emblems, printed once in solid flat black ink on a pure white background, arranged in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell, fills about 80% of that cell, with wide clean white space around it; emblems never touch each other.

STYLE (identical for all six, cut by the same printmaker with the same two gouges): bold vintage linocut spot illustration, like the stamp on a 1950s diner matchbook. Each emblem is one big heavy black mass with strong character and a clear silhouette. Detail comes ONLY from a FEW fat carved white cuts that follow the form: wedge-shaped gouge marks that start wide and taper to a sharp point, like a V-gouge pushed through linoleum. Edges are knife-cut: slightly angular, faceted, a little irregular, never perfectly round or mechanical. Not a computer icon, not a font glyph: hand-made and full of life. But extremely simple: the emblem will be printed only 6 millimeters wide, so every white cut must be very wide, at most five or six cuts per emblem, big open gaps, no thin lines, no hatching, no fine texture, no stray carving marks in the background, no speckles, no gray, no shading.

NO frame, NO border, NO circle or box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) three plump cherries hanging from one joined stem with one leaf at the top, each cherry a heavy black ball with one fat tapered white highlight; (2) one single odd sock, side view, heavy black, with two fat white stripes at the cuff, a white patch at the heel and a white patch at the toe; (3) an old-fashioned balance scale with a thick central post, a thick level beam and two big solid bowls hanging at equal height from thick chains.
Bottom row: (4) an hourglass with thick wooden top and bottom plates, chunky glass bulbs, the upper bulb white with a little black sand, the lower bulb with a black heap of sand; (5) a wooden metronome: a tall heavy black pyramid body with ONE fat white pendulum rod tilted strongly to the right, with a chunky weight on the rod; (6) a fat happy piggy bank in side view facing left, with an ear, a curly tail, a white coin slot on its back and one plain coin dropping in above it.
```

### s02

Ships as `c02`, `c03`. 1536 x 1024 px, quality high. Reference images: sheet s01. SHA-256 `da39d4b99a2c798d…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the attached reference sheet (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Do not repeat the subjects of the reference. Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it, with wide clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed only 6 millimeters wide, so each is ONE big clear idea: a heavy black mass with a strong silhouette, at most five fat white cuts, big open gaps, every stroke thick. No thin lines, no hatching, no fine texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO circle or box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) a stack of four thick plain coins piled a little crookedly, seen slightly from above, each coin a heavy black disc separated from the next by a fat white gap, the top coin showing one plain fat white ring and no symbol; (2) a little plant sprout with two big fat leaves pushing up through broken pavement: a thick black slab across the bottom, broken in the middle by a wide white zigzag crack, the two slab halves tilted up, the sprout rising out of the crack; (3) two identical human face profiles in solid black silhouette looking at each other, exact mirror images, nose to nose with a clear white gap between them, each cut off at the neck.
Bottom row: (4) a big half sun with fat black wedge-shaped rays rising over a flat horizon, and below the horizon a solid black field with one wide white road running from the bottom edge up to a point under the sun; (5) a shooting comet flying up toward the upper right: one big solid black ROUND BALL head at the upper right with three very fat tapering tail streaks trailing down to the lower left, NOT a star shape; (6) two hands clasped in a firm handshake, side view: the left hand solid black with fat white cuts between the fingers, the right hand white with a very thick black outline, both with chunky shirt cuffs.
```

### s03

Ships as `c14`. 1536 x 1024 px, quality high. Reference images: sheet s01. SHA-256 `42b7761f24ad7941…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the attached reference sheet (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Do not repeat the subjects of the reference. Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it, with wide clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed only 6 millimeters wide, so each is ONE big clear idea: a heavy black mass with a strong silhouette, at most five fat white cuts, big open gaps, every stroke thick. No thin lines, no hatching, no fine texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO circle or box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) one fat puffy cloud, solid black in the middle, with a wide clean white band running just inside its whole outline like a bright glowing rim, and three short fat black sun rays bursting out from behind its upper right; (2) three bare footprints walking up in a diagonal line from lower left to upper right, left foot, right foot, left foot, each one big and chunky: a solid black sole with five fat round toes; (3) one big solid black five-pointed star floating like a balloon on a thick wavy string, the string held at the bottom by one small chunky fist.
Bottom row: (4) a heavy front door standing slightly open in a thick black door frame, seen from the front, the black door swung a little toward us with a wide white gap of light along one side, and one big fat white ring-shaped door knocker in the middle of the door; (5) three chunky diner coffee mugs with fat handles clinking together in a toast, one leaning in from the left, one leaning in from the right, one in the middle above, rims touching, with three fat splash drops flying up; (6) two big iron nails, each one clearly BENT in the middle, crossed over each other like an X, wide flat heads at the top, sharp points at the bottom, with a white gap where one passes over the other.
```

### s04

Ships as `r09`. 1536 x 1024 px, quality high. Reference images: sheet s01. SHA-256 `a4a98b23e50e3730…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the attached reference sheet (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Do not repeat the subjects of the reference. Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it, with wide clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed only 6 millimeters wide, so each is ONE big clear idea: a heavy black mass with a strong silhouette, at most five fat white cuts, big open gaps, every stroke thick. No thin lines, no hatching, no fine texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO circle or box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) a wide shallow dinner plate seen in three-quarter view from slightly above, a heavy black ellipse with a broad white well in the middle, and exactly ONE single round pea sitting alone in the white well, the pea a fat black ball with a small white highlight; (2) a fat snake lying in a horizontal figure-eight loop and biting its own tail, very thick solid black body with a few fat white bands, a clear head with one white eye; (3) one big feather curled round into a complete circle so its tip meets its quill, solid black vane with a few wedge-shaped notches on the outside and one fat white shaft line, the center of the circle empty white.
Bottom row: (4) a big fat solid black heart with one very fat white circular arrow carved inside it, turning almost a full circle, with a big arrowhead; (5) a plump little bird standing in side view facing right, solid black with one white eye and one white wing cut, holding a fat wriggling worm in its beak; (6) a money plant in a chunky flower pot: a thick stem with three big round plain coins growing where the blossoms would be, each coin a black disc with one fat white ring inside, two small leaves low on the stem.
```

### s05

Ships as `c05`, `r11`, `a03`. 1536 x 1024 px, quality high. Reference images: sheet s01. SHA-256 `ae4b1df8464bb73e…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the attached reference sheet (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Do not repeat the subjects of the reference. Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it, with wide clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed only 6 millimeters wide, so each is ONE big clear idea: a heavy black mass with a strong silhouette, at most five fat white cuts, big open gaps, every stroke thick. No thin lines, no hatching, no fine texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO circle or box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) a big folded paper boat in side view, crisp origami folds shown by two or three fat white lines, riding on one chunky black curling wave; (2) a big blacksmith hammer coming down diagonally from the upper right and striking the top of a thick iron horseshoe (open end pointing up) with six white nail holes, three fat spark wedges flying off at the point of impact; (3) the head of a proud male lion seen straight from the front, huge black mane with fat wedge-shaped locks around the outside, face shown by a few bold white cuts: two eyes, a broad nose, a muzzle.
Bottom row: (4) two big fat solid black zigzag lightning bolts side by side, striking down in parallel, the right one a little smaller and lower, a clear white gap between them; (5) a small sturdy black house with a pitched roof and one white door on top of a round black hill, and three wide white roads running up the hill from the left, the middle and the right, all joining at the door; (6) a bold balance scale: one very thick central post on a wide foot, one very thick level beam, and on each side a big solid black bowl hanging from two thick straight bars that form a triangle, NO chains.
```

### s06

Ships as `q_house_divided`. 1536 x 1024 px, quality high. Reference images: sheet s01. SHA-256 `93573dd7ff2650e0…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the attached reference sheet (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Do not repeat the subjects of the reference. Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it, with wide clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed only 6 millimeters wide, so each is ONE big clear idea: a heavy black mass with a strong silhouette, at most five fat white cuts, big open gaps, every stroke thick. No thin lines, no hatching, no fine texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO circle or box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) a tight bunch of five big egg-shaped party balloons, each solid black with one fat tapered white highlight and a white gap between neighbors, their thick strings gathering into one bow-shaped knot below and hanging down together; (2) one very thick candle lying diagonally from lower left to upper right and burning at BOTH ends, one big fat teardrop flame at the upper right end and one big fat teardrop flame at the lower left end, a few chunky wax drips; (3) a round vanity hand mirror with a chunky handle pointing down, a very thick black frame, a white ring, and solid black glass broken by a few fat white jagged cracks that spread out from one point.
Bottom row: (4) one big fat solid black V-shaped wooden boomerang with two white painted bands near each tip, spinning through the air, with two short thick curved motion strokes beside it; (5) a closed letter envelope, a solid black rectangle with two fat white fold lines meeting in a V, and one big round wax seal with a wavy edge in the center set off by a fat white ring; (6) a simple house with a pitched roof and a chimney, solid black, split completely in two halves from roof to ground by one very wide white zigzag crack, the two halves leaning away from each other, one white window on each half.
```

### s07

Ships as `q_friday_13`, `q_last_word`, `q_empty_promises`. 1536 x 1024 px, quality high. Reference images: sheet s01. SHA-256 `011d6a3da84ace9b…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the attached reference sheet (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Do not repeat the subjects of the reference. Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it, with wide clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed only 6 millimeters wide, so each is ONE big clear idea: a heavy black mass with a strong silhouette, at most five fat white cuts, big open gaps, every stroke thick. No thin lines, no hatching, no fine texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO circle or box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) a startled black cat in side view facing left, back arched very high, tail straight up and puffed, four thick legs, two white eyes; (2) a big round solid black planet with one wide thick ring tilted around it, and the ring does not close: its front end finishes in one huge black arrowhead pointing backward to the left; (3) a fat snail in side view facing right, long thick body and two chunky feelers, and instead of a shell it carries a big round restaurant serving dome (cloche) with a knob on top and one fat tapered white highlight.
Bottom row: (4) one big fat rounded speech bubble, solid black, with a short thick tail at the lower left, and inside it nothing but exactly ONE big round white dot low in the middle; (5) one open empty human hand held out flat, palm up, seen from the side with thick fingers pointing right and the thumb raised, a chunky cuff at the left, and three short fat lines above the palm showing that nothing is there; (6) one big five-pointed star broken into two pieces by a very wide white zigzag crack, tilted and tumbling down toward the lower right, the two pieces slipping apart, with three short fat speed strokes behind it at the upper left.
```

### s08

Ships as `r12`, `o_extra_spicy`. 1536 x 1024 px, quality high. Reference images: sheet s01, `art/sprites/cookie_common.png`. SHA-256 `d23ad7017e3c481e…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the FIRST attached reference sheet (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Do not repeat the subjects of that sheet. The SECOND attached image shows only the SHAPE of a fortune cookie: a folded round hump with one deep fold that splits it into two hanging lobes; use this silhouette wherever a fortune cookie is asked for. Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it, with wide clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed only 6 millimeters wide, so each is ONE big clear idea: a heavy black mass with a strong silhouette, at most five fat white cuts, big open gaps, every stroke thick. No thin lines, no hatching, no fine texture, no stray marks in the background, no speckles, no gray, no color, no shading. NO frame, NO border, NO circle or box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) one fat curved chili pepper with a short stem, burning: big chunky black flames leap up from its back, a clear white gap between pepper and flames; (2) two identical fortune cookies side by side, the same size and the same pose, solid black, each with one fat white fold line and one tapered white highlight, a clear white gap between them; (3) a dinner plate seen straight from above, a heavy black disc with one fat white rim ring, crossed out by one huge very thick black X that reaches past the plate on all sides and is separated from it by fat white gaps.
Bottom row: (4) one big thick dinner fork standing upright in the middle, with one fat curved arrow on its left pointing up and one fat curved arrow on its right pointing down, as if two things trade places around the fork; (5) a clock in the shape of a fortune cookie: the big black fortune cookie silhouette with four fat white tick marks and two fat white clock hands in its middle; (6) a round kitchen wall clock that is a round cookie with one big bite missing from its upper right edge: heavy black disc, four fat white tick marks, two fat white clock hands, three chunky crumbs falling from the bite.
```

### s09

Ships as `c08`, `r04`. 1536 x 1024 px, quality high. Reference images: sheet s01, sheet s05. SHA-256 `721f2ea8c3652ab9…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the two attached reference sheets (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Do not repeat the subjects of the references. Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it in BOTH directions, with clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed only 6 millimeters wide, so each is ONE big clear idea: a heavy black mass with a strong silhouette, at most five fat white cuts, big open gaps, every stroke very thick. No thin lines, no hatching, no fine texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO circle or box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) a blazing comet racing up toward the upper right: a big solid black round ball head, and a wide flame-like tail that WRAPS AROUND the back of the ball and sweeps down to the lower left in one curved fan, splitting into three long pointed tongues, with two fat curved white cuts between the tongues; it must look like a fiery meteor, not like a ball with sticks; (2) three identical chunky diner coffee mugs clinking in a toast, side by side: the middle mug upright, in front and a little higher, the outer two tilted inward so their rims bump into it, fat handles on the outer sides, a white gap between neighbors, three fat coffee drops splashing up; (3) a table setting seen straight from above: a round plate with a very thick black rim and a wide empty white well, exactly ONE tiny round black pea lying alone and off-center in the well, one big solid black fork standing to the left of the plate and one big solid black knife standing to the right of it.
Bottom row: (4) one long bird feather bent round into a ring: a wide solid black vane with deep V-shaped notches along its outer edge, one fat white shaft line running along its whole length, and a bare thick pointed quill that crosses over the feather tip at the bottom right, the center of the ring empty; it must clearly be a feather, not a wreath; (5) a wooden boomerang: one fat solid black wide-open V with two EQUAL long arms and rounded tips, its elbow pointing to the top, one long fat white groove following its bend, no stripes and no bands, with two short thick curved motion strokes on each side showing that it spins; it must not look like a sock; (6) a tall OVAL antique vanity hand mirror with a wide scalloped frame, a small crest on top and a shapely waisted handle with a flared foot, the solid black glass smashed by a big star-shaped burst of five fat white jagged cracks that reach the frame; it must not look like a magnifying glass.
```

### s10

Ships as `c09`, `a04`, `a06`. 1536 x 1024 px, quality high. Reference images: sheet s01, sheet s05. SHA-256 `55deeecc7e23359e…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the two attached reference sheets (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Do not repeat the subjects of the references. Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it in BOTH directions, with clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed only 6 millimeters wide, so each is ONE big clear idea: a heavy black mass with a strong silhouette, at most five fat white cuts, big open gaps, every stroke very thick. No thin lines, no hatching, no fine texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO circle or box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) one big sturdy black house with a pitched roof, a chimney and a white door, taking up the upper half, and three thick curving black roads with a white dashed center line sweeping in from the lower left, the bottom and the lower right and all running together at the front door, plain white ground between the roads; (2) one short, very thick candle lying diagonally from lower left to upper right and burning at BOTH ends: each end carries a HUGE solid black teardrop flame as wide as the candle, with a small white teardrop inside, a short thick wick, and a clear white gap between flame and candle, two chunky wax drips; (3) one very big fat five-pointed star like a star-shaped party balloon, solid black with one fat white highlight cut, a small knot under it, and a thick curly string hanging down in two big loose waves, the end held by one small chunky fist.
Bottom row: (4) two identical face profiles in solid black silhouette looking at each other, exact mirror images: big nose, full lips, strong chin, the same swept-up wavy hairdo with one fat white cut in the hair, cut off at the collar, and a WIDE clear white gap between the two noses; (5) two hands clasped in a handshake, seen close up from the side, only the two hands and short cuffs, filling the whole square: the left hand solid black with its big thumb on top, the right hand white with a very thick black outline, only four simple fat finger shapes, nothing small; (6) a money plant in a chunky flower pot: one thick stem with four big thick coins growing on it in place of leaves, each coin a solid black tilted disc with a visible thick edge and one fat white rim line, like coins from a stack, no leaves and no petals.
```

### s11

Ships as `c11`, `a05`, `q_slow_kitchen`. 1536 x 1024 px, quality high. Reference images: sheet s01, `art/sprites/cookie_common.png`. SHA-256 `4535e6ffeb2035db…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the FIRST attached reference sheet (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Do not repeat the subjects of that sheet. The SECOND attached image shows only the SHAPE of a fortune cookie. Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it in BOTH directions, with clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed only 6 millimeters wide, so each is ONE big clear idea: a heavy black mass with a strong silhouette, at most five fat white cuts, big open gaps, every stroke very thick. No thin lines, no hatching, no fine texture, no stray marks in the background, no speckles, no gray, no color, no shading. NO frame, NO border, NO circle or box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) ONE single fortune cookie, solid black, with exactly the silhouette of the second reference image: a broad round hump on top, one deep fold line running down from the top, a narrow wedge-shaped opening at the bottom between a big left lobe and a slimmer right lobe, both ending in blunt points; the fold is one fat white cut, plus two fat tapered white highlight cuts; (2) an hourglass, very simple: a thick wooden plate on top, a thick wooden plate at the bottom and between them one chunky hourglass-shaped glass with very thick walls, NO side posts, a black heap of sand in the lower bulb and a little black sand left in the upper bulb; (3) a bunch of four big egg-shaped party balloons, three behind and one in front, each solid black with one fat tapered white highlight and a white gap between neighbors, with long THICK strings that run together to one point far below, no bow.
Bottom row: (4) a fat happy snail in side view facing right with its head held high on a thick curved neck, two long thick feelers with ball tips, a thick wavy foot, and on its back in place of a shell a round restaurant serving dome (cloche) with a knob on top and one fat tapered white highlight, a white gap between dome and body; (5) one very big fat five-pointed star like a star-shaped party balloon, solid black with one fat white highlight cut, a small knot under it and one thick curly string hanging down in big loose waves to the lower right, nobody holding it; (6) a pea on a plate in side view: a wide thick black dinner plate seen exactly from the side, like a shallow dish on a small foot, and ONE single perfectly round pea sitting alone in its middle, with three short fat wedge rays above the pea.
```

### s12

Ships as `r08`, `o_86_it`. 1536 x 1024 px, quality high. Reference images: sheet s01, sheet s11. SHA-256 `28e99facb0e4bb97…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the two attached reference sheets (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Do not repeat the subjects of the references. Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it in BOTH directions, with clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed TINY, only 5 millimeters wide, so each is ONE very big simple idea with few large parts: heavy black masses, strong silhouette, very wide white gaps between parts, every stroke extremely thick. No thin lines, no small details, no hatching, no texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) three chunky coffee mugs meeting in a toast, arranged as a triangle: two mugs in front at the lower left and lower right, tilted toward each other, and the third mug upright above and between them; every mug is short and wide like a diner mug, solid black with a big white oval of coffee opening at its top and one big fat C-shaped handle on its outer side, very wide white gaps between the three mugs; (2) a big fat solid black heart with ONE very fat white U-turn arrow carved into it: the white band starts at the lower left inside the heart, goes up, bends round at the top and comes down on the right, ending in a very large white arrowhead pointing down; (3) a dinner plate seen from straight above, just one very thick black ring with an empty white middle, crossed out by one huge black X made of two thick rough brush-like bars that reach past the plate in all four corners, with a wide white gap where the X crosses the ring.
Bottom row: (4) a big solid black round planet with ONE very thick black ring tilted around it, separated from the planet by a wide white gap, and the ring is really a curved arrow: its lower left end is a HUGE black triangular arrowhead pointing back to the left, as large as a third of the planet; (5) a hand mirror with a big round-oval very thick black frame and a decorative handle with a waist and a flared round end, the glass is WHITE and is broken by one thick black zigzag crack that branches once, like a black lightning-shaped split across the white glass; (6) three coffee mugs standing side by side and touching in a toast, all exactly the same: short wide solid black diner mugs with a fat white stripe around the middle and big fat handles on the right side, the middle one raised higher, three fat black splash drops above.
```

### s13

Ships as `c12`, `c13`, `r02`, `r03`, `a01`. 1536 x 1024 px, quality high. Reference images: sheet s01, sheet s11. SHA-256 `bac5d746a10bde80…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the two attached reference sheets (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Do not repeat the subjects of the references. Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it in BOTH directions, with clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed TINY, only 5 millimeters wide, so each is ONE very big simple idea with few large parts: heavy black masses, strong silhouette, very wide white gaps between parts, every stroke extremely thick. No thin lines, no small details, no hatching, no texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) a very thick iron horseshoe standing like an arch with its open end pointing DOWN and four big white nail holes, and a big blacksmith hammer swinging down from the upper right whose head hits the top of the arch, a wide white gap between hammer head and horseshoe, three fat spark wedges at the upper left; (2) two identical caricature face profiles looking at each other, mirror images, cropped close like a paper cut-out: each is a solid black half face with a forehead, one BIG round nose, two thick lips and a strong chin, the back of the head cut off flat, and a VERY wide white gap between the two noses, about a fifth of the emblem width; (3) three big chunky bare footprints stepping upward in a zigzag, left, right, left, large and close together so that they fill the square: each one a solid black bean-shaped sole with only FOUR fat round toes, wide white gaps.
Bottom row: (4) one very big fat five-pointed solid black star balloon filling the upper two thirds, with one fat white highlight cut, on a short very thick wavy string that is held at the bottom by one big chunky fist with a cuff; (5) a wooden metronome: a tall heavy solid black pyramid with a flat base, and in front of it ONE extremely fat white pendulum rod tilted far to the right, reaching from the base past the edge of the body, where its top part turns black, with one big square weight on the rod; (6) two big black iron nails crossed over each other, both sharply BENT in the middle at a clear angle like broken elbows, with very wide flat solid heads and sharp points, completely solid black without any white highlights, only a wide white gap where one passes over the other.
```

### s14

Ships as `a02`, `o_substitution`. 1536 x 1024 px, quality high. Reference images: sheet s01, sheet s05. SHA-256 `5065086fc0721973…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the two attached reference sheets (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it in BOTH directions, with clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed TINY, only 5 millimeters wide, so each is ONE very big simple idea with few large parts: heavy black masses, strong silhouette, very wide white gaps between parts, every stroke extremely thick. No thin lines, no small details, no hatching, no texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) a money plant: a short chunky flower pot with one very thick stem that forks into three, and on each branch ONE very large round coin facing us, a thick solid black disc with one fat white ring near its edge and one plain small white five-pointed star in the middle, so it is clearly a coin and not a flower, no leaves; (2) a money tree in a chunky flower pot: a thick stem with two big pointed black leaves at the top and three very large plain round solid black coins hanging below them like ripe fruit, one more coin lying beside the pot; (3) one big thick dinner fork standing upright in the middle, and two VERY fat short curved arrows with huge arrowheads chasing each other around it, the left one pointing up, the right one pointing down, wide white gaps.
Bottom row: (4) the head of a proud male lion straight from the front, extremely simplified: a huge solid black mane made of about ten big pointed locks around the outside, and inside it a white face shape with only two black eyes, one big black nose with a muzzle line and a black chin tuft, two round ears; (5) a very fat snake coiled in ONE horizontal figure-eight loop, biting its own tail, solid black body as thick as possible with only two fat white bands in total, a big clear triangular head with one white eye biting the tail tip on the right side, big round open white holes in the loops; (6) a snake biting its own tail in a tall figure-eight, the same very fat solid black body, standing upright, big head at the top.
```

### s15

Ships as `c07`, `r05`, `q_mercury`, `q_unlucky_stars`. 1536 x 1024 px, quality high. Reference images: sheet s13, sheet s12. SHA-256 `60862eb45c60d8c1…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the two attached reference sheets (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it in BOTH directions, with clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed TINY, only 5 millimeters wide, so each is ONE very big simple idea with few large parts: heavy black masses, strong silhouette, very wide white gaps between parts, every stroke extremely thick. No thin lines, no small details, no hatching, no texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) two identical people in profile looking at each other, exact mirror images, solid black head-and-neck silhouettes: short cropped hair, a rather small skull and LARGE exaggerated facial features that stick far out: a big long pointed nose, two full lips, a strong jutting chin, a slim neck; a wide white gap (a sixth of the emblem) between the two noses; (2) a big solid black round planet with ONE very thick black ring tilted around it, a wide white gap between ring and planet; the ring is a curved arrow that starts behind the planet at the upper right, passes in front of the planet and shoots out far past it on the left, ending in a HUGE solid black arrowhead that points left and stands completely free in the white space to the left of the planet; (3) a very fat solid black snake lying in ONE horizontal figure-eight loop and biting the tip of its own tail, no bands, no pattern: only where the body crosses over itself in the middle there are two fat white cuts so one can see which part lies on top; a big wide arrow-shaped head with one large white eye at the upper right, the tail tip held in its mouth, two big open white loops.
Bottom row: (4) a big black half sun with five fat wedge-shaped rays standing on a flat horizon, and below it a solid black field in which ONE wide white road winds in a big S-curve from the bottom edge, getting narrower, up to the horizon under the sun; (5) a plump round little bird in side view facing right, solid black, one big white eye, one fat white wing cut, two sturdy legs, leaning back and pulling with its beak ONE thick solid black worm that curls in a big S below the beak, the worm as thick as the bird's legs and without segments; (6) one big fat solid black five-pointed star tilted to one side and broken into two pieces by a VERY wide white lightning-shaped zigzag crack, the smaller right piece slipping down, and above it to the upper left two fat short wedge-shaped streaks showing that it falls.
```

### s16

Ships as `c10`, `r01`, `r10`, `q_fate_is_sealed`. 1536 x 1024 px, quality high. Reference images: sheet s14, sheet s12. SHA-256 `ca6bc189bdfe7edd…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the two attached reference sheets (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it in BOTH directions, with clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed TINY, only 5 millimeters wide, so each is ONE very big simple idea with few large parts: heavy black masses, strong silhouette, very wide white gaps between parts, every stroke extremely thick. No thin lines, no small details, no hatching, no texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: (1) a money plant: a short chunky flower pot with one very thick stem that forks into three, and on each branch ONE very large round coin facing us: a solid black disc with a finely notched coin edge and one BIG plain white five-pointed star in the middle, nothing else on it, no ring, no leaves; (2) three chunky diner coffee mugs meeting in a toast, arranged as a triangle: two mugs in front at the lower left and lower right tilted toward each other, the third mug upright above and between them; each mug is solid black with a big white oval of coffee opening at the top and exactly ONE fat C-shaped handle: the left mug has its handle on the left, the right mug has its handle on the right, the top mug has its handle on the right only; very wide white gaps between the three mugs; (3) a fat puffy cloud, solid black, with ONE wide clean white band just inside its outline all the way round and a thick black outer line, and four fat black sun rays bursting out behind its upper right.
Bottom row: (4) one human hand held out open and empty, palm up, seen from the front and slightly above: solid black palm with five thick spread fingers pointing up and one fat white curved palm crease, a chunky cuff at the bottom; (5) a sealed letter envelope, a solid black rectangle a little taller than usual, two very fat white fold lines meeting in a V, and in the center ONE very big round black wax seal with a wavy edge, set off by a fat white ring, with a small white heart-less plain dot in its middle; (6) one curved fat chili pepper with a short stem lying low like a bowl, solid black with one fat white highlight, and THREE big simple black flame tongues rising from it, the middle one tallest, wide white gaps between the flames and the pepper.
```

### s17

Ships as `c06`. 1536 x 1024 px, quality high. Reference images: sheet s13, sheet s15. SHA-256 `eda5dbde2bf148cb…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the two attached reference sheets (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it in BOTH directions, with clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed TINY, only 5 millimeters wide, so each is ONE very big simple idea with few large parts: heavy black masses, strong silhouette, very wide white gaps between parts, every stroke extremely thick. No thin lines, no small details, no hatching, no texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

THE SIX EMBLEMS, left to right.
Top row: three DIFFERENT designs of a BROKEN HAND MIRROR, each unmistakably an old-fashioned vanity hand mirror and NOT a magnifying glass:
(1) a very wide, almost round mirror head with a chunky scalloped frame like a flower outline, a short fat turned handle with a flared foot, the glass solid black, smashed by three very wide white cracks that run from one point to the frame, and one big triangular shard of glass falling out to the lower right;
(2) a wide mirror head with a very thick smooth black frame and pure white glass, short fat waisted handle, and one very thick black lightning-shaped crack running all the way across the white glass from top left to bottom right;
(3) a wide mirror head whose whole top right part is broken off and missing with a jagged edge, thick black frame, solid black glass with one wide white highlight, two big sharp shards lying beside the short fat handle.
Bottom row: three DIFFERENT designs of TWO IDENTICAL PEOPLE FACING EACH OTHER in profile, exact mirror images, solid black, with a very wide white gap between them:
(4) two bald egg-shaped heads in profile with one large pointed nose, a notch for the mouth and a round chin, no neck, only the heads, very simple like cut-paper masks, each with one round white eye;
(5) two heads in profile wearing the same round bowler hat with a wide brim, big noses, short necks;
(6) two heads in profile with the same ponytail sticking out at the back and the same bangs, small pointed noses, short necks, one white eye each.
```

### s18

Ships as `q_broken_mirror`, `q_bad_karma`. 1536 x 1024 px, quality high. Reference images: sheet s12, sheet s15. SHA-256 `7c4d71a8fb16bd95…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the two attached reference sheets (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it in BOTH directions, with clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed TINY, only 5 millimeters wide, so each is ONE very big simple idea with few large parts: heavy black masses, strong silhouette, very wide white gaps between parts, every stroke extremely thick. No thin lines, no small details, no hatching, no texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO box around the emblems, NO ground shadow, NO letters, NO words, NO digits, no peace sign, no lightning sign.

FOUR different designs of a BROKEN ANTIQUE HAND MIRROR. It must be recognized at once as grandmother's ornate vanity hand mirror (never as a magnifying glass, a lollipop, a globe or a tennis racket): a WIDE egg-shaped flat mirror head, a heavy black frame with a little carved crown ornament on top and curled shoulders where it meets the handle, and a baluster-turned handle with a ring knob at the end; the flat glass is broken.
Top row: (1) upright; the glass is solid black and set off from the frame by a fat white ring; from ONE impact point left of the center five fat white wedge-shaped cracks shoot out to the rim like an irregular star; (2) upright; the glass is white and holds four big separate black angular glass shards with wide white cracks between them, like a broken window pane; (3) tilted 40 degrees, handle pointing to the lower left; solid black glass with a fat white ring, split by one wide white zigzag crack from rim to rim, and one large triangular piece of the glass missing.
Bottom row: (4) upright; the whole mirror, frame and glass, is broken into two halves by one very wide white zigzag crack from the upper left to the lower right, the upper half slipped a little to the side, two straight parallel white glint lines on the black glass;
and TWO different designs of a BOOMERANG: (5) a very fat solid black wooden boomerang like a wide bent banana with rounded ends, elbow at the upper right, two fat white bands on each arm, and ONE very thick curved black arrow sweeping around it and pointing back to where it came from; (6) a very fat solid black boomerang with the elbow at the top, arms wide apart and as thick as possible, three fat white painted wedge marks at the elbow, and on both sides one single very thick short curved motion stroke.
```

### s20

Ships as `r07`. 1536 x 1024 px, quality high. Reference images: sheet s01, sheet s15. SHA-256 `70dce5ce9f1f7f74…`

```text
Draw a NEW printmaker's proof sheet in EXACTLY the same style as the two attached reference sheets (same printmaker, same knife, same gouges, same heavy black masses, same faceted knife-cut edges, same few wedge-shaped white cuts). Do not repeat the subjects of the references. Six separate hand-carved linocut stamp emblems printed in solid flat black ink on a pure white background, in an exact grid of 3 columns and 2 rows. Each emblem is centered in its own invisible square cell and fills about 80% of it in BOTH directions, with clean white space around it; emblems never touch each other or the image edge.

Each emblem will be printed TINY, only 5 millimeters wide, so each is ONE very big simple idea with few large parts: heavy black masses, strong silhouette, very wide white gaps between parts, every stroke extremely thick. No thin lines, no small details, no hatching, no texture, no stray marks in the background, no speckles, no gray, no shading. NO frame, NO border, NO box around the emblems, NO ground shadow, NO letters, NO words, NO digits.

ALL SIX EMBLEMS are different designs of the same idea: ONE SINGLE BIRD FEATHER bent round into a circle so that its quill meets its own tip. It must be recognized at once as ONE feather (never as a laurel wreath, a garland of leaves, a letter, a moon or a snake): the vane is one smooth continuous solid shape that starts narrow, gets wide in the middle and narrows again to a rounded tip, its edges are smooth, with only TWO or THREE deep V-shaped splits where the barbs have parted; one fat white shaft line runs down its middle; and a bare, thick, pointed quill sticks out at the end.
Top row: (1) the feather makes almost a full ring, the bare quill crosses over the rounded tip at the lower right and sticks out clearly; (2) a hawk feather with three very fat white bands across the vane near its tip, bent into a ring, bare quill at the bottom; (3) the vane very wide at the top of the ring and slim at the bottom, a long bare curved quill closing the circle at the bottom left.
Bottom row: (4) the feather bent into a ring with a big solid black tip, a white middle part with a thick black outline and a bare quill, the quill touching the tip at the top; (5) a very fat short feather curled like a ring, only two deep splits on the outer edge, white shaft line, quill pointing out to the lower left; (6) the feather seen as a ring with fluffy down tufts, two or three round curls, only next to the bare quill, smooth everywhere else.
```

### wax_seal_src

Ships as `wax_seal`. 1024 x 1024 px, quality high. Reference images: `art/sprites/cookie_rare.png`, `art/sprites/bell.png`. SHA-256 `beb76c871ebd9fb4…`

```text
One single GOLD WAX SEAL, seen exactly straight from the front, centered, filling about 80% of the square canvas. It is a bigger, more detailed version of the small gold wax seal that sits on the burgundy paper in the first reference image: a thick round blob of antique gold sealing wax with a soft, irregular, wavy overflowing rim, and a round stamped inner disc with a simple ABSTRACT FIVE-PETAL FLOWER pressed into it as a raised relief: five plump rounded petals around a small round center, bold and simple, readable when the seal is only 30 pixels wide.

STYLE: exactly like the two reference images: gouache painting on paper grain with visible flat brush facets, restrained detail, a confident DARK BROWN outline (color #1d0f0a, not pure black) of even weight around the whole silhouette and thinner dark-brown lines inside. Antique gold colors: deep ochre-brown shadows #6b3f12, middle gold #c98a2b and #e8b44f, light gold #f3c669, a few pale highlights #ffe9b0. ONE warm light from the UPPER LEFT: highlights on the upper left of the rim and of each petal, form shadows toward the lower right. Warm, tactile, thick, glossy wax.

BACKGROUND: one perfectly flat, uniform, pure saturated green #00FF00, absolutely no shadow on the ground, no glow, no gradient, no vignette, no texture in the background, clean margin of at least 9% on all sides. No letters, no digits, no words, no symbols other than the flower, no ribbon.
```

### foil_corner_src

Ships as `foil_corner`. 1024 x 1024 px, quality high. Reference images: `art/sprites/cookie_ancient.png`. SHA-256 `ae98880d3c132039…`

```text
One single CORNER ORNAMENT made of crumpled antique GOLD FOIL with one JADE GREEN VEIN, the kind of thin gold-leaf corner that is folded over the top left corner of a small paper card. It uses exactly the material of the attached reference image (crinkled faceted gold foil with a smooth jade inlay line running through it).

SHAPE: a triangular corner piece. Its top edge is one long STRAIGHT horizontal line and its left edge is one long STRAIGHT vertical line; the two meet in a clean 90 degree corner at the UPPER LEFT. The long inner edge, from the upper right end to the lower left end, is a gently curved, slightly torn and crinkled foil edge. The piece fills about 80% of the square canvas. One single elegant jade green vein, as thick as a finger, winds in two soft curves through the gold from the upper right end to the lower left end and has one small branch; jade colors #1f6f58 and #4fb28f with a thin pale highlight and a thin dark-brown outline.

STYLE: exactly like the reference: gouache painting with clear flat angular facets, restrained detail with LARGE simple facets (it will be shown small), a confident DARK BROWN outline (color #1d0f0a, not pure black) of even weight around the whole silhouette. Antique gold: shadows #6b3f12, middle gold #c98a2b and #e8b44f, light gold #f3c669, a few pale highlights #ffe9b0. ONE warm light from the UPPER LEFT.

BACKGROUND: one perfectly flat, uniform, pure saturated magenta #FF00FF, absolutely no shadow, no glow, no gradient, no vignette, no paper card visible, clean margin of at least 9% on all sides. No letters, no digits, no words, no other objects.
```
