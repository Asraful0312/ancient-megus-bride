extends CanvasLayer
## Track list shown when you use the record player.

const INK := Color(0.96, 0.91, 0.78)

var sound
var player
var _root: Control
var _list: VBoxContainer
var _buttons: Array = []
var _stop: Button


func _ready() -> void:
	layer = 5
	_root = ColorRect.new()
	(_root as ColorRect).color = Color(0.03, 0.02, 0.02, 0.5)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(centre)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.17, 0.11, 0.08, 0.96)
	style.border_color = Color(0.72, 0.55, 0.30)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", style)
	centre.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(480, 0)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var head := Label.new()
	head.text = "Record Player"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 28)
	head.add_theme_color_override("font_color", INK)
	box.add_child(head)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	box.add_child(_list)
	for i in sound.tracks.size():
		var b := _button(String(sound.tracks[i].title))
		b.pressed.connect(_choose.bind(i))
		_list.add_child(b)
		_buttons.append(b)
	_stop = _button("No music")
	_stop.pressed.connect(_choose.bind(-1))
	_list.add_child(_stop)
	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 12)
	box.add_child(vol_row)
	var vl := Label.new()
	vl.text = "Volume"
	vl.add_theme_color_override("font_color", INK)
	vol_row.add_child(vl)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = sound.music_volume
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(sound.set_music_volume)
	vol_row.add_child(slider)
	var close_b := _button("Close  (E or Esc)")
	close_b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_b.pressed.connect(close)
	box.add_child(close_b)
	_root.visible = false


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 19)
	return b


func is_open() -> bool:
	return _root.visible


func open() -> void:
	_root.visible = true
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()
	if sound.current >= 0:
		_buttons[sound.current].grab_focus()
	else:
		_stop.grab_focus()


func close() -> void:
	_root.visible = false
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _choose(i: int) -> void:
	sound.play_track(i)
	_refresh()


func _refresh() -> void:
	for i in _buttons.size():
		var on: bool = i == sound.current
		_buttons[i].text = ("▶  " if on else "     ") + String(sound.tracks[i].title)
		_buttons[i].add_theme_color_override("font_color", Color(1.0, 0.84, 0.45) if on else INK)
	_stop.add_theme_color_override("font_color", Color(1.0, 0.84, 0.45) if sound.current < 0 else INK)


func _input(e: InputEvent) -> void:
	if _root.visible and (e.is_action_pressed("ui_cancel") or e.is_action_pressed("interact")):
		close()
		get_viewport().set_input_as_handled()
