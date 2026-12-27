extends RefCounted
## Two short, deterministic relay transients. A tripping breaker has a lower
## body resonance and slower spring return than a single toggle switch.
static func sample(trip: bool) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.mix_rate = 22050
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	var duration: float = 0.19 if trip else 0.08
	var samples := int(duration * clip.mix_rate)
	bytes.resize(samples * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 197004
	for i in samples:
		var t: float = float(i) / clip.mix_rate
		var u: float = t / duration
		var body: float = sin(TAU * (133 if trip else 510) * t) * exp(-u * 6.5)
		var noise: float = rng.randf_range(-1, 1)
		var strike: float = (exp(-u * 41.0) + 0.55 * exp(-absf(u - 0.28) * 32.0)) * noise
		bytes.encode_s16(i * 2, int((0.35 * body + strike) * 21400))
	clip.data = bytes
	return clip
