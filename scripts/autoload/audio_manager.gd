extends Node
## Routes AudioDatabase cues to buses, with import-slot loading and synthesized fallbacks.
## Import slots are optional; no res://assets/audio file is required at runtime.

const SAMPLE_RATE: int = 22050
const MAX_TOTAL_VOICES: int = 48
const SYNTH_VARIANTS: int = 3
const FADE_FLOOR_DB: float = -60.0

var _active_voices: Dictionary = {} # cue_id -> Array of {player, started, cue, id}
var _cooldowns: Dictionary = {} # cue_id -> last start time in milliseconds
var _synth_cache: Dictionary = {} # "cue#variant" -> AudioStreamWAV
var _3d_players: Array = [] # live AudioStreamPlayer3D references
var _retiring: Dictionary = {} # fading loop players pending queue_free
var _fades: Dictionary = {} # player -> Tween

var _ambience_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _voice_player: AudioStreamPlayer


func _ready() -> void:
    _ensure_bus("Master")
    for bus_name in ["SFX", "Ambience", "Voice", "Music"]:
        _ensure_bus(String(bus_name), "Master")


func _exit_tree() -> void:
    for cue_id in _active_voices.keys():
        var voices: Array = _active_voices[cue_id]
        for voice in voices:
            if voice is Dictionary:
                _hard_free((voice as Dictionary).get("player"))
    _active_voices.clear()
    _3d_players.clear()
    _hard_free(_ambience_player)
    _hard_free(_music_player)
    _hard_free(_voice_player)
    _ambience_player = null
    _music_player = null
    _voice_player = null
    for player in _retiring.keys():
        _hard_free(player)
    _retiring.clear()
    _fades.clear()


# ---------------------------------------------------------------------------
# Public API (docs/API_CONTRACT.md)
# ---------------------------------------------------------------------------

func play(cue_id: String, position: Variant = null, volume_db_override: Variant = null, pitch_scale_override: Variant = null, bus_override: String = "") -> void:
    _spawn_one_shot(cue_id, position, volume_db_override, pitch_scale_override, bus_override)


func play_2d(cue_id: String, volume_db_override: Variant = null, pitch_scale_override: Variant = null) -> void:
    _spawn_one_shot(cue_id, null, volume_db_override, pitch_scale_override, "")


func play_3d(cue_id: String, position: Vector3, volume_db_override: Variant = null, pitch_scale_override: Variant = null) -> void:
    _spawn_one_shot(cue_id, position, volume_db_override, pitch_scale_override, "")


func play_voice(cue_id: String) -> void:
    var entry: Dictionary = AudioDatabase.get_entry(cue_id)
    if bool(entry.get("missing", false)):
        return
    _ensure_bus("Voice")
    if _voice_player == null or not is_instance_valid(_voice_player):
        _voice_player = AudioStreamPlayer.new()
        _voice_player.bus = "Voice"
        add_child(_voice_player)
        _voice_player.finished.connect(_on_voice_player_finished.bind(_voice_player))
    var player: AudioStreamPlayer = _voice_player
    if player.playing:
        _spawn_one_shot(cue_id, null, null, null, "Voice")
        return
    _unregister_voice_anywhere(player, false)
    if not _start_player(player, cue_id, entry, null, null):
        return
    _register_voice(cue_id, player, Time.get_ticks_msec(), int(entry.get("max_voices", 4)), false)


func play_ambience(zone_id: String) -> void:
    var cue_id: String = AudioDatabase.get_ambience_for_zone(zone_id)
    if cue_id == "":
        return
    stop_ambience()
    _ambience_player = _create_loop_player(cue_id, "Ambience")
    if _ambience_player == null:
        return
    var entry: Dictionary = AudioDatabase.get_entry(cue_id)
    var target: float = clampf(float(entry.get("volume_db", 0.0)) - 4.0, FADE_FLOOR_DB, 12.0)
    _fade_player(_ambience_player, target, 1.5)


func stop_ambience() -> void:
    if _ambience_player == null:
        return
    var old: AudioStreamPlayer = _ambience_player
    _ambience_player = null
    _retire_player(old, 0.9)


func play_music(cue_id: String, fade_seconds: float = 1.0) -> void:
    var entry: Dictionary = AudioDatabase.get_entry(cue_id)
    if bool(entry.get("missing", false)):
        return
    var fade: float = maxf(0.0, fade_seconds)
    if _music_player != null and is_instance_valid(_music_player):
        _retire_player(_music_player, maxf(0.05, fade))
    _music_player = _create_loop_player(cue_id, "Music")
    if _music_player == null:
        return
    var target: float = clampf(float(entry.get("volume_db", 0.0)) + 2.0, FADE_FLOOR_DB, 12.0)
    _fade_player(_music_player, target, fade)


