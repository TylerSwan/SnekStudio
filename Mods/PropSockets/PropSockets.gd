extends Mod_Base
class_name PropSockets
## Handles the saving, loading, instantiating, configuration, 
## responding to keybinds, and removal of props.
const SOCKET_ENTRY = preload("uid://cpejw3l8154jw")

var prop_registry: Dictionary
var sockets_ui_vbox: VBoxContainer
var active_sockets: Array[PropSocket]
var mapped_keybinds: Array[String]

func _ready() -> void:
	_settings_window = get_settings_window()
	
	var new_socket_button: Button = Button.new()
	new_socket_button.text = "Add Socket"
	new_socket_button.button_up.connect(_create_socket_entry)
	_settings_window.add_child(new_socket_button)
	
	# HACK - This is a workaround to create a button that is always
	# ontop of the UI. Ideally this is replaced by a built in way to create
	# an always ontop item.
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
	entry_box.socket_modified.connect(_update_socket_settings)
	entry_box.delete_socket.connect(_delete_socket)
	sockets_ui_vbox.add_child(entry_box)
	
	# If we were passed any settings, populate them.
	if settings != {}:
		entry_box.parse_socket_settings(settings)
	# Otherwise, generate a new settings entry
	else:
		_settings_properties.append(entry_box.get_socket_settings())

## Delete the _settings_properties entry for this socket, then free
## the socket if it exists.
func _delete_socket(sock_name: String):
	# Clear the active socket and prop.
	var sock_idx: int = _get_settings_idx_by_name(sock_name)
	active_sockets[sock_idx].queue_free()
	active_sockets.remove_at(sock_idx)
	# Erase the settings entry for that socket.
	_settings_properties.remove_at(_get_settings_idx_by_name(sock_name))

## Whenever the settings are changed, nuke the existing settings
## and rebuild them from scratch as whatever is in the UI is the new truth. [br]
## This only runs while editing settings so it shouldn't affect performance.
func _update_socket_settings():
	_settings_properties.clear()
	
	for i in sockets_ui_vbox.get_children():
		_settings_properties.append(i.get_socket_settings())
	
	# Sort enforce alphabetical sort so socket UI doesn't change.
	_settings_properties.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["Name"].naturalnocasecmp_to(b["Name"]) < 0)
	
	# Allows the preview prop button in the settings window to spawn the prop.
	_update_sockets()

## Takes the name of a prop socket and searches the _settings_properties
## for a matching entry. Returns it if found, returns -1 if not.
func _get_settings_idx_by_name(sock_name: String) -> int:
	var setts: Dictionary = {}
	
	for settings in _settings_properties:
		if settings["Name"] == sock_name:
			setts = settings
			break
	
	return _settings_properties.find(setts)

## Searches the active_sockets array for an entry with a matching name.
## If found, returns it's index. Failure returns -1
func _get_socket_idx_by_name(sock_name: String) -> int:
	for socket in active_sockets:
		if socket.name == sock_name:
			return active_sockets.find(socket)
	return -1

## Used to ensure all sockets update the same way every time.
func _update_sockets():
	_check_prop_visibility()

## Spawns a [PropSocket] node and attatches it to the matching bone stored
## in sock_sets.
func _spawn_socket_with_prop(sock_sets: Dictionary):
	var p_sock: PropSocket = PropSocket.new()
	var model_skeleton: Skeleton3D = get_skeleton()
	model_skeleton.add_child(p_sock)
	
	# If the prop successfuly loads,
	if p_sock.apply_socket_settings(sock_sets) != null:
		active_sockets.append(p_sock)
	else:
		p_sock.queue_free()
		push_error("Failed to load prop, socket was not created.")

## Checks all socket settings and evaluates if any need to be spawned.
## If any existing sockets should no longer exist, they are removed.
func _check_prop_visibility():
	for settings in _settings_properties:
		# If this socket should be visible
		if settings["Visible"]:
			# If the index is greater than -1, the socket exists.
			if _get_socket_idx_by_name(settings["Name"]) >= 0:
				# Skip to the next loop
				continue
			
			_spawn_socket_with_prop(settings)
		# If the socket should no longer be visible
		else:
			var sock_idx: int = _get_socket_idx_by_name(settings["Name"])
			
			# If sock_idx isn't -1, the socket exists.
			if sock_idx >= 0:
				_delete_socket(settings["Name"])
				break

func _handle_global_mod_message(_key : String, _values : Dictionary):
	# Ignore messages that aren't from the Keybinds mod for Socket Toggling.
	if _key == "KeybindsActionPressed": # String is copied from Keybinds.gd
		for settings in _settings_properties:
			if settings["ToggleKeybind"] == _values["action"]:
				settings["Visible"] = !settings["Visible"]
				_update_sockets()
				break
		
		# Forward all keybind messages to sockets so they may evaluate if they should
		# do anything in response to events.
		for socket in active_sockets:
			socket.handle_event_messages(_key, _values)

func handle_channel_chat_message(_cheerer_username, _cheerer_display_name, _message, _bits_count):
	pass

func handle_channel_raid(_raider_username, _raider_display_name, _raid_user_count):
	pass

func handle_channel_point_redeem(_redeemer_username, _redeemer_display_name, _redeem_title, _user_input):
	pass
