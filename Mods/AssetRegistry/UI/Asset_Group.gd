extends FoldableContainer
class_name AssetGroup
## A class for the UI container that holds Registry entries. This class
## exists for the purpose of grouping assets for easy sorting as asset object
## counts can easily scale to large numbers.

const ASSET_REGISTRY_ENTRY = preload("uid://cb4qo824rxidi")
@onready var entry_vbox: VBoxContainer = $"Group Vbox/Entry Vbox"
@onready var group_name_edit: LineEdit = $"Group Vbox/PanelContainer/MarginContainer/Group Name Box/Group Name Edit"
@onready var new_entry_button: Button = $"Group Vbox/New Entry Vbox/New Entry Panel/MarginContainer/New Entry Button"
@onready var delete_group_button: Button = $"Group Vbox/New Entry Vbox/Delete Group Panel/MarginContainer/Delete Group Button"

signal group_changed

## Takes a Dictionary containing 
## {"GroupName": "g_name", "Entries": ["disp_name", "file_path"] and
## generates a UI item for each entry.[br]
## If "Entries" is empty, the group will create with no UI items.[br]
## If "editable" is false, group renaming, entry creation, and group deletion
## are disabled in the UI.
func setup_group_from_sets(group_sets: Dictionary, editable: bool = true):
	title = group_sets["GroupName"]
	group_name_edit.set_block_signals(true)
	group_name_edit.text = group_sets["GroupName"]
	group_name_edit.set_block_signals(false)
	
	for entry in group_sets["Entries"]:
		_add_entry_box(entry, editable)
	
	if not editable:
		new_entry_button.disabled = true
		new_entry_button.text = "New entries are disabled for built in groups"
		delete_group_button.disabled = true
		delete_group_button.text = "Deleting entries is disabled for built in groups"
		group_name_edit.set_block_signals(true)
		group_name_edit.editable = false
		group_name_edit.text = "Group name editing disabled for built in groups."
	
	fold()

## Spawns a registry entry as part of this group. If entry sets is not empty
## the entry will configure itself, otherwise it will load blank.
## If editable is false, Entry renaming and file selection will be disabled.
func _add_entry_box(entry_sets: Array = [], editable: bool = true):
	var entry: AssetRegistryEntry = ASSET_REGISTRY_ENTRY.instantiate()
	entry_vbox.add_child(entry)
	
	if entry_sets != []:
		entry.build_registry_entry(entry_sets, editable)
	
	entry.entry_changed.connect(group_changed.emit)

## Collects all entry data arrays from this group.
func get_all_entry_data() -> Array:
	var all_entry_data: Array = []
	
	for entry in entry_vbox.get_children():
		# Prevents trying to collect data from queue_free()'d entry.
		# Occurs when using the "Delete Entry" button.
		if not entry.is_queued_for_deletion():
			all_entry_data.append(entry.get_entry_data())
	
	return all_entry_data

## queued the group for deletion and emit the group_changed signal.
## Groups queued for deletion are ignored for registry data collection.
func _delete_group():
	queue_free()
	group_changed.emit()

## Update the title of the group then signal the Registry to rebuild it's data.
func _on_group_name_edit_text_changed(new_text: String) -> void:
	title = new_text
	group_changed.emit()

## Creates an empty registry entry.
func _on_new_entry_button_button_up() -> void:
	_add_entry_box([])

## Spawn a confirmation dialog for destructive action.
func _on_delete_group_button_button_up() -> void:
	var confirm: ConfirmationDialog = ConfirmationDialog.new()
	confirm.title = "Deletion Warning"
	confirm.dialog_text = "Are you sure you want to delete this group?"
	confirm.confirmed.connect(_delete_group)
	add_child(confirm)
	confirm.popup_centered()
