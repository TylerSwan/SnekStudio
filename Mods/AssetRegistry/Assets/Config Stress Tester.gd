extends Node3D
## Defines methods and variables for the sake of having an easy asset to use
## for testing configuration options.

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

## Defines every implemented parameter type the system can currently use
## with a default value so we can test the parameter overrides for each.
func type_stress_test(
i: int = 1, 
f: float = 2.3, 
s: String = "String", 
a: Array = [1, 2.3, "Four"], 
d: Dictionary = {5: "Five", "Six": 6}, 
b: bool = true, 
v2: Vector2 = Vector2.ONE, 
v3: Vector3 = Vector3.ONE, 
v4: Vector4 = Vector4.ONE, 
c: Color = Color.ROYAL_BLUE
):
	var message: String = ""
	message += "Your int is " + str(i) + "\n"
	message += "Your float is " + str(f) + "\n"
	message += "Your String is " + s + "\n"
	message += "Your Array is " + str(a) + "\n"
	message += "Your Dictionary is " + str(d) + "\n"
	message += "Your boolean is " + str(b) + "\n"
	message += "Your Vector2 is " + str(v2) + "\n"
	message += "Your Vector3 is " + str(v3) + "\n"
	message += "Your Vector 4 is " + str(v4) + "\n"
	message += "Your Color is " + str(c) + "\n"
	print(message)

func twitch_chat_test(username: String, display_name: String, user_message: String, bits: int):
	var message: String = "Config Stress Tester Cheer Test: \n"
	message += "Username: " + username + "\n"
	message += "Display Name: " + display_name + "\n"
	message += "User Message: " + user_message + "\n"
	message += "Bit Count: " + str(bits)
	print(message)

func twitch_raid_test(raider_name: String, raider_disp_name: String, user_count: int):
	var message: String = "Config Stress Tester Raid Test: \n"
	message += "Raider Name: " + raider_name + "\n"
	message += "Raider Display Name: " + raider_disp_name + "\n"
	message += "Raider Count: " + str(user_count)
	print(message)

func twitch_redeem_test(redeemer_name: String, redeemer_disp_name: String, redeem_name: String):
	var message: String = "Config Stress Tester Raid Test: \n"
	message += "Redeemer Name: " + redeemer_name + "\n"
	message += "Redeemer Display Name: " + redeemer_disp_name + "\n"
	message += "Redeem Title: " + redeem_name
	print(message)
