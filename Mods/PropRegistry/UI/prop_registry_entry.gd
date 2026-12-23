extends MarginContainer
class_name PropRegistryEntry

@onready var name_edit: LineEdit = $"VBoxContainer/PanelContainer/MarginContainer/Registry Name Box/Name Edit"
@onready var file_picker: Button = $"VBoxContainer/PanelContainer2/MarginContainer/File Picker"

var prop_path: String = ""
signal entry_changed

func _spawn_prop_file_dialog():
	var picker: FileDialog = FileDialog.new()
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.file_selected.connect(_set_prop_path)
	picker.file_selected.connect(picker.queue_free.unbind(0))

func _set_prop_path(path: String):
	if path.get_extension() == "zip":
		pass
	else:
		prop_path = path
	
	file_picker.text = path.get_file()
	entry_changed.emit()

## Returns an array["prop_name", "system_prop_path"]
func get_entry_data() -> Array:
	return [name_edit.text, prop_path]

func build_registry_entry(entry_sets: Array):
	name_edit.set_block_signals(true)
	name_edit.text = entry_sets[0]
	file_picker.text = entry_sets[1]
	prop_path = entry_sets[1]
	name_edit.set_block_signals(false)

func _on_name_edit_text_changed(new_text: String) -> void:
	entry_changed.emit()

func _on_file_picker_button_up() -> void:
	_spawn_prop_file_dialog()
