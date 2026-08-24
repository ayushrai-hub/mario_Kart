class_name ThemeBuilder
extends RefCounted

const COL_BG := Color("#12182a")
const COL_PANEL := Color("#1a2138")
const COL_ACCENT := Color("#ffb454")
const COL_ACCENT2 := Color("#59d6ff")
const COL_TEXT := Color("#eef2ff")
const COL_MUTED := Color("#9aa3ad")

static func apply_theme(root: Control) -> void:
	var theme := Theme.new()
	var high_contrast := bool(SettingsManager.get_value("video", "high_contrast_ui"))
	var bg := Color(0, 0, 0, 0.92) if high_contrast else COL_BG
	var panel := Color(0, 0, 0, 0.85) if high_contrast else COL_PANEL
	theme.set_color("font_color", "Label", COL_TEXT)
	theme.set_color("font_color", "Button", COL_TEXT)
	var normal := StyleBoxFlat.new()
	normal.bg_color = panel.lightened(0.06)
	normal.corner_radius_top_left = 8
	normal.corner_radius_top_right = 8
	normal.corner_radius_bottom_left = 8
	normal.corner_radius_bottom_right = 8
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	var hover := normal.duplicate()
	hover.bg_color = panel.lightened(0.18)
	hover.border_color = COL_ACCENT2
	hover.set_border_width_all(2)
	var pressed := normal.duplicate()
	pressed.bg_color = COL_ACCENT.darkened(0.3)
	theme.set_stylebox("normal", "Button", normal)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("focus", "Button", hover)
	theme.set_font_size("font_size", "Button", 22)
	theme.set_font_size("font_size", "Label", 20)
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = panel
	panel_sb.corner_radius_top_left = 12
	panel_sb.corner_radius_top_right = 12
	panel_sb.corner_radius_bottom_left = 12
	panel_sb.corner_radius_bottom_right = 12
	panel_sb.content_margin_left = 20
	panel_sb.content_margin_right = 20
	panel_sb.content_margin_top = 16
	panel_sb.content_margin_bottom = 16
	theme.set_stylebox("panel", "PanelContainer", panel_sb)
	root.theme = theme

static func screen_background(title_text: String) -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	apply_theme(root)
	var bg := ColorRect.new()
	bg.color = COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	for i in 7:
		var stripe := ColorRect.new()
		stripe.color = Color(COL_ACCENT2 if i % 2 == 0 else COL_ACCENT, 0.05)
		stripe.anchor_left = 0
		stripe.anchor_right = 1
		stripe.anchor_top = float(i) / 7.0
		stripe.anchor_bottom = stripe.anchor_top + 0.04
		stripe.rotation = -0.03
		root.add_child(stripe)
	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", COL_ACCENT)
	title.anchor_left = 0.05
	title.anchor_top = 0.03
	root.add_child(title)
	return {"root": root}
