extends Mod_Base
class_name AssetRegistry
## A mod designed to hold quick access references to asset objects and load them
## at runtime.
##
## This class allows for mods to build in their own asset objects or
## for users to create entries with arbitrary file paths.
##
## Currently supports the file types [fbx, gltf, glb, tscn, scn, zip, svg, png, jpg]

## Names exlude the "." as String.get_extension() doesn't return the "." [br]
## [b]Warning:[/b] The "tscn" and "scn" types are only here for built in and 
## runtime mounted assets. Do not attempt to import these from outside the
## project at runtime. 
const SUPPORTED_FILE_TYPES: Array[String] = [
	"fbx", "gltf", "glb", "tscn", "scn", "zip", "svg", "png", "jpg"
]

const ASSET_GROUP = preload("uid://cl85fj4c62ls3")
# List of directories to (attempt to) search for assets.
var folders_with_assets: Array[String]

static var instance: AssetRegistry

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Singleton pattern for quick access. There should never bee multiple copies
	# of this mod.
	if instance == null:
		instance = self
	else:
		get_app().mods.remove_mod(self)
		queue_free()
	
	#_setup_zip_mount_dir()
	_settings_window = get_settings_window()
	
	var registry_button_box: HBoxContainer = HBoxContainer.new()
	registry_button_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	registry_button_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_settings_window.add_child(registry_button_box)
	
	var new_group_button: Button = Button.new()
	new_group_button.text = "New Asset Group"
	new_group_button.pressed.connect(_add_asset_group)
	registry_button_box.add_child(new_group_button)
	
	var import_zip_as_group_button: Button = Button.new()
	import_zip_as_group_button.text = "Import zip file as group"
	import_zip_as_group_button.button_up.connect(_open_zip_selector)
	registry_button_box.add_child(import_zip_as_group_button)
	
	# NOTE - Mod executes such that "mod_base.get_settings_window()"
	# doesn't get added as a child when created. This causes problems
	# with _settings_window.add_child() as the window is orphaned and thus
	# does not wait for added children's ready signals, which this mod needs.
	await _settings_window.ready
	
	# Retrieves the active mod list and loads all asset objects in the "Objects" folder.
	get_app().mods.mod_list_changed.connect(_retreive_mod_assets)
	_retreive_mod_assets()

## Creates a registry group and adds it to the UI. If a settings dictionary
## is passed, the group will initialize using those settings.
## If editable is false, the group will not be renamable, cannot have new entires
## added by the user, and cannot be deleted.
func _add_asset_group(group_sets: Dictionary = {}, editable: bool = true):
	if group_sets == {}:
		group_sets["GroupName"] = "Group " + str(_settings_window.get_child_count())
		group_sets["Entries"] = []
	
	var asset_group: AssetGroup = ASSET_GROUP.instantiate()
	_settings_window.add_child(asset_group)
	
	asset_group.setup_group_from_sets(group_sets, editable)
	asset_group.group_changed.connect(_update_group_entries)
	_update_group_entries()

func _open_zip_selector() -> void:
	var file_dialog = FileDialog.new()
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_ANY
	file_dialog.add_filter("*.zip")
	file_dialog.file_selected.connect(_make_group_for_zip)
	add_child(file_dialog)
	file_dialog.popup_centered()

## Takes a path to a zip file and searches them for any Godot sene files.
## Found files have an ObjectRegistry entry automatically configured.
## After parsing the zip files, an ObjectRegistryGroup is created with
## those files as entries.
func _make_group_for_zip(zip_path: String):
	DirAccessWithMods.add_zip(zip_path)
	var mounted_paths = DirAccessWithMods.generate_mounted_zip_paths(zip_path)
	
	var group_dict: Dictionary = {
		"GroupName": zip_path.get_file().get_basename(), 
		"Entries": []
		}
	
	for path in mounted_paths:
		if path.ends_with("scn"):
			var e_sets: Array
			var file_name_no_suf: String = path.get_file().get_basename()
			var trim_index: int = file_name_no_suf.rfind("-")
			var sub_str: String = file_name_no_suf.substr(trim_index + 1)
			e_sets.append(sub_str)
			e_sets.append(path)
			
			group_dict["Entries"].append(e_sets)
	
	_add_asset_group(group_dict)

## Clears the existing settings entry then regenerates them from the
## registry UI.
func _update_group_entries():
	_settings_properties.clear()
	
	for group in _settings_window.find_children("*", "AssetGroup", false, false):
		if not group.is_queued_for_deletion():
			var group_dict: Dictionary = {"GroupName": group.title, "Entries": []}
			group_dict["Entries"] = group.get_all_entry_data()
			_settings_properties.append(group_dict)

## Polls every mod to see if it implements any built in objects. Objects must
## be stored in a folder named "Objects" for this to work.
func _retreive_mod_assets():
	# Solves an edge case where the user deleting the Registry mod would
	# signal that the mods changed, calling this function again.
	if is_queued_for_deletion():
		return
	
	var loaded_mods: Array[Mod_Base] = get_app().mods.get_active_mods(false)
	
	for mod in loaded_mods:
		# Do not rebuild already loaded assets groups.
		var exists: bool = false
		var path_check: String = mod.get_mod_path().get_file()
		for sets in _settings_properties:
			if sets["GroupName"] == "built_in_" + path_check:
				exists = true
		
		if exists:
			continue
		
		# Load all scene files from this mods file system.
		var mod_dirs: Array = mod.get_files_in_directory(mod.get_mod_path(), false, true)
		for dir in mod_dirs:
			var dir_name: String = dir.get_file()
			# FIXME - "objects" is here to accomodate legacy mods, but ideally
			# if things align around this in the future, we can remove "objects"
			if dir_name.to_lower() == "objects" or dir_name.to_lower() == "assets":
				# Both ".tscn" and ".scn" files end with "scn". So with the way
				# the suffix filter in get_files_in_directory() works this gets
				# both types at once.
				var files: Array = mod.get_files_in_directory(dir, true, false, "scn")
				
				# Create a settings dict for the group to be generated.
				var group_dict: Dictionary = {
					"GroupName": "built_in_" + mod.get_mod_path().get_file(),
					"Entries": []}
				for file_path in files:
					# Only add allowed file types.
					if _is_supported_type(file_path):
						var asset_disp_name: String = file_path.get_file().get_basename()
						group_dict["Entries"].append([asset_disp_name, file_path])
				
				# Spawn the group as uneditable.
				_add_asset_group(group_dict, false)

