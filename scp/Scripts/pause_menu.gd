extends CanvasLayer

signal resume_requested
signal quit_requested

var panel_root: Control

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_interface()
	visible = false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if visible:
			resume_requested.emit()
		else:
			visible = true
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()

func _build_interface() -> void:
	panel_root = Control.new()
	panel_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel_root)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.008, 0.014, 0.02, 0.88)
	panel_root.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 360)
	center.add_child(panel)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.052, 0.064, 0.98)
	style.border_color = Color(0.22, 0.34, 0.38, 1.0)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 34
	style.content_margin_right = 34
	style.content_margin_top = 30
	style.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", style)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 18)
	panel.add_child(stack)

	var eyebrow := Label.new()
	eyebrow.text = "SITE-██  /  SECURITY SYSTEMS"
	eyebrow.add_theme_font_size_override("font_size", 13)
	eyebrow.add_theme_color_override("font_color", Color(0.42, 0.68, 0.66))
	stack.add_child(eyebrow)

	var heading := Label.new()
	heading.text = "PAUSED"
	heading.add_theme_font_size_override("font_size", 34)
	heading.add_theme_color_override("font_color", Color(0.88, 0.92, 0.92))
	stack.add_child(heading)

	var separator := HSeparator.new()
	stack.add_child(separator)

	var resume := _make_button("RESUME  [ ESC ]")
	resume.pressed.connect(func(): resume_requested.emit())
	stack.add_child(resume)

	var quit := _make_button("EXIT GAME")
	quit.pressed.connect(func(): quit_requested.emit())
	stack.add_child(quit)

	var footer := Label.new()
	footer.text = "Progress is not saved in this prototype."
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", Color(0.48, 0.55, 0.58))
	stack.add_child(footer)

func _make_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 48)
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 15)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.09, 0.14, 0.16)
	normal.border_color = Color(0.18, 0.31, 0.34)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(2)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.13, 0.22, 0.23)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_color_override("font_color", Color(0.84, 0.9, 0.9))
	return button
