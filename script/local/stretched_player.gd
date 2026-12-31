class_name StretchedPlayer
extends AudioStreamPlayer

@export_range(1.0, 8.0, 0.1) var stretch := 2.0
@export var fft_size: AudioEffectPitchShift.FFTSize = AudioEffectPitchShift.FFT_SIZE_2048

var _bus_name := ""

func _enter_tree() -> void:
	_bus_name = "Stretch_%d" % get_instance_id()
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, _bus_name)
	AudioServer.set_bus_send(index, GameSettings.SFX)
	var effect := AudioEffectPitchShift.new()
	effect.pitch_scale = stretch
	effect.fft_size = fft_size
	AudioServer.add_bus_effect(index, effect)
	bus = _bus_name
	pitch_scale = 1.0 / stretch

func _exit_tree() -> void:
	stop()
	var index := AudioServer.get_bus_index(_bus_name)
	if index != -1:
		AudioServer.remove_bus(index)