## Returns an array containing the names of all groups. Useful for filtering.
func get_group_names() -> Array[String]:
	var group_names: Array[String] = []
	for group in _settings_properties:
		group_names.append(group["GroupName"])
	return group_names

## Returns all registered assets by default in a dictionary formatted as
## {"UserAssetName": "system_file_path"}. If a group_name is passed, this
## instead returns only assets registered under that group name.
func get_asset_registry(group_name: String = "") -> Dictionary:
	var registry: Dictionary = {}
	
	# If a group name was passed, only return the registry for that group.
	if group_name != "":
		for group in _settings_properties:
			if group["GroupName"] == group_name:
				for entry in group["Entries"]:
					registry[entry[0]] = entry[1]
	# Return the entire registry.
	else:
		for group in _settings_properties:
			for entry in group["Entries"]:
				registry[entry[0]] = entry[1]
	
	return registry

## Takes a passed system file path and loads the file into a scene.
## Valid file paths are ".glb", ".gltf", ".fbx", and Godot scenes exported as ".zip". [br]
## Returns null on a failed load.
##
## ".fbx" is the least reliable as it is the least supported by Godot. Try re-exporting
## as a ".glb" or ."gltf" if having major issues with an ".fbx" file.
static func load_asset_from_path(asset_path: String) -> Node:
	var file_ext: String = asset_path.get_extension()
	# Use [GLTFDocument] and [GLTFState] to parse the file into a godot scene.
	if file_ext == "glb" or file_ext == "gltf":
		var glb_loader: GLTFDocument = GLTFDocument.new()
		var glb_state: GLTFState = GLTFState.new()
		glb_loader.append_from_file(asset_path, glb_state)
		var scene: Node = glb_loader.generate_scene(glb_state)
		if scene != null:
			return scene
		else:
			if FileAccess.file_exists(asset_path):
				push_error("AssetRegistry: File exists at destination 
				but could not be loaded.")
			else:
				push_error("AssetRegistry: File not found at location.")
			return null
	# Use [FBXDocument] and [FBXState] to parse the file into a godot scene.
	# NOTE - [FBXDocument] is a very unfinished port of [GLTFDocument].
	# The param names in functions still present as [GLTFDocument]s.
	elif file_ext == "fbx":
		var fbx_loader: FBXDocument = FBXDocument.new()
		var fbx_state: FBXState = FBXState.new()
		fbx_loader.append_from_file(asset_path, fbx_state)
		var scene: Node = fbx_loader.generate_scene(fbx_state)
		if scene != null:
			return scene
		else:
			if FileAccess.file_exists(asset_path):
				push_error("AssetRegistry: .fbx file exists at destination 
				but could not be loaded.")
			else:
				push_error("AssetRegistry: File not found at location.")
			return scene
	# Uses [DirAccessWithMods].add_zip(zip_path) to mount the zip into the runtime
	# "res://" directory, then loads the asset from that directory.
	elif file_ext == "zip":
		DirAccessWithMods.add_zip(asset_path)
		for path in DirAccessWithMods.generate_mounted_zip_paths(asset_path):
			if path.get_extension() == "scn" or path.get_extension() == "tscn":
				var scene = ResourceLoader.load(path)
				return scene.instantiate()
		return null
		# NOTE - Leaving this in in case the changes to [DirAccessWithMods]
		# needs to be reverted.
		## Initialize with the prefix then append the sub-directory path to the file.
		#var file_to_load: String = "res://"
		#var zr: ZIPReader = ZIPReader.new()
		#zr.open(asset_path)
		#var read_array: Array[String] = []
		#for line in zr.get_files():
			#read_array.append(line)
			#var path_ext: String = line.get_extension()
			#if path_ext == "tscn" or path_ext == "scn":
				#file_to_load += line
				#zr.close()
				#break
		## HACK - Debug code to ensure asset loading works.
		#var scene = ResourceLoader.load(file_to_load)
		#get_skeleton().add_child(scene.instantiate())
		#
		#return scene.instantiate()
	# Image files are automatically given a plane mesh
	elif file_ext == "png" or file_ext == "jpg" or file_ext == "svg":
		# Convert image into a texture.
		var tex: Texture2D = ImageTexture.create_from_image(Image.load_from_file(asset_path))
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_texture = tex
		if file_ext == "png":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		
		var plane_mesh: MeshInstance3D = MeshInstance3D.new()
		plane_mesh.mesh = PlaneMesh.new()
		plane_mesh.mesh.material = mat
		
		return plane_mesh
	elif file_ext.ends_with("scn"):
		return load(asset_path).instantiate()
	else:
		push_error("AssetRegistry: File type not supported.")
		return null

## Compares the passed file against the array of supported file extensions.
## Returns true if the extension is found in the array, false if not.
func _is_supported_type(file_path: String) -> bool:
	var ext: String = file_path.get_extension()
	
	for type in SUPPORTED_FILE_TYPES:
		if ext == type:
			return true
	return false
