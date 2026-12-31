extends Mod_Base
class_name AssetSockets
## Handles the saving, loading, instantiating, configuration, 
## responding to keybinds, and removal of props.

const VAR_EDIT_GROUP = preload("uid://fushic6plyl4")

const TRIGGER_TYPES: Array[String] = [
	"None",
	"TwitchBits",
	"TwitchRaid", 
	"TwitchRedeem"
	]

var prop_registry: Dictionary
var sockets_ui_vbox: VBoxContainer
var active_sockets: Array[AssetSocket]
var mapped_keybinds: Array[String]

func _ready() -> void:
	if not check_mod_dependency(AssetRegistry):
		var mods: Array = get_app().mods.get_available_mods()
		for mod in mods:
			if mod.name == "AssetRegistry":
				var loaded = get_app().mods.add_mod(mod)
				if loaded == null:
					get_app().mods.remove_mod(self)
	
	_settings_window = get_settings_window()
	
	var new_socket_button: Button = Button.new()
	new_socket_button.text = "Add Socket"
	new_socket_button.button_up.connect(_create_socket_entry)
	_settings_window.add_child(new_socket_button)
	
	# Create a sub_scroll so the "new socket" button is always on top.
	var sockets_scroll: ScrollContainer = ScrollContainer.new()
	sockets_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sockets_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_window.add_child(sockets_scroll)
	sockets_ui_vbox = VBoxContainer.new()
	sockets_ui_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sockets_ui_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sockets_scroll.add_child(sockets_ui_vbox)
	
	# If any prop sockets were saved/loaded, create an entry for each one.
	for i in _settings_properties:
		_create_socket_entry(i)

## Instantiates a copy of the [SocketEntry.tscn] and adds it to the settings_window.
## If passed a settings dictionary, it will populate those settings into the UI.
## If no settings are passed, this creates a blank [SocketEntry].
func _create_socket_entry(setts: Dictionary = {}):
	var edit_group: VarEditGroup = VAR_EDIT_GROUP.instantiate()
	sockets_ui_vbox.add_child(edit_group)
	
	if setts == {}:
		edit_group.title = "Socket " + str(sockets_ui_vbox.get_child_count() + 1)
		var name_edit: VarEdit = edit_group.add_var_edit()
		name_edit.setup_new_var_edit(
			VarEdit.edit_type.STRING, 
			edit_group.title, 
			"Group Name Edit")
		
		var bone_edit: VarEdit = edit_group.add_var_edit()
		bone_edit.setup_new_var_edit(
			VarEdit.edit_type.OPTION_BUTTON, 
			_get_bone_names(), 
			"Bone Target")
		
		var kb_picker: VarEdit = edit_group.add_var_edit()
		kb_picker.setup_new_var_edit(
			VarEdit.edit_type.OPTION_BUTTON,
			_get_keybind_names(),
			"Keybind Trigger"
		)
		
		var asset_options: VarEdit = edit_group.add_var_edit()
		asset_options.setup_new_var_edit(
			VarEdit.edit_type.OPTION_BUTTON,
			_get_registry_assets_names(),
			"Asset Options"
		)
		
		var pos_edit: VarEdit = edit_group.add_var_edit()
		pos_edit.setup_new_var_edit(
			VarEdit.edit_type.VECTOR3,
			Vector3.ZERO,
			"Position Offset"
		)
		
		var rot_edit: VarEdit = edit_group.add_var_edit()
		rot_edit.setup_new_var_edit(
			VarEdit.edit_type.VECTOR3,
			Vector3.ZERO,
			"Rotation Offset"
		)
		
		var scale_edit: VarEdit = edit_group.add_var_edit()
		scale_edit.setup_new_var_edit(
			VarEdit.edit_type.VECTOR3,
			Vector3.ONE,
			"Scale"
		)
		
		var vis_edit: VarEdit = edit_group.add_var_edit()
		vis_edit.setup_new_var_edit(
			VarEdit.edit_type.BOOL,
			false,
			"Visible"
		)
		
		var advanced_sub_group: VarEditGroup = edit_group.add_sub_group()
		advanced_sub_group.title = "Advanced Settings"
		
		var anim_edit_group: VarEditGroup = advanced_sub_group.add_sub_group()
		anim_edit_group.title = "Animator Settings"
		var script_edit_group: VarEditGroup = advanced_sub_group.add_sub_group()
		script_edit_group.title = "Script Settings"
		
		# Create a deletion button for the socket that is centered at the bottom.
		var delete_hbox: HBoxContainer = HBoxContainer.new()
		delete_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		delete_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		
		var delete_button: Button = Button.new()
		delete_button.text = "Delete Socket"
		delete_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		delete_button.pressed.connect(edit_group.delete_group)
		delete_hbox.add_child(delete_button)
		edit_group.v_box_container.add_child(delete_hbox)
	else:
		edit_group.load_var_edit_group(setts)
	
	edit_group.group_modified.connect(_update_socket_group_settings)

