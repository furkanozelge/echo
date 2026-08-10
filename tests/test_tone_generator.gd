extends RefCounted

## ToneGenerator is pure data generation — proves the synthesized stream
## has the right shape (format, sample count, silence-free) without
## needing actual audio playback/hardware.

func test_generates_correct_sample_count_for_duration() -> bool:
	var stream := ToneGenerator.make_tone(440.0, 0.5, 0.5)
	var expected_bytes := int(ToneGenerator.MIX_RATE * 0.5) * 2 # 16-bit mono.
	return stream.data.size() == expected_bytes

func test_stream_format_is_16_bit_mono_at_declared_mix_rate() -> bool:
	var stream := ToneGenerator.make_tone(440.0, 0.1, 0.5)
	return stream.format == AudioStreamWAV.FORMAT_16_BITS \
		and not stream.stereo \
		and stream.mix_rate == ToneGenerator.MIX_RATE

## The fade-out means the tone shouldn't clip at full amplitude, and
## shouldn't be silent (volume 0) either — sanity that synthesis actually
## produced a real waveform, not an empty/degenerate buffer.
func test_produces_nonzero_nonclipping_samples() -> bool:
	var stream := ToneGenerator.make_tone(440.0, 0.2, 0.8)
	var data := stream.data
	var saw_nonzero := false
	var saw_clipping := false
	for i in range(0, data.size(), 2):
		var sample := data.decode_s16(i)
		if sample != 0:
			saw_nonzero = true
		if absi(sample) >= 32767:
			saw_clipping = true
	return saw_nonzero and not saw_clipping

func test_zero_duration_produces_empty_stream_without_erroring() -> bool:
	var stream := ToneGenerator.make_tone(440.0, 0.0, 0.5)
	return stream.data.is_empty()
