# Provenance: object sprites

Covers everything in `game/assets/sprites/`. **This artwork is AI-generated** and needs to be disclosed as such (Steam: pre-generated AI content).

- **Image generator:** the `image_generation` tool of GitHub Copilot, December 22, 2026. The tool reported the model `gpt-image-2.5-flare`. Quality "high" for every call.
- **Everything else:** Python scripts in `tools/art/` (`build_sprites.py`, `crack_cookies.py`, `build_parts.py`, `sprite_lib.py`, `contact_sheet.py`), written by an AI agent (GitHub Copilot). No person painted on or retouched these files. "Traced points" are coordinates the agent read off a painting and typed into a script.
- **References:** the approved designs in `art/sprites/` and `art/scenes/`, which were themselves painted with an image generator. No third-party images, photos or artist names were used as references or in prompts.
- **Count:** 49 paintings were generated: 28 are used in the sprites, 12 served only as references for later ones, 9 were rejected and used for nothing.
- **Source paintings** are not in the repository. The owner keeps them in `trust-the-cookie-source-art.zip`, folder `images/`. The scripts expect that folder, with the generator's PNG files under the names below.

## What every sprite went through

The paintings came with a transparent background, so no key colour had to be removed (the one exception, `image-ef3bb6cdc7a3041d`, was only a reference). `sprite_lib.py` stretches the soft alpha to a clean matte, removes specks, pulls near-black to the outline colour #1d0f0a, fills the colour under transparent pixels, trims to a 6 px margin and writes the shadow. Per sprite:

| Sprite | Painting | Done by script |
|---|---|---|
| cookie_a.png | `image-38b2ae6840bcf732` | scaled: equal visible area for all four; turned -2°; graded (chroma 1.1); soft toasted patch multiplied in |
| cookie_b.png | `image-78dfb81f9eb58153` | scaled: equal visible area for all four; turned 1°; widened 12%; graded (chroma 1.1) |
| cookie_c.png | `image-aa62b0bdf0349153` | scaled: equal visible area for all four; turned 3°; widened 10%; graded (chroma 1.08, light 1.03, hue 1) |
| cookie_d.png | `image-1fb64ce54fc31529` | scaled: equal visible area for all four; turned 4.5°; graded (chroma 1.12, light 0.96) |
| cookie_rare.png | `image-8dda6f6b9b3e929a` | scaled: width 1000 px; graded (chroma 1.06) |
| cookie_ancient.png | `image-959bd5fc725409ec` | scaled: width 1000 px; graded (chroma 1.04) |
| plate.png | `image-549797877cc597bf` | scaled: width 1536 px; graded (hue 8, chroma 0.88, light 1.02); outline trimmed 2 px |
| charm_clover.png | `image-30111012827f40ea` | scaled: long side 640 px |
| charm_penny.png | `image-300644fd16575420` | scaled: long side 640 px |
| charm_crystal.png | `image-7299e132a1811c65` | scaled: long side 640 px |
| charm_thread.png | `image-a9959b9385c6193e` | scaled: long side 640 px |
| charm_cat.png | `image-c760a4e0f68d0e88` | scaled: long side 640 px; graded (deepen 0.45, chroma 0.9) |
| charm_horseshoe.png | `image-83138eb598158cff` | scaled: long side 640 px; graded (light 1.14, chroma 0.85, hue 6) |
| charm_wishbone.png | `image-16f8e9496db53522` | scaled: long side 640 px; graded (light 1.05, chroma 0.76, hue 4) |
| charm_jade.png | `image-d476fe8b3bbc52b3` | scaled: long side 640 px; graded (chroma 1.12) |
| bell.png | `image-2bb3f7c2f315da25` | scaled: width 800 px |
| chili.png | `image-2088cf707ac8545e` | scaled: long side 512 px |
| pen.png | `image-5811f5f77090fb7d` | scaled: width 900 px; graded (deepen 0.2) |
| mug.png | `image-95e45124f3a6d4b1` | scaled: width 560 px; graded (hue 8, chroma 0.88, light 1.02); outline thickened 3 px |
| sugar.png | `image-c33173f0ce9b1104` | scaled: long side 480 px; graded (hue 8, chroma 0.88, light 1.02); outline thickened 3 px |
| napkin.png | `image-b5c7444f409459ca` | scaled: width 600 px; graded (hue 8, chroma 0.88, light 1.02); outline thickened 4 px |
| broken_cookie.png | `image-bbdc8def6085e02c` | scaled: width 900 px; graded (chroma 1.06); paper slip recoloured ivory and its outline redrawn along traced points |
| slip_curl.png | `image-a9d66d0e41612faf` | scaled: width 900 px; turned 5°; graded (hue 8, chroma 0.74, light 1.02); outline thickened 4 px |
| box_back.png, box_front.png | `image-7726e6360b8f471f` | scaled: width 720 px; graded (hue 6, chroma 1.08, light 1.04); outline thickened 4 px; cut into two layers along traced points snapped to the painted rim; rim line redrawn; soft contact shade added inside; wire handle lightened |
| crumbs.png | `image-01f3d3a0d1674438` | 12 of 16 painted pieces cut out, outline thickened, scaled, centred in a 4 x 3 grid of 128 px cells |
| crumbs_rare.png | `image-01f3d3a0d1674438`, `image-4bfa6c8610390f03` | same, with 6 pieces swapped for burgundy paper scraps |
| crumbs_ancient.png | `image-01f3d3a0d1674438`, `image-abac4759b50425aa` | same, with 6 pieces swapped for gold foil flakes |
| `cookie_{a,b,c,d,rare,ancient}_{l,r}.png` | the whole cookie, plus `image-37f63d3fd4f7c641` | whole cookie split by script along a seeded jagged line near its crease; broken biscuit rim, torn wrapper edge and dark outline painted by script, using the brightness of the painted strips as texture |
| chili_small.png | none | drawn as vector code (SVG inside `build_parts.py`) by the agent and rendered with rsvg-convert; no image model involved |
| `<name>_shadow.png` | none | computed from the alpha of the sprite: blurred, 1/4 scale, white |

## Paintings used only as references