## Fetch the existing model armature and create an [Array][[String]] of all
## bone names. The index in the array is the same as the index in the [Skeleton3D]
## +1 for the "No Bone" default entry.
func _get_bone_names() -> Array[String]:
	var bone_array: Array[String] = ["No Bone"]
	var skeleton: Skeleton3D = get_skeleton()
	for bone_idx in skeleton.get_bone_count() - 1:
		# Option Item index matches the bone index,
		bone_array.append(skeleton.get_bone_name(bone_idx))
	
	return bone_array

## Fetch the existing action map from godot's input system, then filter it
## so only binds with the prefix "kb_" are presented. [br]
## Trims the "kb_" prefix off for displaying names to the user.
func _get_keybind_names():
	var kb_array: Array[String] = ["No Keybind"]
	
	for action in InputMap.get_actions():
		if action.begins_with("kb_"):
			kb_array.append(action.trim_prefix("kb_"))
	
	return kb_array

## Fetch the list of registered assets from [AssetRegistry] then return an
## [Array][[String]] of all asset names from the list.
func _get_registry_assets_names() -> Array[String]:
	var asset_array: Array[String] = ["No Asset"]
	
	for asset in AssetRegistry.instance.get_asset_registry():
		asset_array.append(asset)
	
	return asset_array

## Used to evaluate a new asset selection and automatically generate [VarEditGroup]s
## for each animation with standardized [VarEdit]s for each animation.
func _populate_anim_configs(sock_edit_group: VarEditGroup):
	# Item 0 is "No Asset" signifying there is no asset to get anims from.
	if sock_edit_group.get_var_edit("Asset Options").get_value() == 0:
		return
	
	for player in _get_asset_anim_players(sock_edit_group):
		var animation_group: VarEditGroup = VAR_EDIT_GROUP.instantiate()
		animation_group.title = player.name
		
		var autoplay_edit: VarEdit = animation_group.add_var_edit()
		autoplay_edit.setup_new_var_edit(
			VarEdit.edit_type.BOOL,
			false,
			"Autoplay Override"
		)
		
		var anim_trigger_edit: VarEdit = animation_group.add_var_edit()
		anim_trigger_edit.setup_new_var_edit(
			VarEdit.edit_type.OPTION_BUTTON,
			TRIGGER_TYPES,
			"Event Trigger"
		)
		
		var keybind_trigger_edit: VarEdit = animation_group.add_var_edit()
		keybind_trigger_edit.setup_new_var_edit(
			VarEdit.edit_type.OPTION_BUTTON,
			_get_keybind_names(),
			"Keybind Trigger"
		)

