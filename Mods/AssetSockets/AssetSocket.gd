extends BoneAttachment3D
class_name AssetSocket
## The parent node for all props. This is designed to be flexible and
## agnostic about the props type and capabilities.
##
## This also handles applying the user configurations for the prop
## such as animation event triggers, autoplay settings, and transformations.
##
## This does not handle the Toggle Keybind which is instead handled by the
## [PropSockets] mod itself as it is responsible for tracking socket creation
## and deletion.

var anim_binds: Array[Dictionary]
var method_binds: Array[Dictionary]
var animators: Array[AnimationPlayer]

func parse_socket_settings(sock_setts: Dictionary):
	name = "p_sock_" + sock_setts.keys()[0]
	if sock_setts["VarEdits"]["Bone Target"]["Value"] != null:
		bone_idx = sock_setts["VarEdits"]["Bone Target"]["Value"][1] #IDX is second
	
	# If the socket should be visible and doesn't already have a prop loaded.
	if sock_setts["VarEdits"]["Visible"]["Value"]:
		if get_child_count() == 0:
			load_asset(sock_setts)
		
		# If the asset loaded successfully, apply asset configurations.
		if get_child_count() > 0:
			get_child(0).position = sock_setts["VarEdits"]["Position Offset"]["Value"]
			get_child(0).rotation = sock_setts["VarEdits"]["Rotation Offset"]["Value"]
			get_child(0).scale = sock_setts["VarEdits"]["Scale"]["Value"]
			
			_apply_anim_config(sock_setts["SubGroups"]["Animator Settings"])
			_generate_script_binds(sock_setts["SubGroups"]["Script Settings"])

## Attempts to load the passed prop. Skips loading if we alerady haev a loaded
## child object. Prop is loaded by calling the [AssetRegistry] and using the
## saved asset_name from the UI selection to retrieve the file path.
func load_asset(sock_sets: Dictionary):
	# Don't spawn anything if we already have an asset loaded
	
	var asset_name: String = sock_sets[SocketEntry.setting_keys.ASSET_NAME]
	var path = AssetRegistry.instance.get_asset_registry()[asset_name]
	add_child(AssetRegistry.instance.load_asset_from_path(path))

func unload_asset():
	# If we don't have an asset to free, do nothing.
	if get_child_count() == 0:
		return
	
	get_child(0).queue_free()

func _apply_anim_config(animator_group_setts: Dictionary):
	# Can't apply an animation config with no prop.
	if get_child_count() == 0:
		return
	
	anim_binds.clear()
	
	# Fetch all AnimationPlayer nodes from the loaded props childern.
	var asset_anim_players: Array = find_children("*", "AnimationPlayer", true, false)
	# For every AnimatorGroup in the settings
	for animator_setts in animator_group_setts:
		# For every AnimationPlayer discovered among children
		for anim_player in asset_anim_players:
			# If that animator's name matches our AnimatorGroup's name
			if animator_setts.keys()[0] == anim_player.name:
				# For every animation in that AnimatorGroup
				for animation_group_setts in animator_setts["SubGroups"]:
					if animation_group_setts["VarEdits"]["Autoplay Override"]["Value"]:
						anim_player.play(animation_group_setts.keys()[0])
					
					# Generate the anim bind entry for this animation
					var anim_bind_entry: Dictionary = {
						"AnimatorName": anim_player.name,
						"AnimName": animation_group_setts.keys()[0],
						"EventName": animation_group_setts["VarEdits"]["Event Trigger"]["Value"],
						"KeybindName": animation_group_setts["VarEdits"]["Keybind Trigger"]["Value"]
					}
					anim_binds.append(anim_bind_entry)
					
					# Move on once the anim bind is generated
					break

