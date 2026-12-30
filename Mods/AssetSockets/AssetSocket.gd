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

func parse_socket_settings(sock_sets: Dictionary):
	bone_idx = sock_sets[SocketEntry.setting_keys.BONE_TARGET]
	name = sock_sets[SocketEntry.setting_keys.NAME]
	
	# If the socket should be vislbe and doesn't already have a prop loaded.
	if sock_sets[SocketEntry.setting_keys.VISIBLE]:
		if get_child_count() == 0:
			load_asset(sock_sets)
		
		# If the asset loaded successfully, apply asset configurations.
		if get_child_count() > 0:
			get_child(0).position = sock_sets[SocketEntry.setting_keys.POSITION]
			get_child(0).rotation = sock_sets[SocketEntry.setting_keys.ROTATION]
			get_child(0).scale = sock_sets[SocketEntry.setting_keys.SCALE]
			
			_apply_anim_config(sock_sets)
			_generate_script_binds(sock_sets)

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

func _apply_anim_config(sock_sets: Dictionary):
	# Can't apply an animation config with no prop.
	if get_child_count() == 0:
		return
	
	anim_binds.clear()
	
	# Fetch all AnimationPlayer nodes from the loaded props childern.
	var asset_anim_players: Array = find_children("*", "AnimationPlayer", true, false)
	# Compare every saved config to every loaded AnimationPlayer node.
	for anim_player_sets in sock_sets[SocketEntry.setting_keys.ANIM_PLAYERS]:
		for anim_player in asset_anim_players:
			if anim_player_sets["AnimatorName"] == anim_player.name:
				## Apply configuration to the matching AnimationPlayer node.
				#anim_player.autoplay = anim_player_sets["AutoplayName"]
				# NOTE - Editing autoplay after spawning does nothing, so we just
				# manually implement our own autoplay here.
				if anim_player_sets["AutoplayName"] != "":
					anim_player.play(anim_player_sets["AutoplayName"])
				
				for animation in anim_player_sets["AnimEventPairs"]:
					var event_bind_entry: Dictionary = {
					"AnimatorName": anim_player.name,
					"AnimName": animation,
					"EventName": anim_player_sets["AnimEventPairs"][animation]
					}
					anim_binds.append(event_bind_entry)
				
				# Once an AnimationPlayer has it's matching config applied,
				# move on to the next setting entry.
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

func _generate_script_binds(sock_sets: Dictionary):
	method_binds.clear()
	
	for method in sock_sets["ScriptConfigs"]:
		if method["EventTrigger"] != MethodConfigMenu.events.NO_TRIGGER:
			method_binds.append(method)
			continue
		
		if method["KeybindName"] != "No Keybind":
			method_binds.append(method)
			continue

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
