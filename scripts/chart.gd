class_name Chart
extends Control
## Courbe défilante : une ou plusieurs séries, échelle verticale automatique.

var title := ""
var fmt := "%.2f"
var min_top := 1.0               # haut d'échelle minimal
var bottom := 0.0                # bas d'échelle
var danger := -1.0               # ligne d'alerte (si >= 0)
var series: Array = []           # [{ "data": PackedFloat32Array, "color": Color, "name": String }]


func add_series(series_name: String, color: Color) -> void:
	series.append({"data": PackedFloat32Array(), "color": color, "name": series_name})


func push(values: Array, max_len: int) -> void:
	for i in series.size():
		var d: PackedFloat32Array = series[i].data
		d.append(values[i])
		if d.size() > max_len:
			d = d.slice(d.size() - max_len)
		series[i].data = d
	queue_redraw()


func clear() -> void:
	for s in series:
		s.data = PackedFloat32Array()
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.07, 0.11, 0.14))
	draw_rect(r, Color(0.25, 0.35, 0.4), false, 1.0)
	var font := get_theme_default_font()
	var fs := 18
	var top := min_top
	for s in series:
		for v in s.data:
			top = maxf(top, v)
	top = bottom + (top - bottom) * 1.1
	var span := top - bottom
	var plot := Rect2(6, 30, size.x - 12, size.y - 36)
	if danger >= bottom and danger < top:
		var yd := plot.end.y - (danger - bottom) / span * plot.size.y
		draw_line(Vector2(plot.position.x, yd), Vector2(plot.end.x, yd), Color(0.8, 0.25, 0.2, 0.6), 1.0)
	var head := title
	for s in series:
		var d: PackedFloat32Array = s.data
		var n := d.size()
		if n >= 2:
			var pts := PackedVector2Array()
			pts.resize(n)
			for i in n:
				pts[i] = Vector2(plot.position.x + plot.size.x * i / float(n - 1),
						plot.end.y - clampf((d[i] - bottom) / span, 0.0, 1.0) * plot.size.y)
			draw_polyline(pts, s.color, 2.0, true)
		if n > 0:
			var label := ""
			if series.size() > 1:
				label = str(s.name) + " "
			head += "   " + label + fmt % d[n - 1]
	draw_string(font, Vector2(8, 22), head, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, fs, Color(0.85, 0.92, 0.95))
	draw_string(font, Vector2(size.x - 70, 22), fmt % top, HORIZONTAL_ALIGNMENT_RIGHT, 62, 14, Color(0.5, 0.6, 0.65))