## Used to evaluate a new asset selection and automatically generate [VarEditGroup]s
## for each method.
func _populate_script_configs(sock_edit_group: VarEditGroup):
	# Item 0 is "No Asset" signifying there is no asset to get anims from.
	if sock_edit_group.get_var_edit("Asset Options").get_value() == 0:
		return
	
	var methods: Array[Dictionary] = _get_asset_methods(sock_edit_group)
	
	for i in methods.size():
		var method_group: VarEditGroup = VAR_EDIT_GROUP.instantiate()
		method_group.title = methods[i]["name"]
		
		var trigger_edit: VarEdit = method_group.add_var_edit()
		trigger_edit.setup_new_var_edit(
			VarEdit.edit_type.OPTION_BUTTON,
			TRIGGER_TYPES,
			"Event Trigger"
		)
		
		var keybind_edit: VarEdit = method_group.add_var_edit()
		keybind_edit.setup_new_var_edit(
			VarEdit.edit_type.OPTION_BUTTON,
			_get_keybind_names(),
			"Keybind Trigger"
		)
		
		# Add a [VarEdit] for every parameter.
		for y in methods[i]["args"]:
			var param_edit: VarEdit = method_group.add_var_edit()
			param_edit.title = "arg_" + methods[i]["args"][y]["name"]
			# Convert the parameter type to a [VarEdit] type. Necessary
			# because [VarEdit] implements custom types not found in Variant.Type.
			var param_type: Variant.Type = methods[i][y]["type"]
			var edit_type: VarEdit.edit_type
			match param_type:
				TYPE_STRING:
					edit_type = VarEdit.edit_type.STRING
				TYPE_INT:
					edit_type = VarEdit.edit_type.INT
				TYPE_FLOAT:
					edit_type = VarEdit.edit_type.FLOAT
				TYPE_BOOL:
					edit_type = VarEdit.edit_type.BOOL
				TYPE_VECTOR2:
					edit_type = VarEdit.edit_type.VECTOR2
				TYPE_VECTOR3:
					edit_type = VarEdit.edit_type.VECTOR3
				TYPE_VECTOR4:
					edit_type = VarEdit.edit_type.VECTOR4
				TYPE_COLOR:
					edit_type = VarEdit.edit_type.COLOR
			
			param_edit.setup_new_var_edit(
				edit_type,
				methods[i]["default_args"][y],
				methods[i]["name"]
			)

func _get_asset_anim_players(sock_edit_group: VarEditGroup) -> Array[AnimationPlayer]:
	var asset_options: OptionButton = sock_edit_group.get_var_edit("Asset Options").option_button
	var registry_name: String = asset_options.get_item_text(asset_options.selected)
	
	var path = AssetRegistry.instance.get_asset_registry()[registry_name]
	var scene: Node = AssetRegistry.instance.load_asset_from_path(path)
	
	return scene.find_children("*", "AnimationPlayer", true, false) as Array[AnimationPlayer]

func _get_asset_methods(sock_edit_group: VarEditGroup) -> Array[Dictionary]:
	var asset_options: OptionButton = sock_edit_group.get_var_edit("Asset Options").option_button
	var registry_name: String = asset_options.get_item_text(asset_options.selected)
	
	var path = AssetRegistry.instance.get_asset_registry()[registry_name]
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


## Whenever the settings are changed, nuke the existing settings
## and rebuild them from scratch as whatever is in the UI is the new truth. [br]
## This only runs while editing settings so it shouldn't affect performance.
func _update_socket_group_settings():
	_settings_properties.clear()
	
	for edit_group in sockets_ui_vbox.find_children("*", "VarEditGroup", false, false):
		# Skip any sockets waiting to be freed.
		if edit_group.is_queued_for_deletion():
			continue
		_settings_properties.append(edit_group.get_group_data())
	
	# Sort enforce alphabetical sort so socket UI doesn't change.
	_settings_properties.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["GroupName"].naturalnocasecmp_to(b["GroupName"]) < 0)
	
	# Allows the preview prop button in the settings window to spawn the prop.
	_update_sockets()

