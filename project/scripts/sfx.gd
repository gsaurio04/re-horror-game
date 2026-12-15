extends RefCounted
# Sintetizador de efectos de sonido procedurales (no necesita archivos de audio).

const RATE := 22050
static var _cache: Dictionary = {}


static func get_sound(sound_name: String) -> AudioStreamWAV:
    if not _cache.has(sound_name):
        _cache[sound_name] = _make(sound_name)
    return _cache[sound_name]


static func piano(freq: float) -> AudioStreamWAV:
    var key := "piano_%d" % int(freq * 10.0)
    if not _cache.has(key):
        var a := _buf(1.6)
        for i in a.size():
            var t := float(i) / RATE
            var env := exp(-t * 2.6)
            var v := sin(TAU * freq * t) + 0.45 * sin(TAU * freq * 2.0 * t) * exp(-t * 3.0) + 0.2 * sin(TAU * freq * 3.0 * t) * exp(-t * 5.0)
            a[i] = v * env * 0.35 * minf(1.0, t * 400.0)
        _cache[key] = _wav(a)
    return _cache[key]


static func _make(n: String) -> AudioStreamWAV:
    match n:
        "shot": return _shot(0.38, 13.0, 0.55, 85.0)
        "shotgun": return _shot(0.7, 6.5, 0.3, 60.0)
        "click": return _click()
        "reload": return _reload()
        "door_open": return _creak()
        "door_locked": return _thud(0.3, 70.0, 16.0)
        "door_slam": return _thud(0.8, 52.0, 7.0)
        "pickup": return _chime()
        "keys": return _keys()
        "hit_player": return _hit(0.25, 0.2, 14.0)
        "hit_enemy": return _hit(0.14, 0.35, 28.0)
        "moan": return _moan()
        "whisper": return _whisper()
        "step": return _step()
        "tape": return _tape()
        "rewind": return _rewind()
        "heartbeat": return _heartbeat()
        "static": return _static()
        "knife": return _hit(0.18, 0.7, 22.0)
    return _click()


static func _buf(seconds: float) -> PackedFloat32Array:
    var a := PackedFloat32Array()
    a.resize(int(seconds * RATE))
    return a


static func _wav(a: PackedFloat32Array) -> AudioStreamWAV:
    var bytes := PackedByteArray()
    bytes.resize(a.size() * 2)
    for i in a.size():
        var v := int(clampf(a[i], -1.0, 1.0) * 32767.0)
        bytes.encode_s16(i * 2, v)
    var w := AudioStreamWAV.new()
    w.format = AudioStreamWAV.FORMAT_16_BITS
    w.mix_rate = RATE
    w.stereo = false
    w.data = bytes
    return w


static func _shot(dur: float, decay: float, lp_k: float, thump_hz: float) -> AudioStreamWAV:
    var a := _buf(dur)
    var lp := 0.0
    for i in a.size():
        var t := float(i) / RATE
        lp += lp_k * ((randf() * 2.0 - 1.0) - lp)
        var thump := sin(TAU * thump_hz * t) * exp(-t * 26.0)
        a[i] = lp * exp(-t * decay) * 1.1 + thump * 0.8
    return _wav(a)


static func _click() -> AudioStreamWAV:
    var a := _buf(0.05)
    for i in a.size():
        var t := float(i) / RATE
        a[i] = (randf() * 2.0 - 1.0) * exp(-t * 110.0) * 0.7
    return _wav(a)


static func _reload() -> AudioStreamWAV:
    var a := _buf(0.7)
    for i in a.size():
        var t := float(i) / RATE
        var v := 0.0
        for c in [0.0, 0.22, 0.55]:
            var dt: float = t - c
            if dt >= 0.0:
                v += (randf() * 2.0 - 1.0) * exp(-dt * 90.0) * 0.6
        a[i] = v
    return _wav(a)


static func _creak() -> AudioStreamWAV:
    var a := _buf(0.9)
    var phase := 0.0
    var lp := 0.0
    for i in a.size():
        var t := float(i) / RATE
        var f := 150.0 - 55.0 * t + 8.0 * sin(TAU * 7.0 * t)
        phase += f / RATE
        var saw := fmod(phase, 1.0) * 2.0 - 1.0
        lp += 0.12 * (saw - lp)
        a[i] = lp * sin(PI * t / 0.9) * 0.55 + (randf() * 2.0 - 1.0) * 0.03 * sin(PI * t / 0.9)
    return _wav(a)


static func _thud(dur: float, hz: float, decay: float) -> AudioStreamWAV:
    var a := _buf(dur)
    var lp := 0.0
    for i in a.size():
        var t := float(i) / RATE
        lp += 0.2 * ((randf() * 2.0 - 1.0) - lp)
        a[i] = (sin(TAU * hz * t) * 0.9 + lp * 0.6) * exp(-t * decay)
    return _wav(a)


