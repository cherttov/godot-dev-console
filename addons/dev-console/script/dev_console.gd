extends Node

const ToggleKey := DevConsoleInternal.ToggleKey

var _console: DevConsoleInternal = null
var _console_ready := false
var _enabled := true
var _pending_calls: Array[Callable] = []

# ========== Onready ==========
func _ready() -> void:
	# Don't complete initialization if debug_only in release
	if ProjectSettings.get_setting("dev_console/configuration/debug_only", true) and not OS.is_debug_build():
		_enabled = false
		_console = null
		return
	
	# Initiate & call initial/pending calls
	_console = DevConsoleInternal.new()
	_console.ready.connect(func():
		_console_ready = true
		
		# Pass initial config & theme to internals
		_console.set_window_title(window_title)
		_console.set_use_default_commands(use_default_commands)
		_console.set_use_command_history(use_command_history)
		_console.set_view_default_commands(view_default_commands)
		_console.set_keep_size_after_closing(keep_size_after_closing)
		_console.set_keep_position_after_closing(keep_position_after_closing)
		_console.set_keep_topmost(keep_topmost)
		_console.set_toggle_keybind(toggle_keybind)
		_console.set_close_on_escape(close_on_escape)
		_console.set_command_autocomplete(command_autocomplete)
		_console.set_alpha(alpha)
		_console.set_header_background(header_background)
		_console.set_output_background(output_background)
		_console.set_input_background(input_background)
		_console.set_corner_radius(corner_radius)
		_console.set_primary_text_color(primary_text)
		_console.set_secondary_text_color(secondary_text)
		_console.set_warning_color(warning_text)
		_console.set_error_color(error_text)
		_console.set_signal_color(signal_text)
		_console.set_selection_highlight(selection_highlight)
		_console.set_scrollbar_grabber_corner_radius(scrollbar_grabber_corner_radius)
		_console.set_scrollbar_background(scrollbar_background)
		_console.set_scrollbar_grabber_normal(scrollbar_grabber_normal)
		_console.set_scrollbar_grabber_hover(scrollbar_grabber_hover)
		_console.set_line_spacing(line_spacing)
		_console.set_char_spacing(character_spacing)
		_console.set_resize_anchor_color(resize_anchor_color)
		_console.set_custom_font(custom_font)
		_console.set_font_size(font_size)
		
		for call in _pending_calls: call.call()
		_pending_calls.clear()
	, CONNECT_ONE_SHOT)
	
	add_child(_console)

# ========== PRIVATE METHODS ==========
func _defer_or_call(action: Callable) -> void:
	if not _enabled: return
	if _console_ready: action.call()
	else: _pending_calls.append(action)

# ========== PUBLIC METHODS ==========
# Command & Signal Registration
func add_command(command_name: String, callback: Callable, description: String = "") -> void: _defer_or_call(func(): _console.add_command(command_name, callback, description))

func add_description(command_name: String, description: String) -> void: _defer_or_call(func(): _console.add_description(command_name, description))

func add_alias(alias: String, command_name: String) -> void: _defer_or_call(func(): _console.add_alias(alias, command_name))

func add_signal(signal_name: String, target_signal: Signal) -> void: _defer_or_call(func(): _console.add_signal(signal_name, target_signal))

func delete_command(command_name: String) -> void: _defer_or_call(func(): _console.delete_command(command_name))

func delete_description(command_name: String) -> void: _defer_or_call(func(): _console.delete_description(command_name))

func delete_alias(alias: String) -> void: _defer_or_call(func(): _console.delete_alias(alias))

func delete_signal(signal_name: String) -> void: _defer_or_call(func(): _console.delete_signal(signal_name))

# Command & Signal Registry Getters
func has_command(command_name: String) -> bool:
	if _console_ready: return _console.has_command(command_name)
	return false

func has_description(command_name: String) -> bool:
	if _console_ready: return _console.has_description(command_name)
	return false

func has_alias(alias: String) -> bool:
	if _console_ready: return _console.has_alias(alias)
	return false

func has_signal_connected(signal_name: String) -> bool:
	if _console_ready: return _console.has_signal_connected(signal_name)
	return false

func get_commands() -> Dictionary[String, Callable]:
	if _console_ready: return _console.get_commands()
	return {}

