extends PanelContainer
class_name AssetRegistryEntry
## A class for the UI element to configure Registry Entries.

@onready var name_edit: LineEdit = $"Margin/VBoxContainer/PanelContainer/MarginContainer/Registry Name Box/Name Edit"
@onready var file_picker: Button = $"Margin/VBoxContainer/File Picker Panel/MarginContainer/File Picker"
@onready var delete_asset_button: Button = $"Margin/VBoxContainer/Delete Asset Panel/MarginContainer/Delete Asset Button"

var asset_path: String = ""
signal entry_changed

func _spawn_asset_file_dialog():
	var picker: FileDialog = FileDialog.new()
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.file_mode = FileDialog.FILE_MODE_OPEN_ANY
	picker.file_selected.connect(_set_asset_path)
	#picker.file_selected.connect(picker.queue_free.unbind(1))
	picker.add_filter("*.glb, *.gltf, *.fbx, *.zip, *.png, *.jpg, *.svg")
	add_child(picker)
	picker.popup_centered()

func _set_asset_path(path: String):
	asset_path = path
	if name_edit.text == "":
		name_edit.text = path.get_file().get_basename()
	file_picker.text = path
	entry_changed.emit()

## Returns an array["asset_name", "system_asset_path"]
func get_entry_data() -> Array:
	return [name_edit.text, asset_path]

func build_registry_entry(entry_sets: Array, editable: bool = false):
	name_edit.set_block_signals(true)
	name_edit.text = entry_sets[0]
	file_picker.text = entry_sets[1]
	asset_path = entry_sets[1]
	if not editable:
		file_picker.disabled = true
		name_edit.editable = false
		delete_asset_button.hide()
	name_edit.set_block_signals(false)

## Queues the entry for deletion and emits the "entry_changed" signal.
## Entry collection by the AssetGroup ignores any entry queued for deletion.
func delete_entry():
	queue_free()
	entry_changed.emit()

func _on_name_edit_text_changed(new_text: String) -> void:
	entry_changed.emit()

func _on_file_picker_button_up() -> void:
	_spawn_asset_file_dialog()

func _on_delete_asset_button_button_up() -> void:
	var confirm: ConfirmationDialog = ConfirmationDialog.new()
	confirm.title = "Deletion Warning"
	confirm.dialog_text = "Are you sure you want to delete this entry?"
	confirm.confirmed.connect(delete_entry)
	add_child(confirm)
	confirm.popup_centered()
