extends Mod_Base
class_name AssetSockets
## Handles the saving, loading, instantiating, configuration, 
## responding to keybinds, and removal of props.
const SOCKET_ENTRY = preload("uid://cpejw3l8154jw")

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
func _create_socket_entry(settings: Dictionary = {}):
	var entry_box: SocketEntry = SOCKET_ENTRY.instantiate()
	entry_box.skeleton = get_skeleton() # Settings need to know about model bones
	entry_box.socket_modified.connect(_update_socket_entry_settings)
	sockets_ui_vbox.add_child(entry_box)
	
	# If we were passed any settings, populate them.
	if settings != {}:
		entry_box.parse_socket_entry_settings(settings)
	# Otherwise, generate a new settings entry
	else:
		_settings_properties.append(entry_box.get_settings())

## Whenever the settings are changed, nuke the existing settings
## and rebuild them from scratch as whatever is in the UI is the new truth. [br]
## This only runs while editing settings so it shouldn't affect performance.
func _update_socket_entry_settings():
	_settings_properties.clear()
	
	for socket_entry in sockets_ui_vbox.get_children():
		# Skip any sockets waiting to be freed.
		if socket_entry.is_queued_for_deletion():
			continue
		_settings_properties.append(socket_entry.get_settings())
	
	# Sort enforce alphabetical sort so socket UI doesn't change.
	_settings_properties.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a[SocketEntry.setting_keys.VISIBLE].naturalnocasecmp_to(
			SocketEntry.setting_keys.VISIBLE) < 0)
	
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
## NOTE - [SocketsEntry] objects do not need to be updated as they are
## the source of all settings updates. [AssetSockets] do need updating however.
func _update_sockets():
	var orphaned_sockets: Array = active_sockets.duplicate()
	
	for sock_sets in _settings_properties:
		var socket: AssetSocket = _get_socket(sock_sets[SocketEntry.setting_keys.NAME])
		orphaned_sockets.erase(socket)
		# Only spawn a socket if it doesn't already exist
		if socket == null:
			_spawn_sockets(sock_sets)
		else:
			socket.parse_socket_settings(sock_sets)
	
	# Remove any sockets that no longer have a matching SocketEntry.
	for orphan in orphaned_sockets:
		active_sockets.erase(orphan)
		orphan.queue_free()
	
	_check_prop_visibility()

## Spawns a [AssetSocket] node and attatches it to the matching bone stored
## in sock_sets.
func _spawn_sockets(sock_sets: Dictionary):
	var p_sock: AssetSocket = AssetSocket.new()
	var model_skeleton: Skeleton3D = get_skeleton()
	model_skeleton.add_child(p_sock)
	active_sockets.append(p_sock)
	p_sock.parse_socket_settings(sock_sets)

## Checks all socket settings and evaluates if any need to be spawned.
## If any existing sockets should no longer exist, they are removed.
func _check_prop_visibility():
	for settings in _settings_properties:
		# If this socket should be visible
		if settings[SocketEntry.setting_keys.VISIBLE]:
			var a_sock: AssetSocket = _get_socket(
				settings[SocketEntry.setting_keys.NAME])
			if a_sock == null:
				# Skip to the next loop
				continue
			
			a_sock.parse_socket_settings(settings)
		# If the socket should no longer be visible
		else:
			var a_sock: AssetSocket = _get_socket(
				settings[SocketEntry.setting_keys.NAME])
			if a_sock != null:
				a_sock.unload_asset()
				break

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
