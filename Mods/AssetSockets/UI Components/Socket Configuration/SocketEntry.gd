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
@onready var advanced_asset_settings: FoldableContainer = $"VBoxContainer/Advanced Prop Settings"
@onready var animation_configuration: FoldableContainer = $"VBoxContainer/Advanced Prop Settings/VBoxContainer/Animation Configuration"
@onready var script_configuration: FoldableContainer = $"VBoxContainer/Advanced Prop Settings/VBoxContainer/Script Configuration"
@onready var script_menu_vbox: VBoxContainer = $"VBoxContainer/Advanced Prop Settings/VBoxContainer/Script Configuration/MarginContainer/ScriptMenuVbox"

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
const ANIM_PLAYER_GROUP = preload("uid://blf3dpl3blet3")
const METHOD_CONFIG_MENU = preload("uid://duydbtrc2d6yu")

# HACK - remove, only here for testing... unless implemented outright.
const VARIANT_EDITOR = preload("uid://qox3ku544fs")
@onready var v_box_container: VBoxContainer = $VBoxContainer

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

func _ready() -> void:
	position_vector_widget.min_value = -100
	position_vector_widget.step = .01
	rotation_vector_widget.max_value = 360
	rotation_vector_widget.min_value = -360
	rotation_vector_widget.step = .01
	scale_vector_widget.min_value = .01
	scale_vector_widget.step = .01
	
	# Prevent the socket updating during initialization.
	scale_vector_widget.set_block_signals(true)
	scale_vector_widget.value = Vector3.ONE
	scale_vector_widget.set_block_signals(false)
	
	var v_edit: VariantEditor = VARIANT_EDITOR.instantiate()
	v_box_container.add_child(v_edit)
	v_edit.setup_var_editor(TYPE_FLOAT, 12.34, "Float Test")
	
	var v_edit2: VariantEditor = VARIANT_EDITOR.instantiate()
	v_box_container.add_child(v_edit2)
	v_edit2.setup_var_editor(TYPE_BOOL, true, "Bool Test")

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
	
	var g_name: String = group_filter_options.get_item_text(
		group_filter_options.selected)
	
	# If the user hasn't selected a group name, pass a blank name
	# which will return all assets regardless of group.
	if g_name == "No Filter":
		g_name = ""
	
	var registry: AssetRegistry = AssetRegistry.instance
	for asset in registry.get_asset_registry(g_name):
		asset_options.add_item(asset, asset_options.item_count)

func _populate_anim_configs(sock_sets: Dictionary):
	# Item 0 is "No Asset" signifying there is no asset to get anims from.
	if asset_options.selected == 0:
		return
	
	for entry in anim_player_menus:
		entry.queue_free()
	anim_player_menus.clear()
	
	# If the settings have a non empty entry for AnimationPlayers
	if sock_sets.get_or_add(setting_keys.ANIM_PLAYERS, []) != []:
		for animator_sets in sock_sets[setting_keys.ANIM_PLAYERS]:
			var anim_config_menu: AnimPlayerGroup = ANIM_PLAYER_GROUP.instantiate()
			animation_configuration.add_child(anim_config_menu)
			anim_player_menus.append(anim_config_menu)
			
			# Convert to AnimPlayerGroup.Config for ease of tracking data.
			var animator_config: AnimPlayerGroup.Config = AnimPlayerGroup.Config.new()
			animator_config.animator_name = animator_sets["AnimatorName"]
			animator_config.autoplay_name = animator_sets["AutoplayName"]
			animator_config.event_pairs = animator_sets["AnimEventPairs"]
			
			anim_config_menu.setup_animator_menu(animator_config)
			anim_config_menu.anim_player_changed.connect(socket_modified.emit)
	else:
		# Only populate new anim configs if we know what asset this socket is looking at.
		if asset_options.get_item_text(asset_options.selected) != "No Asset":
			for player in _get_asset_anim_players():
				var animator_config: AnimPlayerGroup.Config = AnimPlayerGroup.Config.new()
				animator_config.animator_name = player.name
				animator_config.autoplay_name = player.autoplay
				
				for anim in player.get_animation_list():
					animator_config.event_pairs[anim] = ""
				
				var anim_config_menu: AnimPlayerGroup = ANIM_PLAYER_GROUP.instantiate()
				animation_configuration.add_child(anim_config_menu)
				anim_player_menus.append(anim_config_menu)
				anim_config_menu.load_animator_menu(animator_config)
				anim_config_menu.anim_player_changed.connect(socket_modified.emit)
	advanced_asset_settings.show()

