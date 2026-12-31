extends PanelContainer
class_name AnimConfigPanel

const VARIANT_EDITOR = preload("uid://qox3ku544fs")

# The name of the animator this UI should control.
@onready var anim_name_display: Label = $"MarginContainer/VBoxContainer/Anim Picker Box/Anim Name Display"
@onready var event_line_edit: LineEdit = $"MarginContainer/VBoxContainer/Event Selector Box2/Event Line Edit"
@onready var autoplay_checkbox: CheckBox = $"MarginContainer/VBoxContainer/Event Selector Box/Autoplay Checkbox"

enum setting_keys {
	ANIM_NAME,
	AUTOPLAY,
	EVENT_NAME,
}
signal config_changed
# Emits the name of the new autoplay selection. [AnimPlayerGroup] catches this signal
# and toggles all of the autoplay selections in response.
signal autoplay_changed(name: String)

func _ready() -> void:
	var TITS

## Returns an [AnimationConfig] Object with the anim_name, event_name, and autoplay bool.
func get_config() -> AnimationConfig:
	var anim_config: AnimationConfig = AnimationConfig.new()
	anim_config.anim_name = anim_name_display.text
	anim_config.event_name = event_line_edit.text
	anim_config.autoplay = autoplay_checkbox.button_pressed
	
	return anim_config

func _on_event_line_edit_text_changed(_new_text: String) -> void:
	config_changed.emit()

func _on_autoplay_checkbox_toggled(toggled_on: bool) -> void:
	# Setting this value when toggled off wouldn't make sense.
	if toggled_on:
		autoplay_changed.emit(anim_name_display.text)
	config_changed.emit()

## Contians the configuration data for a single animation. Used to simplify
## tracking what data lives where compared to a generic dictionary.
class AnimationConfig:
	var anim_name: String
	var event_name: String
	var autoplay: bool
