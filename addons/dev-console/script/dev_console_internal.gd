class_name DevConsoleInternal
extends CanvasLayer

# Toggle key enum
enum ToggleKey {
	QUOTE_LEFT,
	F1,
	F2,
	F3,
	F4,
	F5
}

# UI References
var control: Control
var header_panel: Panel
var window_title: Label
var close_btn: Button
var output_rtl: RichTextLabel
var input_container: MarginContainer
var input_line: LineEdit
var auto_line: LineEdit
var resize_anchor: Panel

# Window sizes
var _def_window_size := Vector2.ZERO
var _min_window_size := Vector2(200, 150)
var _cur_resize_size := Vector2.ZERO

# Commands dictionary
const DEF_COMMANDS := ["help", "cls", "alpha", "quit"]
const MAX_OUTPUT_PARAGRAPHS := 1000 # Oldest output lines are dropped past this limit
const MAX_HISTORY_SIZE := 100 # Oldest history entries are dropped past this limit
var _commands: Dictionary[String, Callable] = {} # { "command_name": Callable }
var _command_descriptions: Dictionary[String, String] = {} # { "command_name": "description" }
var _aliases: Dictionary[String, String] = {} # { "alias": "command_name" }
var _signals: Dictionary[String, Dictionary] = {} # { "signal_name": { "signal": Signal, "callback": Callable } }
var _command_history: Array[String] = []
var _history_index := -1

# Console dragging
var _dragging := false
var _drag_offset := Vector2.ZERO

# Console resizing
var _is_resizing := false

# Cached config (initial values assigned by DevConsole in _ready)
const TOGGLE_KEYS := {
	ToggleKey.QUOTE_LEFT: KEY_QUOTELEFT,
	ToggleKey.F1: KEY_F1,
	ToggleKey.F2: KEY_F2,
	ToggleKey.F3: KEY_F3,
	ToggleKey.F4: KEY_F4,
	ToggleKey.F5: KEY_F5
}
var _window_title := "CONSOLE"
var _use_def_cmds := true
var _use_command_history := true
var _view_def_cmds := true
var _keep_size_after_closing := false
var _keep_position_after_closing := false
var _keep_topmost := true
var _toggle_keybind := ToggleKey.QUOTE_LEFT
var _close_on_escape := true
var _autocomplete := true
var _line_spacing := 2
var _char_spacing := 0

# Cached theme
const DARKENED_ALPHA_MULTIPLIER := 0.6
const DEFAULT_FONT_PATH := "res://addons/dev-console/font/CascadiaMono-Regular.ttf"

var _header_bg := Color(0.204, 0.204, 0.204, 1.0)
var _output_bg := Color(0.137, 0.137, 0.137, 1.0)
var _input_bg := Color(0.114, 0.114, 0.114, 1.0)
var _corner_radius := 0
var _primary_text_clr := Color(1.0, 1.0, 1.0, 1.0)
var _secondary_text_clr := Color(0.745, 0.745, 0.745, 1.0)
var _warning_clr := Color(1.0, 0.647, 0.0, 1.0)
var _error_clr := Color(1.0, 0.0, 0.0, 1.0)
var _signal_clr := Color(0.0, 1.0, 1.0, 1.0)
var _selection_highlight := Color(0.204, 0.204, 0.204, 0.878)
var _scrollbar_grabber_corner_radius := 0
var _scrollbar_bg := Color(0.0, 0.0, 0.0, 0.1)
var _scrollbar_grabber_normal := Color(0.4, 0.4, 0.4, 0.6)
var _scrollbar_grabber_hover := Color(0.4, 0.4, 0.4, 0.8)
var _resize_anchor_clr := Color(0.8, 0.8, 0.8, 1.0)
var _custom_font := ""
var _font_size := 14

var _sb_btn_normal: StyleBoxFlat
var _sb_btn_hover: StyleBoxFlat
var _sb_btn_pressed: StyleBoxFlat
var _sb_header_bg: StyleBoxFlat
var _sb_output_bg: StyleBoxFlat
var _sb_input_bg: StyleBoxFlat
var _sb_resize_anchor: StyleBoxFlat
var _sb_scroll: StyleBoxFlat
var _sb_grabber: StyleBoxFlat
var _sb_grabber_hl: StyleBoxFlat
var _font_variation: FontVariation

