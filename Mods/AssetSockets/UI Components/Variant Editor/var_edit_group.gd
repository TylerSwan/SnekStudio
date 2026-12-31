extends FoldableContainer
class_name VarEditGroup
## Generic foldable container class for grouping [VarEdit] scenes.

@onready var v_box_container: VBoxContainer = $VBoxContainer/ScrollContainer/VBoxContainer

const VAR_EDIT_GROUP = preload("uid://fushic6plyl4")
const VAR_EDIT = preload("uid://qox3ku544fs")

enum sort_option {
	NONE,
	ALPHABETICAL,
	ALPHABETIACAL_REVERSED,
	TYPE,
}

signal group_modified

## Returns a Dictionary with: {"GroupName": "name", "SubGroups": [Array][[Dictionary]],
## "VarEdits": [Array][[Dictionary]]}. [br][br]
## "SubGroups" [Dictionary]{[Dictionary]} are nested copies of this dictionary for 
## each sub group. [br][br]
## [color=Green]NOTE[/color] [AssetSockets] automatically ignores any [VarEditGroup]
## that is queued for deletion in [AssetSockets].[method update_socket_entry_settings()]
func get_group_data() -> Dictionary:
	var group_data: Dictionary = {title: {"SubGroups": {}, "VarEdits": {}}}
	
	for child in v_box_container.get_children():
		if child is VarEditGroup:
			group_data[title]["SubGroups"].merge(child.get_group_data())
		elif child is VarEdit:
			group_data[title]["VarEdits"].merge(child.get_data())
	
	return group_data

## Takes the saved settings for this [VarEditGroup] and populates it.
## This is recursively called for sub-groups in the group.
func load_var_edit_group(group_setts: Dictionary):
	title = group_setts["GroupName"]
	
	# Add standalone edits on top of this group.
	for edit_setts in group_setts["VarEdits"]:
		var new_edit: VarEdit = add_var_edit()
		new_edit.load_saved_var_edit(edit_setts)
	
	# Add Sub groups to the bottom of this group.
	for sub_group_setts in group_setts["SubGroups"]:
		var new_group: VarEditGroup = add_sub_group()
		new_group.load_var_edit_group(sub_group_setts)

## Loads a new [VarEditGroup] as a child of this [VarEditGroup] and returns
## a reference to it for configuration.[br][br]
## [color=Orange]WARNING[/color] - There is no default setup. You must configure it.
func add_sub_group() -> VarEditGroup:
	var new_group: VarEditGroup = VAR_EDIT_GROUP.instantiate()
	new_group.group_modified.connect(group_modified.emit)
	v_box_container.add_child(new_group)
	return new_group

## Searches the edit group recursively for a [VarEditGroup] sub-group with 
## a matching title and returns it. Returns null if not found.
func get_sub_group(group_title: String) -> VarEditGroup:
	for child in v_box_container.find_children("*", "VarEditGroup", true, false):
		if child is VarEditGroup:
			if child.title == group_title:
				return child
	return null

## Loads a new [VarEdit] as a child of this [VarEditGroup] and returns
## a reference to it for configuration. [br][br]
## [color=Orange]WARNING[/color] - There is no default setup. You must configure it.
func add_var_edit() -> VarEdit:
	var new_edit: VarEdit = VAR_EDIT.instantiate()
	new_edit.value_changed.connect(group_modified.emit)
	v_box_container.add_child(new_edit)
	return new_edit

## Searches the edit group recursively for a [VarEdit] with a matching 
## field_name and returns it. Returns null if no match was found.
func get_var_edit(field_name: String) -> VarEdit:
	for child in v_box_container.find_children("*", "VarEdit", true, false):
		if child is VarEdit:
			if child.field_name == field_name:
				return child
	return null

## Marks the group for deletion by the engine then emits the "group_modified" signal.
func delete_group():
	queue_free()
	group_modified.emit()

func _on_rename_edit_text_changed(new_text: String) -> void:
	title = new_text

func _on_sort_options_item_selected(index: int) -> void:
	pass # Replace with function body.

func _on_search_edit_text_changed(new_text: String) -> void:
	pass # Replace with function body.
