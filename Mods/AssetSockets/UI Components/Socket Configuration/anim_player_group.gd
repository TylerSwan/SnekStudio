extends FoldableContainer
class_name AnimPlayerGroup

const ANIMATION_CONFIG_PANEL = preload("uid://bvsxitalib4b2")
@onready var menu_vbox: VBoxContainer = $"MarginContainer/Menu Vbox"

signal anim_player_changed

enum setting_keys {
	PLAYER_NAME,
	ANIM_EVENT_PAIRS,
	AUTOPLAY,
}

func load_animator_menu(config: Config):
	title = config.animator_name
	
	for anim in config.event_pairs:
		var is_autoplay: bool = false
		var a_name: String = anim
		var e_name: String = config.event_pairs[a_name]
		if config.autoplay_name == a_name:
			is_autoplay = true
		
		_add_animation_panel(a_name, e_name, is_autoplay)

func _add_animation_panel(anim_name: String, event_name: String, autoplay: bool):
	var new_panel: AnimConfigPanel = ANIMATION_CONFIG_PANEL.instantiate()
	menu_vbox.add_child(new_panel)
	new_panel.anim_name_display.text = anim_name
	new_panel.event_line_edit.set_block_signals(true)
	new_panel.event_line_edit.text = event_name
	new_panel.event_line_edit.set_block_signals(false)
	new_panel.autoplay_checkbox.set_pressed_no_signal(autoplay)
	new_panel.config_changed.connect(anim_player_changed.emit)
	new_panel.autoplay_changed.connect(_update_autoplay_ui)

func _get_panel_configs() -> Array[AnimConfigPanel.AnimationConfig]:
	var configs: Array[AnimConfigPanel.AnimationConfig] 
	for child in menu_vbox.get_children():
		configs.append(child.get_config())
	return configs

## Handles toggling the autoplay checkbox on each panel to refelect the change.
func _update_autoplay_ui(new_autoplay: String):
	# Prevents multiple animations from trying to be the autoplay anim.
	for child in menu_vbox.get_children():
		# Surpress signal so no new configs are generated.
		if child.get_config().anim_name == new_autoplay:
			child.autoplay_checkbox.set_pressed_no_signal(true)
		else:
			child.autoplay_checkbox.set_pressed_no_signal(false)

func get_group_config() -> Config:
	var anim_configs: Array[AnimConfigPanel.AnimationConfig] = _get_panel_configs()
	var group_config: Config = Config.new()
	group_config.animator_name = title
	
	for config in anim_configs:
		var a_name: String = config.anim_name
		var e_name: String = config.event_name
		
		group_config.event_pairs[a_name] = e_name
		
		# Set the autoplay target by name.
		if config.autoplay:
			group_config.autoplay_name = a_name
	
	return group_config

class Config:
	var animator_name: String
	var autoplay_name: String
	var event_pairs: Dictionary