# ============ Init ============
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Generate UI
	_generate_ui()
	
	# Some clearing
	visible = false
	input_line.release_focus()
	input_line.clear()
	
	# Connecting signals
	visibility_changed.connect(_on_visibility_changed)
	close_btn.pressed.connect(func(): visible = false)
	input_line.text_changed.connect(_on_input_changed)
	input_line.text_submitted.connect(_on_input_submitted)
	header_panel.gui_input.connect(_on_panel_gui_input)
	resize_anchor.gui_input.connect(_on_anchor_gui_input)
	resize_anchor.mouse_entered.connect(func(): resize_anchor.self_modulate.a = 1.0)
	resize_anchor.mouse_exited.connect(func(): resize_anchor.self_modulate.a = 0.7)
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	
	# Some more setup for UI
	resize_anchor.self_modulate.a = 0.7
	close_btn.focus_mode = Control.FOCUS_NONE
	output_rtl.focus_mode = Control.FOCUS_NONE
	output_rtl.scroll_following = true
	
	# Set size
	control.custom_minimum_size = _min_window_size
	_def_window_size = _compute_default_window_size()
	control.size = _def_window_size

# ============ Input ============
func _input(event: InputEvent) -> void:
	# Toggle console
	if event.is_action_pressed("dev_console_toggle"):
		visible = not visible
		get_viewport().set_input_as_handled()
		return
	
	# Return if hidden
	if not visible: return
	
	# Arrow up/down (history) + _navigate_history() handles input and return
	if _use_command_history and !_command_history.is_empty():
		if event.is_action_pressed("dev_console_arrow_up"):
			_navigate_history(1)
		elif event.is_action_pressed("dev_console_arrow_down"):
			_navigate_history(-1)
	
	# Autocomplete
	if _autocomplete and event.is_action_pressed("dev_console_autocomplete"):
		_complete_cmd()
		get_viewport().set_input_as_handled()
		return

	# Close on Escape (ESC)
	if _close_on_escape and event.is_action_pressed("dev_console_escape"):
		visible = false
		get_viewport().set_input_as_handled()
		return

	if _is_resizing:
		_resize_console_window(event)

# ============ Command & Signal Registration ============
func add_command(cmd_name: String, callback: Callable, desc: String = "") -> void:
	_commands[cmd_name] = callback
	if desc.is_empty(): _command_descriptions.erase(cmd_name)
	else: _command_descriptions[cmd_name] = desc

func add_description(cmd_name: String, desc: String) -> void:
	if not _commands.has(cmd_name):
		push_warning("Command not found: " + cmd_name)
		return
	_command_descriptions[cmd_name] = desc

func add_alias(alias: String, cmd_name: String) -> void:
	if not _commands.has(cmd_name):
		push_warning("Command not found: " + cmd_name)
		return
	if _aliases.has(alias):
		push_warning("Alias with this name already exists: " + alias)
		return
	_aliases[alias] = cmd_name

func add_signal(sig_name: String, target: Signal) -> void:
	if _signals.has(sig_name): delete_signal(sig_name)
	var callable := func(...args): _output_signal(sig_name, args)
	_signals[sig_name] = {
		"signal": target,
		"callback": callable
	}
	target.connect(callable)

func delete_command(cmd_name: String) -> void:
	_command_descriptions.erase(cmd_name)
	for alias in _aliases.keys():
		if _aliases[alias] == cmd_name: _aliases.erase(alias)
	if not _commands.erase(cmd_name): push_warning("Command not found: " + cmd_name)

func delete_description(cmd_name: String) -> void:
	if not _command_descriptions.erase(cmd_name): push_warning("Description not found for command: " + cmd_name)

func delete_alias(alias: String) -> void:
	if not _aliases.erase(alias): push_warning("Alias not found: " + alias)

func delete_signal(sig_name: String) -> void:
	var sig := _signals.get(sig_name)
	if sig:
		if sig["signal"].is_connected(sig["callback"]): sig["signal"].disconnect(sig["callback"])
		_signals.erase(sig_name)
	else:
		push_warning("Signal not found: " + sig_name)

