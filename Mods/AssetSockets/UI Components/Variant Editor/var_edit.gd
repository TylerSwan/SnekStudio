extends PanelContainer
class_name VarEdit
## A dynamic variable editor to display to the user at runtime.
## Changes itself to match the type requested by the calling code.

#region Node References
@onready var field_name: Label = $"MarginContainer/VBoxContainer/Var Edit Box/Field name Vbox/Field Name"
@onready var reset_button: Button = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Reset Button"
@onready var line_edit: LineEdit = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/LineEdit"
@onready var int_spinbox: SpinBox = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Int Spinbox"
@onready var float_spinbox: SpinBox = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Float Spinbox"
@onready var color_picker: ColorPickerButton = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/ColorPicker"
@onready var option_button: OptionButton = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/OptionButton"
@onready var file_picker_button: Button = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/File Picker Button"

@onready var checkbox_panel_container: PanelContainer = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Checkbox Panel Container"
@onready var check_box: CheckBox = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Checkbox Panel Container/CheckBox"

@onready var vector_box: HBoxContainer = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Vector Box"
@onready var x_panel: PanelContainer = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Vector Box/X Panel"
@onready var x_spinbox: SpinBox = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Vector Box/X Panel/X Hbox/X Spinbox"
@onready var y_panel: PanelContainer = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Vector Box/Y Panel"
@onready var y_spinbox: SpinBox = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Vector Box/Y Panel/Y Hbox/Y Spinbox"
@onready var z_panel: PanelContainer = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Vector Box/Z Panel"
@onready var z_spinbox: SpinBox = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Vector Box/Z Panel/Z Hbox/Z Spinbox"
@onready var w_panel: PanelContainer = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Vector Box/W Panel"
@onready var w_spinbox: SpinBox = $"MarginContainer/VBoxContainer/Var Edit Box/Type Edits/Edit Fields Hbox/Vector Box/W Panel/W Hbox/W Spinbox"

# Prevents rapid updates while the user is actively changing their input such as
# when typing in a line_edit, spinning a SpinBox, etc.
@onready var update_timer: Timer = $"Update Timer"
#endregion

enum edit_type {
	STRING,
	INT,
	FLOAT,
	BOOL,
	VECTOR2,
	VECTOR3,
	VECTOR4,
	COLOR,
	OPTION_BUTTON,
	FILE_PICKER_BUTTON,
}

# Stored copy of the "type" variable passed to setup_var_editor().
var _field_type: edit_type

# Copies whatever value this VarEditor spawns with. Pressing the reset button
# will re-apply this value.
var reset_bucket: Variant

# Whenever the user makes a change to the VarEditor value, it will be cached
# here for easy retrieval.
var current_value: Variant
signal value_changed

# How long to run the delay_timer for before triggering a setting update.
const DELAY_TIME: float = .5

