using Godot;
using Godot.Collections;

public static class DevConsole
{
	public enum ToggleKey
	{
		QuoteLeft = 0,
		F1 = 1,
		F2 = 2,
		F3 = 3,
		F4 = 4,
		F5 = 5
	}

	private static Node _gdConsole;
	private static bool _missingReported;

	// Console init method
	private static Node GetConsole()
	{
		if (_gdConsole != null && GodotObject.IsInstanceValid(_gdConsole))
			return _gdConsole;

		if (Engine.GetMainLoop() is SceneTree tree)
		{
			_gdConsole = tree.Root.GetNodeOrNull<Node>("DevConsole");

			if (_gdConsole == null && !_missingReported)
			{
				_missingReported = true;
				GD.PushError("Failed to find DevConsole autoload. Check project settings.");
			}
		}

		return _gdConsole;
	}

	#region Public methods
	// Command & Signal Registration
	public static void AddCommand(string commandName, Callable callback) =>
		GetConsole()?.Call("add_command", commandName, callback);

	public static void AddCommand(string commandName, Callable callback, string description) =>
		GetConsole()?.Call("add_command", commandName, callback, description);

	public static void AddDescription(string commandName, string description) =>
		GetConsole()?.Call("add_description", commandName, description);

	public static void AddAlias(string alias, string commandName) =>
		GetConsole()?.Call("add_alias", alias, commandName);

	public static void AddSignal(string signalName, Signal targetSignal) =>
		GetConsole()?.Call("add_signal", signalName, targetSignal);

	public static void DeleteCommand(string commandName) =>
		GetConsole()?.Call("delete_command", commandName);

	public static void DeleteDescription(string commandName) =>
		GetConsole()?.Call("delete_description", commandName);

	public static void DeleteAlias(string alias) =>
		GetConsole()?.Call("delete_alias", alias);

	public static void DeleteSignal(string signalName) =>
		GetConsole()?.Call("delete_signal", signalName);

	// Command & Signal Registry Getters
	public static bool HasCommand(string commandName)
	{
		var console = GetConsole();
		if (console == null) return false;
		return console.Call("has_command", commandName).AsBool();
	}

	public static bool HasDescription(string commandName)
	{
		var console = GetConsole();
		if (console == null) return false;
		return console.Call("has_description", commandName).AsBool();
	}

	public static bool HasAlias(string alias)
	{
		var console = GetConsole();
		if (console == null) return false;
		return console.Call("has_alias", alias).AsBool();
	}

	public static bool HasSignalConnected(string signalName)
	{
		var console = GetConsole();
		if (console == null) return false;
		return console.Call("has_signal_connected", signalName).AsBool();
	}

	public static Dictionary<string, Callable> GetCommands()
	{
		var console = GetConsole();
		if (console == null) return new Dictionary<string, Callable>();
		return console.Call("get_commands").AsGodotDictionary<string, Callable>();
	}

	public static Dictionary<string, string> GetDescriptions()
	{
		var console = GetConsole();
		if (console == null) return new Dictionary<string, string>();
		return console.Call("get_descriptions").AsGodotDictionary<string, string>();
	}

	public static Dictionary<string, string> GetAliases()
	{
		var console = GetConsole();
		if (console == null) return new Dictionary<string, string>();
		return console.Call("get_aliases").AsGodotDictionary<string, string>();
	}

	public static Dictionary<string, Dictionary<string, Variant>> GetSignals()
	{
		var console = GetConsole();
		if (console == null) return new Dictionary<string, Dictionary<string, Variant>>();
		return console.Call("get_signals").AsGodotDictionary<string, Dictionary<string, Variant>>();
	}

	// Output
	public static void PrintLine(string text) =>
		GetConsole()?.Call("print_line", text);

	public static void PrintError(string text) =>
		GetConsole()?.Call("print_error", text);

	public static void PrintWarning(string text) =>
		GetConsole()?.Call("print_warning", text);

	public static void ClearOutput() =>
		GetConsole()?.Call("clear_output");

	#endregion

