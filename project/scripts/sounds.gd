class_name Sounds
## A sound that repeats without a gap.
static func loop(name: String) -> AudioStreamWAV:
	var wav: AudioStreamWAV = load("res://assets/sounds/%s.wav" % name)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = int(round(wav.get_length() * wav.mix_rate))
	return wav
