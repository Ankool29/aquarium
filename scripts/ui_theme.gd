class_name UiTheme
extends RefCounted
## Thème de l'interface (étape 7 bis) : boutons et panneaux arrondis, translucides, bleu-vert foncé.

const BG := Color(0.04, 0.14, 0.19, 0.80)
const EDGE := Color(0.50, 0.82, 0.86, 0.65)
const ACCENT := Color(0.95, 0.70, 0.30, 0.95)
const TEXT := Color(0.92, 0.98, 0.98)


static func make() -> Theme:
	var t := Theme.new()
	t.set_stylebox("normal", "Button", box(BG, EDGE))
	t.set_stylebox("hover", "Button", box(Color(0.07, 0.22, 0.28, 0.88), Color(0.62, 0.92, 0.96, 0.9)))
	t.set_stylebox("pressed", "Button", box(Color(0.10, 0.30, 0.36, 0.92), ACCENT))
	t.set_stylebox("hover_pressed", "Button", box(Color(0.10, 0.30, 0.36, 0.92), ACCENT))
	t.set_stylebox("disabled", "Button", box(Color(0.04, 0.10, 0.13, 0.55), Color(0.4, 0.5, 0.55, 0.35)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.6, 0.68, 0.7, 0.6))
	t.set_color("icon_disabled_color", "Button", Color(1, 1, 1, 0.35))
	t.set_font_size("font_size", "Button", 14)
	t.set_constant("h_separation", "Button", 2)
	t.set_stylebox("panel", "PanelContainer", box(Color(0.03, 0.11, 0.15, 0.86), EDGE, 14, 12))
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.85))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)
	return t


static func box(bg: Color, edge: Color, radius := 12, pad := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s


## Pastille (stock restant, prix).
static func pill(color: Color) -> StyleBoxFlat:
	var s := box(color, color.darkened(0.3), 11, 3)
	s.content_margin_left = 7
	s.content_margin_right = 7
	return s
