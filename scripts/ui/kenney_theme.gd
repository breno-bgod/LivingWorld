extends RefCounted

const PAPER := Color("#fff0d5")
const MUTED := Color("#cfbc9a")
const GOLD := Color("#f2cd87")
const DARK_TEXT := Color("#382718")

const PANEL = preload("res://assets/third_party/kenney_ui/adventure/panel_brown_dark.png")
const WINDOW = preload("res://assets/third_party/kenney_ui/adventure/panel_brown_dark_corners_a.png")
const ROUND = preload("res://assets/third_party/kenney_ui/adventure/round_brown_dark.png")
const CHECKED = preload("res://assets/third_party/kenney_ui/adventure/checkbox_brown_checked.png")
const UNCHECKED = preload("res://assets/third_party/kenney_ui/adventure/checkbox_brown_empty.png")
const SCROLL_HANDLE = preload("res://assets/third_party/kenney_ui/adventure/scrollbar_brown_small.png")
const METER_TRACK = preload("res://assets/third_party/kenney_ui/adventure/meter_track.png")
const METER_FILL = preload("res://assets/third_party/kenney_ui/adventure/meter_fill.png")
const SLOT = preload("res://assets/third_party/kenney_ui/pixel_adventure/slot.png")
const SLOT_HOVER = preload("res://assets/third_party/kenney_ui/pixel_adventure/slot_hover.png")
const SLOT_ACTIVE = preload("res://assets/third_party/kenney_ui/pixel_adventure/slot_active.png")
const KEY = preload("res://assets/third_party/kenney_ui/pixel_adventure/key.png")

static func patch(texture: Texture2D, slice: Vector2, inset: Vector2, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var shape := StyleBoxTexture.new()
	shape.texture = texture
	shape.modulate_color = tint
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		shape.set_texture_margin(side, slice.x)
		shape.set_content_margin(side, inset.x)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		shape.set_texture_margin(side, slice.y)
		shape.set_content_margin(side, inset.y)
	return shape

static func panel(padding: int, prominent: bool = false) -> StyleBoxTexture:
	if prominent:
		return patch(WINDOW, Vector2(16, 16), Vector2(padding, padding), Color(.48, .51, .57))
	return patch(PANEL, Vector2(7, 7), Vector2(padding, padding), Color(.37, .41, .47, .98))

static func surface(padding: int) -> StyleBoxTexture:
	return patch(PANEL, Vector2(7, 7), Vector2(padding, padding), Color(.47, .50, .54))

static func control(tint: Color, inset: Vector2 = Vector2(12, 6)) -> StyleBoxTexture:
	return patch(PANEL, Vector2(7, 7), inset, tint)

static func keycap() -> StyleBoxTexture:
	return patch(KEY, Vector2(5, 5), Vector2(2, 0), Color("#fae2b3"))

static func focus() -> StyleBoxFlat:
	var outline := StyleBoxFlat.new()
	outline.draw_center = false
	outline.border_color = GOLD
	outline.set_border_width_all(2)
	outline.set_corner_radius_all(4)
	return outline

static func action(button: Button, rounded: bool) -> void:
	var idle_texture: Texture2D = ROUND if rounded else SLOT
	var hover_texture: Texture2D = ROUND if rounded else SLOT_HOVER
	var selected_texture: Texture2D = ROUND if rounded else SLOT_ACTIVE
	var slices := Vector2.ZERO if rounded else Vector2(7, 7)
	var inset := Vector2(2, 2)
	button.add_theme_stylebox_override("normal", patch(idle_texture, slices, inset, Color(.53, .53, .50)))
	button.add_theme_stylebox_override("hover", patch(hover_texture, slices, inset, Color(.72, .70, .64)))
	button.add_theme_stylebox_override("pressed", patch(selected_texture, slices, inset, Color(.90, .79, .60)))
	button.add_theme_stylebox_override("hover_pressed", patch(selected_texture, slices, inset, Color(1.0, .88, .70)))

static func meter(bar: ProgressBar, color: Color, height: int) -> void:
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.max_value = 1
	bar.custom_minimum_size.y = height
	bar.add_theme_stylebox_override("background", patch(METER_TRACK, Vector2(5, 0), Vector2.ZERO))
	bar.add_theme_stylebox_override("fill", patch(METER_FILL, Vector2(5, 0), Vector2.ZERO, color))

static func make() -> Theme:
	var design := Theme.new()
	design.default_font_size = 15
	design.set_color("font_color", "Label", PAPER)
	var normal := control(Color(.54, .56, .59))
	var hover := control(Color(.70, .70, .68))
	var pressed := control(Color(.79, .71, .58))
	var disabled := control(Color(.37, .40, .44))
	for kind in ["Button", "CheckButton", "CheckBox", "OptionButton", "MenuButton"]:
		design.set_color("font_color", kind, PAPER)
		design.set_color("font_hover_color", kind, Color("#fff7e8"))
		design.set_color("font_pressed_color", kind, Color("#fff3d6"))
		design.set_color("font_hover_pressed_color", kind, Color("#fff7e8"))
		design.set_color("font_disabled_color", kind, Color("#ac9c85"))
		design.set_stylebox("normal", kind, normal)
		design.set_stylebox("hover", kind, hover)
		design.set_stylebox("pressed", kind, pressed)
		design.set_stylebox("hover_pressed", kind, pressed)
		design.set_stylebox("disabled", kind, disabled)
		design.set_stylebox("focus", kind, focus())
	design.set_icon("checked", "CheckBox", CHECKED)
	design.set_icon("unchecked", "CheckBox", UNCHECKED)
	design.set_stylebox("panel", "PanelContainer", panel(16, true))
	design.set_stylebox("panel", "Panel", panel(0))
	design.set_stylebox("panel", "PopupPanel", panel(12, true))
	design.set_stylebox("panel", "TabContainer", panel(12))
	design.set_stylebox("tab_selected", "TabContainer", control(Color(.83, .74, .60), Vector2(12, 8)))
	design.set_stylebox("tab_hovered", "TabContainer", hover)
	design.set_stylebox("tab_unselected", "TabContainer", control(Color(.44, .47, .50), Vector2(12, 8)))
	design.set_stylebox("tab_disabled", "TabContainer", disabled)
	design.set_stylebox("tab_focus", "TabContainer", focus())
	design.set_color("font_selected_color", "TabContainer", PAPER)
	design.set_color("font_hovered_color", "TabContainer", PAPER)
	design.set_color("font_unselected_color", "TabContainer", MUTED)
	design.set_constant("side_margin", "TabContainer", 7)
	design.set_constant("h_separation", "TabContainer", 4)
	var h_separator := StyleBoxLine.new()
	h_separator.color = Color("#977345")
	h_separator.thickness = 1
	design.set_stylebox("separator", "HSeparator", h_separator)
	design.set_constant("separation", "HSeparator", 8)
	design.set_stylebox("scroll", "VScrollBar", control(Color(.30, .34, .40), Vector2(5, 4)))
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var tint := Color(.79, .72, .62) if state == "grabber" else Color.WHITE
		design.set_stylebox(state, "VScrollBar", patch(SCROLL_HANDLE, Vector2(0, 8), Vector2(5, 9), tint))
	design.set_constant("separation", "HBoxContainer", 7)
	design.set_constant("separation", "VBoxContainer", 7)
	return design