## Searches the active_sockets array for an entry with a matching name.
## Returns the socket if found, returns null otherwise.
func _get_socket(sock_name: String) -> AssetSocket:
	for socket in active_sockets:
		if socket.name == sock_name:
			return socket
	return null

## Checks if any registered sockets don't exist and creates them if so.
## After, run through all props and check if they are visible or not.
## NOTE - [VarEditGroup] objects do not need to be updated as they are
## the source of all settings updates. [AssetSocket]s do need updating however.
func _update_sockets():
	var orphaned_sockets: Array = active_sockets.duplicate()
	
	for edit_group in _settings_properties:
		var socket: AssetSocket = _get_socket(edit_group.keys()[0])
		orphaned_sockets.erase(socket)
		# Only spawn a socket if it doesn't already exist
		if socket == null:
			_spawn_sockets(edit_group)
		else:
			socket.parse_socket_settings(edit_group)
	
	# Remove any sockets that no longer have a matching SocketEntry.
	for orphan in orphaned_sockets:
		active_sockets.erase(orphan)
		orphan.queue_free()
	
	# FIXME - Shouldn't be required, sockets should update themselves when they parse
	# the settings
	#_check_prop_visibility()

## Spawns a [AssetSocket] node and attatches it to the matching bone stored
## in sock_sets.
func _spawn_sockets(sock_sets: Dictionary):
	var p_sock: AssetSocket = AssetSocket.new()
	var model_skeleton: Skeleton3D = get_skeleton()
	model_skeleton.add_child(p_sock)
	active_sockets.append(p_sock)
	p_sock.parse_socket_settings(sock_sets[sock_sets.keys()[0]])

# FIXME - Shouldn't be required, sockets should update themselves when they parse
# the settings
### Checks all socket settings and evaluates if any need to be spawned.
### If any existing sockets should no longer exist, they are removed.
#func _check_prop_visibility():
	#for settings in _settings_properties:
		## If this socket should be visible
		#if settings[SocketEntry.setting_keys.VISIBLE]:
			#var a_sock: AssetSocket = _get_socket(
				#settings[SocketEntry.setting_keys.NAME])
			#if a_sock == null:
				## Skip to the next loop
				#continue
			#
			#a_sock.parse_socket_settings(settings)
		## If the socket should no longer be visible
		#else:
			#var a_sock: AssetSocket = _get_socket(
				#settings[SocketEntry.setting_keys.NAME])
			#if a_sock != null:
				#a_sock.unload_asset()
				#break

func _handle_global_mod_message(_key : String, _values : Dictionary):
	# Ignore messages that aren't from the Keybinds mod for Socket Toggling.
	if _key == "KeybindsActionPressed": # String is copied from Keybinds.gd
		for settings in _settings_properties:
			if settings[SocketEntry.setting_keys.TOGGLE_KEYBIND] == _values["action"]:
				settings[SocketEntry.setting_keys.VISIBLE] = !settings[
					SocketEntry.setting_keys.VISIBLE]
				_update_sockets()
				break
		
		# Forward all keybind messages to sockets so they may evaluate if they should
		# do anything in response to events.
		for socket in active_sockets:
			socket.handle_event_messages(_key, _values)

func handle_channel_chat_message(_cheerer_username, _cheerer_display_name, _message, _bits_count):
	for socket in active_sockets:
		socket.handle_channel_chat_message(_cheerer_username, _cheerer_display_name, _message, _bits_count)

func handle_channel_raid(_raider_username, _raider_display_name, _raid_user_count):
	for socket in active_sockets:
		socket.handle_channel_raid(_raider_username, _raider_display_name, _raid_user_count)

func handle_channel_point_redeem(_redeemer_username, _redeemer_display_name, _redeem_title, _user_input):
	for socket in active_sockets:
		socket.handle_channel_point_redeem(_redeemer_username, _redeemer_display_name, _redeem_title, _user_input)
