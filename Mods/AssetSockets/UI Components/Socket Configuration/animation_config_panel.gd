extends PanelContainer
class_name AnimConfigPanel

# The name of the animator this UI should control.
@onready var anim_name_display: Label = $"MarginContainer/VBoxContainer/Anim Picker Box/Anim Name Display"
@onready var event_line_edit: LineEdit = $"MarginContainer/VBoxContainer/Event Selector Box2/Event Line Edit"
@onready var autoplay_checkbox: CheckBox = $"MarginContainer/VBoxContainer/Event Selector Box/Autoplay Checkbox"

enum setting_keys {
	ANIM_NAME,
	AUTOPLAY,
	EVENT_NAME,
}
# Used to track which panel config last claimed ownership of the autoplay slot.
var is_newest_autoplay: bool = false 
signal config_changed

## Returns an array of this panels config in [AnimName, Autoplay, EventName] format.
func get_config() -> Dictionary:
	var anim_config: Dictionary = {}
	anim_config[setting_keys.ANIM_NAME] = anim_name_display.text
	
	if is_newest_autoplay:
		anim_config[setting_keys.AUTOPLAY] = true
		is_newest_autoplay = false
	else:
		anim_config[setting_keys.AUTOPLAY] = false
	
	anim_config[setting_keys.EVENT_NAME] = event_line_edit.text
	return anim_config

func _on_event_line_edit_text_changed(_new_text: String) -> void:
	config_changed.emit()

func _on_autoplay_checkbox_toggled(toggled_on: bool) -> void:
	# Setting this value when toggled off wouldn't make sense.
	if toggled_on:
		is_newest_autoplay = true
	config_changed.emit()

## Used to enforce structure over a generic [Dictionary] in parsing configs 
## due to the bucket brigade style settings management this mods UI uses.
class AnimConfig:
	var anim_name: String
	var autoplay: bool
	var event_name: String
