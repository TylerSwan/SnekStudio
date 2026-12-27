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

var event_binds: Array[Dictionary]

func parse_socket_settings(sock_sets: Dictionary):
	bone_idx = sock_sets[SocketEntry.setting_keys.BONE_TARGET]
	name = sock_sets[SocketEntry.setting_keys.NAME]
	
	# If the socket should be vislbe and doesn't already have a prop loaded.
	if sock_sets[SocketEntry.setting_keys.VISIBLE]:
		if get_child_count() == 0:
			load_asset(sock_sets[SocketEntry.setting_keys.ASSET_NAME])
		
		_update_asset_transform()
		_apply_anim_config(null)

## Modifies the prop scene transform as the [PropSocket] itself
## is constantly overridden by the Skeleton3D
func _update_asset_transform():
	get_child(0).position = _settings["Position"]
	get_child(0).rotation = _settings["Rotation"]
	get_child(0).scale = _settings["Scale"]

## Attempts to load the passed prop. Returns true if successful.
func load_asset(asset_registry_name: String):
	pass

func unload_asset():
	get_child(0).queue_free()

func _apply_anim_config(prop_scene: Node3D):
	var prop_anim_players: Array = find_children("*", "AnimationPlayer", true, false)
	for anim_player_sets in _settings[SocketEntry.setting_keys.ANIM_PLAYERS]:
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
