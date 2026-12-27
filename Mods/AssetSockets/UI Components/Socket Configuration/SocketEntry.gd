extends FoldableContainer
class_name SocketEntry

#region Node References
# Name Box Nodes
@onready var name_edit: LineEdit = $"VBoxContainer/Name Box/Name Edit"

# Bone selection box
@onready var bone_options: OptionButton = $"VBoxContainer/Bone Target/Bone Options"

# Keybind Box
@onready var keybind_options: OptionButton = $"VBoxContainer/Keybind Selection/Keybind Options"

# Group & Asset Option Buttons
@onready var group_filter_options: OptionButton = $"VBoxContainer/Asset Selector/Group Filter Box/Group Filter Options"
@onready var asset_options: OptionButton = $"VBoxContainer/Asset Selector/Asset Selector Button Box/Asset Options"

# Hidden dropdown menu for when the user selects a prop that requires additional config.
@onready var advanced_prop_settings: FoldableContainer = $"VBoxContainer/Advanced Prop Settings"
@onready var animation_configuration: FoldableContainer = $"VBoxContainer/Advanced Prop Settings/VBoxContainer/Animation Configuration"
@onready var script_configuration: FoldableContainer = $"VBoxContainer/Advanced Prop Settings/VBoxContainer/Script Configuration"

# Position Widget
@onready var position_vector_widget: VectorSettingWidget = $"VBoxContainer/Position Offset Box/Position Vector Widget"

# Rotation Widget
@onready var rotation_vector_widget: VectorSettingWidget = $"VBoxContainer/Rotation Offset Box/Rotation Vector Widget"

# Scale Widget
@onready var scale_vector_widget: VectorSettingWidget = $"VBoxContainer/Scale Offset Box/Scale Vector Widget"

# Preview checkbox, allows user to manually set the prop to showing while editing.
@onready var prop_visible: CheckBox = $"VBoxContainer/Prop Visible"
#endregion

# Configuration for readability is too much, so I prebuilt it.
const ANIM_PLAYER_CONFIG_MENU = preload("uid://blf3dpl3blet3")

# Tracks created anim_player windows.
var anim_player_menus: Array[AnimPlayerGroup]

## A list of all dictionary keys for the save data used in the dictionary
## to ensure consistent usage of convention.
enum setting_keys {
	NAME,
	BONE_TARGET,
	GROUP_IDX,
	ASSET_IDX,
	ASSET_NAME,
	ANIM_PLAYERS,
	TOGGLE_KEYBIND,
	POSITION,
	ROTATION,
	SCALE,
	VISIBLE
}

# Gets added to all socket names so ensure no conflict with existing nodes.
const SOCKET_SUFFIX: String = "_p_sock"

## Broadcasts the name of the modified socket so
## PropSockets knows wich socket to modify.
signal socket_modified

var skeleton: Skeleton3D

# Fetch the existing model armature and create an item entry
# on the options button for each available bone.
func _populate_bones():
	bone_options.clear()
	bone_options.add_item("No Bone", 0)
	
	for i in skeleton.get_bone_count() -1:
		# Option Item index matches the bone index,
		bone_options.add_item(skeleton.get_bone_name(i), i)

# Fetch the existing action map from godot's input system, then filter it
# so only binds with the prefix "kb_" are presented. [br]
# Trims the "kb_" prefix off for displaying names to the user.
func _populate_keybind_names():
	keybind_options.clear()
	keybind_options.add_item("No Keybind", 0)
	
	for action in InputMap.get_actions():
			if action.begins_with("kb_"):
				# Trim the name so it's more human readable for the user
				var bind_display_name: String = action.trim_prefix("kb_")
				# NOTE - Index here doesn't matter outside of the keybind_options node.
				keybind_options.add_item(bind_display_name, keybind_options.item_count)

func _populate_registry_group_names():
	group_filter_options.clear()
	group_filter_options.add_item("No Filter", 0)
	
	var snek: SnekStudioMain = get_tree().current_scene
	for found_mod in snek.mods.get_active_mods():
			if found_mod.name == "AssetRegistry":
				found_mod = found_mod as AssetRegistry
				for g_name in found_mod.get_group_names():
					group_filter_options.add_item(g_name, group_filter_options.item_count)

func _populate_registry_asset_options():
	asset_options.clear()
	asset_options.add_item("No Asset", 0)
	
	var snek: SnekStudioMain = get_tree().current_scene
	for found_mod in snek.mods.get_active_mods():
		if found_mod.name == "AssetRegistry":
			found_mod = found_mod as AssetRegistry
			var g_name: String = group_filter_options.get_item_text(
				group_filter_options.selected)
			
			# If the user hasn't selected a group name, pass a blank name
			# which will return all assets regardless of group.
			if g_name == "No Filter":
				g_name = ""
			
			for asset in found_mod.get_asset_registry(g_name):
				asset_options.add_item(asset, asset_options.item_count)
			break