| Painting | Role | Its own references |
|---|---|---|
| `image-756bfd71909d56cc` | style anchor: approved finish for almost every other object | art/sprites/cookie_common.png, `image-8a6c1303133128f0` |
| `image-8a6c1303133128f0` | first version of the finish | `image-ef3bb6cdc7a3041d`, art/scenes/key_art.png (crop: cookies) |
| `image-ef3bb6cdc7a3041d` | silhouette of the first common cookie | art/sprites/cookie_common.png, art/scenes/key_art.png (crop: cookies) |
| `image-517b5650feee042f` | first plate | art/sprites/plate.png, art/scenes/key_art.png (crop: plate and cup), `image-756bfd71909d56cc` |
| `image-ac7df9a79217cf10` | first napkins (camera too high) | `image-7726e6360b8f471f`, `image-549797877cc597bf` |
| `image-799f8c1828e49ccb` | Ancient cookie before a stray green shard was removed | art/sprites/cookie_ancient.png, `image-756bfd71909d56cc` |
| `image-47ff6e70b50fdd95` | earlier cookie_b | `image-b574bd5c959b470b`, `image-8a6c1303133128f0` |
| `image-b574bd5c959b470b` | shape for the earlier cookie_b | `image-ef3bb6cdc7a3041d`, art/scenes/key_art.png (crop: cookies) |
| `image-13feca7813bd9144` | first paper slip (too narrow) | art/scenes/key_art.png (crop: cookies), `image-7726e6360b8f471f` |
| `image-64c8bf61401cbb01` | first mug (too tan) | art/scenes/key_art.png (crop: plate and cup), `image-549797877cc597bf`, `image-756bfd71909d56cc` |
| `image-802eae1ab72af518` | cookie_d before its toasted patch was softened | `image-702366c0bf1c6618`, `image-8a6c1303133128f0` |
| `image-702366c0bf1c6618` | shape for cookie_d | `image-ef3bb6cdc7a3041d`, art/scenes/key_art.png (crop: cookies) |

## Final prompts

Verbatim, one per painting that ended up in a sprite.

### cookie_a.png

`image-38b2ae6840bcf732`, 1024x1024. References: `image-ef3bb6cdc7a3041d`, `image-756bfd71909d56cc`

