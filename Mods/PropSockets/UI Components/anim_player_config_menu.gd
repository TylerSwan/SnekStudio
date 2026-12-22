extends FoldableContainer
class_name AnimPlayerConfigMenu

const ANIMATION_CONFIG_PANEL = preload("uid://bvsxitalib4b2")
@onready var menu_vbox: VBoxContainer = $"MarginContainer/Menu Vbox"

var anim_player_dict: Dictionary
signal anim_player_changed

func setup_animator_menu(animator: Dictionary):
	anim_player_dict = animator
	title = anim_player_dict["Name"]
	
	for anim_name in anim_player_dict["AnimEventPairs"]:
		var is_autoplay: bool = false
		var a_name: String = anim_name
		var e_name: String = anim_player_dict["AnimEventPairs"][anim_name]
		if anim_player_dict["Autoplay"] == a_name:
			is_autoplay = true
		
		_add_animation_panel(a_name, e_name, is_autoplay)

func _add_animation_panel(anim_name: String, event_name: String, autoplay: bool):
	var new_panel: AnimConfigPanel = ANIMATION_CONFIG_PANEL.instantiate()
	menu_vbox.add_child(new_panel)
	new_panel.anim_name_display.text = anim_name
	new_panel.event_line_edit.text = event_name
	new_panel.autoplay_checkbox.set_pressed_no_signal(autoplay)
	new_panel.config_changed.connect(_process_config_change)

func _process_config_change():
	var current_configs: Array[AnimConfigPanel.AnimConfig] = _get_panel_configs()
	_clean_up_ui(current_configs)
	_update_animator_dict(current_configs)

func _get_panel_configs() -> Array[AnimConfigPanel.AnimConfig]:
	var configs: Array[AnimConfigPanel.AnimConfig] 
	
	for child in menu_vbox.get_children():
		var panel: AnimConfigPanel = child as AnimConfigPanel
		configs.append(panel.get_config())
	
	return configs

func _clean_up_ui(current_configs: Array[AnimConfigPanel.AnimConfig]):
	# Cache settings before resetting every panels autoplay checkbox.
	# This prevents multiple animations from trying to autoplay and cleans
	# up the UI.
	for child in menu_vbox.get_children():
		var panel: AnimConfigPanel = child as AnimConfigPanel
		current_configs.append(panel.get_config())
		# Surpress signal so no new configs are generated.
		panel.autoplay_checkbox.set_pressed_no_signal(false)
	
	for i in menu_vbox.get_child_count():
		var panel: AnimConfigPanel = menu_vbox.get_child(i) as AnimConfigPanel
		for config in current_configs:
			if config.anim_name == panel.anim_name_display.text:
				panel.autoplay_checkbox.set_pressed_no_signal(config.autoplay)
				break

func _update_animator_dict(current_configs: Array[AnimConfigPanel.AnimConfig]):
	for a_name in anim_player_dict["AnimEventPairs"].keys():
		for config in current_configs:
			if a_name == config.anim_name:
				# Anim names cannot change through this interface, only the event names.
				anim_player_dict["AnimEventPairs"][a_name] =  config.event_name
				
				if config.autoplay:
					anim_player_dict["Autoplay"] = a_name
	
	# Signals [SocketEntry] to gather updated configuration info.
	anim_player_changed.emit()
