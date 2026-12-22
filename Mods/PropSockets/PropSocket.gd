extends BoneAttachment3D
class_name PropSocket
## The parent node for all props. This is designed to be flexible and
## agnostic about the props type and capabilities.
##
## This also handles applying the user configurations for the prop
## such as animation event triggers, autoplay settings, and transformations.
##
## This does not handle the Toggle Keybind which is instead handled by the
## [PropSockets] mod itself as it is responsible for tracking socket creation
## and deletion.

var _settings: Dictionary
var event_binds: Array[Dictionary]

func apply_socket_settings(sock_sets: Dictionary) -> Node3D:
	_settings = sock_sets
	bone_idx = sock_sets["BoneTarget"]
	name = sock_sets["Name"]
	
	var prop: Node3D = load_prop()
	
	_apply_user_config(prop)
	_update_prop_transform()
	
	if prop != null:
		return self
	else:
		return null

## Modifies the prop scene transform as the [PropSocket] itself
## is constantly overridden by the Skeleton3D
func _update_prop_transform():
	get_child(0).position = _settings["Position"]
	get_child(0).rotation = _settings["Rotation"]
	get_child(0).scale = _settings["Scale"]

## Attempts to load the passed prop. Returns true if successful.
func load_prop() -> Node:
	var path: String = _settings["PropPath"]
	var file_ext: String = path.get_extension()
	var scene_to_load: Variant # Variant because the root node's type is not certain.
	
	if file_ext == "glb" or file_ext == "gltf":
		# Process the file into a instantiated scene, then pack it
		# for consistency as the following code expects a PackedScene.
		var glb_loader: GLTFDocument = GLTFDocument.new()
		var glb_state: GLTFState = GLTFState.new()
		glb_loader.append_from_file(path, glb_state)
		scene_to_load = glb_loader.generate_scene(glb_state,)
	elif file_ext == "fbx":
		pass
	elif file_ext == "pck":
		pass
	else:
		assert(false, "File Type Not Supported Or Bad Pathway.")
	
	if scene_to_load != null:
		add_child(scene_to_load)
		
		return scene_to_load
	else:
		push_error("Prop could not be loaded.")
		
		# Free the socket as it is not needed without a working prop.
		queue_free()
		return null

func _apply_user_config(prop_scene: Node3D):
	var prop_anim_players: Array = find_children("*", "AnimationPlayer", true, false)
	for anim_player_sets in _settings["AnimPlayers"]:
		for anim_player in prop_anim_players:
			if anim_player_sets["Name"] == anim_player["Name"]:
				anim_player = anim_player as AnimationPlayer
				anim_player.autoplay = anim_player_sets["Autoplay"]
				
				for animation in anim_player_sets["AnimEventPairs"]:
					var event_bind_entry: Dictionary = {
					"AnimPlayerName": anim_player_sets["Name"],
					"AnimName": animation,
					"EventName": anim_player_sets[animation]
					}
					event_binds.append(event_bind_entry)
				break

func handle_event_messages(key: String, values: Dictionary):
	# TODO - Evaluate the event_binds for a matching event trigger
	pass

func handle_channel_chat_message(_cheerer_username, _cheerer_display_name, _message, _bits_count):
	# TODO - Evaluate chat message for validity. If valid, trigger the chat events.
	pass

func handle_channel_raid(_raider_username, _raider_display_name, _raid_user_count):
	# TODO - Evaluate raid for validity. If valid, trigger the raid events.
	pass

func handle_channel_point_redeem(_redeemer_username, _redeemer_display_name, _redeem_title, _user_input):
	# TODO - Evalute the reedem and trigger the corresponding event_bind.
	pass
