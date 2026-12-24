extends FoldableContainer
class_name SocketEntry

#region Node References
# Name Box Nodes
@onready var name_edit: LineEdit = $"VBoxContainer/Name Box/LineEdit"

# Bone selection box
@onready var bone_options: OptionButton = $"VBoxContainer/Bone Target/Bone Options"

# Keybind Box
@onready var keybind_options: OptionButton = $"VBoxContainer/Keybind Selection/Keybind Options"

# Prop selection button. Opens a FileDialogue
@onready var prop_selector: Button = $"VBoxContainer/Prop Selector/Prop Selector"
# Hidden dropdown menu for when the user selects a prop that requires additional config.
@onready var advanced_prop_settings: FoldableContainer = $"VBoxContainer/Advanced Prop Settings"
@onready var animation_configuration: FoldableContainer = $"VBoxContainer/Advanced Prop Settings/VBoxContainer/Animation Configuration"
@onready var script_configuration: FoldableContainer = $"VBoxContainer/Advanced Prop Settings/VBoxContainer/Script Configuration"

# Position Widget
@onready var position_setting_widget_vector_3_: VectorSettingWidget = $"VBoxContainer/Position Offset Box/PositionSettingWidget(Vector3)"

# Rotation Widget
@onready var rotation_setting_widget_vector_3_: VectorSettingWidget = $"VBoxContainer/Rotation Offset Box/RotationSettingWidget(Vector3)"

# Scale Widget
@onready var scale_setting_widget_vector_3_: VectorSettingWidget = $"VBoxContainer/Scale Offset Box/ScaleSettingWidget(Vector3)"

# Preview checkbox, allows user to manually set the prop to showing while editing.
@onready var prop_visible: CheckBox = $"VBoxContainer/Prop Visible"

# The text edit used to trigger socket deletion.
@onready var delete_line_edit: LineEdit = $"VBoxContainer/Delete Box/Delete Line Edit"
#endregion

## How long we wait before updating the name of this socket after it
## has been changed.
const NAME_UPDATE_DELAY: float = .5
var delay_timer: Timer

# Configuration for readability is too much, so I prebuilt it.
const ANIM_PLAYER_CONFIG_MENU = preload("uid://blf3dpl3blet3")

# Tracks created anim_player windows.
var anim_player_menus: Array[AnimPlayerConfigMenu]

# Gets added to all socket names so ensure no conflict with existing nodes.
const SOCKET_SUFFIX: String = "_p_sock"

const TRANSFORM_STEP: float = .01
## Use negative for min, positive for max.
const POS_MIN_MAX: int = 20

## Broadcasts the name of the modified socket so
## PropSockets knows wich socket to modify.
signal socket_modified
## Used to signal the [PropSockets] mod to remove this socket.
signal delete_socket(sock_name: String)
var skeleton: Skeleton3D
var full_prop_path: String = ""

func _ready() -> void:
	name_edit.text_changed.connect(_queue_socket_name_update)
	bone_options.button_down.connect(_populate_bones)
	bone_options.item_selected.connect(socket_modified.emit.unbind(1))
	keybind_options.button_down.connect(_populate_action_names)
	keybind_options.item_selected.connect(socket_modified.emit.unbind(1))
	prop_selector.button_up.connect(_open_prop_file_dialogue)
	
	position_setting_widget_vector_3_.value_changed.connect(socket_modified.emit.unbind(1))
	position_setting_widget_vector_3_.step = TRANSFORM_STEP
	position_setting_widget_vector_3_.max_value = POS_MIN_MAX
	position_setting_widget_vector_3_.min_value = -POS_MIN_MAX
	
	rotation_setting_widget_vector_3_.value_changed.connect(socket_modified.emit.unbind(1))
	rotation_setting_widget_vector_3_.step = TRANSFORM_STEP
	rotation_setting_widget_vector_3_.max_value = 360 # Prevent excessive rotation
	rotation_setting_widget_vector_3_.min_value = -360 # Prevent excessive rotation
	
	scale_setting_widget_vector_3_.value_changed.connect(socket_modified.emit.unbind(1))
	scale_setting_widget_vector_3_.step = TRANSFORM_STEP
	scale_setting_widget_vector_3_.min_value = TRANSFORM_STEP # Prevent 0 or Negatives
	scale_setting_widget_vector_3_.value = Vector3.ONE
	
	prop_visible.button_up.connect(socket_modified.emit)
	
	delete_line_edit.text_changed.connect(_delete_socket)

# Creates a [Timer] node when the user starts tying. If a [Timer] already exists,
# this instead refreshes that timer. [br]
# Prevents writing incomplete data to the _settings_properties as the user types.
func _queue_socket_name_update(_new_name: String):
	if delay_timer == null:
		delay_timer = Timer.new()
		delay_timer.one_shot = true
		delay_timer.timeout.connect(func(): delay_timer.queue_free())
		delay_timer.timeout.connect(socket_modified.emit)
		delay_timer.timeout.connect(func(): title = name_edit.text)
		add_child(delay_timer)
	
	# Reset the timer every time the text changes to keep pace with user typing.
	delay_timer.start(NAME_UPDATE_DELAY)

# Fetch the existing model armature and create an item entry
# on the options button for each available bone.
func _populate_bones():
	for i in skeleton.get_bone_count() -1:
		# Option Item index matches the bone index,
		bone_options.add_item(skeleton.get_bone_name(i), i)

# Fetch the existing action map from godot's input system, then filter it
# so only binds with the prefix "kb_" are presented. [br]
# Trims the "kb_" prefix off for displaying names to the user.
func _populate_action_names():
	for action in InputMap.get_actions():
			if action.begins_with("kb_"):
				# Trim the name so it's more human readable for the user
				var bind_display_name: String = action.trim_prefix("kb_")
				# NOTE - Index here doesn't matter outside of the keybind_options node.
				keybind_options.add_item(bind_display_name, keybind_options.item_count)

