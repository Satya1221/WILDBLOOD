extends Node
class_name WildbloodAudioManager
@export var master_volume_db: float = -6.0
@export var max_one_shots: int = 8
var _players: Array[AudioStreamPlayer] = []
func _ready() -> void:
	for i in range(max_one_shots):
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%02d" % i
		p.volume_db = master_volume_db
		add_child(p)
		_players.append(p)
func play_footstep(surface: String = "grass", intensity: float = 1.0) -> void:
	play_tone(110.0 if surface == "mud" else 180.0 if surface == "stone" else 95.0,0.075,intensity,0.35,true)
func play_tone(frequency: float,duration: float = 0.12,volume: float = 0.7,noise_mix: float = 0.2,lowpass: bool = false) -> void:
	var p := _next_player()
	if p == null: return
	p.stream = _make_wave(frequency,duration,volume,noise_mix,lowpass)
	p.play()
func play_ui_click() -> void: play_tone(620.0,0.045,0.28,0.05)
func play_discovery() -> void:
	play_tone(740.0,0.16,0.45,0.08)
	await get_tree().create_timer(0.09).timeout
	play_tone(980.0,0.22,0.4,0.05)
func play_alert() -> void: play_tone(260.0,0.2,0.45,0.18)
func _next_player() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing: return p
	if _players.is_empty(): return null
	_players[0].stop()
	return _players[0]
func _make_wave(frequency: float,duration: float,volume: float,noise_mix: float,lowpass: bool) -> AudioStreamWAV:
	var rate := 22050
	var count := maxi(1,int(rate*duration))
	var bytes := PackedByteArray()
	bytes.resize(count*2)
	var phase := 0.0
	var prev := 0.0
	for i in range(count):
		var t := float(i)/rate
		var envelope := minf(1.0,t*45.0)*exp(-t*(5.0 if lowpass else 9.0))
		phase += TAU*frequency/rate
		var noise := randf_range(-1.0,1.0)
		if lowpass: noise=lerpf(prev,noise,0.18)
		prev=noise
		var s := clampf((sin(phase)*(1.0-noise_mix)+noise*noise_mix)*envelope*volume,-1.0,1.0)
		bytes.encode_s16(i*2,int(s*32767.0))
	var w := AudioStreamWAV.new()
	w.data=bytes
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate=rate
	w.stereo=false
	return w