func _populate_script_configs(sock_sets: Dictionary):
	# Item 0 is "No Asset" signifying there is no asset to load.
	if asset_options.selected == 0:
		return
	
	# Rebuild the menu from scratch using the saved settings.
	for entry in script_menu_vbox.get_children():
		entry.queue_free()
	
	var methods: Array[Dictionary] = _get_asset_methods()
	var duplicate_methods: Array[Dictionary] = []
	
	# Build a list of duplicate methods
	for method in methods:
		for setts in sock_sets.get_or_add("ScriptConfigs", []):
			if setts["MethodName"] == method["name"]:
				duplicate_methods.append(method)
				break
	
	# Clear method list of all duplicates
	for dupe in duplicate_methods:
		methods.erase(dupe)
	
	# Load a menu entry for each old method.
	for setts in sock_sets.get_or_add("ScriptConfigs", []):
		var method_menu: MethodConfigMenu = METHOD_CONFIG_MENU.instantiate()
		method_menu.entry_modified.connect(socket_modified.emit)
		script_menu_vbox.add_child(method_menu)
		method_menu.setup_menu(setts)
	
	# Create a blank entry for each new method.
	for new in methods:
		var new_setts: Dictionary = {
			"MethodName": new["name"],
			"EventIDX": -1,
			"KeybindName": "",
			"Args": new["args"]
		}
		var method_menu: MethodConfigMenu = METHOD_CONFIG_MENU.instantiate()
		method_menu.entry_modified.connect(socket_modified.emit)
		script_menu_vbox.add_child(method_menu)
		method_menu.setup_menu(new_setts)
	
	advanced_asset_settings.show()

func _get_asset_anim_players() -> Array[AnimationPlayer]:
	var path = AssetRegistry.instance.get_asset_registry()[
		asset_options.get_item_text(asset_options.selected)]
	var scene: Node = AssetRegistry.instance.load_asset_from_path(path)
	
	return scene.find_children("*", "AnimationPlayer", true, false) as Array[AnimationPlayer]

func _get_asset_methods() -> Array[Dictionary]:
	var path = AssetRegistry.instance.get_asset_registry()[
		asset_options.get_item_text(asset_options.selected)]
	var scene: Node = AssetRegistry.instance.load_asset_from_path(path)
	
	var return_list: Array[Dictionary] = []
	
	var script: GDScript = scene.get_script()
	if script != null:
		for method in script.get_script_method_list():
			# Filter out private methods. This handles _ready, _process,
			# _input, any connected signals, and lets the user designate
			# functions to not appear.
			if not method["name"].begins_with("_"):
				return_list.append(method)
		return return_list
	
	return []

## Returns a dictionary containing the settings for this object in
## a custom format. 
func get_settings() -> Dictionary:
	var set_dict: Dictionary = {}
	
	set_dict[setting_keys.NAME] = name_edit.text + SOCKET_SUFFIX
	set_dict[setting_keys.BONE_TARGET] = bone_options.selected
	set_dict[setting_keys.GROUP_IDX] = group_filter_options.selected
	set_dict[setting_keys.ASSET_IDX] = asset_options.selected
	set_dict[setting_keys.ASSET_NAME] = asset_options.get_item_text(asset_options.selected)
	
	set_dict[setting_keys.ANIM_PLAYERS] = []
	for player_config in anim_player_menus:
		var animator_config: AnimPlayerGroup.Config = player_config.get_group_config()
		var animator_dict: Dictionary = {
			"AnimatorName": animator_config.animator_name,
			"AnimEventPairs": animator_config.event_pairs,
			"AutoplayName": animator_config.autoplay_name
		}
		set_dict[setting_keys.ANIM_PLAYERS].append(animator_dict)
	
	var configs: Array = []
	for i in script_menu_vbox.get_children():
		var conf: MethodConfigMenu.MethodConfig = i.get_config()
		var method_dict = {
			"MethodName": conf.method_name,
			"EventTrigger": conf.event_trigger, 
			"KeybindName": conf.keybind_trigger,
			"Args": conf.param_values
			}
		configs.append(method_dict)
	set_dict["ScriptConfigs"] = configs
	
	# NOTE - Keybinds.gd sends input events with the prefix already trimmed
	set_dict[setting_keys.TOGGLE_KEYBIND] = keybind_options.get_item_text(keybind_options.selected)
	
	set_dict[setting_keys.POSITION] = position_vector_widget.value
	set_dict[setting_keys.ROTATION] = rotation_vector_widget.value
	set_dict[setting_keys.SCALE] = scale_vector_widget.value
	set_dict[setting_keys.VISIBLE] = prop_visible.button_pressed
	
	return set_dict

## Takes a passed settings dictionary and rebuilds the setting window to match.
func parse_socket_entry_settings(set_dict: Dictionary):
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
	
	_populate_anim_configs(set_dict)
	_populate_script_configs(set_dict)
	
	# We store the keybind name not the index, and the [OptionButton]
	# does not allow searching by item text, so this forces the line to look
	# correct until the user clicks it, at which point it will repopulate itself.
	keybind_options.add_item(set_dict[setting_keys.TOGGLE_KEYBIND].trim_prefix("kb_"))
	position_vector_widget.set_value_no_signal(set_dict[setting_keys.POSITION])
	rotation_vector_widget.set_value_no_signal(set_dict[setting_keys.ROTATION])
	scale_vector_widget.set_value_no_signal(set_dict[setting_keys.SCALE])
	prop_visible.button_pressed = set_dict[setting_keys.VISIBLE]


func _delete_socket_entry():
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
	_populate_anim_configs({})
	_populate_script_configs({})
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
	confirm.confirmed.connect(_delete_socket_entry)
	add_child(confirm)
	confirm.popup_centered()


func _on_position_reset_button_button_up() -> void:
	position_vector_widget.value = Vector3.ZERO

func _on_rotation_reset_button_button_up() -> void:
	rotation_vector_widget.value = Vector3.ZERO

func _on_scale_reset_button_button_up() -> void:
	scale_vector_widget.value = Vector3.ONE
