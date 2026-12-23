extends Mod_Base
class_name PropRegistry
## Holds a list of user designated file paths that can be polled by other
## mods.

const PROP_GROUP = preload("uid://cl85fj4c62ls3")
# List of directories to (attempt to) search for props.
var folders_with_props: Array[String]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_setup_zip_mount_dir()
	_settings_window = get_settings_window()
	
	var new_group_button: Button = Button.new()
	new_group_button.text = "New Prop Group"
	new_group_button.pressed.connect(_add_prop_group)
	_settings_window.add_child(new_group_button)
	
	# NOTE - Mod executes such that "mod_base.get_settings_window()"
	# doesn't get added as a child when created. This causes problems
	# with _settings_window.add_child() as the window is orphaned and thus
	# does not wait for added children's ready signals, which this mod needs.
	await _settings_window.ready
	
	# Search directories for any prop objects, and load them.
	for path_to_list in folders_with_props:
		# For initial setup, we only care about built in props as no
		# props can be mounted yet.
		if path_to_list.begins_with("res://"):
			var filelist = DirAccessWithMods.get_file_list(path_to_list)
			var group_dict: Dictionary = {
					"GroupName": "Demo Props",
					"Entries": [],
					}
			
			for file_name in filelist:
				var prop_disp_name: String = file_name.trim_suffix(".tscn")
				var prop_path: String = path_to_list.path_join(file_name)
				group_dict["Entries"].append([prop_disp_name, prop_path])
			
			_add_prop_group(group_dict)
	
	for entry in _settings_properties[0]["Entries"]:
		if entry[1].get_extension() == "zip":
			load_prop_from_path(entry[1])

func _setup_zip_mount_dir():
	var mod_path: String = get_mod_path()
	var props_path: String = mod_path.path_join("Props")
	
	folders_with_props.append(props_path)
	
	# Add a directory with the same path, but relative to the binary. This will
	# let runtime-loaded files override internal files.
	if props_path.begins_with("res://"):
		folders_with_props.append(
			OS.get_executable_path().get_base_dir().path_join(
				props_path.substr(len("res://"))))

func _add_prop_group(group_sets: Dictionary = {}):
	if group_sets == {}:
		group_sets["GroupName"] = "Group " + str(_settings_window.get_child_count())
		group_sets["Entries"] = []
	
	var prop_group: PropGroup = PROP_GROUP.instantiate()
	_settings_window.add_child(prop_group)
	
	prop_group.setup_group_from_sets(group_sets)
	_update_group_entries()

func _update_group_entries():
	_settings_properties.clear()
	
	for group in _settings_window.find_children("*", "PropGroup", false, false):
		var group_dict: Dictionary = {"GroupName": group.title, "Entries": []}
		group_dict["Entries"] = group.get_all_entry_data()
		_settings_properties.append(group_dict)

## Returns an array containing the names of all groups.
func get_group_names() -> Array[String]:
	var group_names: Array[String] = []
	for group in _settings_properties:
		group_names.append(group["GroupName"])
	return group_names

## Returns all registered props by default in a dictionary formatted as
## {"UserPropName": "system_file_path"}. If a group_name is passed, this
## instead returns only props registered under that group name.
func get_prop_registry(group_name: String = "") -> Dictionary:
	var registry: Dictionary = {}
	
	if group_name != "":
		for group in _settings_properties:
			if group["GroupName"] == group_name:
				for entry in group["Entries"]:
					registry[entry[0]] = entry[1]
	else:
		for group in _settings_properties:
			pass
	
	return registry

## Takes a passed system file path and loads the file into a scene.
## Valid file paths are ".glb", ".gltf", ".fbx", and Godot scenes exported as ".zip". [br]
## Returns null on a failed load.
##
## ".fbx" is the least reliable as it is the least supported by Godot. Try re-exporting
## as a ".glb" or ."gltf" if having major issues with an ".fbx" file.
func load_prop_from_path(prop_path: String) -> Node:
	var file_ext: String = prop_path.get_extension()
	
	if file_ext == "glb" or file_ext == "gltf":
		# Process the file into a instantiated scene, then pack it
		# for consistency as the following code expects a PackedScene.
		var glb_loader: GLTFDocument = GLTFDocument.new()
		var glb_state: GLTFState = GLTFState.new()
		glb_loader.append_from_file(prop_path, glb_state)
		var scene: Node = glb_loader.generate_scene(glb_state)
		if scene != null:
			return scene
		else:
			return null
	elif file_ext == "fbx":
		var fbx_loader: FBXDocument = FBXDocument.new()
		var fbx_state: FBXState = FBXState.new()
		fbx_loader.append_from_file(prop_path, fbx_state)
		var scene: Node = fbx_loader.generate_scene(fbx_state)
		return scene
	elif file_ext == "zip":
		var zip_loader: DirAccessWithMods = DirAccessWithMods.new()
		zip_loader.add_zip(prop_path)
		
		var file_to_load: String = "res://"

		var zr: ZIPReader = ZIPReader.new()
		zr.open(prop_path)
		
		var read_array: Array[String] = []
		for line in zr.get_files():
			read_array.append(line)
			var path_ext: String = line.get_extension()
			if path_ext == "tscn" or path_ext == "scn":
				file_to_load += line
				break
		
		var drwm: DirAccessWithMods = DirAccessWithMods.new()
		drwm.add_zip(prop_path)
		
		var scene = ResourceLoader.load(file_to_load)
		get_skeleton().add_child(scene.instantiate())
		return scene.instantiate()
	else:
		assert(false, "File Type Not Supported Or Bad Pathway.")
		return null
