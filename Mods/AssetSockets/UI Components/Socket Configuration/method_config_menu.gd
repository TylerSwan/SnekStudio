extends PanelContainer
class_name MethodConfigMenu

@onready var v_box_container: VBoxContainer = $MarginContainer/VBoxContainer
@onready var method_name: Label = $"MarginContainer/VBoxContainer/Method Name Box/Method Name"
@onready var event_options: OptionButton = $"MarginContainer/VBoxContainer/Trigger Name Box/Event Options"
@onready var keybind_options: OptionButton = $"MarginContainer/VBoxContainer/Keybind Name Box/Keybind Options"

@onready var parameter_edits_fold: FoldableContainer = $"MarginContainer/VBoxContainer/Parameter Edits Title"
@onready var parameter_vbox: VBoxContainer = $"MarginContainer/VBoxContainer/Parameter Edits Title/Parameter Vbox"

# Only Twitch events are implemented right now.
enum events {
	NO_TRIGGER,
	TWITCH_BITS,
	TWITCH_RAID,
	TWITCH_REDEEM,
}

signal entry_modified

var tracked_param_edits: Array

func setup_menu(menu_sets: Dictionary):
	_populate_event_options()
	_populate_keybind_options()
	
	method_name.text = menu_sets["MethodName"]
	event_options.select(menu_sets["EventIDX"])
	for i in keybind_options.item_count:
		if keybind_options.get_item_text(i) == menu_sets["KeybindName"]:
			keybind_options.select(keybind_options.get_item_index(i))
	
	for i in menu_sets["Args"]:
		_generate_parameter_entries(i["name"], i["type"], )

func get_config() -> MethodConfig:
	var config: MethodConfig = MethodConfig.new()
	config.method_name = method_name.text
	config.event_trigger = event_options.selected
	config.keybind_trigger = keybind_options.get_item_text(keybind_options.selected)
	
	for p_edit in tracked_param_edits:
		config.param_values.append(_get_param_edit_value(p_edit))
	
	return config

func _generate_parameter_entries(p_name: String, p_type: int):
	parameter_edits_fold.show()
	
	var param_hbox: HBoxContainer = HBoxContainer.new()
	param_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parameter_vbox.add_child(param_hbox)
	
	var param_label: Label = Label.new()
	param_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	param_label.text = p_name
	param_hbox.add_child(param_label)
	
	match type_string(p_type):
		1: # Variant.Type1 is a bool
			var param_edit: CheckBox = CheckBox.new()
			param_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			param_edit.text = "On"
			param_edit.toggled.connect(entry_modified.emit.unbind(1))
			tracked_param_edits.append(param_edit)
			param_hbox.add_child(param_edit)
		2: # Variant.Type2 is an int
			var sub_hbox: HBoxContainer = HBoxContainer.new()
			sub_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sub_hbox.alignment = BoxContainer.ALIGNMENT_END
			param_hbox.add_child(sub_hbox)
			
			var param_edit: SpinBox = SpinBox.new()
			param_edit.step = 1
			param_edit.value = NAN
			param_edit.value_changed.connect(entry_modified.emit.unbind(1))
			tracked_param_edits.append(param_edit)
			sub_hbox.add_child(param_edit)
		3: # Variant.Type3 is a float
			var sub_hbox: HBoxContainer = HBoxContainer.new()
			sub_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sub_hbox.alignment = BoxContainer.ALIGNMENT_END
			param_hbox.add_child(sub_hbox)
			
			var param_edit: SpinBox = SpinBox.new()
			param_edit.step = .01
			param_edit.value = NAN
			param_edit.value_changed.connect(entry_modified.emit.unbind(1))
			tracked_param_edits.append(param_edit)
			sub_hbox.add_child(param_edit)
		4: # Variant.Type4 is a String
			var param_edit: LineEdit = LineEdit.new()
			param_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			param_edit.size_flags_stretch_ratio = 2.0
			param_edit.text_changed.connect(entry_modified.emit.unbind(1))
			tracked_param_edits.append(param_edit)
			param_hbox.add_child(param_edit)


func _get_param_edit_value(p_edit: Node) -> Variant:
	match p_edit:
		var node when p_edit is LineEdit:
			return node.text
		var node when p_edit is SpinBox:
			return node.value
		var node when p_edit is CheckBox:
			return p_edit.button_pressed
		var node when p_edit is VectorSettingWidget:
			pass
		var array when p_edit is OptionButton:
			pass
		var node when p_edit is ColorPicker:
			pass
	return null

func _populate_event_options():
	event_options.clear()
	
	for event in events:
		event_options.add_item(event, event_options.item_count)

func _populate_keybind_options():
	keybind_options.clear()
	keybind_options.add_item("No Keybind", 0)
	
	for action in InputMap.get_actions():
			if action.begins_with("kb_"):
				# Trim the name so it's more human readable for the user
				var bind_display_name: String = action.trim_prefix("kb_")
				# NOTE - Index here doesn't matter outside of the keybind_options node.
				keybind_options.add_item(bind_display_name, keybind_options.item_count)


func _on_event_options_item_selected(_index: int) -> void:
	entry_modified.emit()


func _on_keybind_options_button_down() -> void:
	_populate_keybind_options()

func _on_keybind_options_item_selected(_index: int) -> void:
	entry_modified.emit()


class MethodConfig:
	var method_name: String
	# Events are internally defined, so indexes are reliable.
	var event_trigger: int 
	# Keybinds are externally defined and user generated, so unreliable. Stash the name
	# so we can find more reliably.
	var keybind_trigger: String 
	# Values are added and parsed in the order they appear in the function line. [br]
	# Ex: spin_fish(reason: String, speed: float, rotations: int) would produce
	# ["Because", 1.23, 4]
	var param_values: Array