func stop_music(fade_seconds: float = 1.0) -> void:
    if _music_player == null:
        return
    var old: AudioStreamPlayer = _music_player
    _music_player = null
    _retire_player(old, maxf(0.05, fade_seconds))


func stop_all_3d_sources() -> void:
    var ids: Dictionary = {}
    for player in _3d_players.duplicate():
        if is_instance_valid(player):
            ids[int(player.get_instance_id())] = true
        _free_player(player)
    _3d_players.clear()
    for cue_id in _active_voices.keys():
        var voices: Array = _active_voices[cue_id]
        for index in range(voices.size() - 1, -1, -1):
            var voice: Dictionary = voices[index]
            if ids.has(int(voice.get("id", -1))) or not is_instance_valid(voice.get("player")):
                voices.remove_at(index)
        if voices.is_empty():
            _active_voices.erase(cue_id)
        else:
            _active_voices[cue_id] = voices


func set_bus_volume(bus_name: String, linear_volume: float) -> void:
    var index: int = _ensure_bus(bus_name)
    var volume: float = clampf(linear_volume, 0.0, 4.0)
    if volume <= 0.0001:
        AudioServer.set_bus_mute(index, true)
        AudioServer.set_bus_volume_db(index, FADE_FLOOR_DB)
    else:
        AudioServer.set_bus_mute(index, false)
        AudioServer.set_bus_volume_db(index, linear_to_db(volume))


func get_bus_volume(bus_name: String) -> float:
    var index: int = _ensure_bus(bus_name)
    if AudioServer.is_bus_mute(index):
        return 0.0
    return clampf(db_to_linear(AudioServer.get_bus_volume_db(index)), 0.0, 4.0)

# ---------------------------------------------------------------------------
# Buses and one-shot voices
# ---------------------------------------------------------------------------

func _ensure_bus(bus_name: String, send_to: String = "Master") -> int:
    var index: int = AudioServer.get_bus_index(bus_name)
    if index < 0:
        AudioServer.add_bus()
        index = AudioServer.get_bus_count() - 1
        AudioServer.set_bus_name(index, bus_name)
    if bus_name != "Master" and index > 0:
        var target: int = AudioServer.get_bus_index(send_to)
        if target < 0 and send_to != "Master":
            target = _ensure_bus(send_to, "Master")
        if target >= 0 and target != index:
            AudioServer.set_bus_send(index, AudioServer.get_bus_name(target))
    return index


func _spawn_one_shot(cue_id: String, position: Variant, volume_db_override: Variant, pitch_scale_override: Variant, bus_override: String) -> void:
    var entry: Dictionary = AudioDatabase.get_entry(cue_id)
    if bool(entry.get("missing", false)):
        return
    var now: int = Time.get_ticks_msec()
    var cooldown_ms: int = int(maxf(0.0, float(entry.get("cooldown", 0.0))) * 1000.0)
    if cooldown_ms > 0:
        var last: int = int(_cooldowns.get(cue_id, now - cooldown_ms - 1))
        if now - last < cooldown_ms:
            return
        _cooldowns[cue_id] = now
    var bus_name: String = String(entry.get("bus", "SFX"))
    if bus_override != "":
        bus_name = bus_override
    _ensure_bus(bus_name)
    var use_3d: bool = position is Vector3
    var player
    if use_3d:
        var player_3d := AudioStreamPlayer3D.new()
        player_3d.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
        player_3d.unit_size = 8.0
        player_3d.max_distance = 50.0
        player_3d.max_db = 6.0
        player = player_3d
    else:
        player = AudioStreamPlayer.new()
    player.bus = bus_name
    add_child(player)
    if use_3d:
        (player as AudioStreamPlayer3D).global_position = position as Vector3
    player.finished.connect(_on_voice_finished.bind(player, cue_id, true))
    if not _start_player(player, cue_id, entry, volume_db_override, pitch_scale_override):
        _free_player(player)
        return
    if use_3d:
        _3d_players.append(player)
    _register_voice(cue_id, player, now, int(entry.get("max_voices", 4)), true)


