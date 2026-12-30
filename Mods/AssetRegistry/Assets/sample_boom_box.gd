extends Node3D

@onready var animation_player: AnimationPlayer = $Body/AnimationPlayer
@onready var gpu_particles_3d: GPUParticles3D = $Body/GPUParticles3D
@onready var audio_stream_player: AudioStreamPlayer = $Body/AudioStreamPlayer

func toggle_boombox():
	if gpu_particles_3d.emitting:
		animation_player.play("RESET")
		gpu_particles_3d.emitting = false
		audio_stream_player.stop()
	else:
		animation_player.play("Play Music")
		gpu_particles_3d.emitting = true
		audio_stream_player.play()