func _process_animation_trigger(bind_entry: Dictionary):
	# Can't apply an animation config with no prop.
	if get_child_count() == 0:
		return
	
	# Fetch all AnimationPlayer nodes from the loaded props childern.
	var asset_anim_players: Array = find_children("*", "AnimationPlayer", true, false)
	# Compare every saved config to every loaded AnimationPlayer node.
	for anim_player in asset_anim_players:
		if bind_entry["AnimatorName"] == anim_player.name:
			anim_player.play(bind_entry["AnimName"])
			return

func _generate_script_binds(script_setts: Dictionary):
	method_binds.clear()
	
	for method_group_setts in script_setts["SubGroups"]:
		var method_bind: Dictionary = {
			"MethodName": method_group_setts.keys()[0],
			"Event Trigger": method_group_setts["VarEdits"]["Event Trigger"],
			"Keybind Trigger": method_group_setts["VarEdits"]["Keybind Trigger"],
			"args": [],
		}
		
		for v_edit_data in method_group_setts["VarEdits"]:
			if v_edit_data["FieldName"].begins_with("arg_"):
				method_bind["args"].append(v_edit_data["Value"])
		
		method_binds.append(method_bind)

func call_bound_method(scene: Node, method_name: String, args: Array):
	# Find and cache the original method so we can use it's default
	# arguments.
	var called_method: Dictionary
	for method in scene.get_method_list():
		if method["name"] == method_name:
			called_method = method
			break
	
	var adjusted_args: Array
	
	for arg in args:
		var arg_idx: int = args.find(arg)
		
		## NOTE - bool is omitted as it must always have a value assigned to it.
		## So the match case will default and use the UI's bool value.
		match type_string(arg):
			# If no user parameter is defined set it to null.
			"String":
				if arg == "":
					adjusted_args.append(called_method["args"][arg_idx])
			"int":
				if arg == NAN:
					adjusted_args.append(called_method["args"][arg_idx])
			"float":
				if arg == NAN:
					adjusted_args.append(called_method["args"][arg_idx])
			"Vector2":
				if arg == null:
					adjusted_args.append(called_method["args"][arg_idx])
			"Vector3":
				if arg == null:
					adjusted_args.append(called_method["args"][arg_idx])
			"Vector4":
				if arg == null:
					adjusted_args.append(called_method["args"][arg_idx])
			"Color":
				if arg == null:
					adjusted_args.append(called_method["args"][arg_idx])
			_:
				adjusted_args.append(arg)
	
	scene.callv(method_name, adjusted_args)

func handle_event_messages(key: String, values: Dictionary):
	if key == "KeybindsActionPressed": # String is copied from Keybinds.gd
			for bind in anim_binds:
				if bind["EventName"] == values["action"]:
					_process_animation_trigger(bind)
			for bind in method_binds:
				if bind["KeybindName"] == values["action"]:
					# NOTE - If bind["Args"] is empty, parameter defaults will be used instead.
					get_child(0).callv(bind["MethodName"], bind["Args"])


func handle_channel_chat_message(_cheerer_username, _cheerer_display_name, _message, _bits_count):
	for bind in method_binds:
		if bind["EventTrigger"] == MethodConfigMenu.events.TWITCH_BITS:
			if get_child_count() > 0:
				call_bound_method(get_child(0), bind["MethodName"], bind["Args"])

func handle_channel_raid(_raider_username, _raider_display_name, _raid_user_count):
	for bind in method_binds:
		if bind["EventTrigger"] == MethodConfigMenu.events.TWITCH_RAID:
			# NOTE - If bind["Args"] is empty, parameter defaults will be used instead.
			call_bound_method(get_child(0), bind["MethodName"], bind["Args"])

func handle_channel_point_redeem(_redeemer_username, _redeemer_display_name, _redeem_title, _user_input):
	for bind in method_binds:
		if bind["EventTrigger"] == MethodConfigMenu.events.TWITCH_REDEEM:
			# NOTE - If bind["Args"] is empty, parameter defaults will be used instead.
			call_bound_method(get_child(0), bind["MethodName"], bind["Args"])
