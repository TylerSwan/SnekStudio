extends PanelContainer
class_name VariantEditor
## A dynamic variable editor to display to the user at runtime.
## Changes itself to match the type requested by the calling code.

@onready var field_name: Label = $"MarginContainer/VBoxContainer/String Edit/VBoxContainer/Field Name"
@onready var reset_button: Button = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Reset Button"
@onready var line_edit: LineEdit = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/LineEdit"
@onready var int_spinbox: SpinBox = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Int Spinbox"
@onready var float_spinbox: SpinBox = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Float Spinbox"
@onready var color_picker: ColorPickerButton = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/ColorPicker"
@onready var option_button: OptionButton = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/OptionButton"

@onready var checkbox_panel_container: PanelContainer = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Checkbox Panel Container"
@onready var check_box: CheckBox = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Checkbox Panel Container/CheckBox"

@onready var vector_box: HBoxContainer = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Vector Box"
@onready var x_panel: PanelContainer = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Vector Box/X Panel"
@onready var x_spinbox: SpinBox = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Vector Box/X Panel/X Hbox/X Spinbox"
@onready var y_panel: PanelContainer = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Vector Box/Y Panel"
@onready var y_spinbox: SpinBox = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Vector Box/Y Panel/Y Hbox/Y Spinbox"
@onready var z_panel: PanelContainer = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Vector Box/Z Panel"
@onready var z_spinbox: SpinBox = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Vector Box/Z Panel/Z Hbox/Z Spinbox"
@onready var a_panel: PanelContainer = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Vector Box/A Panel"
@onready var a_spinbox: SpinBox = $"MarginContainer/VBoxContainer/String Edit/Type Edits/HBoxContainer/Vector Box/A Panel/A Hbox/A Spinbox"

# Stored copy of the "type" variable passed to setup_var_editor().
var _field_type: Variant.Type

# Copies whatever value this VariantEditor spawns with. Pressing the reset button
# will re-apply this value.
var reset_bucket: Variant

# Whenever the user makes a change to the VariantEditor value, it will be cached
# here for easy retrieval.
var current_value: Variant
signal value_changed

## Takes a Variant.Type to define which input method to expose to the user.
## If default_value is set, it will be auto filled into that input methods field.
## If no line_name is passed, a default one will be generated as the label for this 
## [VariantEditor].
## [br][br]
## If type is [String], you get a [LineEdit]. [br][br]
## If type is [int], you get a [Spinbox] with step value 1. [br][br]
## If type is [float], you get a [Spinbox] with step value .01. [br][br]
## If type is [bool], you get a [Checkbox]. [br][br]
## If type is [Vector2], [Vector3], or [Vector4], you get the appropriate [Spinbox]'s
## with step value .01. [br][br]
## If type is [Array][[String]], you get an [OptionButton]. [br][br]
## If type is [Color], you get a [ColorPickerButton]. [br][br]
## WARNING - It is strongly advised to pass a value to line_name to prevent
## naming conflicts, but you can get away with it if there are no duplicate types.
func setup_var_editor(type: Variant.Type, default_value: Variant = null, line_name: String = ""):
	# Validate data from call.
	if typeof(default_value) != type:
		push_error("VariantEditor: default_value type did not match the expected type." )
		queue_free()
		return
	
	_field_type = type
	reset_bucket = default_value
	
	match type:
		TYPE_STRING:
			line_edit.show()
			if line_name == "":
				field_name.text = "Text"
			else:
				field_name.text = line_name
			line_edit.text = default_value
			line_edit.text_changed.connect(_update_value)
		TYPE_INT:
			int_spinbox.show()
			if line_name == "":
				field_name.text = "Whole Number"
			else:
				field_name.text = line_name
			int_spinbox.value = default_value
			int_spinbox.value_changed.connect(_update_value)
		TYPE_FLOAT:
			float_spinbox.show()
			if line_name == "":
				field_name.text = "Decimal Number"
			else:
				field_name.text = line_name
			float_spinbox.value = default_value
			float_spinbox.value_changed.connect(_update_value)
		TYPE_BOOL:
			checkbox_panel_container.show()
			if line_name == "":
				field_name.text = "On/Off"
			else:
				field_name.text = line_name
			check_box.button_pressed = default_value
			check_box.toggled.connect(_update_value)
		TYPE_VECTOR2:
			vector_box.show()
			x_panel.show()
			y_panel.show()
			if line_name == "":
				field_name.text = "Vector 2"
			else:
				field_name.text = line_name
			x_spinbox.value = default_value.x
			y_spinbox.value = default_value.y
			x_spinbox.value_changed.connect(_update_value)
			y_spinbox.value_changed.connect(_update_value)
		TYPE_VECTOR3:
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
			x_spinbox.value_changed.connect(_update_value)
			y_spinbox.value_changed.connect(_update_value)
			z_spinbox.value_changed.connect(_update_value)
		TYPE_VECTOR4:
			vector_box.show()
			x_panel.show()
			y_panel.show()
			z_panel.show()
			a_panel.show()
			if line_name == "":
				field_name.text = "Vector4"
			else:
				field_name.text = line_name
			x_spinbox.value = default_value.x
			y_spinbox.value = default_value.y
			z_spinbox.value = default_value.z
			a_spinbox.value = default_value.w
			x_spinbox.value_changed.connect(_update_value)
			y_spinbox.value_changed.connect(_update_value)
			z_spinbox.value_changed.connect(_update_value)
			a_spinbox.value_changed.connect(_update_value)
		TYPE_COLOR:
			color_picker.show()
			if line_name == "":
				field_name.text = "Color Picker"
			else:
				field_name.text = line_name
			color_picker.color = default_value
			color_picker.color_changed.connect(_update_value)
		TYPE_ARRAY:
			option_button.show()
			if line_name == "":
				field_name.text = "Options"
			else:
				field_name.text = line_name
			option_button.add_item("No Selection", 0)
			for item in default_value.size():
				option_button.add_item(item, option_button.item_count)
			option_button.selected = 0
			option_button.item_selected.connect(_update_value)


