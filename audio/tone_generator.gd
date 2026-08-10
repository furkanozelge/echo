class_name ToneGenerator
extends RefCounted

## Tiny procedural tone synthesis — no external audio assets, no
## third-party dependencies, no audio framework. Generates a short
## sine-wave PCM stream in code on demand. Intentionally minimal: pitch,
## duration, volume, and a linear fade-out to avoid an audible click at
## the end. Nothing else — layering, envelopes, or a mixing bus are
## explicitly out of scope until a real need demonstrates it.

const MIX_RATE := 22050

static func make_tone(frequency_hz: float, duration_s: float, volume: float = 0.5) -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * duration_s)
	var data := PackedByteArray()
	data.resize(sample_count * 2) # 16-bit mono PCM.
	for i in range(sample_count):
		var t := float(i) / MIX_RATE
		var fade := 1.0 - (float(i) / float(sample_count))
		var sample := sin(TAU * frequency_hz * t) * volume * fade
		var value := int(clampf(sample, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, value)

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream
