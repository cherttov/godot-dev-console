# Godot Developer Console #
An in-game developer console addon for Godot.

> **Note:** All of the documentation below is written based on the newest [Release](https://github.com/cherttov/godot-dev-console/releases/latest)

## Installation ##
1. Download the [latest release](https://github.com/cherttov/godot-dev-console/releases/latest) from the repository.
2. Extract the `addons/dev-console` folder into your Godot project's `addons` directory.
3. Enable the plugin in your Project Settings and restart the Godot Engine.

## Configuration & Customization ##
After installation turn `OFF` and `ON` the plugin, this ensures the configuration settings load properly.
> **Note:** Before updating or deleting the asset, turn it `OFF` in the **ProjectSettings > Plugins**

By opening the `ProjectSettings` **(Project > Project Settings > General)** and scrolling down you can find the `DevConsole/Configuration` and `DevConsole/Theme` tabs.  

There will be the following parameters:
|Parameter                        |Value Type           |
|---------------------------------|---------------------|
|`Window Title`                   | String              |
|`Use Default Commands`           | Boolean             |
|`View Default Commands`          | Boolean             |
|`Use Command History`            | Boolean             |
|`Keep Size After Closing`        | Boolean             |
|`Keep Position After Closing`    | Boolean             |
|`Keep Topmost`                   | Boolean             |
|`Debug Only`                     | Boolean             |
|`Toggle Keybind`                 | Integer *(Enum)*    |
|`Close on Escape`                | Boolean             |
|`Command Autocomplete`           | Boolean             |
|-                                |-                    |
|`Console Transparency`           | Float *(0.5 to 1.0)*|
|`Header Background`              | Color               |
|`Output Background`              | Color               |
|`Input Background`               | Color               |
|`Corner Radius`                  | Int *(0 to 6)*      |
|`Primary Text`                   | Color               |
|`Secondary Text`                 | Color               |
|`Warning Text`                   | Color               |
|`Error Text`                     | Color               |
|`Signal Text`                    | Color               |
|`Selection Highlight`            | Color               |
|`Scrollbar Grabber Corner Radius`| Int *(0 to 6)*      |
|`Scrollbar Background`           | Color               |
|`Scrollbar Grabber Normal`       | Color               |
|`Scrollbar Grabber Hover`        | Color               |
|`Line Spacing`					  | Int *(0 to 8)*      |
|`Character Spacing`			  | Int *(-2 to 4)*     |
|`Resize Anchor Color`			  | Color               |
|`Custom Font`					  | String *(FilePath)* |
|`Font Size`					  | Int *(8 to 16)*     |

> **Note:** To reset the settings just turn `OFF` and `ON` the plugin

By default the keybind for opening/closing the console is `KEY_QUOTELEFT`.

## Usage (GDScript) ##
Do not use the `DevConsoleInternal` class, instead use the `DevConsole` singleton as shown below

### Adding commands ###
**IMPORTANT:** All the parameters passed into a command must be [strings](https://docs.godotengine.org/en/stable/classes/class_string.html).  
If you need other types, you must parse them manually inside your function (e.g. `int(amount)`)

In order to use, add commands with reference to a corresponding function in `_ready` function like this:
```gdscript
func _ready() -> void:
  # Register the command "print" to call the _print function
  DevConsole.add_command("print", _print);

  # Register the command "hi" that calls _say_hi function with a description "Prints hi into console"
  DevConsole.add_command("hi", _say_hi, "Prints hi into console");

# Print function that takes any amount of String and returns them
func _print(first_word: String, ...others) -> String:
  var output: String = first_word;
  for word in others:
    output += " " + word;
  return output;

# Function with no arguments that returns "Hi"
func _say_hi() -> String:
	return "Hi";
```
> **Note:** By returning a string you pass an output to the console, which will be displayed in it.  
(Anything other than String will be converted to String)

### Adding descriptions ###
Add a description for a command like this:
```gdscript
func _ready() -> void:
  # Either add a description by passing it as the 3rd argument into "DevConsole.add_command()" function
  DevConsole.add_command("test", _test, "Test command.");

  # Or add it later using the "DevConsole.add_description()" function
  DevConsole.add_description("test", "Test command.");

func _test() -> void:
	return;
```

### Adding aliases ###
Add an alias for a command like this:
```gdscript
func _ready() -> void:
  DevConsole.add_command("test", _test);

  # Add an alias "test_alias" for a command "test"
  DevConsole.add_alias("test_alias", "test");

func _test() -> void:
	return;
```
> **Note:** Aliases are not autocompleted or shown in the `help` command output.

### Adding signals ###
Add a signal for console to listen to like this:
```gdscript
# Declare signal that emits a String
signal test(text: String);

func _ready() -> void:
  # Register the signal named "test" that passes the signal 'test' as the second parameter
  DevConsole.add_signal("test", test);

# Let's emit the signal on 'ESC' clicked
func _input(event: InputEvent) -> void:
  if event.is_action_pressed("ui_cancel"):
    emit_signal("test", "Hello World!");
```
> **Note:** If a signal has parameters (like in the example), they are shown as a regular output in the OutputBox once the signal is emitted.

### Using lambdas ###
Here is my personal example of how to use lambdas with `DevConsole`
- Documentation regarding Godot/GDScript [Lambdas](https://docs.godotengine.org/en/latest/tutorials/scripting/gdscript/gdscript_basics.html#lambda-functions)
```gdscript
DevConsole.add_command("sync_stats", func() -> String:
  return "RPCs sent: %d, Last size: %d bytes" % [
    network_manager.sync_manager.rpc_count,
    network_manager.sync_manager.last_rpc_size
  ];
);
```
> **Note:** While passing parameters to a lambda function, you must pass everything as a **String** (e.g. `str(id)` where `id: int`)

### Functions documentation ###
```gdscript
# Adders
DevConsole.add_command(command_name: String, callback: Callable, description: String = "") -> void;
DevConsole.add_description(command_name: String, description: String) -> void;
DevConsole.add_alias(alias: String, command_name: String) -> void;
DevConsole.add_signal(signal_name: String, target_signal: Signal) -> void;

# Deleters
DevConsole.delete_command(command_name: String) -> void;
DevConsole.delete_description(command_name: String) -> void;
DevConsole.delete_alias(alias: String) -> void;
DevConsole.delete_signal(signal_name: String) -> void;

# Getters
DevConsole.has_command(command_name: String) -> bool;
DevConsole.has_description(command_name: String) -> bool;
DevConsole.has_alias(alias: String) -> bool;
DevConsole.has_signal_connected(signal_name: String) -> bool;

DevConsole.get_commands() -> Dictionary[String, Callable]; # => {"command_name": Callable}
DevConsole.get_descriptions() -> Dictionary[String, String]; # => {"command_name": "description"}
DevConsole.get_aliases() -> Dictionary[String, String]; # => {"alias": "command_name"}
DevConsole.get_signals() -> Dictionary[String, Variant]; # { "signal_name": { "signal": Signal, "callback": Callable } }

# Other
DevConsole.print_line(text: String) -> void; # Outputs "primary" colored text to console
DevConsole.print_warning(text: String) -> void; # Outputs "warning" colored text to console
DevConsole.print_error(text: String) -> void; # Outputs "error" colored text to console

DevConsole.clear_output() -> void; # Clears the console
```
> **Note:** `has_*/get_*` functions return false/empty_dictionary if ran before the console is ready (e.g. running `add_*` and `has_*` in `_ready()` function)

### Properties ###
```gdscript
DevConsole.visible # bool

DevConsole.window_title # String (default: "CONSOLE")
DevConsole.use_default_commands # bool (default: true)
DevConsole.use_command_history # bool (default: true)
DevConsole.view_default_commands # bool (default: true)
DevConsole.keep_size_after_closing # bool (default: false)
DevConsole.keep_position_after_closing # bool (default: false)
DevConsole.keep_topmost # bool (default: true)
DevConsole.toggle_keybind # int/Enum<DevConsole.ToggleKey> (default: DevConsole.ToggleKey.QUOTE_LEFT) ...available: QUOTE_LEFT, F1 to F5
DevConsole.close_on_escape # bool (default: true)
DevConsole.command_autocomplete # bool (default: true)

DevConsole.alpha # float (default: 0.9, clamped(0.5, 1.0))
DevConsole.header_background # Color (default: Color(0.204, 0.204, 0.204, 1.0))
DevConsole.output_background # Color (default: Color(0.137, 0.137, 0.137, 1.0))
DevConsole.input_background # Color (default: Color(0.114, 0.114, 0.114, 1.0))
DevConsole.corner_radius # int (default: 0, clamped(0, 6))
DevConsole.primary_text # Color (default: Color(1.0, 1.0, 1.0, 1.0))
DevConsole.secondary_text # Color (default: Color(0.745, 0.745, 0.745, 1.0))
DevConsole.warning_text # Color (default: Color(1.0, 0.647, 0.0, 1.0))
DevConsole.error_text # Color (default: Color(1.0, 0.0, 0.0, 1.0))
DevConsole.signal_text # Color (default: Color(0.0, 1.0, 1.0, 1.0))
DevConsole.selection_highlight # Color (default: Color(0.204, 0.204, 0.204, 0.878))
DevConsole.scrollbar_grabber_corner_radius # int (default: 0, clamped(0, 6))
DevConsole.scrollbar_background # Color (default: Color(0.0, 0.0, 0.0, 0.1))
DevConsole.scrollbar_grabber_normal # Color (default: Color(0.4, 0.4, 0.4, 0.6))
DevConsole.scrollbar_grabber_hover # Color (default: Color(0.4, 0.4, 0.4, 0.8))
DevConsole.line_spacing # int (default: 2, clamped(0, 8))
DevConsole.character_spacing # int (default: 0, clamped(-2,4))
DevConsole.resize_anchor_color # Color (default: Color(0.8, 0.8, 0.8, 1.0))
DevConsole.custom_font # String (default: "")
DevConsole.font_size # int (default: 14, clamped(8, 16))
```

## Usage (C#) ##
Read the `GDscript` usage first, as this section of **README.md** doesn't go deep into the logic of `DevConsole` methods

### Adding commands ###
- Documentation regarding Godot/C# [Callables](https://docs.godotengine.org/en/stable/classes/class_callable.html#)

```csharp
public partial class Main : Node
{
  public override void _Ready()
  {
    DevConsole.AddCommand("heal", Callable.From<string, string>(Heal));
  }

  // It is recommended to make all parameters a 'string' to avoid unexpected behavior
  private string Heal(string amount)
  {
    int.TryParse(amount, out int parsedAmount);
    return $"Healed player for {parsedAmount} HP!";
  }
}
```
> **Note:** DevConsole doesn't support "...args" (params) in C#

### Adding signals ###
- Documentation regarding Godot/C# [Signals](https://docs.godotengine.org/en/stable/tutorials/scripting/c_sharp/c_sharp_signals.html)

```csharp
public partial class Main : Node
{
  [Signal]
  public delegate void TestSignalEventHandler(string message);
  
  public override void _Ready()
  {
    DevConsole.AddSignal("test_signal", new Signal(this, SignalName.TestSignal));
  }

  public override void _Input(InputEvent @event)
  {
    if (@event.IsActionPressed("ui_accept"))
    {
      EmitSignal(SignalName.TestSignal, "Hello World!");
    }
  }
}
```

### Other functions ###
Almost identical to GDScript functions, but use `PascalCase` instead of `snake_case`

## Default Commands ##
|Command           |Functionality                                                                               |
|------------------|--------------------------------------------------------------------------------------------|
|`help`            | Outputs all registered commands. Ignores default commands based on Console setup           |
|`cls`             | Clears the Console output                                                                  |
|`alpha {float}`   | If no float provided it acts as a getter. If a float value is provided it acts as a setter |
|`quit`            | Exits the game                                                                             |

## Requirements ##
**Language:** GDScript/C#  
**Minimum version:** Godot 4.5.0  
**Maximum version:** Godot 4.x.x  
**Font:** [Cascadia Mono](https://github.com/microsoft/cascadia-code)  
> **Note:** Font is included in the `addons/dev-console/font/` directory

## AI Usage ##
AI was used to refactor the code, improve overall code structure and test edge cases.

## License ##
Distributed under the MIT License. See [LICENSE](https://github.com/cherttov/godot-dev-console/blob/main/LICENSE) for more information.

## Example output ##
<img width="960" height="540" alt="example_1" src="https://github.com/cherttov/godot-dev-console/blob/v1.0.0/examples/example_1.png?raw=true" />   


*Open to suggestions for improvement. For suggestions, issues, or bugs, please use the [Issues](https://github.com/cherttov/godot-dev-console/issues) tab*