func _start_player(player, cue_id: String, entry: Dictionary, volume_db_override: Variant, pitch_scale_override: Variant) -> bool:
    var stream: AudioStream = _resolve_stream(cue_id, entry)
    if stream == null:
        return false
    player.stream = stream
    var jitter: float = maxf(0.0, float(entry.get("pitch_jitter", 0.03)))
    var pitch: float = 1.0 + randf_range(-jitter, jitter)
    if pitch_scale_override != null:
        pitch = float(pitch_scale_override)
    player.pitch_scale = clampf(pitch, 0.05, 4.0)
    var volume_db: float = float(entry.get("volume_db", 0.0)) + randf_range(-1.2, 1.2)
    if volume_db_override != null:
        volume_db = float(volume_db_override)
    player.volume_db = clampf(volume_db, -80.0, 24.0)
    player.play()
    return true


func _on_voice_finished(player: Node, cue_id: String, should_free: bool) -> void:
    _unregister_voice(cue_id, player, should_free)


func _on_voice_player_finished(player: Node) -> void:
    _unregister_voice_anywhere(player, false)


func _unregister_voice_anywhere(player: Node, should_free: bool) -> void:
    var pid: int = -1
    if is_instance_valid(player):
        pid = int(player.get_instance_id())
    for cue_id in _active_voices.keys():
        var voices: Array = _active_voices[cue_id]
        for index in range(voices.size() - 1, -1, -1):
            var voice: Dictionary = voices[index]
            if pid >= 0 and int(voice.get("id", -1)) == pid:
                voices.remove_at(index)
        if voices.is_empty():
            _active_voices.erase(cue_id)
        else:
            _active_voices[cue_id] = voices
    if should_free:
        _free_player(player)


func _register_voice(cue_id: String, player, started: int, max_voices: int, enforce_global_cap: bool) -> void:
    var voices: Array = _active_voices.get(cue_id, [])
    while voices.size() >= maxi(1, max_voices):
        var oldest: Dictionary = voices.pop_front()
        _free_player(oldest.get("player"))
    voices.append({
        "player": player,
        "started": started,
        "cue": cue_id,
        "id": int(player.get_instance_id()),
    })
    _active_voices[cue_id] = voices
    if enforce_global_cap:
        while _count_active_voices() > MAX_TOTAL_VOICES:
            if not _steal_oldest_voice(player):
                break


func _count_active_voices() -> int:
    var total: int = 0
    for cue_id in _active_voices.keys():
        total += (_active_voices[cue_id] as Array).size()
    return total


func _steal_oldest_voice(protect) -> bool:
    var oldest_start: int = 9223372036854775807
    var oldest_cue: String = ""
    var oldest_player = null
    for cue_id in _active_voices.keys():
        for voice in (_active_voices[cue_id] as Array):
            if not voice is Dictionary:
                continue
            var candidate = (voice as Dictionary).get("player")
            if candidate == protect or not is_instance_valid(candidate):
                continue
            var started: int = int((voice as Dictionary).get("started", 0))
            if started < oldest_start:
                oldest_start = started
                oldest_cue = String(cue_id)
                oldest_player = candidate
    if oldest_player == null:
        return false
    _unregister_voice(oldest_cue, oldest_player, true)
    return true


func _unregister_voice(cue_id: String, player: Node, should_free: bool) -> void:
    var voices: Array = _active_voices.get(cue_id, [])
    var pid: int = -1
    if is_instance_valid(player):
        pid = int(player.get_instance_id())
    for index in range(voices.size() - 1, -1, -1):
        var voice: Dictionary = voices[index]
        var same_player: bool = false
        if pid >= 0:
            same_player = int(voice.get("id", -1)) == pid
        elif is_instance_valid(voice.get("player")):
            same_player = voice.get("player") == player
        if same_player:
            voices.remove_at(index)
    if voices.is_empty():
        _active_voices.erase(cue_id)
    else:
        _active_voices[cue_id] = voices
    if should_free:
        _free_player(player)


func _free_player(player) -> void:
    if player == null:
        return
    if player == _ambience_player:
        _ambience_player = null
    if player == _music_player:
        _music_player = null
    if player == _voice_player:
        _voice_player = null
    _retiring.erase(player)
    _fades.erase(player)
    if _3d_players.has(player):
        _3d_players.erase(player)
    _hard_free(player)


func _hard_free(player) -> void:
    if player == null or not is_instance_valid(player):
        return
    if player.has_method("stop"):
        player.call("stop")
    player.queue_free()

# ---------------------------------------------------------------------------
# Stream resolution and procedural fallback waves
# ---------------------------------------------------------------------------

func _resolve_stream(cue_id: String, entry: Dictionary) -> AudioStream:
    # Statically preloaded streams are the strongest export wiring: the
    # exporter keeps them even if an asset folder is moved at build time.
    var manifest: Node = get_node_or_null("/root/AssetManifest")
    if manifest != null and manifest.has_method("get_audio_stream"):
        var wired: Variant = manifest.call("get_audio_stream", cue_id)
        if wired is AudioStream:
            return wired as AudioStream

    var files: Array = entry.get("files", [])
    if files.is_empty():
        return _get_synth_stream(cue_id, entry)

    var synth: Dictionary = entry.get("synth", {})
    var is_loop: bool = synth is Dictionary and bool((synth as Dictionary).get("loop", false))
    if is_loop:
        # Loops must stay deterministic; variation picking would click on
        # crossfade when the same ambience/music cue restarts.
        for path_variant in files:
            var loaded_loop: AudioStream = _load_stream_path(String(path_variant))
            if loaded_loop != null:
                return loaded_loop
        return _get_synth_stream(cue_id, entry)

    # One-shots pick one of VARIATIONS_PER_CUE slots each playback, then walk
    # forward so a missing variation cleanly falls back to the next one.
    var variations: int = maxi(1, int(entry.get("variations", 1)))
    var chosen: int = randi() % variations
    for offset in range(variations):
        var variation: int = (chosen + offset) % variations
        var first_index: int = variation * 2
        for file_index in [first_index, first_index + 1]:
            if file_index < 0 or file_index >= files.size():
                continue
            var loaded: AudioStream = _load_stream_path(String(files[file_index]))
            if loaded != null:
                return loaded
    return _get_synth_stream(cue_id, entry)


func _load_stream_path(path: String) -> AudioStream:
    if path == "" or not ResourceLoader.exists(path):
        return null
    var resource: Resource = load(path)
    if resource is AudioStream:
        return resource as AudioStream
    return null


func _get_synth_stream(cue_id: String, entry: Dictionary) -> AudioStreamWAV:
    var synth: Dictionary = entry.get("synth", {})
    var variant: int = randi() % SYNTH_VARIANTS
    var key: String = "%s#%d" % [cue_id, variant]
    if _synth_cache.has(key):
        var cached: AudioStreamWAV = _synth_cache[key]
        if is_instance_valid(cached):
            return cached
    var stream: AudioStreamWAV = _build_wav(cue_id, synth, variant)
    _synth_cache[key] = stream
    return stream