func _update_value(variant: Variant):
	# Vectors have variadic data retrieval.
	match _field_type:
		TYPE_VECTOR2:
			var vec2: Vector2 = Vector2.ZERO
			vec2.x = x_spinbox.value
			vec2.y = y_spinbox.value
			current_value = vec2
		TYPE_VECTOR3:
			var vec3: Vector3 = Vector3.ZERO
			vec3.x = x_spinbox.value
			vec3.y = y_spinbox.value
			vec3.z = z_spinbox.value
			current_value = vec3
		TYPE_VECTOR4:
			var vec4: Vector4 = Vector4.ZERO
			vec4.x = x_spinbox.value
			vec4.y = y_spinbox.value
			vec4.z = z_spinbox.value
			vec4.w = a_spinbox.value
			current_value = vec4
		# Option buttons have special value handling
		TYPE_ARRAY:
			var option_entry: Array
			option_entry.append(option_button.get_item_text(variant))
			option_entry.append(variant)
			current_value = option_entry
		_:
			current_value = variant
	
	value_changed.emit()

## Returns a Dictionary with the value of this editor using the field name as the key. 
## The value type matches type passed in setup_var_editor().
## [br][br]
## If the field type is an Array->(OptionButton), the value type will be an array
## with entries. ["ItemName", item_idx(int)].
func get_value() -> Variant:
	var data: Dictionary = {field_name.text: current_value}
	return data

func _on_reset_button_button_up() -> void:
	match _field_type:
		TYPE_STRING:
			line_edit.text = reset_bucket
		TYPE_INT:
			int_spinbox.value = reset_bucket
		TYPE_FLOAT:
			float_spinbox.value = reset_bucket
		TYPE_BOOL:
			check_box.button_pressed = reset_bucket
		TYPE_VECTOR2:
			x_spinbox.value = reset_bucket.x
			y_spinbox.value = reset_bucket.y
		TYPE_VECTOR3:
			x_spinbox.value = reset_bucket.x
			y_spinbox.value = reset_bucket.y
			z_spinbox.value = reset_bucket.z
		TYPE_VECTOR4:
			x_spinbox.value = reset_bucket.x
			y_spinbox.value = reset_bucket.y
			z_spinbox.value = reset_bucket.z
			a_spinbox.value = reset_bucket.w
		TYPE_COLOR:
			color_picker.color = reset_bucket
		TYPE_ARRAY:
			option_button.set_block_signals(true)
			option_button.clear()
			option_button.add_item("No Selection", 0)
			for item in reset_bucket:
				option_button.add_item(item, option_button.item_count)
			option_button.set_block_signals(false)
			option_button.select(0)
