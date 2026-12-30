extends Node3D

@onready var sign_text: Label3D = $"Sign Board/Sign Text"
@onready var animation_player: AnimationPlayer = $"Sign Board/Sign Text/AnimationPlayer"

func set_sign_text(text: String = "Blank Sign Text"):
	sign_text.text = text

func toggle_sign_rainbow(speed: int = 1):
	if animation_player.current_animation != "Text Rainbow":
		animation_player.play("Text Rainbow")
		animation_player.speed_scale = speed
	else:
		animation_player.play("RESET")
		animation_player.speed_scale = speed

func thanks_for_the_bits(_username: String, display_name: String, _message: String, bits: int):
	var thankyou_string: String = "Thank You\n" + display_name + "\n for the \n" + str(bits) + " Bits!"
	set_sign_text(thankyou_string)