> Image 1 is the approved SILHOUETTE of a closed fortune cookie game sprite. Keep it exactly: the full, ROUND dome with wide rounded shoulders (not a pointed tent), two plump lobes, the irregular, softly CRIMPED lips along both outer edges, the crease at the top centre, the open triangular gap at the bottom, same pose, size and position. Image 2 is the approved PAINTING FINISH and colour. Repaint image 1 with the technique, surface and colours of image 2.
>
> FINISH (from image 2): gouache with broad, flat, clearly visible brush facets that follow the form (three to five values per lobe, soft and crisp facet edges mixed), a little dry-brush in the cream highlight, large calm areas, very faint paper grain. Natural toasted biscuit colours: cream highlight, rich honey, warm caramel, burnt sienna, dark umber in the crease, slightly darker toasting on the crimped lips and the two tips. Only a handful of very small, irregular, low-contrast toasted flecks. No bubbles, no droplets, no round dots, no pebbled skin, no mosaic, no over-sharpening. Confident, slightly varying dark-brown contour line (#1d0f0a, never pure black), about 8 px thick, around the whole silhouette; thinner brown interior lines for the crease and the lips. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT: soft creamy highlight on the upper-left shoulder of the left lobe and a smaller one on the top of the right lobe; form shadow on the lower right of each lobe; deep shadow in the crease.
>
> BACKGROUND: fully transparent. Only the cookie, centred, clear margin on every side. No cast shadow, no ground, no glow. No letters, digits, symbols or other objects.

### cookie_b.png

`image-78dfb81f9eb58153`, 1024x1024. References: `image-38b2ae6840bcf732`, `image-47ff6e70b50fdd95`

> Images 1 and 2 are two approved game sprites of closed fortune cookies from one batch. They are folded almost the same way. Paint a THIRD cookie by exactly the same hand (same gouache technique, same outline weight and colour, same biscuit colours, same lamp, same camera, same size in the frame) that is clearly FOLDED DIFFERENTLY, so that nobody could take it for a copy.
>
> THE DIFFERENT FOLD: this time the RIGHT lobe lies IN FRONT. It is the big, full, round lobe, and its inner edge bulges to the left and overlaps the left lobe, so the crease is a long curve like an opening bracket "(" that starts clearly LEFT of the top centre and swings down to the gap. The LEFT lobe is partly hidden behind it, slimmer and shorter, with a neat rounded tip that ends higher than the right one. The gap at the bottom is short, narrow and sits left of the centre. The whole cookie leans about 5 degrees clockwise. The wide, softly crimped folded lip runs along the outer RIGHT edge and the bottom of the right lobe; on the left lobe only a thin lip is visible.
>
> TOASTING: honey gold on top, a broad, soft, browner toasted area over the lower right third of the right lobe that melts gradually into the honey colour, darker toasted lip. Only a handful of very small, irregular, low-contrast toasted flecks. No bubbles, no droplets, no round dots.
>
> FINISH: broad, flat, clearly visible brush facets that follow the form (three to five values per lobe, soft and crisp edges mixed), a little dry-brush in the cream highlight, large calm areas, very faint paper grain. Confident, slightly varying dark-brown contour line (#1d0f0a, never pure black), about 8 px thick, around the whole silhouette, thinner brown interior lines for crease and lips. No pebbled skin, no mosaic, no stipple, no over-sharpening. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT: soft creamy highlight on the upper left of the left lobe and another one on the upper left shoulder of the big right lobe; form shadow on the lower right of each lobe; deep shadow in the crease, cast onto the left lobe.
>
> BACKGROUND: fully transparent. Only the cookie, centred, clear margin on every side. No cast shadow, no ground, no glow. No letters, digits, symbols or other objects.

### cookie_c.png

`image-aa62b0bdf0349153`, 1024x1024. References: `image-38b2ae6840bcf732`, `image-78dfb81f9eb58153`

> Images 1 and 2 are two approved game sprites of closed fortune cookies from one batch. Paint a THIRD cookie by exactly the same hand (same gouache technique, same outline weight and colour, same lamp, same camera, same size in the frame). It must be recognisable at once as the same kind of closed fortune cookie, but folded a little differently from both, so that nobody takes it for a copy.
>
> THE FOLD: a full, high, ROUND dome on top, exactly as plump and as tall as image 1, about as wide as it is high. The crease starts at the top centre and runs straight down for about half the height, as a clear dark fold. The two plump lobes hang down on both sides, equally long, and at the bottom they curve slightly back INWARD, so their two rounded tips point a little toward each other, like the ends of a horseshoe. The gap between them is therefore a rounded ARCH with a soft round top, not a sharp triangle. The folded lip along the outer edge is wide and clearly visible on BOTH lobes. The cookie stands level and symmetrical, not tilted. Do not make it low or wide, no saddle, no dip on top, not a croissant, not a moustache.
>
> TOASTING: the palest and most golden cookie of the batch: cream and light honey over most of the surface, warm caramel only in the shade, with crisp dark-toasted tips and a toasted edge along both lips. Only a handful of very small, irregular, low-contrast toasted flecks. No bubbles, no droplets, no round dots.
>
> FINISH: broad, flat, clearly visible brush facets that follow the form (three to five values per lobe, soft and crisp edges mixed), a little dry-brush in the cream highlight, large calm areas, very faint paper grain. Confident, slightly varying dark-brown contour line (#1d0f0a, never pure black), about 8 px thick, around the whole silhouette, thinner brown interior lines for crease and lips. No pebbled skin, no mosaic, no stipple, no over-sharpening. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT: soft creamy highlight on the upper-left shoulder of the left lobe and a smaller one on the top of the right lobe; form shadow on the lower right of each lobe; deep shadow in the crease.
>
> BACKGROUND: fully transparent. Only the cookie, centred, clear margin on every side. No cast shadow, no ground, no glow. No letters, digits, symbols or other objects.

### cookie_d.png

`image-1fb64ce54fc31529`, 1024x1024. References: `image-802eae1ab72af518`

> Edit this fortune cookie sprite. Keep everything exactly as it is: silhouette, pose, crease, lips, outline, highlights, brush facets, colours, size, position. Change only one thing: the dark reddish-brown toasted patch low on the left lobe has a hard, square edge and looks like a burn mark. Repaint it as natural baking colour: a broad, soft, slightly deeper caramel tone spread over the lower third of the left lobe, built from the same long brush facets that follow the form, melting gradually into the honey colour around it, darkest near the lower lip, with low contrast and no visible border. Background stays fully transparent. No shadow, no glow, no letters, no other objects.

### cookie_rare.png

`image-8dda6f6b9b3e929a`, 1536x1024. References: art/sprites/cookie_rare.png, `image-756bfd71909d56cc`

> Image 1 is the approved DESIGN of the RARE fortune cookie game sprite (low-res, over-sharpened): keep its composition: a closed fortune cookie seen from the front, crease at the top centre, two lobes hanging down with an open gap at the bottom, a sheet of crumpled burgundy paper draped over the top and down the right side like a loose wrapper, leaving most of the left lobe and the lower tip of the right lobe bare, and one round gold wax seal at the top, just right of the centre. Image 2 is the approved PAINTING FINISH and the approved biscuit: copy its technique, surface, outline weight and biscuit colours exactly. So: the design of image 1, painted like image 2, as a premium hero asset.
>
> DETAILS: the paper is rich burgundy (#7a1f33, lit planes toward #a83248, shadow planes toward #4a0f1e), folded into large, crisp, confident planes (about 12 to 16 big facets, not hundreds of tiny ones), with a clean slightly torn edge that catches a thin line of light; it wraps snugly round the dome so the cookie shape stays readable, and tucks into the crease. The wax seal is antique gold (#e8b44f, highlights #f3c669 to cream, shadows deep amber) with a soft irregular poured rim and an abstract five-petal flower pressed in the middle; plain, thick, readable when small.
>
> FINISH: gouache with broad, flat, clearly visible brush facets that follow the form, soft and crisp facet edges mixed, a little dry-brush in the highlights, large calm areas, very faint paper grain. Natural toasted biscuit colours: cream highlight, honey, caramel, burnt sienna, dark umber in the crease; only a few tiny low-contrast toasted flecks. No mosaic, no cracked texture, no stipple, no over-sharpening. Confident, slightly varying dark-brown contour line (#1d0f0a, never pure black), about 9 px thick, around the whole silhouette; thinner brown interior lines. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT: highlights on upper-left facing planes, form shadows to the lower right, deep shadow in the crease and under the paper edge.
>
> BACKGROUND: fully transparent. Only this one object, as large as possible (about 900 px tall) but completely inside the frame with clear margin on every side. No cast shadow, no ground, no glow. No letters, digits, symbols or other objects.

### cookie_ancient.png

`image-959bd5fc725409ec`, 1536x1024. References: `image-799f8c1828e49ccb`

> Edit this gold-foil fortune cookie sprite. Keep everything exactly as it is: silhouette, pose, crease, foil planes, all jade veins, outline, light, colours, size, position. Change only one small thing: at the right edge of the cookie, the thin upper-right jade vein ends in a strange pale green triangular shard. Remove that green triangle and repaint the spot as plain gold foil planes; let the thin jade vein (with its raised gold edges) run on smoothly, keep its width, and disappear over the right edge of the cookie. Same gouache finish with broad flat brush facets. Background stays fully transparent. No shadow, no glow, no letters, no other objects.

### plate.png

`image-549797877cc597bf`, 1536x1024. References: `image-517b5650feee042f`, art/scenes/key_art.png (crop: plate and cup), `image-756bfd71909d56cc`

> Repaint image 1, a game sprite of an empty oval diner platter, as the final hero version. Keep its shape, angle, size and position: a wide, horizontal, symmetrical ellipse, broad flat rim, soft shallow step, large almost flat oval well, seen from the front at a low three-quarter angle. Image 2 shows the same kind of plate on the table in the game's key art; image 3 is the approved PAINTING FINISH (gouache facets).
>
> CHANGES:
> 1. Remove the pedestal look: the foot under the plate must be much smaller. At the front only the thick rounded china lip and directly below it a slim, dark, curved sliver of the plate's underside are visible (about 20 px high at the middle, tapering to nothing towards the sides).
> 2. Colour: cleaner, lighter, warmer-white ivory china: light parts #fffaf0 to #fbf1dc, main tone #f5e8cd, half-tones #e3d0ab, shadows #b89c78. Not yellow, not tan, not beige.
> 3. The single band is a deep burgundy wine red (#7a1f33, slightly lighter in the light), not crimson, not pink; one clean band of even width around the rim, about 15 px, with a slightly hand-painted edge.
> 4. Richer painting on the RIM only: soft broad glaze reflections at the upper left (a long curved cream-white highlight following the rim, broken into two or three brush strokes), a gentle warm reflected light on the lower right lip, a soft form shadow on the inner step at the upper left and a thin light line on the inner step at the lower right.
> 5. The well stays very CALM and even, almost one tone, only with extremely soft broad brush planes, because objects will lie on it.
>
> FINISH: smooth gouache, faint paper grain, confident dark-brown contour line (#1d0f0a, never pure black), about 6 px thick, around the whole silhouette. No mosaic, no stipple, no cracks, no crazing, no scratches, no pattern, no monogram, no over-sharpening. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT.
>
> BACKGROUND: fully transparent. Only the platter, completely inside the frame with a clear margin on every side. No cast shadow, no table, no glow, no food, no letters, digits or other objects.

### charm_clover.png

`image-30111012827f40ea`, 1024x1024. References: art/sprites/charm_clover.png, `image-756bfd71909d56cc`

> Image 1 is the approved DESIGN of a game charm: a FOUR-LEAF CLOVER with a short curved stem (low-res, over-sharpened). Repaint it as a finished, production-quality sprite: keep its pose and composition: four heart-shaped leaves meeting in the centre, slightly tilted, the stem curving down to the lower left. Image 2 is the approved PAINTING FINISH: copy its gouache technique, its broad flat brush facets, its outline and calm surfaces. So: the design of image 1, painted like image 2.
>
> DETAILS: rich natural leaf greens (deep #1f5a2c, middle #3c8a3a, light #8cc152 to a yellowish cream-green highlight), each leaf modelled with only four or five broad brush planes that follow the leaf, one pale centre vein per leaf and two or three faint side veins, a slightly paler soft V-band on each leaf. Leaves slightly cupped and overlapping, so it feels like a real small object lying in the lamp light. Simple, bold, instantly readable at 120 px.
>
> FINISH: hand-painted gouache, very faint paper grain, bold confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 15 px thick, around the whole silhouette, thinner dark lines between the leaves. No mosaic, no cracked texture, no stipple, no over-sharpening, no sparkles. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent. Only this one object, large, filling about 85% of the frame height, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no glow. No letters, digits, symbols or other objects.

### charm_penny.png

`image-300644fd16575420`, 1024x1024. References: art/sprites/charm_penny.png, `image-756bfd71909d56cc`

> Image 1 is the approved DESIGN of a game charm: a LUCKY COPPER PENNY, a round coin with one plain raised five-pointed star (low-res, over-sharpened). Repaint it as a finished, production-quality sprite. Image 2 is the approved PAINTING FINISH: copy its gouache technique, its broad flat brush facets, its outline and calm surfaces. So: the design of image 1, painted like image 2.
>
> DETAILS: a thick, worn, well-loved old copper coin seen almost from the front, turned very slightly so that the thickness of its edge shows as a narrow darker crescent at the lower right. A raised plain rim, a smooth calm flat field, one big bold raised five-pointed star in the centre with softly rounded edges. Absolutely nothing else on the coin: no letters, no digits, no date, no portrait, no dots, no ring of marks. Warm copper: highlight cream-peach, light #e79a5b, middle #b8622f, shade #7a3517, deep #46190b, a little darker patina in the corners of the star and along the inner rim. Modelled with a few broad brush planes; a soft broad glint across the upper left of the field and rim. Simple, bold, instantly readable at 120 px.
>
> FINISH: hand-painted gouache, very faint paper grain, bold confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 15 px thick, around the whole silhouette, thinner dark lines inside. No mosaic, no cracked texture, no stipple, no over-sharpening, no sparkles. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right: the star's upper-left bevels are light, its lower-right bevels dark.
>
> BACKGROUND: fully transparent. Only this one object, large, filling about 85% of the frame, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no glow. No letters, digits or other objects.

### charm_crystal.png

`image-7299e132a1811c65`, 1024x1024. References: art/sprites/charm_crystal.png, `image-756bfd71909d56cc`

> Image 1 is the approved DESIGN of a game charm: a CRYSTAL BALL on a small dark wooden stand, with swirling gold and violet light inside (low-res, over-sharpened). Repaint it as a finished, production-quality sprite: keep the composition: a big glass ball sitting on a low, dark, carved wooden stand with short curved feet. Image 2 is the approved PAINTING FINISH: copy its gouache technique, its broad flat brush facets, its outline and calm surfaces. So: the design of image 1, painted like image 2.
>
> DETAILS: inside the ball a slow, elegant spiral of light: a bright warm cream-gold core, two or three broad golden ribbons (#f3c669, #e8b44f) curling through deep violet and dusky plum (#5b3a7a, #3b2456, #8a6bb0) mist; painted with broad, soft, confident strokes, not with noise. The glass reads as a solid sphere: darker violet toward the lower right edge, a crisp curved cream window-like highlight on the upper left (a plain soft patch, no window bars), a thin warm reflected light along the lower right inner edge. The stand is dark mahogany (#2a120c to #5a2415) with a few warm highlights, a simple turned ring and three short scrolled feet, an ordinary flea-market fortune teller's prop, nothing ornate, nothing oriental. Simple, bold, instantly readable at 120 px.
>
> FINISH: hand-painted gouache, very faint paper grain, bold confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 15 px thick, around the whole silhouette, thinner dark lines inside. No mosaic, no cracked texture, no stipple, no over-sharpening, no sparkles or stars. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent. Only this one object, large, filling about 88% of the frame height, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no outer glow. No letters, digits, symbols or other objects.

### charm_thread.png

`image-a9959b9385c6193e`, 1024x1024. References: art/sprites/charm_thread.png, `image-756bfd71909d56cc`

> Image 1 is the approved DESIGN of a game charm: a wooden SPOOL OF RED THREAD with one loose thread end curling away to the right (low-res, over-sharpened). Repaint it as a finished, production-quality sprite: keep its pose and composition. Image 2 is the approved PAINTING FINISH: copy its gouache technique, its broad flat brush facets, its outline and calm surfaces. So: the design of image 1, painted like image 2.
>
> DETAILS: an old turned wooden spool standing upright, seen slightly from above, pale honey-coloured wood (cream highlight, honey, caramel, brown shade) with a dark round hole in the top disc. The thread is wound in neat, slightly slanting rows, drawn with about 12 to 14 bold, clearly separate strands, a warm poppy red (#c8281e in the light, #8e1620 in half-tone, #4f0c14 in shade, small salmon-cream glints on the upper left). One thick loose thread leaves the spool on the right side, makes one graceful S-curve and ends in a small frayed tip; the loose thread is drawn thick enough (about 22 px) to stay visible when small, with the dark contour around it. Simple, bold, instantly readable at 120 px.
>
> FINISH: hand-painted gouache, very faint paper grain, bold confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 15 px thick, around the whole silhouette, thinner dark lines inside. No mosaic, no cracked texture, no stipple, no over-sharpening. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent. Only this one object, large, filling about 85% of the frame, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no glow. No letters, digits, symbols or other objects.

### charm_cat.png

`image-c760a4e0f68d0e88`, 1024x1024. References: art/sprites/charm_cat.png, `image-756bfd71909d56cc`

> Image 1 is the approved DESIGN of a game charm: a glossy BLACK CAT FIGURINE with golden eyes, sitting upright (low-res, over-sharpened). Repaint it as a finished, production-quality sprite: keep its pose, silhouette and composition. Image 2 is the approved PAINTING FINISH: copy its gouache technique, its broad flat brush facets, its outline and calm surfaces. So: the design of image 1, painted like image 2.
>
> DETAILS: a small glazed ceramic cat from a flea market, sitting, front paws together, tail curled around its feet, looking at the viewer with two large, clear antique-gold eyes (#e8b44f, #f3c669) with narrow vertical pupils; a hint of a nose and whisker-less, simple face. The body is warm black, not pure black: base #2b2024, lit planes in dusky plum-brown and warm grey (#5a4a4e, #8a767a), a few broad cream glaze highlights on the upper left of the head, shoulder and haunch, a thin warm rim of reflected light (#8a4b2a) along the lower right edge so that the silhouette stays visible on a dark background. Simple, bold, instantly readable at 120 px.
>
> FINISH: hand-painted gouache, very faint paper grain, bold confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 15 px thick, around the whole silhouette, thinner dark lines inside. No mosaic, no cracked texture, no stipple, no fur texture, no over-sharpening. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent. Only this one object, large, filling about 90% of the frame height, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no glow. No letters, digits, symbols, no collar text, no bell, not a waving lucky cat, no other objects.

### charm_horseshoe.png

`image-83138eb598158cff`, 1024x1024. References: art/sprites/charm_horseshoe.png, `image-756bfd71909d56cc`

> Image 1 is the approved DESIGN of a game charm: an old iron HORSESHOE with its open ends pointing up (low-res, over-sharpened). Repaint it as a finished, production-quality sprite: keep its pose, silhouette and composition. Image 2 is the approved PAINTING FINISH: copy its gouache technique, its broad flat brush facets, its outline and calm surfaces. So: the design of image 1, painted like image 2.
>
> DETAILS: a thick, chunky, worn iron horseshoe, U shape, slightly tilted, with a shallow groove running along each arm and three or four simple square nail holes in each groove. The thickness of the iron is visible on the inner edge and along the lower right. Warm dark steel: lit planes warm grey to cream (#b9aea2, #ded2c0), middle #7b6f68, shade #463a38, deep #2a1f1e, with a few soft patches of rust-brown (#8a4b2a) near the ends and nail holes. Light enough to stand out on a dark mahogany table. Modelled with a few broad brush planes. Simple, bold, instantly readable at 120 px.
>
> FINISH: hand-painted gouache, very faint paper grain, bold confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 15 px thick, around the whole silhouette, also around the inside of the U, thinner dark lines inside. No mosaic, no cracked texture, no stipple, no over-sharpening, no sparkles. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent, also inside the U and inside nothing else. Only this one object, large, filling about 88% of the frame height, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no glow. No letters, digits, symbols or other objects.

### charm_wishbone.png

`image-16f8e9496db53522`, 1024x1024. References: art/sprites/charm_wishbone.png, `image-756bfd71909d56cc`

> Image 1 is the approved DESIGN of a game charm: a WISHBONE, the forked breastbone of a chicken (low-res, over-sharpened). Repaint it as a finished, production-quality sprite: keep its pose, silhouette and composition. Image 2 is the approved PAINTING FINISH: copy its gouache technique, its broad flat brush facets, its outline and calm surfaces. So: the design of image 1, painted like image 2.
>
> DETAILS: one clean, dry, polished old wishbone: a flat rounded knob at the top where the two arms join, two gracefully bowed arms that spread and end in small rounded tips. Make the arms a little thicker and bolder than in image 1 (about 60 to 70 px wide in the frame) so that it stays readable when small. Bone ivory: highlight #fff6df, light #f1dfb8, middle #d6b98a, shade #a37c4f, deep #6b4526. Modelled with a few broad brush planes that run along the arms; soft form shadow along the right side of each arm. Simple, bold, instantly readable at 120 px.
>
> FINISH: hand-painted gouache, very faint paper grain, bold confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 15 px thick, around the whole silhouette, also inside the fork. No mosaic, no cracked texture, no stipple, no over-sharpening. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent, also between the two arms. Only this one object, large, filling about 88% of the frame height, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no glow. No ribbon, no letters, digits, symbols or other objects.

### charm_jade.png

`image-d476fe8b3bbc52b3`, 1024x1024. References: art/sprites/charm_jade.png, `image-756bfd71909d56cc`

> Image 1 is the approved DESIGN of a game charm: a JADE RING COIN, a thick polished flat ring of jade with a ROUND hole in the middle (low-res, over-sharpened). Repaint it as a finished, production-quality sprite. Image 2 is the approved PAINTING FINISH: copy its gouache technique, its broad flat brush facets, its outline and calm surfaces. So: the design of image 1, painted like image 2.
>
> DETAILS: a thick, smooth, polished stone disc seen almost from the front, turned very slightly so that its thickness shows as a narrow darker crescent at the lower right, and at the upper left inside the hole. The hole is perfectly round and about one third of the disc's diameter. Softly rounded edges. The jade is milky and translucent: highlight cream-mint #dff3e2, light #8fd3b2, middle #4fb28f, shade #1f6f58, deep #0e3f33, with two or three soft, broad, cloudy lighter and darker bands flowing diagonally through the stone. A soft broad cream highlight along the upper left rim and a faint warm reflected light at the lower right. Plain: no carving, no pattern, no characters, no square hole. Simple, bold, instantly readable at 120 px.
>
> FINISH: hand-painted gouache, very faint paper grain, bold confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 15 px thick, around the outer silhouette and around the hole. No mosaic, no cracked texture, no stipple, no over-sharpening, no sparkles. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent, also inside the round hole. Only this one object, large, filling about 85% of the frame, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no glow. No letters, digits, symbols or other objects.

### bell.png

`image-2bb3f7c2f315da25`, 1024x1024. References: art/sprites/bell.png, `image-756bfd71909d56cc`

> Image 1 is the approved DESIGN of a game prop: a brass COUNTER BELL (service bell) on a round dark red wooden base (low-res, over-sharpened). Repaint it as a finished, production-quality sprite: keep its pose and composition: seen from the front and slightly above, a shiny domed brass bell with a small round push button on a short stem on top, resting on a low, turned, round wooden base. Image 2 is the approved PAINTING FINISH: copy its gouache technique, its broad flat brush facets, its outline and calm surfaces. So: the design of image 1, painted like image 2.
>
> DETAILS: polished antique brass: highlight cream #fff1c4, light #f3c669, middle #e8b44f to #c9892f, shade #8a5118, deep #4b260e; big clear vertical reflection planes curving over the dome, one large soft cream lamp reflection at the upper left, a warm dark band where the table is reflected near the lower edge, a slightly flared bright rim at the bottom of the dome. The base is dark burgundy-red varnished wood (#7a1f33 to #3d0e16, highlight #b04a4a) with one simple turned step. Broad brush planes, calm and elegant. Simple, bold, readable at 120 px.
>
> FINISH: hand-painted gouache, very faint paper grain, confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 11 px thick, around the whole silhouette, thinner dark lines inside. No mosaic, no cracked texture, no stipple, no over-sharpening, no star sparkles. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent. Only this one object, large, filling about 86% of the frame width, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no glow, no motion lines. No letters, digits, engravings or other objects.

### chili.png

`image-2088cf707ac8545e`, 1024x1024. References: art/sprites/chili.png, `image-756bfd71909d56cc`

> Image 1 is the approved DESIGN of a game prop: ONE RED CHILI PEPPER lying diagonally, stem at the upper right, pointed tip at the lower left (low-res, over-sharpened). Repaint it as a finished, production-quality sprite: keep its pose, silhouette and composition. Image 2 is the approved PAINTING FINISH: copy its gouache technique, its broad flat brush facets, its outline and calm surfaces. So: the design of image 1, painted like image 2.
>
> DETAILS: a glossy, plump, gently curved red chili with a curled pointed tip. Reds: highlight cream-pink #ffd9c0, light #ee4a2c, middle #c8241c, shade #8a1218, deep #4a0a10; three or four long brush planes that follow the length of the pepper, one long soft cream highlight along the upper left side broken into two strokes. A short curved stem with a small cap in muted olive-brown (#6b6a2c, #8d8a3e, shade #3b3a17), clearly NOT bright green. Simple, bold, instantly readable when small.
>
> FINISH: hand-painted gouache, very faint paper grain, bold confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 15 px thick, around the whole silhouette, thinner dark line where the cap meets the pepper. No mosaic, no cracked texture, no stipple, no over-sharpening, no sparkles, no flames, no face. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent. Only this one object, large, filling about 85% of the frame, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no glow. No letters, digits, symbols or other objects.

### pen.png

`image-5811f5f77090fb7d`, 1536x1024. References: art/scenes/victory_dawn.png (crop: pen), `image-756bfd71909d56cc`

> Image 1 shows the approved FOUNTAIN PEN from the game's key art: a black and gold fountain pen lying diagonally on a table, the gold nib pointing to the lower left, the end of the barrel at the upper right. Paint this pen alone as a finished, production-quality game sprite. Image 2 is the approved PAINTING FINISH: copy its gouache technique, its broad flat brush facets, its outline and calm surfaces.
>
> DETAILS: an open, elegant, slightly plump vintage fountain pen WITHOUT its cap, lying flat, at about 30 degrees to the horizontal: gold nib at the lower left with one fine slit and a tiny round breather hole, black tapered grip section, a gold ring, a long black barrel, a second thin gold ring near the end and a rounded end at the upper right. The black is warm (#2b2024), with one long broad cream-grey highlight stripe along the upper left side of the barrel and a thin warm brown reflected light (#8a4b2a) along the lower edge so that it stays visible on a dark table. Gold: cream #fff1c4, #f3c669, #e8b44f, shade #8a5118. Correct straight perspective: barrel, grip and nib share one straight axis. Broad calm brush planes. Bold and readable when small.
>
> FINISH: hand-painted gouache, very faint paper grain, confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 11 px thick, around the whole silhouette, thinner dark lines inside. No mosaic, no cracked texture, no stipple, no over-sharpening, no sparkles. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent. Only this one pen, large, about 1300 px long corner to corner, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no ink, no paper, no glow. No letters, digits, engravings, logos or other objects.

### mug.png

`image-95e45124f3a6d4b1`, 1024x1024. References: `image-64c8bf61401cbb01`, `image-549797877cc597bf`

> Repaint image 1, a game sprite of a diner coffee mug, so that it belongs to the plate in image 2: the same white-ivory china, the same burgundy band, the same camera.
>
> CHANGES:
> 1. COLOUR: clean, warm-WHITE glazed china exactly like the plate: light parts #fffaf0, main tone #f7ecd8, half-tones #e6d5b5, only the darkest form shadow on the right #b89c78. It must read as a WHITE mug. Not tan, not beige, not caramel, not brown.
> 2. CAMERA: we look down a little more: the mug's rim is an ellipse about 2.2 times as wide as it is high, so clearly more of the black coffee surface is visible; the band and the foot follow the same curvature.
> 3. SURFACE: smoother and calmer glaze: only a few broad, soft, low-contrast brush planes on the body, one long soft cream-white highlight on the upper left, a gentle warm reflected light on the lower right.
> 4. Keep: chunky, squat, heavy mug with very thick rounded walls, slight waist, one thick rounded handle on the RIGHT with a clear open hole, one clean deep burgundy band (#7a1f33, not crimson, not pink) of even width just below the rim, very dark brown coffee (#24120b to #3d2013) with one soft warm crescent reflection at the upper left.
>
> FINISH: hand-painted gouache, very faint paper grain, confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 13 px thick, around the whole silhouette and inside the handle hole, thinner lines inside. No mosaic, no stipple, no steam, no foam, no saucer, no spoon, no over-sharpening. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent, also inside the handle hole. Only this one object, filling about 84% of the frame width, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no glow. No letters, digits, logos or other objects.

### sugar.png

`image-c33173f0ce9b1104`, 1024x1024. References: `image-2bb3f7c2f315da25`, `image-549797877cc597bf`

> Paint a finished, production-quality game sprite: ONE classic American DINER SUGAR POURER: a clear glass jar with gently vertical ribs, about three quarters filled with white sugar, and a domed CHROME screw lid with a small hinged pouring flap on top. Image 1 is the approved PAINTING FINISH (gouache facets, outline weight, how metal is painted); image 2 is the plate it stands next to on the table: same warm lamp, same camera, looking down a little from the front.
>
> DETAILS: ordinary, sturdy, a little worn, about twice as tall as wide, standing upright. Glass: painted as a solid object in pale warm grey-cream and faint smoky tints with six to eight broad vertical planes, a thick heavy glass bottom, two crisp soft cream highlights on the left, a darker warm edge on the right; above the sugar the empty glass is a slightly darker warm grey-brown so that it reads as transparent. Sugar: warm white #fffaf0 with a softly sloping surface and pale beige shade on the right. Lid: chrome painted in a few bold planes: cream-white, warm light grey, mid grey, dark brown-grey, with a small warm amber reflection of the lamp; one ribbed ring at the bottom of the lid.
>
> FINISH: hand-painted gouache with broad flat visible brush facets, large calm areas, very faint paper grain, confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 12 px thick, around the whole silhouette, thinner dark lines inside. No mosaic, no stipple, no star sparkles, no over-sharpening. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent. Only this one object, filling about 90% of the frame height, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no glow. No label, no letters, digits, logos or other objects.

### napkin.png

`image-b5c7444f409459ca`, 1024x1024. References: `image-ac7df9a79217cf10`, `image-549797877cc597bf`

> Repaint image 1, a game sprite of a small stack of folded paper napkins, from a LOWER CAMERA so that it lies on the same table as the oval plate in image 2 and shares its perspective. Keep the painting style, the paper, the light and the contour weight of image 1.
>
> CAMERA: we sit at the table and look at the stack from the front at a low angle, about 22 degrees above the table, exactly like the plate in image 2, whose round shape is flattened to about 2.6 times as wide as high. So the square top napkin appears as a strongly flattened, wide, low rhombus-like shape, clearly about 2.6 times as wide as it is high, and the front folds of the stack are seen almost straight on. The whole drawing is wide and low, about 2 times as wide as high.
>
> DETAILS: five or six plain, square-folded, soft paper napkins in a slightly untidy little pile, each turned a few degrees against the next so that the corners fan out a little; the soft rounded folds face the viewer and show as stacked, slightly puffy layers; the top napkin is plain and calm with one soft fold plane and one slightly lifted corner. Warm ivory white (#fff8e8 in the light, #f7ecd2 main, #dccbaa half-tone, warm brown #a98a66 in the gaps between the layers). No embossing, no print, no border.
>
> FINISH: hand-painted gouache with broad, flat, visible brush facets, large calm areas, very faint paper grain, confident slightly varying dark-brown contour line (#1d0f0a, never pure black), about 14 px thick, around the whole silhouette, thinner brown lines between the layers. No mosaic, no stipple, no crumpling, no over-sharpening. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent. Only the stack, filling about 85% of the frame width, completely inside the frame with a clear margin on every side. No cast shadow, no table, no glow, no plate, no napkin holder. No letters, digits, logos or other objects.

### broken_cookie.png

`image-bbdc8def6085e02c`, 1536x1024. References: art/sprites/crack_common.png, art/scenes/victory_dawn.png (crop: cookies), `image-756bfd71909d56cc`

> Paint a finished, production-quality game sprite for a quiet "it is over" screen: ONE fortune cookie broken into two halves, lying on their sides, with an EMPTY, BLANK, slightly curled strip of paper lying flat between them and a few crumbs. Images 1 and 2 show the approved design of the broken halves; image 3 is the approved PAINTING FINISH and biscuit colour: copy that finish.
>
> COMPOSITION: wide and low, seen from the front at a low three-quarter angle. The left half has tipped over to the left, the right half has tipped over to the right and lies a little lower and further away; both have collapsed outwards, their open broken sides turned toward the middle, showing a jagged, pale, thin biscuit edge (#f3d9a4) and a dark hollow inside. Between them, lying limply, a narrow blank ivory paper strip with one end curling up a little; nothing is written on it. Seven or eight small thin angular crumbs lie scattered loosely in front, a few close to the halves, two further away. The mood is quiet and a little sad: things have come to rest, nothing flies, nothing glows.
>
> COLOURS: the same toasted biscuit colours as image 3 but slightly more subdued and a little darker: honey, caramel, burnt sienna, umber; paper #f7ecd2 with soft beige shade.
>
> FINISH: gouache with broad, flat, visible brush facets that follow the form, large calm areas, very faint paper grain. Confident, slightly varying dark-brown contour line (#1d0f0a, never pure black), about 10 px thick, around every piece, thinner brown lines inside. No mosaic, no stipple, no over-sharpening. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right of each piece.
>
> BACKGROUND: fully transparent between and around all pieces. No cast shadows, no table, no ground, no dust, no glow. Everything completely inside the frame with a clear margin on every side. No letters, no digits, no symbols, no other objects.

### slip_curl.png

`image-a9d66d0e41612faf`, 1536x1024. References: `image-13feca7813bd9144`, art/scenes/key_art.png (crop: cookies)

> Repaint image 1, a game sprite of ONE single BLANK fortune-cookie paper slip, with better proportions: the strip must be clearly WIDER and shorter, like a real fortune slip. Image 2 shows the kind of slip in the game's key art.
>
> SHAPE: a strip of thin paper only FOUR AND A HALF times as long as it is wide. It stretches horizontally across the frame, about 1300 px long, and the strip itself is about 290 px wide from its upper long edge to its lower long edge, everywhere along its length. One gentle, elegant curl: the left end lifts and bends softly upward toward us, the middle sinks a little, the right end rises and curls back slightly so that a small part of the underside is visible in shade. The curve is shallow. The two long edges are clean and parallel, following the curve; the short ends are cut straight. The paper is completely EMPTY.
>
> COLOURS: warm ivory paper: light #fffaf0, main #f7ecd2, soft half-tone #e4d3b0, underside and shade warm #bfa27a.
>
> FINISH: hand-painted gouache with a few broad, flat, soft brush planes that follow the curl, large calm areas, very faint paper grain, a thin bright edge that shows the thickness of the paper. Confident, slightly varying dark-brown contour line (#1d0f0a, never pure black), about 13 px thick, around the whole silhouette. No mosaic, no stipple, no wrinkles, no torn edges, no stains, no over-sharpening. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT, form shadows to the lower right.
>
> BACKGROUND: fully transparent. Only this one strip of paper, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no glow, no cookie. No letters, no digits, no lines, no pseudo-text, no symbols, no other objects.

### box_back.png, box_front.png

`image-7726e6360b8f471f`, 1024x1024. References: art/sprites/box_open.png, art/scenes/key_art.png (crop: box), `image-756bfd71909d56cc`

> Paint a finished, production-quality game sprite: ONE empty, open American take-out pail, the classic folded WHITE paper to-go box with a thin wire handle. Image 1 and image 2 show the approved object; image 3 is the approved PAINTING FINISH (gouache facets, outline weight): copy that finish.
>
> VIEW: straight from the FRONT and slightly above. The front wall faces the viewer squarely: one big calm trapezoid, clearly wider at the top than at the bottom, perfectly plain and flat: no creases, no print, no wire in front of it (a small paper label will be placed there). At its left and right the folded triangular corner gussets show as narrow, softly shaded strips. Looking slightly down, we see into the wide open top: the inside of the back wall and the two inner side walls in soft warm shadow, empty. Four paper flaps are open: at the back one big flap with generously ROUNDED upper corners stands up and leans back a little; left and right one flap with rounded corners each folds outwards like a small wing; at the front one short flap with rounded corners is folded down over the top edge of the front wall. The opening is about three quarters of the box width.
>
> HANDLE: one thin steel wire, hooked into the middle of the left side and the middle of the right side just below the rim, rising in one low, wide, softly rounded arch behind the opening and just above the back flap. It never crosses the front wall.
>
> COLOURS: clean WHITE paperboard under warm lamp light: warm white to ivory in the light (#fbf4e3, #f7ecd2), pale warm-grey half-tones (#d9cbb2), soft taupe shadows, warm brown only deep inside the box. It must read as white paper, not as brown cardboard, not beige kraft. Dark steel wire with a small light glint.
>
> FINISH: gouache with broad, flat, visible brush facets, large calm areas, crisp folded paper edges with a thin bright rim that shows the thickness of the board, slightly hand-folded and a little imperfect, very faint paper grain. Confident, slightly varying dark-brown contour line (#1d0f0a, never pure black), about 12 px thick, around the whole silhouette, thinner brown lines on the folds. No mosaic, no stipple, no crumpling, no over-sharpening. Not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT; form shadow to the lower right.
>
> BACKGROUND: fully transparent, also inside the arch of the handle. Only this one object, completely inside the frame with a clear margin on every side. No cast shadow, no ground, no glow. No letters, digits, logos, prints, pagodas, dragons or other objects.

### crumbs.png (and crumbs_rare.png, crumbs_ancient.png)

`image-01f3d3a0d1674438`, 1024x1024. References: art/scenes/key_art.png (crop: cookies), `image-756bfd71909d56cc`

> Paint a sprite sheet of cookie CRUMBS for a game: 16 separate little fragments of a shattered fortune cookie, in a loose 4 x 4 grid with wide empty space between all pieces; no piece touches another. A fortune cookie is a THIN, crisp, hollow shell about 3 mm thick, so the fragments are like pieces of a broken wafer or egg shell: thin, flat or slightly curved, with irregular angular jagged outlines. They must NOT look like small pyramids, small cookies, triangles of cake, nuggets or gems. Image 1 shows the approved crumbs lying around the broken cookie; image 2 is the approved PAINTING FINISH and biscuit colour: copy that finish.
>
> PIECES, all different: Row 1: four larger thin shell shards (about 170 px), irregular polygons with 5 to 7 unequal sides, seen at different angles, gently curved, smooth toasted golden outer face, and along one or two sides the thin pale crumbly broken edge that shows how thin the wafer is; one of them shows its paler inner side. Row 2: four medium splinters (about 120 px): a long narrow sliver, a bent chip, a chip with a bite-like notch, a small L-shaped chip. Row 3: four small angular crumbs (about 80 px), pale and crumbly with one toasted side. Row 4: four tiny flecks (about 45 px), very simple.
>
> FINISH: hand-painted gouache with a few flat, clearly visible brush facets per piece: cream-honey light plane, caramel half-tone, burnt sienna shade, pale biscuit (#f3d9a4) on the broken edges. Confident dark-brown contour line (#1d0f0a, never pure black), about 8 px thick on the shards, about 6 px on the smallest flecks. Simple, bold, readable. No mosaic, no stipple, no over-sharpening, not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT on every piece.
>
> BACKGROUND: fully transparent. No cast shadows, no ground, no dust, no glow, no grid lines, no letters, digits or other objects.

### crumbs_rare.png

`image-4bfa6c8610390f03`, 1024x1024. References: `image-8dda6f6b9b3e929a`, `image-01f3d3a0d1674438`

> Paint a sprite sheet of small TORN BITS OF BURGUNDY WRAPPING PAPER for a game: 9 separate little scraps in a loose 3 x 3 grid with wide empty space between all pieces; no piece touches another. They are torn from the burgundy paper wrapper of the cookie in image 1: same paper, same colours, same gouache finish. Image 2 shows the matching cookie crumbs they will be mixed with: same outline weight, same simplicity.
>
> PIECES: every scrap has a different irregular torn shape: Row 1: three larger scraps (about 200 px), each folded once, with two or three crisp planes, one with a corner curling over. Row 2: three medium scraps (about 130 px), one long and narrow, one triangular, one with a notch. Row 3: three tiny scraps (about 70 px), very simple. Along the torn sides a thin, irregular, pale pink-cream fibre edge is visible.
>
> COLOURS: rich burgundy (#7a1f33), lit planes toward #a83248, shadow planes toward #4a0f1e, torn fibre edge #e9b9a8.
>
> FINISH: hand-painted gouache with a few flat, clearly visible brush facets per piece. Confident dark-brown contour line (#1d0f0a, never pure black), about 8 px thick on the larger scraps, about 6 px on the tiny ones. Simple, bold, readable. No mosaic, no stipple, no over-sharpening, not a photo, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT on every piece.
>
> BACKGROUND: fully transparent. No cast shadows, no ground, no dust, no glow, no grid lines, no letters, digits, seals or other objects.

### crumbs_ancient.png

`image-abac4759b50425aa`, 1024x1024. References: `image-959bd5fc725409ec`, `image-01f3d3a0d1674438`

> Paint a sprite sheet of small TORN FLAKES OF GOLD FOIL for a game: 9 separate little flakes in a loose 3 x 3 grid with wide empty space between all pieces; no piece touches another. They are torn from the gold foil of the cookie in image 1: same foil, same colours, same gouache finish. Image 2 shows the matching cookie crumbs they will be mixed with: same outline weight, same simplicity.
>
> PIECES: every flake is a thin, slightly crumpled scrap of foil with a different irregular torn outline: Row 1: three larger flakes (about 200 px), each with three to five crisp planes, one with a corner curling over so its duller back shows; one of them carries a short piece of the inlaid jade-green vein. Row 2: three medium flakes (about 130 px), one long and narrow, one triangular, one with a notch. Row 3: three tiny flakes (about 70 px), very simple.
>
> COLOURS: antique gold: light planes cream-gold #fbe7b0 and #f3c669, main #e8b44f, half-tone ochre #b97a26, shadow planes bronze-brown #6b3d14; jade vein #1f6f58 to #4fb28f with a thin gold edge.
>
> FINISH: hand-painted gouache with a few flat, clearly visible brush facets per piece. Confident dark-brown contour line (#1d0f0a, never pure black), about 8 px thick on the larger flakes, about 6 px on the tiny ones. Simple, bold, readable. No mosaic, no stipple, no star sparkles, no over-sharpening, not a photo, not a 3D render, not vector. They must look like thin torn metal foil, not like gold nuggets, gems or coins.
>
> LIGHT: one warm lamp from the UPPER LEFT on every piece.
>
> BACKGROUND: fully transparent. No cast shadows, no ground, no dust, no glow, no grid lines, no letters, digits or other objects.

### Texture for the broken rims of all cookie halves (`_l.png`, `_r.png`)

`image-37f63d3fd4f7c641`, 1536x1024. References: `image-01f3d3a0d1674438`, `image-756bfd71909d56cc`

> Paint a texture sheet for a game: FIVE long, straight, horizontal strips, one above the other, with wide empty gaps between them. Every strip shows the freshly BROKEN EDGE of a thin, crisp fortune cookie, seen straight from the side: one narrow band of pale, crumbly biscuit, about 1420 px long and about 95 px high. Image 1 shows the same pale broken edge on the crumbs, image 2 the cookie itself: copy that gouache finish and those biscuit colours.
>
> EVERY STRIP: the UPPER side is almost perfectly straight and is bordered by one thin toasted golden-brown crust line. The LOWER side is irregular and jagged: small broken steps, blunt teeth and little chunks of different sizes, never a regular zigzag, with a confident dark-brown contour line (#1d0f0a, never pure black) about 9 px thick along it. Between the two: pale biscuit made of chunky, clearly painted little facets: cream #fdf0cc on the planes facing the upper left, pale biscuit #f3d9a4 as the main tone, small caramel shadow facets #cf9650 under each chunk, and here and there a small dark hole #7a4218. The rhythm of the chunks is different in every strip.
>
> FINISH: hand-painted gouache, simple, bold, readable when scaled down to a quarter. No fine noise, no stipple, no photo texture, no over-sharpening, not a 3D render, not vector.
>
> LIGHT: one warm lamp from the UPPER LEFT.
>
> BACKGROUND: fully transparent. Only the five strips, running parallel and exactly horizontal, completely inside the frame. No cast shadows, no glow, no letters, digits or other objects.
