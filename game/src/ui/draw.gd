class_name Draw
## Small drawing helpers for widgets that paint themselves.

static var CAP := {Style.Face.SERIF: 0.335, Style.Face.SERIF_BOLD: 0.335, Style.Face.ITALIC: 0.335, Style.Face.HAND: 0.35}


## Draws one line of text; `at.y` is the middle of the capitals. Returns the width.
static func text(ci: CanvasItem, at: Vector2, string: String, size: int, face: Style.Face, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> float:
	var f := Style.font(face)
	var w := f.get_string_size(string, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := at.x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		x -= w / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		x -= w
	ci.draw_string(f, Vector2(x, at.y + size * CAP.get(face, 0.36)), string, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return w


static func width(string: String, size: int, face: Style.Face) -> float:
	return Style.font(face).get_string_size(string, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func icon(ci: CanvasItem, center: Vector2, size: float, tex: Texture2D, tint := Color.WHITE) -> void:
	var s := tex.get_size()
	var fit := size / maxf(s.x, s.y)
	ci.draw_texture_rect(tex, Rect2(center - s * fit / 2.0, s * fit), false, tint)


## Nine-slice with corners kept at `texel` layout units per pixel, so paper grain stays sharp on every screen.
static func nine(ci: CanvasItem, tex: Texture2D, r: Rect2, margin: Vector4, texel: float, tint := Color.WHITE) -> void:
	var ts := tex.get_size()
	var sx := [0.0, margin.x, ts.x - margin.z, ts.x]
	var sy := [0.0, margin.y, ts.y - margin.w, ts.y]
	var fit := minf(1.0, minf(r.size.x / ((margin.x + margin.z) * texel), r.size.y / ((margin.y + margin.w) * texel)))
	var m := margin * texel * fit
	var dx := [r.position.x, r.position.x + m.x, r.end.x - m.z, r.end.x]
	var dy := [r.position.y, r.position.y + m.y, r.end.y - m.w, r.end.y]
	for i in 3:
		for j in 3:
			var dst := Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j])
			if dst.size.x > 0.01 and dst.size.y > 0.01:
				ci.draw_texture_rect_region(tex, dst, Rect2(sx[i], sy[j], sx[i + 1] - sx[i], sy[j + 1] - sy[j]), tint)


## A lucky number as it is printed on the ticket: boxed like a line on an order pad.
static func number_box(ci: CanvasItem, center: Vector2, radius: float, number: int, ink: Color, fill := Color.TRANSPARENT, line := Color.TRANSPARENT, line_width := 1.4) -> void:
	var half := Vector2(radius * 1.12, radius)
	ci.draw_style_box(Style.box(fill, line, line_width, radius * 0.42), Rect2(center - half, half * 2.0))
	text(ci, center, str(number), roundi(radius * 1.22), Style.Face.BLACK, ink)


static func dashed_box(ci: CanvasItem, r: Rect2, color: Color, dash := 5.0, width := 1.2, radius := 8.0) -> void:
	var points := PackedVector2Array()
	for corner in 4:
		var c: Vector2 = [Vector2(r.end.x - radius, r.position.y + radius), r.end - Vector2(radius, radius),
			Vector2(r.position.x + radius, r.end.y - radius), r.position + Vector2(radius, radius)][corner]
		for k in 5:
			var a := -PI / 2.0 + corner * PI / 2.0 + k * PI / 8.0
			points.append(c + Vector2(cos(a), sin(a)) * radius)
	points.append(points[0])
	var carry := 0.0
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var length := a.distance_to(b)
		var at := 0.0
		while at < length:
			var phase := fmod(carry + at, dash * 2.0)
			var run := minf((dash - phase) if phase < dash else (dash * 2.0 - phase), length - at)
			if phase < dash:
				ci.draw_line(a.lerp(b, at / length), a.lerp(b, (at + run) / length), color, width, true)
			at += maxf(run, 0.05)
		carry += length