	#region Properties
	// Runtime
	public static bool Visible
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("visible").AsBool();
			return false;
		}
		set => GetConsole()?.Set("visible", value);
	}

	// Configuration
	public static string WindowTitle
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("window_title").AsString();
			return ProjectSettings.GetSetting("dev_console/configuration/window_title", "CONSOLE").AsString();
		}
		set => GetConsole()?.Set("window_title", value);
	}

	public static bool UseDefaultCommands
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("use_default_commands").AsBool();
			return ProjectSettings.GetSetting("dev_console/configuration/use_default_commands", true).AsBool();
		}
		set => GetConsole()?.Set("use_default_commands", value);
	}

	public static bool UseCommandHistory
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("use_command_history").AsBool();
			return ProjectSettings.GetSetting("dev_console/configuration/use_command_history", true).AsBool();
		}
		set => GetConsole()?.Set("use_command_history", value);
	}

	public static bool ViewDefaultCommands
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("view_default_commands").AsBool();
			return ProjectSettings.GetSetting("dev_console/configuration/view_default_commands", true).AsBool();
		}
		set => GetConsole()?.Set("view_default_commands", value);
	}

	public static bool KeepSizeAfterClosing
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("keep_size_after_closing").AsBool();
			return ProjectSettings.GetSetting("dev_console/configuration/keep_size_after_closing", false).AsBool();
		}
		set => GetConsole()?.Set("keep_size_after_closing", value);
	}

	public static bool KeepPositionAfterClosing
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("keep_position_after_closing").AsBool();
			return ProjectSettings.GetSetting("dev_console/configuration/keep_position_after_closing", false).AsBool();
		}
		set => GetConsole()?.Set("keep_position_after_closing", value);
	}

	public static bool KeepTopmost
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("keep_topmost").AsBool();
			return ProjectSettings.GetSetting("dev_console/configuration/keep_topmost", true).AsBool();
		}
		set => GetConsole()?.Set("keep_topmost", value);
	}

	public static ToggleKey ToggleKeybind
	{
		get
		{
			var console = GetConsole();
			if (console != null) return (ToggleKey)console.Get("toggle_keybind").AsInt32();
			return (ToggleKey)ProjectSettings.GetSetting("dev_console/configuration/toggle_keybind", (int)ToggleKey.QuoteLeft).AsInt32();
		}
		set => GetConsole()?.Set("toggle_keybind", (int)value);
	}

	public static bool CloseOnEscape
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("close_on_escape").AsBool();
			return ProjectSettings.GetSetting("dev_console/configuration/close_on_escape", true).AsBool();
		}
		set => GetConsole()?.Set("close_on_escape", value);
	}

	public static bool CommandAutocomplete
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("command_autocomplete").AsBool();
			return ProjectSettings.GetSetting("dev_console/configuration/command_autocomplete", true).AsBool();
		}
		set => GetConsole()?.Set("command_autocomplete", value);
	}

	// Theme
	public static float Alpha
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("alpha").AsSingle();
			return ProjectSettings.GetSetting("dev_console/theme/console_transparency", 0.9).AsSingle();
		}
		set => GetConsole()?.Set("alpha", value);
	}

	public static Color HeaderBackground
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("header_background").AsColor();
			return ProjectSettings.GetSetting("dev_console/theme/header_background", new Color(0.204f, 0.204f, 0.204f, 1.0f)).AsColor();
		}
		set => GetConsole()?.Set("header_background", value);
	}

	public static Color OutputBackground
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("output_background").AsColor();
			return ProjectSettings.GetSetting("dev_console/theme/output_background", new Color(0.137f, 0.137f, 0.137f, 1.0f)).AsColor();
		}
		set => GetConsole()?.Set("output_background", value);
	}

	public static Color InputBackground
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("input_background").AsColor();
			return ProjectSettings.GetSetting("dev_console/theme/input_background", new Color(0.114f, 0.114f, 0.114f, 1.0f)).AsColor();
		}
		set => GetConsole()?.Set("input_background", value);
	}

	public static int CornerRadius
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("corner_radius").AsInt32();
			return ProjectSettings.GetSetting("dev_console/theme/corner_radius", 0).AsInt32();
		}
		set => GetConsole()?.Set("corner_radius", value);
	}

	public static Color PrimaryText
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("primary_text").AsColor();
			return ProjectSettings.GetSetting("dev_console/theme/primary_text", new Color(1f, 1f, 1f, 1f)).AsColor();
		}
		set => GetConsole()?.Set("primary_text", value);
	}

	public static Color SecondaryText
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("secondary_text").AsColor();
			return ProjectSettings.GetSetting("dev_console/theme/secondary_text", new Color(0.745f, 0.745f, 0.745f, 1f)).AsColor();
		}
		set => GetConsole()?.Set("secondary_text", value);
	}

	public static Color WarningText
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("warning_text").AsColor();
			return ProjectSettings.GetSetting("dev_console/theme/warning_text", new Color(1f, 0.647f, 0f, 1f)).AsColor();
		}
		set => GetConsole()?.Set("warning_text", value);
	}

	public static Color ErrorText
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("error_text").AsColor();
			return ProjectSettings.GetSetting("dev_console/theme/error_text", new Color(1f, 0f, 0f, 1f)).AsColor();
		}
		set => GetConsole()?.Set("error_text", value);
	}

	public static Color SignalText
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("signal_text").AsColor();
			return ProjectSettings.GetSetting("dev_console/theme/signal_text", new Color(0f, 1f, 1f, 1f)).AsColor();
		}
		set => GetConsole()?.Set("signal_text", value);
	}

	public static Color SelectionHighlight
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("selection_highlight").AsColor();
			return ProjectSettings.GetSetting("dev_console/theme/selection_highlight", new Color(0.204f, 0.204f, 0.204f, 0.878f)).AsColor();
		}
		set => GetConsole()?.Set("selection_highlight", value);
	}

	public static int ScrollbarGrabberCornerRadius
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("scrollbar_grabber_corner_radius").AsInt32();
			return ProjectSettings.GetSetting("dev_console/theme/scrollbar_grabber_corner_radius", 0).AsInt32();
		}
		set => GetConsole()?.Set("scrollbar_grabber_corner_radius", value);
	}

	public static Color ScrollbarBackground
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("scrollbar_background").AsColor();
			return ProjectSettings.GetSetting("dev_console/theme/scrollbar_background", new Color(0f, 0f, 0f, 0.1f)).AsColor();
		}
		set => GetConsole()?.Set("scrollbar_background", value);
	}

	public static Color ScrollbarGrabberNormal
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("scrollbar_grabber_normal").AsColor();
			return ProjectSettings.GetSetting("dev_console/theme/scrollbar_grabber_normal", new Color(0.4f, 0.4f, 0.4f, 0.6f)).AsColor();
		}
		set => GetConsole()?.Set("scrollbar_grabber_normal", value);
	}

	public static Color ScrollbarGrabberHover
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("scrollbar_grabber_hover").AsColor();
			return ProjectSettings.GetSetting("dev_console/theme/scrollbar_grabber_hover", new Color(0.4f, 0.4f, 0.4f, 0.8f)).AsColor();
		}
		set => GetConsole()?.Set("scrollbar_grabber_hover", value);
	}

	public static int LineSpacing
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("line_spacing").AsInt32();
			return ProjectSettings.GetSetting("dev_console/theme/line_spacing", 2).AsInt32();
		}
		set => GetConsole()?.Set("line_spacing", value);
	}

	public static int CharacterSpacing
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("character_spacing").AsInt32();
			return ProjectSettings.GetSetting("dev_console/theme/character_spacing", 0).AsInt32();
		}
		set => GetConsole()?.Set("character_spacing", value);
	}

	public static Color ResizeAnchorColor
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("resize_anchor_color").AsColor();
			return ProjectSettings.GetSetting("dev_console/theme/resize_anchor_color", new Color(0.8f, 0.8f, 0.8f, 1.0f)).AsColor();
		}
		set => GetConsole()?.Set("resize_anchor_color", value);
	}

	public static string CustomFont
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("custom_font").AsString();
			return ProjectSettings.GetSetting("dev_console/theme/custom_font", "").AsString();
		}
		set => GetConsole()?.Set("custom_font", value);
	}

	public static int FontSize
	{
		get
		{
			var console = GetConsole();
			if (console != null) return console.Get("font_size").AsInt32();
			return ProjectSettings.GetSetting("dev_console/theme/font_size", 14).AsInt32();
		}
		set => GetConsole()?.Set("font_size", value);
	}
	#endregion
}