# ============ Command & Signal Registry Getters ============
func has_command(cmd_name: String) -> bool: return _commands.has(cmd_name)
func has_description(cmd_name: String) -> bool: return _command_descriptions.has(cmd_name)
func has_alias(alias: String) -> bool: return _aliases.has(alias)
func has_signal_connected(sig_name: String) -> bool: return _signals.has(sig_name)
func get_commands() -> Dictionary[String, Callable]: return _commands.duplicate()
func get_descriptions() -> Dictionary[String, String]: return _command_descriptions.duplicate()
func get_aliases() -> Dictionary[String, String]: return _aliases.duplicate()
func get_signals() -> Dictionary[String, Dictionary]: return _signals.duplicate()

# ============ Input processing ============
func _on_input_submitted(input: String) -> void:
	var clean := input.strip_edges()
	if clean.is_empty():
		_focus_input(true)
		return
	
	# Command history
	if _use_command_history:
		if _command_history.is_empty() or _command_history.back() != clean:
			_command_history.append(clean)
			if _command_history.size() > MAX_HISTORY_SIZE: _command_history.pop_front()
		_history_index = -1
	
	# Splitting input
	var parts: PackedStringArray = clean.split(" ", false)
	var cmd_name: String = parts[0]
	parts.remove_at(0)
	
	# Outputting input
	output_input(clean)
	
	# Matching command if input is an alias
	if _aliases.has(cmd_name): cmd_name = _aliases[cmd_name]
	
	# Calling callback & outputting result
	if _commands.has(cmd_name):
		var target: Callable = _commands[cmd_name]
		
		# Check if command callable is valid
		if not target.is_valid():
			output_error("ERROR: Command " + cmd_name + " is no longer valid")
			_focus_input(true)
			return
		
		var expected_args := target.get_argument_count()
		
		# Check if args passed match the function args
		if parts.size() < expected_args:
			output_warning(
				"WARNING: " + cmd_name
				+" expects " + str(expected_args)
				+" arguments, but received " + str(parts.size())
			)
		
		# Call & output callback/result
		var result: Variant = target.callv(Array(parts))
		if result != null: output_callback(str(result))
	else:
		output_error("ERROR: Unknown command " + cmd_name)
	
	_focus_input(true)

func _on_input_changed(text: String) -> void:
	auto_line.text = ""
	
	if not _autocomplete:
		return
	
	if text.is_empty():
		return
	
	var match_name := _get_autocomplete_match(text)
	if match_name != "":
		var completion := match_name.substr(text.length())
		auto_line.text = " ".repeat(text.length()) + completion
		auto_line.caret_column = input_line.caret_column

func _complete_cmd() -> void:
	var match_name := _get_autocomplete_match(input_line.text)
	if match_name != "":
		input_line.text = match_name + " "
		_focus_input()
		_on_input_changed(input_line.text)

# ============ Visibility & Opacity ============
func _handle_alpha_command(...args) -> Variant:
	if args.size() > 0:
		set_alpha(str(args[0]).to_float())
		return null
	else:
		return float(control.modulate.a)

func _on_visibility_changed() -> void:
	_dragging = false
	_is_resizing = false
	if visible:
		if !_keep_position_after_closing: control.position = Vector2(0.0, 0.0)
		if !_keep_size_after_closing: control.size = _def_window_size
		_focus_input(true)
	else:
		input_line.release_focus()

# ============ Default commands ============
func _load_def_commands() -> void:
	add_command("help", _help_command, "Displays available commands.")
	add_command("cls", clear_output, "Clears console's output window.")
	add_command("alpha", _handle_alpha_command, "Gets and sets console opacity.")
	add_command("quit", _quit_program, "Exits the program.")

func _unload_def_commands() -> void:
	for cmd in DEF_COMMANDS:
		_commands.erase(cmd)
		_command_descriptions.erase(cmd)

func _help_command() -> void:
	var list := []
	var names: Array = _commands.keys()
	names.sort()
	var sec_hex := _secondary_text_clr.to_html(false)
	for cmd: String in names:
		if !_view_def_cmds and cmd in DEF_COMMANDS: continue
		var desc: String = _command_descriptions.get(cmd, "")
		var line := cmd.replace("[", "[lb]")
		if not desc.is_empty():
			line += _get_formatted(desc, " [color=#" + sec_hex + "][i]- %s[/i][/color]").strip_edges(false, true)
		list.append(line)
	output_callback("\n".join(list), false)

func _quit_program() -> void:
	get_tree().quit()

# ============ Output ============
func _append_formatted(text: String, format: String, escape: bool = true) -> void:
	output_rtl.append_text(_get_formatted(text, format, escape))
	_trim_output()