## Takes a [enum VarEdit.edit_type] to define which input method to expose to the user.
## [param default_value] will be auto filled into that input methods field.
## If no [param line_name] is passed, a default one will be generated as the label for this 
## [VarEdit]. If [param title] is set, the variant will spawn with a title label
## on top. If not, the title will be hidden. Useful for standalone edits.
## [br][br]
## [enum edit_type.STRING], gets you get a [LineEdit]. [br][br]
## [enum edit_type.INT], gets you get a [SpinBox] with step value 1. [br][br]
## [enum edit_type.FLOAT], gets you get a [SpinBox] with step value .01. [br][br]
## [enum edit_type.BOOL], gets you get a [CheckBox]. [br][br]
## [enum edit_type.VECTOR2], [enum edit_type.VECTOR3], or [enum edit_type.VECTOR4], 
## gets you get the appropriate [SpinBox]'s with step value .01. [br][br]
## [enum edit_type.OPTION_BUTTON], gets you an [OptionButton]. 
## Pass an [Array][[String]] for each item. [br][br]
## [enum edit_type.COLOR], gets you get a [ColorPickerButton]. [br][br]
## [enum edit_type.FILE_PICKER_BUTTON], gets you get a button that opens a 
## system wide [FileDialog]. To filter file types, pass an [Array][[String]] 
## of each extension you wish to include. [br][br]
## WARNING - It is strongly advised to pass a value to line_name to prevent
## naming conflicts, but you can get away with it if there are no duplicate types.
func setup_new_var_edit(type: edit_type, default_value: Variant, line_name: String = ""):
	_field_type = type
	reset_bucket = default_value
	
	if not _validate_default_value():
		queue_free()
		push_error("VarEdit: Passed 'default_value' was not a valid type match
		to the passed edit_type. Null values and invalid edit_types always fail.")
	
	match type:
		edit_type.STRING:
			line_edit.show()
			if line_name == "":
				field_name.text = "Text"
			else:
				field_name.text = line_name
			line_edit.text = default_value
			current_value = default_value
			line_edit.text_changed.connect(_queue_value_update)
		edit_type.INT:
			int_spinbox.show()
			if line_name == "":
				field_name.text = "Whole Number"
			else:
				field_name.text = line_name
			int_spinbox.value = default_value
			current_value = default_value
			int_spinbox.value_changed.connect(_queue_value_update)
		edit_type.FLOAT:
			float_spinbox.show()
			if line_name == "":
				field_name.text = "Decimal Number"
			else:
				field_name.text = line_name
			float_spinbox.value = default_value
			current_value = default_value
			float_spinbox.value_changed.connect(_queue_value_update)
		edit_type.BOOL:
			checkbox_panel_container.show()
			if line_name == "":
				field_name.text = "On/Off"
			else:
				field_name.text = line_name
			check_box.button_pressed = default_value
			current_value = default_value
			check_box.toggled.connect(_queue_value_update)
		edit_type.VECTOR2:
			vector_box.show()
			x_panel.show()
			y_panel.show()
			if line_name == "":
				field_name.text = "Vector 2"
			else:
				field_name.text = line_name
			x_spinbox.value = default_value.x
			y_spinbox.value = default_value.y
			current_value = default_value
			x_spinbox.value_changed.connect(_queue_value_update)
			y_spinbox.value_changed.connect(_queue_value_update)
		edit_type.VECTOR3:
			vector_box.show()
			x_panel.show()
			y_panel.show()
			z_panel.show()
			if line_name == "":
				field_name.text = "Vector3"
			else:
				field_name.text = line_name
			x_spinbox.value = default_value.x
			y_spinbox.value = default_value.y
			z_spinbox.value = default_value.z
			current_value = default_value
			x_spinbox.value_changed.connect(_queue_value_update)
			y_spinbox.value_changed.connect(_queue_value_update)
			z_spinbox.value_changed.connect(_queue_value_update)
		edit_type.VECTOR4:
			vector_box.show()
			x_panel.show()
			y_panel.show()
			z_panel.show()
			w_panel.show()
			if line_name == "":
				field_name.text = "Vector4"
			else:
				field_name.text = line_name
			x_spinbox.value = default_value.x
			y_spinbox.value = default_value.y
			z_spinbox.value = default_value.z
			w_spinbox.value = default_value.w
			current_value = default_value
			x_spinbox.value_changed.connect(_queue_value_update)
			y_spinbox.value_changed.connect(_queue_value_update)
			z_spinbox.value_changed.connect(_queue_value_update)
			w_spinbox.value_changed.connect(_queue_value_update)
		edit_type.COLOR:
			color_picker.show()
			if line_name == "":
				field_name.text = "Color Picker"
			else:
				field_name.text = line_name
			color_picker.color = default_value
			current_value = default_value
			color_picker.color_changed.connect(_queue_value_update)
		edit_type.OPTION_BUTTON:
			option_button.show()
			if line_name == "":
				field_name.text = "Options"
			else:
				field_name.text = line_name
			for item in default_value:
				option_button.add_item(item, option_button.item_count)
			option_button.selected = 0
			current_value = option_button.get_item_text(option_button.selected)
			option_button.item_selected.connect(_queue_value_update)
		edit_type.FILE_PICKER_BUTTON:
			file_picker_button.show()
			if line_name == "":
				field_name.text = "File Picker"
			else:
				field_name.text = line_name
			current_value = default_value
			file_picker_button.button_up.connect(_open_file_dialog)
	
	_free_unused_edits()

## Rebuilds the [VarEdit] from a saved settings dictionary.
func load_saved_var_edit(setts: Dictionary):
	setup_new_var_edit(setts["Type"], setts["Value"], setts["FieldName"])

## Reduce the weight of having such a complex UI piece.
func _free_unused_edits():
	if _field_type != edit_type.STRING:
		line_edit.queue_free()
	if _field_type != edit_type.INT:
		int_spinbox.queue_free()
	if _field_type != edit_type.FLOAT:
		float_spinbox.queue_free()
	if _field_type != edit_type.BOOL:
		checkbox_panel_container.queue_free()
	if _field_type != edit_type.OPTION_BUTTON:
		option_button.queue_free()
	if _field_type != edit_type.COLOR:
		color_picker.queue_free()
	if _field_type != edit_type.FILE_PICKER_BUTTON:
		file_picker_button.queue_free()
	
	# If the _field type is any vector type, leave the vector edit alone.
	match _field_type:
		edit_type.VECTOR2:
			pass
		edit_type.VECTOR3:
			pass
		edit_type.VECTOR4:
			pass
		_:
			vector_box.queue_free()

func _open_file_dialog():
	var fd: FileDialog = FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	
	var filters: Array = reset_bucket as Array
	for filter in filters:
		fd.add_filter(filter)
	
	fd.file_selected.connect(
		func(path: String): 
			file_picker_button.text = path.get_file().get_basename()
			current_value = path
			fd.queue_free()
			_queue_value_update(path)
			)
	add_child(fd)
	fd.popup_centered()

func _validate_default_value() -> bool:
	match _field_type:
		edit_type.STRING:
			return reset_bucket is String
		edit_type.INT:
			return reset_bucket is int
		edit_type.FLOAT:
			return reset_bucket is float
		edit_type.BOOL:
			return reset_bucket is bool
		edit_type.VECTOR2:
			return reset_bucket is Vector2
		edit_type.VECTOR3:
			return reset_bucket is Vector3
		edit_type.VECTOR4:
			return reset_bucket is Vector4
		edit_type.COLOR:
			return reset_bucket is Color
		edit_type.OPTION_BUTTON:
			return reset_bucket is Array[String]
		edit_type.FILE_PICKER_BUTTON:
			return reset_bucket is Array[String]
		# If _field_type isn't one of the defined types, then automatically fail
		_:
			return false

func _queue_value_update(value: Variant):
	update_timer.start(DELAY_TIME)
	if not update_timer.timeout.is_connected(_update_value):
		update_timer.timeout.connect(_update_value.bind(value))
	
	reset_button.show()

## Do not call this directly,call "_queue_value_update()" instead.
func _update_value(value: Variant):
	# Vectors have variadic data retrieval.
	match _field_type:
		edit_type.VECTOR2:
			var vec2: Vector2 = Vector2.ZERO
			vec2.x = x_spinbox.value
			vec2.y = y_spinbox.value
			current_value = vec2
		edit_type.VECTOR3:
			var vec3: Vector3 = Vector3.ZERO
			vec3.x = x_spinbox.value
			vec3.y = y_spinbox.value
			vec3.z = z_spinbox.value
			current_value = vec3
		edit_type.VECTOR4:
			var vec4: Vector4 = Vector4.ZERO
			vec4.x = x_spinbox.value
			vec4.y = y_spinbox.value
			vec4.z = z_spinbox.value
			vec4.w = w_spinbox.value
			current_value = vec4
		# Option buttons have special value handling
		edit_type.OPTION_BUTTON:
			var option_entry: Array
			option_entry.append(option_button.get_item_text(value))
			option_entry.append(value)
			current_value = option_entry
		_:
			current_value = value
	
	if current_value == reset_bucket:
		reset_button.hide()
	
	value_changed.emit()

## Returns a Dictionary with:
## {"Type": VarEdit.edit_type, "FieldName": "name", "Value": Variant} [br][br]
## [enum edit_type.OPTION_BUTTON], returns an array with entries: 
## ["ItemName", item_idx]. [br]
## All other types return a single value.
func get_data() -> Variant:
	var data: Dictionary = {
			field_name.text: {"Value": current_value, "Type": _field_type, }}
	if _field_type == edit_type.OPTION_BUTTON:
		var option_array: Array = [
			option_button.get_item_text(option_button.selected), 
			option_button.selected
		]
		data[field_name.text]["Value"] = option_array
		return data
	else:
		data[field_name.text]["Value"] = current_value
		return data

func _on_reset_button_button_up() -> void:
	match _field_type:
		edit_type.STRING:
			line_edit.text = reset_bucket
		edit_type.INT:
			int_spinbox.value = reset_bucket
		edit_type.FLOAT:
			float_spinbox.value = reset_bucket
		edit_type.BOOL:
			check_box.button_pressed = reset_bucket
		edit_type.VECTOR2:
			x_spinbox.value = reset_bucket.x
			y_spinbox.value = reset_bucket.y
		edit_type.VECTOR3:
			x_spinbox.value = reset_bucket.x
			y_spinbox.value = reset_bucket.y
			z_spinbox.value = reset_bucket.z
		edit_type.VECTOR4:
			x_spinbox.value = reset_bucket.x
			y_spinbox.value = reset_bucket.y
			z_spinbox.value = reset_bucket.z
			w_spinbox.value = reset_bucket.w
		edit_type.COLOR:
			color_picker.color = reset_bucket
		edit_type.OPTION_BUTTON:
			option_button.set_block_signals(true)
			option_button.clear()
			option_button.add_item("No Selection", 0)
			for item in reset_bucket:
				option_button.add_item(item, option_button.item_count)
			option_button.set_block_signals(false)
			option_button.select(0)
		edit_type.FILE_PICKER_BUTTON:
			file_picker_button.text = "File Picker"
			current_value = null
	
	reset_button.hide()