func _open_prop_file_dialogue():
	var fd: FileDialog = FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM # Enable file selection anywhere on the system.
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	get_tree().current_scene.add_child(fd)
	fd.popup_centered_clamped() # Unhide the window
	
	# TODO - implement graceful failure of file selection.
	
	await fd.file_selected
	full_prop_path = fd.current_path
	prop_selector.text = fd.current_file
	
	socket_modified.emit()
	fd.queue_free()
	
	if full_prop_path != "":
		_evaluate_packed_scene(full_prop_path)

func _evaluate_packed_scene(path: String):
	# Load the prop into a PackedScene for inspection.
	
	var packed_scene: PackedScene = PackedScene.new()
	
	var file_ext: String = path.get_extension()
	if file_ext == "glb" or file_ext == "gltf":
		# Process the file into a instantiated scene, then pack it
		# for consistency as the following code expects a PackedScene.
		var glb_loader: GLTFDocument = GLTFDocument.new()
		var glb_state: GLTFState = GLTFState.new()
		glb_loader.append_from_file(path, glb_state)
		var scene = glb_loader.generate_scene(glb_state,)
		packed_scene.pack(scene)
	elif file_ext == "fbx":
		pass
	elif file_ext == "pck":
		pass
	else:
		assert(false, "File Type Not Recognized Or Supported")
	
	var prop_state: SceneState = packed_scene.get_state()
	var animators: Array[Dictionary]
	# Process the prop looking for all AnimationPlayer nodes and create a 
	# dict for each one containing the player name, anim list, and autoplay target.
	for i in range(prop_state.get_node_count()):
		if prop_state.get_node_type(i) == "AnimationPlayer":
			var animator_dict: Dictionary = {
				"Name": prop_state.get_node_name(i),
				"Autoplay": "",
				"AnimEventPairs": {},
			}
			
			# Search properties for autoplay target and all animation names.
			for properties in range(prop_state.get_node_property_count(i)):
				var prop_name: String = prop_state.get_node_property_name(i,properties)
				var prop_val: Variant = prop_state.get_node_property_value(i,properties)
				
				if prop_name == "autoplay":
					animator_dict["Autoplay"] = prop_val
				
				if prop_name == "libraries/":
					if prop_val is AnimationLibrary:
						# Use a_name as key, then assign a blank event value.
						for a_name in prop_val.get_animation_list():
							animator_dict["AnimEventPairs"][a_name] = ""
			
			animators.append(animator_dict)
	
	for anim_player in animators:
		_create_anim_player_window(anim_player)
	
	# Reference for any found script. Only valid for Godot .pck files.
	# Only one script may exist.
	var script: GDScript = null
	pass

func _create_anim_player_window(anim_player: Dictionary):
	var anim_config_menu: AnimPlayerConfigMenu = ANIM_PLAYER_CONFIG_MENU.instantiate()
	animation_configuration.add_child(anim_config_menu)
	anim_config_menu.setup_animator_menu(anim_player)
	anim_player_menus.append(anim_config_menu)
	anim_config_menu.anim_player_changed.connect(socket_modified.emit)

## Returns a dictionary containing the settings for this object in
## a custom format. 
func get_socket_settings() -> Dictionary:
	var set_dict: Dictionary = {}
	
	set_dict["Name"] = name_edit.text + SOCKET_SUFFIX
	set_dict["BoneTarget"] = bone_options.selected
	set_dict["PropPath"] = full_prop_path
	
	set_dict["AnimPlayers"] = []
	for i in anim_player_menus:
		set_dict["AnimPlayers"].append(i.anim_player_dict)
		
	# NOTE - Keybinds.gd sends input events with the prefix already trimmed
	set_dict["ToggleKeybind"] = keybind_options.get_item_text(keybind_options.selected)
	
	set_dict["Position"] = position_setting_widget_vector_3_.value
	set_dict["Rotation"] = rotation_setting_widget_vector_3_.value
	set_dict["Scale"] = scale_setting_widget_vector_3_.value
	set_dict["Visible"] = prop_visible.button_pressed
	
	return set_dict

## Takes a passed settings dictionary and rebuilds the setting window to match.
func parse_socket_settings(set_dict: Dictionary):
	# Trim the suffix for the user
	name_edit.text = set_dict["Name"].trim_suffix(SOCKET_SUFFIX)
	full_prop_path = set_dict["PropPath"]
	
	# Bones list must be populated before we can select the matching entry
	_populate_bones()
	bone_options.select(set_dict["BoneTarget"])
	
	for anim_player in set_dict["AnimPlayers"]:
		_create_anim_player_window(anim_player)
	# We store the keybind name not the index, and the [OptionButton]
	# does not allow searching by item text, so this forces the line to look
	# correct until the user clicks it, at which point it will repopulate itself.
	keybind_options.add_item(set_dict["ToggleKeybind"].trim_prefix("kb_"))
	position_setting_widget_vector_3_.set_value_no_signal(set_dict["Position"])
	rotation_setting_widget_vector_3_.set_value_no_signal(set_dict["Rotation"])
	scale_setting_widget_vector_3_.set_value_no_signal(set_dict["Scale"])
	prop_visible.button_pressed = set_dict["Visible"]

## Evaluates the passed text from the "delete_line_edit" [LineEdit]. If the string is
## a match to the word "Delete" (Non case-sensitive), the socket will be removed.
func _delete_socket(text: String):
	if text.to_lower() == "delete":
		delete_socket.emit(name_edit.text + SOCKET_SUFFIX)
		queue_free()
