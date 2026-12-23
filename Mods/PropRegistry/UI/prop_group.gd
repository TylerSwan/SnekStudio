extends FoldableContainer
class_name PropGroup

const PROP_REGISTRY_ENTRY = preload("uid://cb4qo824rxidi")
@onready var entry_vbox: VBoxContainer = $"Group Vbox/Entry Vbox"
@onready var group_name_edit: LineEdit = $"Group Vbox/PanelContainer/MarginContainer/Group Name Box/Group Name Edit"

signal group_changed

func setup_group_from_sets(group_sets: Dictionary):
	title = group_sets["GroupName"]
	group_name_edit.set_block_signals(true)
	group_name_edit.text = group_sets["GroupName"]
	group_name_edit.set_block_signals(false)
	
	for entry in group_sets["Entries"]:
		add_entry_box(entry)

func add_entry_box(entry_sets: Array = []):
	var entry: PropRegistryEntry = PROP_REGISTRY_ENTRY.instantiate()
	entry_vbox.add_child(entry)
	
	if entry_sets != []:
		entry.build_registry_entry(entry_sets)
	
	entry.entry_changed.connect(group_changed.emit)

func get_all_entry_data() -> Array:
	var all_entry_data: Array = []
	
	for entry in entry_vbox.get_children():
		all_entry_data.append(entry.get_entry_data())
	
	return all_entry_data

func load_entries(entries: Array):
	for entry in entries:
		add_entry_box(entry)

func _on_group_name_edit_text_changed(new_text: String) -> void:
	title = new_text
	group_changed.emit()

func _on_new_entry_button_button_up() -> void:
	add_entry_box([])