func get_descriptions() -> Dictionary[String, String]:
	if _console_ready: return _console.get_descriptions()
	return {}

func get_aliases() -> Dictionary[String, String]:
	if _console_ready: return _console.get_aliases()
	return {}

func get_signals() -> Dictionary[String, Dictionary]:
	if _console_ready: return _console.get_signals()
	return {}

# Output
func print_line(text: String) -> void: _defer_or_call(func(): _console.output_callback(text))

func print_error(text: String) -> void: _defer_or_call(func(): _console.output_error(text))

func print_warning(text: String) -> void: _defer_or_call(func(): _console.output_warning(text))

func clear_output() -> void: _defer_or_call(func(): _console.clear_output())

# ========== PROPERTIES ==========
# Runtime 
var visible := false:
	get:
		if _console_ready and is_instance_valid(_console): return _console.visible
		return visible
	set(value):
		visible = value
		_defer_or_call(func(): _console.visible = value)

# Configuration
var window_title: String = ProjectSettings.get_setting("dev_console/configuration/window_title", "CONSOLE"):
	set(value):
		window_title = value
		_defer_or_call(func(): _console.set_window_title(value))

var use_default_commands: bool = ProjectSettings.get_setting("dev_console/configuration/use_default_commands", true):
	set(value):
		use_default_commands = value
		_defer_or_call(func(): _console.set_use_default_commands(value))

var use_command_history: bool = ProjectSettings.get_setting("dev_console/configuration/use_command_history", true):
	set(value):
		use_command_history = value
		_defer_or_call(func(): _console.set_use_command_history(value))

var view_default_commands: bool = ProjectSettings.get_setting("dev_console/configuration/view_default_commands", true):
	set(value):
		view_default_commands = value
		_defer_or_call(func(): _console.set_view_default_commands(value))

var keep_size_after_closing: bool = ProjectSettings.get_setting("dev_console/configuration/keep_size_after_closing", false):
	set(value):
		keep_size_after_closing = value
		_defer_or_call(func(): _console.set_keep_size_after_closing(value))

var keep_position_after_closing: bool = ProjectSettings.get_setting("dev_console/configuration/keep_position_after_closing", false):
	set(value):
		keep_position_after_closing = value
		_defer_or_call(func(): _console.set_keep_position_after_closing(value))

var keep_topmost: bool = ProjectSettings.get_setting("dev_console/configuration/keep_topmost", true):
	set(value):
		keep_topmost = value
		_defer_or_call(func(): _console.set_keep_topmost(value))

var toggle_keybind: int = ProjectSettings.get_setting("dev_console/configuration/toggle_keybind", ToggleKey.QUOTE_LEFT):
	set(value):
		toggle_keybind = value
		_defer_or_call(func(): _console.set_toggle_keybind(value))

var close_on_escape: bool = ProjectSettings.get_setting("dev_console/configuration/close_on_escape", true):
	set(value):
		close_on_escape = value
		_defer_or_call(func(): _console.set_close_on_escape(value))

var command_autocomplete: bool = ProjectSettings.get_setting("dev_console/configuration/command_autocomplete", true):
	set(value):
		command_autocomplete = value
		_defer_or_call(func(): _console.set_command_autocomplete(value))

# Theme
var alpha: float = clampf(ProjectSettings.get_setting("dev_console/theme/console_transparency", 0.9), 0.5, 1.0):
	set(value):
		alpha = clampf(value, 0.5, 1.0)
		_defer_or_call(func(): _console.set_alpha(alpha))

var header_background: Color = ProjectSettings.get_setting("dev_console/theme/header_background", Color(0.204, 0.204, 0.204, 1.0)):
	set(value):
		header_background = value
		_defer_or_call(func(): _console.set_header_background(value))

var output_background: Color = ProjectSettings.get_setting("dev_console/theme/output_background", Color(0.137, 0.137, 0.137, 1.0)):
	set(value):
		output_background = value
		_defer_or_call(func(): _console.set_output_background(value))

var input_background: Color = ProjectSettings.get_setting("dev_console/theme/input_background", Color(0.114, 0.114, 0.114, 1.0)):
	set(value):
		input_background = value
		_defer_or_call(func(): _console.set_input_background(value))