func _build_wav(cue_id: String, synth: Dictionary, variant: int) -> AudioStreamWAV:
    var loop: bool = bool(synth.get("loop", false))
    var duration: float = clampf(float(synth.get("duration", 0.2)), 0.02, 8.0)
    var base_freq: float = maxf(20.0, float(synth.get("freq", 220.0)))
    var waveform: String = String(synth.get("waveform", "sine"))
    var noise_amount: float = clampf(float(synth.get("noise", 0.0)), 0.0, 1.0)
    var attack: float = maxf(0.0, float(synth.get("attack", 0.005)))
    var decay: float = maxf(0.0, float(synth.get("decay", 0.08)))
    var sustain: float = clampf(float(synth.get("sustain", 0.2)), 0.0, 1.0)
    var release: float = maxf(0.0, float(synth.get("release", 0.1)))
    var sweep_to: float = float(synth.get("sweep_to", 0.0))
    var frames: int = maxi(1, int(duration * float(SAMPLE_RATE)))
    var freq: float = base_freq * (1.0 + (float(variant) - 1.0) * 0.045)
    var end_freq: float = freq
    if sweep_to > 0.0:
        end_freq = sweep_to * (1.0 + (float(variant) - 1.0) * 0.03)
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("%s_%d" % [cue_id, variant])
    var tail: Dictionary = {}
    var tail_variant: Variant = synth.get("tail", null)
    if tail_variant is Dictionary:
        tail = tail_variant
    var data := PackedByteArray()
    data.resize(frames * 2)
    var phase: float = 0.0
    for index in range(frames):
        var time_s: float = float(index) / float(SAMPLE_RATE)
        var progress: float = float(index) / float(frames)
        var current_freq: float = lerpf(freq, end_freq, progress)
        phase += TAU * current_freq / float(SAMPLE_RATE)
        if phase > TAU:
            phase = fmod(phase, TAU)
        var wave: float = 0.0
        match waveform:
            "square":
                wave = 1.0 if sin(phase) >= 0.0 else -1.0
            "saw":
                wave = 2.0 * fmod(phase / TAU + 0.5, 1.0) - 1.0
            "noise":
                wave = rng.randf_range(-1.0, 1.0)
            "harmonic":
                wave = 0.6 * sin(phase) + 0.3 * sin(phase * 2.0) + 0.12 * sin(phase * 3.0) + 0.07 * sin(phase * 5.0)
            "impact":
                wave = 0.7 * sin(phase) + 0.3 * rng.randf_range(-1.0, 1.0)
            _:
                wave = sin(phase)
        if noise_amount > 0.0:
            wave = lerpf(wave, rng.randf_range(-1.0, 1.0), noise_amount)
        if not tail.is_empty():
            var delay: float = maxf(0.0, float(tail.get("delay", 0.03)))
            var tail_duration: float = maxf(0.001, float(tail.get("duration", 0.08)))
            if time_s >= delay and time_s < delay + tail_duration:
                var tail_progress: float = (time_s - delay) / tail_duration
                var tail_env: float = (1.0 - tail_progress) * (1.0 - tail_progress)
                var tail_noise: float = clampf(float(tail.get("noise", 0.8)), 0.0, 1.0)
                var tail_freq: float = maxf(20.0, float(tail.get("freq", 1200.0)))
                var tail_wave: float = lerpf(sin(TAU * tail_freq * (time_s - delay)), rng.randf_range(-1.0, 1.0), tail_noise)
                wave += tail_wave * tail_env * clampf(float(tail.get("level", 0.3)), 0.0, 1.0)
        var amp: float = 1.0
        if loop:
            amp = 0.85
            var edge: float = minf(0.004, duration * 0.1)
            if time_s < edge:
                amp *= time_s / edge
            if duration - time_s < edge:
                amp *= (duration - time_s) / edge
        elif attack > 0.0 and time_s < attack:
            amp = time_s / attack
        elif decay > 0.0 and time_s < attack + decay:
            amp = lerpf(1.0, sustain, (time_s - attack) / decay)
        elif release > 0.0:
            var release_start: float = maxf(attack + decay, duration - release)
            if time_s > release_start:
                amp = sustain * clampf(1.0 - (time_s - release_start) / release, 0.0, 1.0)
            else:
                amp = sustain
        else:
            amp = sustain
        var sample: int = int(clampf(wave * amp, -1.0, 1.0) * 32767.0)
        if sample < 0:
            sample += 65536
        data[index * 2] = sample & 0xFF
        data[index * 2 + 1] = (sample >> 8) & 0xFF
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = SAMPLE_RATE
    stream.stereo = false
    stream.data = data
    if loop:
        stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
        stream.loop_begin = 0
        stream.loop_end = frames
    else:
        stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
    return stream


# ---------------------------------------------------------------------------
# Ambience / music loops and fades
# ---------------------------------------------------------------------------

func _force_loop(stream: AudioStream) -> void:
    if stream is AudioStreamWAV:
        var wav: AudioStreamWAV = stream
        wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
        if wav.loop_end <= wav.loop_begin:
            wav.loop_begin = 0
            wav.loop_end = maxi(1, wav.data.size() / 2)
    elif stream.get("loop") != null:
        stream.set("loop", true)


func _create_loop_player(cue_id: String, bus_name: String) -> AudioStreamPlayer:
    var entry: Dictionary = AudioDatabase.get_entry(cue_id)
    if bool(entry.get("missing", false)):
        return null
    _ensure_bus(bus_name)
    var stream: AudioStream = _resolve_stream(cue_id, entry)
    if stream == null:
        return null
    _force_loop(stream)
    var player := AudioStreamPlayer.new()
    player.bus = bus_name
    player.stream = stream
    player.volume_db = FADE_FLOOR_DB
    add_child(player)
    player.play()
    return player


func _fade_player(player: Node, to_db: float, seconds: float) -> Tween:
    if not is_instance_valid(player):
        return null
    _kill_fade(player)
    if seconds <= 0.01:
        player.volume_db = to_db
        return null
    var tween: Tween = create_tween()
    tween.tween_property(player, "volume_db", to_db, seconds)
    _fades[player] = tween
    return tween


func _kill_fade(player: Node) -> void:
    if _fades.has(player):
        var tween: Tween = _fades[player]
        if tween != null and tween.is_valid():
            tween.kill()
        _fades.erase(player)


func _retire_player(player: Node, seconds: float) -> void:
    if not is_instance_valid(player):
        return
    _retiring[player] = true
    var tween: Tween = _fade_player(player, FADE_FLOOR_DB, seconds)
    if tween == null:
        _free_player(player)
    else:
        tween.tween_callback(_free_player.bind(player))

