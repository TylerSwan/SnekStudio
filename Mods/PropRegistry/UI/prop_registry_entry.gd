extends PanelContainer
class_name PropRegistryEntry
## A class for the UI element to configure Registry Entries.

@onready var name_edit: LineEdit = $"PropRegistryEntry/VBoxContainer/PanelContainer/MarginContainer/Registry Name Box/Name Edit"
@onready var file_picker: Button = $"PropRegistryEntry/VBoxContainer/PanelContainer2/MarginContainer/File Picker"
@onready var delete_prop_button: PanelContainer = $"PropRegistryEntry/VBoxContainer/Delete Prop Button"

var prop_path: String = ""
signal entry_changed

func _spawn_prop_file_dialog():
	var picker: FileDialog = FileDialog.new()
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.file_selected.connect(_set_prop_path)
	picker.file_selected.connect(picker.queue_free.unbind(1))
	picker.add_filter("*.glb, *.gltf, *.fbx, *.zip, *.png, *.jpg, *.svg")
	add_child(picker)
	picker.popup_centered()

func _set_prop_path(path: String):
	prop_path = path
	if name_edit.text == "":
		var ext: String = "." + path.get_extension()
		name_edit.text = path.get_file().trim_suffix(ext)
	file_picker.text = path.get_file()
	entry_changed.emit()

## Returns an array["prop_name", "system_prop_path"]
func get_entry_data() -> Array:
	return [name_edit.text, prop_path]

func build_registry_entry(entry_sets: Array, editable: bool = false):
	name_edit.set_block_signals(true)
	name_edit.text = entry_sets[0]
	file_picker.text = entry_sets[1]
	prop_path = entry_sets[1]
	if not editable:
		file_picker.disabled = true
		name_edit.editable = false
		delete_prop_button.hide()
	name_edit.set_block_signals(false)

## Queues the entry for deletion and emits the "entry_changed" signal.
## Entry collection by the PropGroup ignores any entry queued for deletion.
func delete_entry():
	queue_free()
	entry_changed.emit()

func _on_name_edit_text_changed(new_text: String) -> void:
	entry_changed.emit()

func _on_file_picker_button_up() -> void:
	_spawn_prop_file_dialog()

func _on_delete_prop_button_up() -> void:
	var confirm: ConfirmationDialog = ConfirmationDialog.new()
	confirm.title = "Deletion Warning"
	confirm.dialog_text = "Are you sure you want to delete this entry?"
	confirm.confirmed.connect(delete_entry)
	add_child(confirm)
	confirm.popup_centered()
