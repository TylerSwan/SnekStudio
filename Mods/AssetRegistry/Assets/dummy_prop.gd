extends Node3D

@onready var mesh_instance_3d: MeshInstance3D = $MeshInstance3D

func print_message(message: String = "Dummy Prop Reporting In!"):
	print(message)

# NOTE - This should not appear in config menus as it is prefixed with "_".
func _dont_configure_me_bro():
	print("DummyProp.gd: HELP, I'M BEING CONFIGURED AGAINST MY WILL - 
	_dont_configure_me_bro() is being called when it should not.")

func randomize_cube_color():
	var color: Color = Color(randf(), randf(), randf())
	var material: StandardMaterial3D = mesh_instance_3d.get_active_material(0)
	material.albedo_color = color

func twitch_chat_test():
	print("Dummy Prop: Triggered By Twitch Bits!")

func twitch_raid_test():
	print("Dummy Prop: Triggered By Twitch Raid!")

func twitch_redeem_test():
	print("Dummy Prop: Triggered By Twitch Redeem!")