func _trim_output() -> void:
	var excess := output_rtl.get_paragraph_count() - MAX_OUTPUT_PARAGRAPHS
	for i in range(maxi(excess, 0)):
		output_rtl.remove_paragraph(0)

func output_input(text: String) -> void: 
	_append_formatted(text, "[color=#" + _secondary_text_clr.to_html(false) + "]> %s[/color]")

func output_error(text: String) -> void: 
	_append_formatted(text, "[color=#" + _error_clr.to_html(false) + "]%s[/color]")

func output_warning(text: String) -> void: 
	_append_formatted(text, "[color=#" + _warning_clr.to_html(false) + "]%s[/color]")

func output_callback(text: String, escape: bool = true) -> void: 
	_append_formatted(text, "%s", escape)

func _output_signal(signal_name: String, args: Array) -> void:
	var arg_text := ", ".join(args.map(func(a): return str(a)))
	var sig_hex := _signal_clr.to_html(false)
	output_rtl.append_text("[color=#" + sig_hex + "]> Signal emitted: " + signal_name.replace("[", "[lb]") + "[/color]\n")
	output_rtl.append_text(arg_text.replace("[", "[lb]") + "\n")
	_trim_output()

func clear_output() -> void: output_rtl.clear()

# ============ Movement & Resizing ============
func _on_panel_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if visible and _dragging: _focus_input()
		_drag_offset = control.get_global_mouse_position() - control.position
	elif event is InputEventMouseMotion and _dragging:
		var new_pos: Vector2 = control.get_global_mouse_position() - _drag_offset
		control.position = _clamp_pos(new_pos, control.size)

func _on_anchor_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_resizing = event.pressed
		if visible and _is_resizing:
			_cur_resize_size = control.size
			_drag_offset = get_viewport().get_mouse_position()
			_focus_input()