func _create_anim_player_window(anim_player: Dictionary):
	var anim_config_menu: AnimPlayerGroup = ANIM_PLAYER_CONFIG_MENU.instantiate()
	animation_configuration.add_child(anim_config_menu)
	anim_config_menu.setup_animator_menu(anim_player)
	anim_player_menus.append(anim_config_menu)
	anim_config_menu.anim_player_changed.connect(socket_modified.emit)

## Returns a dictionary containing the settings for this object in
## a custom format. 
func get_socket_settings() -> Dictionary:
	var set_dict: Dictionary = {}
	
	set_dict[setting_keys.NAME] = name_edit.text + SOCKET_SUFFIX
	set_dict[setting_keys.BONE_TARGET] = bone_options.selected
	set_dict[setting_keys.GROUP_IDX] = group_filter_options.selected
	set_dict[setting_keys.ASSET_IDX] = asset_options.selected
	set_dict[setting_keys.ASSET_NAME] = asset_options.get_item_text(asset_options.selected)
	
	set_dict[setting_keys.ANIM_PLAYERS] = []
	for i in anim_player_menus:
		set_dict[setting_keys.ANIM_PLAYERS].append(i.anim_player_dict)
		
	# NOTE - Keybinds.gd sends input events with the prefix already trimmed
	set_dict[setting_keys.TOGGLE_KEYBIND] = keybind_options.get_item_text(keybind_options.selected)
	
	set_dict[setting_keys.POSITION] = position_vector_widget.value
	set_dict[setting_keys.ROTATION] = rotation_vector_widget.value
	set_dict[setting_keys.SCALE] = scale_vector_widget.value
	set_dict[setting_keys.VISIBLE] = prop_visible.button_pressed
	
	return set_dict

## Takes a passed settings dictionary and rebuilds the setting window to match.
func parse_socket_settings(set_dict: Dictionary):
	# Trim the suffix for the user
	name_edit.text = set_dict[setting_keys.NAME].get_basename()
	
	# Bones list must be populated before we can select the matching entry
	_populate_bones()
	bone_options.set_block_signals(true)
	bone_options.select(set_dict[setting_keys.BONE_TARGET])
	bone_options.set_block_signals(false)
	
	_populate_registry_group_names()
	group_filter_options.set_block_signals(true)
	group_filter_options.select(set_dict[setting_keys.GROUP_IDX])
	group_filter_options.set_block_signals(false)
	
	_populate_registry_asset_options()
	asset_options.set_block_signals(true)
	asset_options.select(set_dict[setting_keys.ASSET_IDX])
	asset_options.set_block_signals(false)
	
	for anim_player in set_dict[setting_keys.ANIM_PLAYERS]:
		_create_anim_player_window(anim_player)
	# We store the keybind name not the index, and the [OptionButton]
	# does not allow searching by item text, so this forces the line to look
	# correct until the user clicks it, at which point it will repopulate itself.
	keybind_options.add_item(set_dict[setting_keys.TOGGLE_KEYBIND].trim_prefix("kb_"))
	position_vector_widget.set_value_no_signal(set_dict[setting_keys.POSITION])
	rotation_vector_widget.set_value_no_signal(set_dict[setting_keys.ROTATION])
	scale_vector_widget.set_value_no_signal(set_dict[setting_keys.SCALE])
	prop_visible.button_pressed = set_dict[setting_keys.VISIBLE]

## Evaluates the passed text from the "delete_line_edit" [LineEdit]. If the string is
## a match to the word "Delete" (Non case-sensitive), the socket will be removed.
func _delete_socket():
	socket_modified.emit()
	queue_free()


func _on_name_edit_text_changed(new_text: String) -> void:
	title = new_text
	socket_modified.emit()


func _on_bone_options_button_down() -> void:
	_populate_bones()

func _on_bone_options_item_selected(_index: int) -> void:
	socket_modified.emit()


func _on_keybind_options_button_down() -> void:
	_populate_keybind_names()

func _on_keybind_options_item_selected(_index: int) -> void:
	socket_modified.emit()


func _on_group_filter_options_button_down() -> void:
	_populate_registry_group_names()

func _on_group_filter_options_item_selected(index: int) -> void:
	socket_modified.emit()


func _on_asset_options_button_down() -> void:
	_populate_registry_asset_options()

func _on_asset_options_item_selected(_index: int) -> void:
	socket_modified.emit()


func _on_position_vector_widget_value_changed(_value: Variant) -> void:
	socket_modified.emit()

func _on_rotation_vector_widget_value_changed(_value: Variant) -> void:
	socket_modified.emit()

func _on_scale_vector_widget_value_changed(_value: Variant) -> void:
	socket_modified.emit()


func _on_prop_visible_button_up() -> void:
	socket_modified.emit()


func _on_delete_socket_button_button_up() -> void:
	var confirm: ConfirmationDialog = ConfirmationDialog.new()
	confirm.title = "Destructive Action Warning"
	confirm.dialog_text = "Are you sure you want to delete this entry?"
	confirm.confirmed.connect(_delete_socket)