var corner_radius: int = clampi(ProjectSettings.get_setting("dev_console/theme/corner_radius", 0), 0, 6):
	set(value):
		corner_radius = clampi(value, 0, 6)
		_defer_or_call(func(): _console.set_corner_radius(corner_radius))

var primary_text: Color = ProjectSettings.get_setting("dev_console/theme/primary_text", Color(1.0, 1.0, 1.0, 1.0)):
	set(value):
		primary_text = value
		_defer_or_call(func(): _console.set_primary_text_color(value))

var secondary_text: Color = ProjectSettings.get_setting("dev_console/theme/secondary_text", Color(0.745, 0.745, 0.745, 1.0)):
	set(value):
		secondary_text = value
		_defer_or_call(func(): _console.set_secondary_text_color(value))

var warning_text: Color = ProjectSettings.get_setting("dev_console/theme/warning_text", Color(1.0, 0.647, 0.0, 1.0)):
	set(value):
		warning_text = value
		_defer_or_call(func(): _console.set_warning_color(value))

var error_text: Color = ProjectSettings.get_setting("dev_console/theme/error_text", Color(1.0, 0.0, 0.0, 1.0)):
	set(value):
		error_text = value
		_defer_or_call(func(): _console.set_error_color(value))

var signal_text: Color = ProjectSettings.get_setting("dev_console/theme/signal_text", Color(0.0, 1.0, 1.0, 1.0)):
	set(value):
		signal_text = value
		_defer_or_call(func(): _console.set_signal_color(value))

var selection_highlight: Color = ProjectSettings.get_setting("dev_console/theme/selection_highlight", Color(0.204, 0.204, 0.204, 0.878)):
	set(value):
		selection_highlight = value
		_defer_or_call(func(): _console.set_selection_highlight(value))

var scrollbar_grabber_corner_radius: int = clampi(ProjectSettings.get_setting("dev_console/theme/scrollbar_grabber_corner_radius", 0), 0, 6):
	set(value):
		scrollbar_grabber_corner_radius = clampi(value, 0, 6)
		_defer_or_call(func(): _console.set_scrollbar_grabber_corner_radius(scrollbar_grabber_corner_radius))

var scrollbar_background: Color = ProjectSettings.get_setting("dev_console/theme/scrollbar_background", Color(0.0, 0.0, 0.0, 0.1)):
	set(value):
		scrollbar_background = value
		_defer_or_call(func(): _console.set_scrollbar_background(value))

var scrollbar_grabber_normal: Color = ProjectSettings.get_setting("dev_console/theme/scrollbar_grabber_normal", Color(0.4, 0.4, 0.4, 0.6)):
	set(value):
		scrollbar_grabber_normal = value
		_defer_or_call(func(): _console.set_scrollbar_grabber_normal(value))

var scrollbar_grabber_hover: Color = ProjectSettings.get_setting("dev_console/theme/scrollbar_grabber_hover", Color(0.4, 0.4, 0.4, 0.8)):
	set(value):
		scrollbar_grabber_hover = value
		_defer_or_call(func(): _console.set_scrollbar_grabber_hover(value))

var line_spacing: int = clampi(ProjectSettings.get_setting("dev_console/theme/line_spacing", 2), 0, 8):
	set(value):
		line_spacing = clampi(value, 0, 8)
		_defer_or_call(func(): _console.set_line_spacing(line_spacing))

var character_spacing: int = clampi(ProjectSettings.get_setting("dev_console/theme/character_spacing", 0), -2, 4):
	set(value):
		character_spacing = clampi(value, -2, 4)
		_defer_or_call(func(): _console.set_char_spacing(character_spacing))

var resize_anchor_color: Color = ProjectSettings.get_setting("dev_console/theme/resize_anchor_color", Color(0.8, 0.8, 0.8, 1.0)):
	set(value):
		resize_anchor_color = value
		_defer_or_call(func(): _console.set_resize_anchor_color(value))

var custom_font: String = ProjectSettings.get_setting("dev_console/theme/custom_font", ""):
	set(value):
		custom_font = value
		_defer_or_call(func(): _console.set_custom_font(value))

var font_size: int = clampi(ProjectSettings.get_setting("dev_console/theme/font_size", 14), 8, 16):
	set(value):
		font_size = clampi(value, 8, 16)
		_defer_or_call(func(): _console.set_font_size(font_size))