static func _chime() -> AudioStreamWAV:
    var a := _buf(0.5)
    for i in a.size():
        var t := float(i) / RATE
        var v := sin(TAU * 880.0 * t) * exp(-t * 9.0)
        if t > 0.08:
            v += sin(TAU * 1320.0 * (t - 0.08)) * exp(-(t - 0.08) * 9.0)
        a[i] = v * 0.3
    return _wav(a)


static func _keys() -> AudioStreamWAV:
    var a := _buf(0.55)
    var hits: Array = []
    for k in 7:
        hits.append([randf() * 0.45, randf_range(2200.0, 3800.0)])
    for i in a.size():
        var t := float(i) / RATE
        var v := 0.0
        for h in hits:
            var dt: float = t - float(h[0])
            if dt >= 0.0:
                v += sin(TAU * float(h[1]) * dt) * exp(-dt * 38.0)
        a[i] = v * 0.14
    return _wav(a)


static func _hit(dur: float, tone: float, decay: float) -> AudioStreamWAV:
    var a := _buf(dur)
    var lp := 0.0
    for i in a.size():
        var t := float(i) / RATE
        lp += 0.35 * ((randf() * 2.0 - 1.0) - lp)
        a[i] = (lp * 0.9 + sin(TAU * 120.0 * t) * tone) * exp(-t * decay)
    return _wav(a)


static func _moan() -> AudioStreamWAV:
    var a := _buf(1.5)
    var phase := 0.0
    var lp := 0.0
    for i in a.size():
        var t := float(i) / RATE
        var f := 92.0 + 14.0 * sin(TAU * 2.2 * t) - 18.0 * t
        phase += f / RATE
        var saw := fmod(phase, 1.0) * 2.0 - 1.0
        lp += 0.07 * (saw - lp)
        a[i] = lp * sin(PI * t / 1.5) * 1.1
    return _wav(a)


static func _whisper() -> AudioStreamWAV:
    var a := _buf(1.8)
    var lp1 := 0.0
    var lp2 := 0.0
    for i in a.size():
        var t := float(i) / RATE
        var n := randf() * 2.0 - 1.0
        lp1 += 0.5 * (n - lp1)
        lp2 += 0.08 * (n - lp2)
        var band := lp1 - lp2
        var am := 0.5 + 0.5 * sin(TAU * 3.1 * t) * sin(TAU * 0.7 * t)
        a[i] = band * am * sin(PI * t / 1.8) * 0.9
    return _wav(a)


static func _step() -> AudioStreamWAV:
    var a := _buf(0.12)
    var lp := 0.0
    for i in a.size():
        var t := float(i) / RATE
        lp += 0.16 * ((randf() * 2.0 - 1.0) - lp)
        a[i] = lp * exp(-t * 34.0) * 0.8
    return _wav(a)


static func _tape() -> AudioStreamWAV:
    var a := _buf(0.5)
    var lp := 0.0
    for i in a.size():
        var t := float(i) / RATE
        lp += 0.3 * ((randf() * 2.0 - 1.0) - lp)
        var clunk := (randf() * 2.0 - 1.0) * exp(-t * 80.0)
        a[i] = clunk * 0.6 + lp * 0.25 * sin(PI * t / 0.5) + sin(TAU * 240.0 * t) * 0.08 * sin(PI * t / 0.5)
    return _wav(a)


static func _rewind() -> AudioStreamWAV:
    var a := _buf(1.5)
    var phase := 0.0
    var lp := 0.0
    for i in a.size():
        var t := float(i) / RATE
        var f := 300.0 + 700.0 * (1.0 - t / 1.5) + 40.0 * sin(TAU * 18.0 * t)
        phase += f / RATE
        lp += 0.3 * ((randf() * 2.0 - 1.0) - lp)
        a[i] = (sin(TAU * phase) * 0.25 + lp * 0.35) * sin(PI * t / 1.5)
    return _wav(a)


static func _heartbeat() -> AudioStreamWAV:
    var a := _buf(0.8)
    for i in a.size():
        var t := float(i) / RATE
        var v := sin(TAU * 52.0 * t) * exp(-t * 22.0)
        if t > 0.24:
            v += 0.7 * sin(TAU * 46.0 * (t - 0.24)) * exp(-(t - 0.24) * 24.0)
        a[i] = v * 0.9
    return _wav(a)


static func _static() -> AudioStreamWAV:
    var a := _buf(0.7)
    var lp := 0.0
    for i in a.size():
        var t := float(i) / RATE
        lp += 0.7 * ((randf() * 2.0 - 1.0) - lp)
        var gate := 1.0 if fmod(t * 14.0, 1.0) < 0.7 else 0.3
        a[i] = lp * gate * 0.35 * sin(PI * t / 0.7)
    return _wav(a)