func _resize_console_window(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var diff: Vector2 = get_viewport().get_mouse_position() - _drag_offset
		control.size = _clamp_size(_cur_resize_size + diff, control.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_is_resizing = false
		get_viewport().set_input_as_handled()

func _on_viewport_size_changed() -> void:
	_def_window_size = _compute_default_window_size()
	control.size = _clamp_size(control.size, control.position)
	control.position = _clamp_pos(control.position, control.size)

# ============ Property Setters/Getters ============
func set_window_title(value: String) -> void:
	_window_title = value
	if is_node_ready(): window_title.text = _window_title

func set_use_default_commands(value: bool) -> void:
	_use_def_cmds = value
	_unload_def_commands()
	if value:
		_load_def_commands()
	else:
		for alias in _aliases.keys():
			if _aliases[alias] in DEF_COMMANDS: _aliases.erase(alias)

func set_use_command_history(value: bool) -> void:
	_use_command_history = value
	if InputMap.has_action("dev_console_arrow_up"): InputMap.action_erase_events("dev_console_arrow_up")
	if InputMap.has_action("dev_console_arrow_down"): InputMap.action_erase_events("dev_console_arrow_down")
	if value:
		_add_keybind("dev_console_arrow_up", KEY_UP)
		_add_keybind("dev_console_arrow_down", KEY_DOWN)
	else:
		_command_history.clear()
		_history_index = -1

func set_view_default_commands(value: bool) -> void: _view_def_cmds = value

func set_keep_size_after_closing(value: bool) -> void: _keep_size_after_closing = value

func set_keep_position_after_closing(value: bool) -> void: _keep_position_after_closing = value

func set_keep_topmost(value: bool) -> void:
	_keep_topmost = value
	layer = RenderingServer.CANVAS_LAYER_MAX if value else 0

func set_toggle_keybind(value: int) -> void:
	_toggle_keybind = value
	if InputMap.has_action("dev_console_toggle"): InputMap.action_erase_events("dev_console_toggle")
	_add_keybind("dev_console_toggle", TOGGLE_KEYS.get(value, KEY_QUOTELEFT))

func set_close_on_escape(value: bool) -> void:
	_close_on_escape = value
	if InputMap.has_action("dev_console_escape"): InputMap.action_erase_events("dev_console_escape")
	if value: _add_keybind("dev_console_escape", KEY_ESCAPE)

func set_command_autocomplete(value: bool) -> void:
	_autocomplete = value
	if InputMap.has_action("dev_console_autocomplete"): InputMap.action_erase_events("dev_console_autocomplete")
	if value: _add_keybind("dev_console_autocomplete", KEY_TAB)

func set_alpha(value: float) -> void:
	control.modulate.a = clampf(value, 0.5, 1.0)

func set_header_background(value: Color) -> void:
	_header_bg = value
	if _sb_header_bg: _sb_header_bg.bg_color = value

func set_output_background(value: Color) -> void:
	_output_bg = value
	if _sb_output_bg: _sb_output_bg.bg_color = value

func set_input_background(value: Color) -> void:
	_input_bg = value
	if _sb_input_bg: _sb_input_bg.bg_color = value

func set_corner_radius(value: int) -> void:
	_corner_radius = clampi(value, 0, 6)
	if _sb_header_bg:
		_sb_header_bg.corner_radius_top_left = _corner_radius
		_sb_header_bg.corner_radius_top_right = _corner_radius
	if _sb_input_bg:
		_sb_input_bg.corner_radius_bottom_left = _corner_radius
		_sb_input_bg.corner_radius_bottom_right = _corner_radius
	if _sb_resize_anchor:
		_sb_resize_anchor.corner_radius_bottom_right = _corner_radius
	if _sb_btn_normal:
		_sb_btn_normal.corner_radius_top_right = _corner_radius
	if _sb_btn_hover:
		_sb_btn_hover.corner_radius_top_right = _corner_radius
	if _sb_btn_pressed:
		_sb_btn_pressed.corner_radius_top_right = _corner_radius

func set_primary_text_color(value: Color) -> void:
	_primary_text_clr = value
	if is_instance_valid(window_title):
		window_title.add_theme_color_override("font_color", value)
	if is_instance_valid(close_btn):
		close_btn.add_theme_color_override("font_color", value)
		close_btn.add_theme_color_override("font_hover_color", value)
		close_btn.add_theme_color_override("font_pressed_color", value)
		close_btn.add_theme_color_override("font_focus_color", value)
	if is_instance_valid(input_line):
		input_line.add_theme_color_override("font_color", value)
		input_line.add_theme_color_override("caret_color", value)
	if is_instance_valid(output_rtl):
		output_rtl.add_theme_color_override("default_color", value)

func set_secondary_text_color(value: Color) -> void:
	_secondary_text_clr = value
	if is_instance_valid(auto_line):
		auto_line.self_modulate = Color(value, value.a * DARKENED_ALPHA_MULTIPLIER)

func set_warning_color(value: Color) -> void:
	_warning_clr = value

func set_error_color(value: Color) -> void:
	_error_clr = value

func set_signal_color(value: Color) -> void:
	_signal_clr = value

func set_selection_highlight(value: Color) -> void:
	_selection_highlight = value
	if is_instance_valid(control):
		control.theme.set_color("selection_color", "LineEdit", value)
		control.theme.set_color("selection_color", "RichTextLabel", value)

func set_scrollbar_grabber_corner_radius(value: int) -> void:
	_scrollbar_grabber_corner_radius = clampi(value, 0, 6)
	for sb in [_sb_grabber, _sb_grabber_hl]:
		if sb:
			sb.corner_radius_top_left = _scrollbar_grabber_corner_radius
			sb.corner_radius_top_right = _scrollbar_grabber_corner_radius
			sb.corner_radius_bottom_right = _scrollbar_grabber_corner_radius
			sb.corner_radius_bottom_left = _scrollbar_grabber_corner_radius

func set_scrollbar_background(value: Color) -> void:
	_scrollbar_bg = value
	if _sb_scroll: _sb_scroll.bg_color = value

func set_scrollbar_grabber_normal(value: Color) -> void:
	_scrollbar_grabber_normal = value
	if _sb_grabber: _sb_grabber.bg_color = value

func set_scrollbar_grabber_hover(value: Color) -> void:
	_scrollbar_grabber_hover = value
	if _sb_grabber_hl: _sb_grabber_hl.bg_color = value

func set_line_spacing(value: int) -> void:
	_line_spacing = clampi(value, 0, 8)
	if is_instance_valid(control):
		control.theme.set_constant("line_separation", "RichTextLabel", _line_spacing)

func set_char_spacing(value: int) -> void:
	_char_spacing = clampi(value, -2, 4)
	if _font_variation:
		_font_variation.spacing_glyph = _char_spacing

func set_resize_anchor_color(value: Color) -> void:
	_resize_anchor_clr = value
	if _sb_resize_anchor:
		_sb_resize_anchor.border_color = value

func set_custom_font(value: String) -> void:
	_custom_font = value
	if _font_variation:
		var font := _load_font(value)
		if font:
			_font_variation.base_font = font

func set_font_size(value: int) -> void:
	_font_size = clampi(value, 8, 16)
	if is_instance_valid(control):
		control.theme.default_font_size = _font_size

# ============ Helpers ============
func _focus_input(clear: bool = false) -> void:
	if clear:
		input_line.clear()
		_on_input_changed("")
	input_line.grab_focus()
	input_line.caret_column = input_line.text.length()

func _get_autocomplete_match(text: String) -> String:
	if text.is_empty():
		return ""
	var command_names := _commands.keys()
	command_names.sort()
	for command_name: String in command_names:
		if command_name.to_lower().begins_with(text.to_lower()):
			return command_name
	return ""

func _navigate_history(direction: int) -> void:
	get_viewport().set_input_as_handled()
	
	var new_index := clampi(_history_index + direction, -1, _command_history.size() - 1)
	if new_index == _history_index: return
	_history_index = new_index
	
	if _history_index == -1:
		_focus_input(true)
	else:
		input_line.text = _command_history[(_command_history.size() - 1) - _history_index]
		_focus_input()
	_on_input_changed(input_line.text)

func _add_keybind(action: String, keycode: Key) -> void:
	if !InputMap.has_action(action): InputMap.add_action(action)
	var event_key := InputEventKey.new()
	event_key.physical_keycode = keycode
	InputMap.action_add_event(action, event_key)

func _clamp_size(size: Vector2, position: Vector2) -> Vector2:
	var viewport_size := get_viewport().get_visible_rect().size
	var max_size := (viewport_size - position).max(_min_window_size)
	return size.clamp(_min_window_size, max_size)

func _clamp_pos(position: Vector2, size: Vector2) -> Vector2:
	var viewport_size := get_viewport().get_visible_rect().size
	var max_pos := (viewport_size - size).max(Vector2.ZERO)
	return position.clamp(Vector2.ZERO, max_pos)

func _compute_default_window_size() -> Vector2:
	return get_viewport().get_visible_rect().size * 0.5

func _get_formatted(text: String, format: String, escape: bool = true) -> String:
	var clean := text.replace("[", "[lb]") if escape else text
	return format % clean + ("" if clean.ends_with("\n") else "\n")

func _load_font(path: String) -> Font:
	var font: Font = null
	if not path.is_empty():
		if ResourceLoader.exists(path):
			font = load(path) as Font
		if font == null:
			push_warning("DevConsole: Failed to load custom font at '%s'. Falling back to default." % path)
	if font == null:
		font = load(DEFAULT_FONT_PATH) as Font
	if font is FontFile:
		font.hinting = TextServer.HINTING_LIGHT
		font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		font.generate_mipmaps = false
	return font

# ============ UI Setup ============
func _generate_ui() -> void:
	# Main control
	control = Control.new()
	control.name = "Control"
	control.size = Vector2(600, 300)
	control.theme = _generate_theme()
	add_child(control)
	
	# Main vertical box
	var vbox := VBoxContainer.new()
	vbox.name = "VBoxContainer"
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 0)
	control.add_child(vbox)
	
	# Header panel
	header_panel = Panel.new()
	header_panel.name = "Panel"
	header_panel.theme_type_variation = &"HeaderPanel"
	header_panel.custom_minimum_size = Vector2(0, 26)
	vbox.add_child(header_panel)
	
	# Header horizontal box
	var hbox := HBoxContainer.new()
	hbox.name = "HBoxContainer"
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	header_panel.add_child(hbox)
	
	# Title margin container
	var title_margin := MarginContainer.new()
	title_margin.name = "MarginContainer"
	title_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_margin.add_theme_constant_override("margin_left", 6)
	hbox.add_child(title_margin)
	
	# Window Title Label
	window_title = Label.new()
	window_title.name = "TitleLabel"
	window_title.unique_name_in_owner = true
	window_title.text = "CONSOLE"
	window_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	window_title.add_theme_font_size_override("font_size", 15)
	title_margin.add_child(window_title)
	
	# Close button
	close_btn = Button.new()
	close_btn.name = "CloseButton"
	close_btn.unique_name_in_owner = true
	close_btn.custom_minimum_size = Vector2(26, 0)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.text = "✕"
	close_btn.expand_icon = true
	close_btn.add_theme_font_size_override("font_size", 16)
	hbox.add_child(close_btn)
	
	# Output Background Panel
	var output_bg_panel := Panel.new()
	output_bg_panel.name = "OutputBgPanel"
	output_bg_panel.theme_type_variation = &"BackgroundPanel"
	output_bg_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(output_bg_panel)
	
	# Output MarginContainer
	var output_margin := MarginContainer.new()
	output_margin.name = "MarginContainer"
	output_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	output_margin.add_theme_constant_override("margin_left", 3)
	output_margin.add_theme_constant_override("margin_right", 0)
	output_bg_panel.add_child(output_margin)

	# Output RichTextLabel
	output_rtl = RichTextLabel.new()
	output_rtl.name = "Output"
	output_rtl.unique_name_in_owner = true
	output_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	output_rtl.focus_mode = Control.FOCUS_ALL
	output_rtl.bbcode_enabled = true
	output_rtl.scroll_following = true
	output_rtl.selection_enabled = true
	output_margin.add_child(output_rtl)
	
	# Input Container (InputLineEdit/AutocompleteLineEdit)
	input_container = MarginContainer.new()
	input_container.name = "InputContainer"
	input_container.size_flags_vertical = Control.SIZE_SHRINK_END
	vbox.add_child(input_container)
	
	# Input LineEdit
	input_line = LineEdit.new()
	input_line.name = "Input"
	input_line.unique_name_in_owner = true
	input_line.set_anchors_preset(Control.PRESET_FULL_RECT)
	input_line.keep_editing_on_text_submit = true
	input_line.virtual_keyboard_enabled = false
	input_container.add_child(input_line)
	
	# Autocomplete LineEdit
	auto_line = LineEdit.new()
	auto_line.name = "Autocomplete"
	auto_line.unique_name_in_owner = true
	auto_line.set_anchors_preset(Control.PRESET_FULL_RECT)
	auto_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_line.editable = false
	auto_line.focus_mode = Control.FOCUS_NONE
	var transparent_sb := _sb_input_bg.duplicate()
	transparent_sb.bg_color = Color(0, 0, 0, 0)
	auto_line.add_theme_stylebox_override("read_only", transparent_sb)
	auto_line.add_theme_stylebox_override("normal", transparent_sb)
	auto_line.add_theme_color_override("font_uneditable_color", Color.WHITE)
	input_container.add_child(auto_line)
	
	# Resize Anchor
	resize_anchor = Panel.new()
	resize_anchor.name = "ResizeAnchor"
	resize_anchor.unique_name_in_owner = true
	resize_anchor.custom_minimum_size = Vector2(10, 10)
	resize_anchor.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	resize_anchor.offset_left = -8
	resize_anchor.offset_top = -8
	resize_anchor.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	resize_anchor.grow_vertical = Control.GROW_DIRECTION_BEGIN
	resize_anchor.mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE
	resize_anchor.self_modulate = Color(1, 1, 1, 0.7)
	resize_anchor.add_theme_stylebox_override("panel", _sb_resize_anchor)
	control.add_child(resize_anchor)
	
	# Apply initial text colors to all created UI nodes
	set_primary_text_color(_primary_text_clr)
	set_secondary_text_color(_secondary_text_clr)

func _generate_theme() -> Theme:
	var theme := Theme.new()
	var font := _load_font(_custom_font)
	if font:
		_font_variation = FontVariation.new()
		_font_variation.base_font = font
		_font_variation.spacing_glyph = _char_spacing
		theme.default_font = _font_variation
		theme.default_font_size = _font_size
	
	# BackgroundPanel Style (Custom Type Variation of Panel)
	theme.add_type("BackgroundPanel")
	theme.set_type_variation("BackgroundPanel", "Panel")
	_sb_output_bg = StyleBoxFlat.new()
	_sb_output_bg.bg_color = _output_bg
	theme.set_stylebox("panel", "BackgroundPanel", _sb_output_bg)
	
	# HeaderPanel Style (Custom Type Variation of Panel)
	theme.add_type("HeaderPanel")
	theme.set_type_variation("HeaderPanel", "Panel")
	_sb_header_bg = StyleBoxFlat.new()
	_sb_header_bg.corner_radius_top_left = _corner_radius
	_sb_header_bg.corner_radius_top_right = _corner_radius
	_sb_header_bg.bg_color = _header_bg
	theme.set_stylebox("panel", "HeaderPanel", _sb_header_bg)
	
	# Button Style
	_sb_btn_normal = StyleBoxFlat.new()
	_sb_btn_normal.content_margin_left = 2.0
	_sb_btn_normal.content_margin_top = 2.0
	_sb_btn_normal.content_margin_right = 0.0
	_sb_btn_normal.content_margin_bottom = 0.0
	_sb_btn_normal.corner_radius_top_right = _corner_radius
	_sb_btn_normal.bg_color = Color(0.6, 0.6, 0.6, 0.0)
	theme.set_stylebox("normal", "Button", _sb_btn_normal)
	
	_sb_btn_hover = _sb_btn_normal.duplicate()
	_sb_btn_hover.bg_color = Color(1.0, 1.0, 1.0, 0.094)
	theme.set_stylebox("hover", "Button", _sb_btn_hover)
	
	_sb_btn_pressed = _sb_btn_normal.duplicate()
	_sb_btn_pressed.bg_color = Color(1.0, 1.0, 1.0, 0.047)
	theme.set_stylebox("pressed", "Button", _sb_btn_pressed)
	
	# LineEdit Style
	theme.set_color("selection_color", "LineEdit", _selection_highlight)
	_sb_input_bg = StyleBoxFlat.new()
	_sb_input_bg.bg_color = _input_bg
	_sb_input_bg.content_margin_left = 3.0
	_sb_input_bg.content_margin_right = 6.0 # resize_anchor right border + input left padding
	_sb_input_bg.corner_radius_bottom_left = _corner_radius
	_sb_input_bg.corner_radius_bottom_right = _corner_radius
	theme.set_stylebox("focus", "LineEdit", _sb_input_bg)
	theme.set_stylebox("normal", "LineEdit", _sb_input_bg)
	
	# VScrollBar Style
	_sb_scroll = StyleBoxFlat.new()
	_sb_scroll.bg_color = _scrollbar_bg
	_sb_scroll.content_margin_left = 4.0
	_sb_scroll.content_margin_right = 4.0
	theme.set_stylebox("scroll", "VScrollBar", _sb_scroll)
	theme.set_stylebox("scroll_focus", "VScrollBar", _sb_scroll)
	
	_sb_grabber = StyleBoxFlat.new()
	_sb_grabber.bg_color = Color(0.4, 0.4, 0.4, 0.6)
	_sb_grabber.corner_radius_top_left = _scrollbar_grabber_corner_radius
	_sb_grabber.corner_radius_top_right = _scrollbar_grabber_corner_radius
	_sb_grabber.corner_radius_bottom_right = _scrollbar_grabber_corner_radius
	_sb_grabber.corner_radius_bottom_left = _scrollbar_grabber_corner_radius
	theme.set_stylebox("grabber", "VScrollBar", _sb_grabber)

	_sb_grabber_hl = _sb_grabber.duplicate()
	_sb_grabber_hl.bg_color = _scrollbar_grabber_hover
	theme.set_stylebox("grabber_highlight", "VScrollBar", _sb_grabber_hl)
	theme.set_stylebox("grabber_pressed", "VScrollBar", _sb_grabber_hl)
	
	# RichTextLabel Style
	theme.set_color("selection_color", "RichTextLabel", _selection_highlight)
	theme.set_constant("line_separation", "RichTextLabel", _line_spacing)
	theme.set_constant("paragraph_separation", "RichTextLabel", 0)
	var sb_rtl_normal := StyleBoxEmpty.new()
	sb_rtl_normal.content_margin_top = 2.0
	sb_rtl_normal.content_margin_bottom = 2.0
	theme.set_stylebox("normal", "RichTextLabel", sb_rtl_normal)
	
	# ResizeAnchor Style
	_sb_resize_anchor = StyleBoxFlat.new()
	_sb_resize_anchor.bg_color = Color(0, 0, 0, 0)
	_sb_resize_anchor.border_color = _resize_anchor_clr
	_sb_resize_anchor.border_width_right = 2
	_sb_resize_anchor.border_width_bottom = 2
	_sb_resize_anchor.corner_radius_bottom_right = _corner_radius
	
	return theme
