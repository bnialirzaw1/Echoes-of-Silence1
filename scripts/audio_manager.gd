extends Node
## Centralized adaptive fantasy ambient soundtrack & 3D spatial audio manager (Section 24).
## Features:
## - Original multi-stem relaxing ambient soundtrack (pads/voices, reverberated piano/bells,
##   subtle emotional tension, intimate melancholic memory layer) with long natural reverb.
## - Gradual adaptation across all 8 regions of Chapter 01 with smooth equal-feel crossfades.
## - Scalable Chapter Musical Identity registry for future Chapters 02–10.
## - 3D positional audio pool (stereo panning & distance attenuation) + surface-aware footsteps.
## - Master limiter (zero clipping) and clean web/mobile gesture unlock.

const BUS_MASTER := "Master"
const BUS_MUSIC := "Music"
const BUS_AMBIENCE := "Ambience"
const BUS_SFX := "SFX"
const BUS_PLAYER_ATTACKS := "PlayerAttacks"
const BUS_ENEMY_ATTACKS := "EnemyAttacks"
const BUS_MAGICAL_ABILITIES := "MagicalAbilities"
const BUS_ENVIRONMENTAL := "Environmental"
const BUS_BOSS_COMBAT := "BossCombat"
const BUS_DIALOGUE := "Dialogue"

# Scalable musical identity registry so every future chapter (01–10) has its own unique scale,
# timbral palette, reverb color, and stem set.
var _chapter_identities: Dictionary = {
	1: {
		"name": "The Forest of Forgotten Souls",
		"scale": "D Lydian / B Minor",
		"reverb_room": 0.78,
		"reverb_wet": 0.34,
		"base_lpf_hz": 12500.0,
		"stems": {
			"base": "res://assets/audio/forest_theme.ogg",
			"pads": "res://assets/audio/music_pads_voices.ogg",
			"piano": "res://assets/audio/music_piano_bells.ogg",
			"tension": "res://assets/audio/music_tension_layer.ogg",
			"memory": "res://assets/audio/music_memory_intimate.ogg",
		},
	},
	2: {
		"name": "The Garden of Silver Threads",
		"scale": "A Dorian / F# Minor",
		"reverb_room": 0.86,
		"reverb_wet": 0.40,
		"base_lpf_hz": 12800.0,
		"stems": {
			"base": "res://assets/audio/ch02_silver_garden_theme.ogg",
			"pads": "res://assets/audio/music_pads_voices.ogg",
			"piano": "res://assets/audio/ch02_loom_sanctuary_theme.ogg",
			"tension": "res://assets/audio/music_tension_layer.ogg",
			"memory": "res://assets/audio/music_memory_intimate.ogg",
		},
	},
	3: {"name": "The Cavern of Crystal Hearts", "scale": "F# Aeolian", "reverb_room": 0.88, "reverb_wet": 0.42, "base_lpf_hz": 9800.0, "stems": {}},
	4: {"name": "The Whispering Highlands", "scale": "E Mixolydian", "reverb_room": 0.74, "reverb_wet": 0.30, "base_lpf_hz": 13500.0, "stems": {}},
	5: {"name": "The Lantern Marsh", "scale": "C# Minor Pentatonic", "reverb_room": 0.80, "reverb_wet": 0.36, "base_lpf_hz": 9200.0, "stems": {}},
	6: {"name": "The Mirror Ruins", "scale": "G Lydian", "reverb_room": 0.90, "reverb_wet": 0.44, "base_lpf_hz": 14000.0, "stems": {}},
	7: {"name": "The Ash Canopy", "scale": "D Phrygian", "reverb_room": 0.76, "reverb_wet": 0.34, "base_lpf_hz": 8600.0, "stems": {}},
	8: {"name": "The Starlit Aqueduct", "scale": "Bb Major 7", "reverb_room": 0.86, "reverb_wet": 0.40, "base_lpf_hz": 13000.0, "stems": {}},
	9: {"name": "The Hollow Cathedral", "scale": "C Minor", "reverb_room": 0.92, "reverb_wet": 0.46, "base_lpf_hz": 8800.0, "stems": {}},
	10: {"name": "Echoes of Home", "scale": "D Major / Lydian", "reverb_room": 0.82, "reverb_wet": 0.36, "base_lpf_hz": 14200.0, "stems": {}},
}

# Per-region musical mix profiles for Chapter 01 & Chapter 02 (gradual crossfades, no loud action music)
const REGION_MUSIC_PROFILES := {
	"The Awakening": {
		"base_db": -12.0, "pads_db": -13.0, "piano_db": -14.5, "tension_floor": 0.0,
		"lpf_hz": 11500.0, "reverb_room": 0.76, "reverb_wet": 0.32, "pitch": 1.00,
	},
	"The Turquoise Waterfalls": {
		"base_db": -13.5, "pads_db": -12.0, "piano_db": -11.5, "tension_floor": 0.0,
		"lpf_hz": 13800.0, "reverb_room": 0.80, "reverb_wet": 0.36, "pitch": 1.01,
	},
	"The Glowing Gardens": {
		"base_db": -12.5, "pads_db": -11.5, "piano_db": -10.5, "tension_floor": 0.0,
		"lpf_hz": 14200.0, "reverb_room": 0.78, "reverb_wet": 0.34, "pitch": 1.02,
	},
	"The Shadow Forest": {
		"base_db": -20.0, "pads_db": -12.5, "piano_db": -18.5, "tension_floor": 0.28,
		"lpf_hz": 6800.0, "reverb_room": 0.84, "reverb_wet": 0.38, "pitch": 0.985,
	},
	"The Hanging Root Valley": {
		"base_db": -13.5, "pads_db": -10.5, "piano_db": -13.0, "tension_floor": 0.08,
		"lpf_hz": 12200.0, "reverb_room": 0.86, "reverb_wet": 0.38, "pitch": 1.00,
	},
	"The Crystal Reflection Cave": {
		"base_db": -17.5, "pads_db": -13.0, "piano_db": -9.8, "tension_floor": 0.05,
		"lpf_hz": 15200.0, "reverb_room": 0.92, "reverb_wet": 0.45, "pitch": 1.03,
	},
	"The Memory Tree": {
		"base_db": -15.5, "pads_db": -10.2, "piano_db": -11.0, "tension_floor": 0.0,
		"lpf_hz": 11200.0, "reverb_room": 0.85, "reverb_wet": 0.40, "pitch": 0.995,
	},
	"The Broken Necklace": {
		"base_db": -26.0, "pads_db": -16.0, "piano_db": -18.0, "tension_floor": 0.0,
		"lpf_hz": 9200.0, "reverb_room": 0.88, "reverb_wet": 0.42, "pitch": 0.99,
		"memory_floor": 0.55,
	},
	# Chapter 02 — The Garden of Silver Threads (12 regions)
	"The Silent Passage": {
		"base_db": -12.0, "pads_db": -13.0, "piano_db": -12.2, "tension_floor": 0.02,
		"lpf_hz": 12800.0, "reverb_room": 0.85, "reverb_wet": 0.39, "pitch": 1.00,
	},
	"The Dewlight Gardens": {
		"base_db": -11.5, "pads_db": -12.5, "piano_db": -10.2, "tension_floor": 0.05,
		"lpf_hz": 14400.0, "reverb_room": 0.87, "reverb_wet": 0.41, "pitch": 1.015,
	},
	"The Hanging Canopy": {
		"base_db": -11.8, "pads_db": -12.4, "piano_db": -10.5, "tension_floor": 0.06,
		"lpf_hz": 14600.0, "reverb_room": 0.89, "reverb_wet": 0.42, "pitch": 1.02,
	},
	"The Abandoned Nursery": {
		"base_db": -16.2, "pads_db": -12.2, "piano_db": -10.8, "tension_floor": 0.08,
		"lpf_hz": 11800.0, "reverb_room": 0.91, "reverb_wet": 0.45, "pitch": 0.992,
		"memory_floor": 0.28,
	},
	"Silver Threshold": {
		"base_db": -11.5, "pads_db": -13.5, "piano_db": -13.0, "tension_floor": 0.0,
		"lpf_hz": 13400.0, "reverb_room": 0.84, "reverb_wet": 0.38, "pitch": 1.00,
	},
	"Loom of Forgotten Vines": {
		"base_db": -12.5, "pads_db": -12.0, "piano_db": -12.5, "tension_floor": 0.06,
		"lpf_hz": 12400.0, "reverb_room": 0.86, "reverb_wet": 0.40, "pitch": 1.00,
	},
	"Mirror-Dew Terraces": {
		"base_db": -12.0, "pads_db": -13.0, "piano_db": -10.0, "tension_floor": 0.0,
		"lpf_hz": 14800.0, "reverb_room": 0.88, "reverb_wet": 0.42, "pitch": 1.02,
	},
	"Whispering Bell-Grove": {
		"base_db": -11.8, "pads_db": -12.5, "piano_db": -9.5, "tension_floor": 0.0,
		"lpf_hz": 15000.0, "reverb_room": 0.90, "reverb_wet": 0.44, "pitch": 1.03,
	},
	"The Mirror Lake": {
		"base_db": -13.8, "pads_db": -11.4, "piano_db": -9.8, "tension_floor": 0.04,
		"lpf_hz": 14600.0, "reverb_room": 0.93, "reverb_wet": 0.46, "pitch": 1.01,
		"memory_floor": 0.22,
	},
	"The Flooded Cathedral": {
		"base_db": -16.2, "pads_db": -11.0, "piano_db": -10.2, "tension_floor": 0.14,
		"lpf_hz": 11400.0, "reverb_room": 0.95, "reverb_wet": 0.50, "pitch": 0.988,
	},
	"The Tangled Atrium": {
		"base_db": -14.5, "pads_db": -11.2, "piano_db": -13.5, "tension_floor": 0.14,
		"lpf_hz": 10800.0, "reverb_room": 0.88, "reverb_wet": 0.42, "pitch": 0.99,
	},
	"Moonlit Silk Caverns": {
		"base_db": -17.0, "pads_db": -11.8, "piano_db": -10.5, "tension_floor": 0.12,
		"lpf_hz": 11600.0, "reverb_room": 0.93, "reverb_wet": 0.48, "pitch": 0.985,
	},
	"The Forest of Lost Voices": {
		"base_db": -16.5, "pads_db": -11.8, "piano_db": -12.4, "tension_floor": 0.12,
		"lpf_hz": 10600.0, "reverb_room": 0.92, "reverb_wet": 0.46, "pitch": 0.992,
		"memory_floor": 0.24,
	},
	"The Silver Observatory": {
		"base_db": -14.2, "pads_db": -10.8, "piano_db": -9.4, "tension_floor": 0.08,
		"lpf_hz": 14800.0, "reverb_room": 0.94, "reverb_wet": 0.48, "pitch": 1.015,
		"memory_floor": 0.20,
	},
	"Sunken Observatory": {
		"base_db": -14.0, "pads_db": -11.0, "piano_db": -10.2, "tension_floor": 0.10,
		"lpf_hz": 13600.0, "reverb_room": 0.91, "reverb_wet": 0.45, "pitch": 1.01,
	},
	"Bridge of Echoing Steps": {
		"base_db": -13.5, "pads_db": -10.8, "piano_db": -14.0, "tension_floor": 0.22,
		"lpf_hz": 11200.0, "reverb_room": 0.86, "reverb_wet": 0.40, "pitch": 0.995,
	},
	"Sanctuary of Pale Blossoms": {
		"base_db": -12.0, "pads_db": -13.5, "piano_db": -9.2, "tension_floor": 0.0,
		"lpf_hz": 14400.0, "reverb_room": 0.85, "reverb_wet": 0.39, "pitch": 1.01,
		"memory_floor": 0.25,
	},
	"The Black Silk Labyrinth": {
		"base_db": -17.5, "pads_db": -11.4, "piano_db": -13.8, "tension_floor": 0.20,
		"lpf_hz": 9600.0, "reverb_room": 0.91, "reverb_wet": 0.45, "pitch": 0.985,
	},
	"The Weaver's Spire": {
		"base_db": -15.5, "pads_db": -11.0, "piano_db": -13.5, "tension_floor": 0.26,
		"lpf_hz": 9800.0, "reverb_room": 0.90, "reverb_wet": 0.44, "pitch": 0.985,
	},
	"The Fallen Knight": {
		"base_db": -15.8, "pads_db": -10.6, "piano_db": -11.4, "tension_floor": 0.26,
		"lpf_hz": 11200.0, "reverb_room": 0.93, "reverb_wet": 0.47, "pitch": 0.99,
		"memory_floor": 0.18,
	},
	"Veil of Quiet Tears": {
		"base_db": -20.0, "pads_db": -12.8, "piano_db": -10.5, "tension_floor": 0.04,
		"lpf_hz": 10400.0, "reverb_room": 0.92, "reverb_wet": 0.46, "pitch": 0.99,
		"memory_floor": 0.45,
	},
	"The Queen's Memories": {
		"base_db": -21.5, "pads_db": -12.5, "piano_db": -9.8, "tension_floor": 0.0,
		"lpf_hz": 10200.0, "reverb_room": 0.94, "reverb_wet": 0.48, "pitch": 0.988,
		"memory_floor": 0.56,
	},
	"Heart of the Silver Loom": {
		"base_db": -16.5, "pads_db": -10.5, "piano_db": -11.0, "tension_floor": 0.20,
		"lpf_hz": 12600.0, "reverb_room": 0.94, "reverb_wet": 0.48, "pitch": 1.00,
	},
	"The Palace of Silver Threads": {
		"base_db": -15.8, "pads_db": -10.2, "piano_db": -10.6, "tension_floor": 0.24,
		"lpf_hz": 13200.0, "reverb_room": 0.96, "reverb_wet": 0.50, "pitch": 1.00,
	},
}

const SILENT_DB := -72.0

# Section 29: Exclusive Original Chapter 02 Adaptive Soundtrack Tracks (100% locally bundled OGG loops)
const CH2_TRACKS := {
	"r01_03": "res://assets/audio/ch02_r01_03_moonlit_glass.ogg",
	"r04_06": "res://assets/audio/ch02_r04_06_melancholic_piano.ogg",
	"r07_09": "res://assets/audio/ch02_r07_09_mysterious_tension.ogg",
	"r10_11": "res://assets/audio/ch02_r10_11_lonely_strings.ogg",
	"boss_1": "res://assets/audio/ch02_r12_boss_layer1.ogg",
	"boss_2": "res://assets/audio/ch02_r12_boss_layer2.ogg",
	"boss_3": "res://assets/audio/ch02_r12_boss_layer3.ogg",
	"boss_4": "res://assets/audio/ch02_r12_boss_layer4.ogg",
	"ending": "res://assets/audio/ch02_ending_dawn_piano.ogg",
}

const CH2_REGION_TO_BAND := {
	"The Silent Passage": "r01_03",
	"The Dewlight Gardens": "r01_03",
	"The Hanging Canopy": "r01_03",
	"Silver Threshold": "r01_03",
	"Loom of Forgotten Vines": "r01_03",
	"Mirror-Dew Terraces": "r01_03",
	"The Abandoned Nursery": "r04_06",
	"The Mirror Lake": "r04_06",
	"The Flooded Cathedral": "r04_06",
	"Whispering Bell-Grove": "r04_06",
	"The Forest of Lost Voices": "r07_09",
	"The Silver Observatory": "r07_09",
	"The Black Silk Labyrinth": "r07_09",
	"The Tangled Atrium": "r07_09",
	"Moonlit Silk Caverns": "r07_09",
	"Sunken Observatory": "r07_09",
	"Bridge of Echoing Steps": "r07_09",
	"The Weaver's Spire": "r07_09",
	"The Fallen Knight": "r10_11",
	"The Queen's Memories": "r10_11",
	"Sanctuary of Pale Blossoms": "r10_11",
	"Veil of Quiet Tears": "r10_11",
	"The Palace of Silver Threads": "r12",
	"Heart of the Silver Loom": "r12",
}

var muted: bool = false
var master_volume: float = 1.0
var music_volume: float = 1.0
var sfx_volume: float = 1.0
var active_chapter: int = 1
var current_region: String = "The Awakening"

# Music stem players
var _stem_players: Dictionary = {} # key -> AudioStreamPlayer (Chapter 01)
var _ch2_players: Dictionary = {} # key -> AudioStreamPlayer (Section 29: Chapter 02 exclusive adaptive stems)
var _ch2_boss_phase: int = 0 # 0 = not in Arachna fight, 1..4 = 4 adaptive intensity layers
var _ch2_ending_mode: bool = false
var _ambience_player: AudioStreamPlayer
var _glide_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _sfx_3d_players: Array[AudioStreamPlayer3D] = []
var _sfx_3d_idx: int = 0
var _streams: Dictionary = {}

# Adaptive mix state
var _music_started: bool = false
var _ambience_started: bool = false
var _danger_target: float = 0.0
var _danger_smooth: float = 0.0
var _memory_active: bool = false
var _memory_smooth: float = 0.0
var _master_music_offset_db: float = 0.0
var _target_music_offset_db: float = 0.0
var _music_offset_speed: float = 1.2
var _ambience_target_db: float = -18.0
var _ambience_speed: float = 1.2
var _glide_active: bool = false
var _glide_db: float = SILENT_DB

# Bus effect references for smooth region/mood filtering & reverb
var _music_reverb: AudioEffectReverb = null
var _music_lpf: AudioEffectLowPassFilter = null
var _cur_lpf_hz: float = 12000.0
var _cur_reverb_room: float = 0.78
var _cur_reverb_wet: float = 0.34


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_audio_buses()
	_load_sfx_streams()
	_setup_players()
	_apply_bus_volumes()
	set_active_chapter(1)
	_defer_audio_start()


func _setup_audio_buses() -> void:
	# Ensure Master bus has a transparent limiter so layered stems + 3D SFX never clip
	var master_idx := AudioServer.get_bus_index(BUS_MASTER)
	if master_idx >= 0:
		var has_limiter := false
		for i in range(AudioServer.get_bus_effect_count(master_idx)):
			if AudioServer.get_bus_effect(master_idx, i) is AudioEffectLimiter:
				has_limiter = true
				break
		if not has_limiter:
			var lim := AudioEffectLimiter.new()
			lim.ceiling_db = -1.2
			lim.threshold_db = -2.5
			lim.soft_clip_db = 2.0
			AudioServer.add_bus_effect(master_idx, lim)

	# Dedicated Music bus: long natural reverb + smooth adaptive low-pass filter
	if AudioServer.get_bus_index(BUS_MUSIC) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_MUSIC)
		AudioServer.set_bus_send(idx, BUS_MASTER)
		_music_lpf = AudioEffectLowPassFilter.new()
		_music_lpf.cutoff_hz = 12000.0
		_music_lpf.resonance = 0.45
		AudioServer.add_bus_effect(idx, _music_lpf)
		_music_reverb = AudioEffectReverb.new()
		_music_reverb.room_size = 0.78
		_music_reverb.damping = 0.42
		_music_reverb.spread = 0.88
		_music_reverb.wet = 0.34
		_music_reverb.dry = 0.88
		AudioServer.add_bus_effect(idx, _music_reverb)

	# Dedicated Ambience bus: natural atmospheric space
	if AudioServer.get_bus_index(BUS_AMBIENCE) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_AMBIENCE)
		AudioServer.set_bus_send(idx, BUS_MASTER)
		var amb_rev := AudioEffectReverb.new()
		amb_rev.room_size = 0.72
		amb_rev.damping = 0.48
		amb_rev.spread = 0.85
		amb_rev.wet = 0.26
		amb_rev.dry = 0.90
		AudioServer.add_bus_effect(idx, amb_rev)

	# Dedicated SFX bus: subtle cohesive forest reverb
	if AudioServer.get_bus_index(BUS_SFX) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_SFX)
		AudioServer.set_bus_send(idx, BUS_MASTER)
		var sfx_rev := AudioEffectReverb.new()
		sfx_rev.room_size = 0.60
		sfx_rev.damping = 0.50
		sfx_rev.spread = 0.75
		sfx_rev.wet = 0.22
		sfx_rev.dry = 0.92
		AudioServer.add_bus_effect(idx, sfx_rev)

	# Dedicated combat & dialogue sub-buses routed cleanly into Master
	var sub_buses := [
		{"name": BUS_PLAYER_ATTACKS, "room": 0.54, "wet": 0.24},
		{"name": BUS_ENEMY_ATTACKS, "room": 0.66, "wet": 0.28},
		{"name": BUS_MAGICAL_ABILITIES, "room": 0.76, "wet": 0.34},
		{"name": BUS_ENVIRONMENTAL, "room": 0.68, "wet": 0.26},
		{"name": BUS_BOSS_COMBAT, "room": 0.84, "wet": 0.36},
		{"name": BUS_DIALOGUE, "room": 0.74, "wet": 0.32},
	]
	for sb in sub_buses:
		var bname: String = str(sb["name"])
		if AudioServer.get_bus_index(bname) == -1:
			var bidx := AudioServer.bus_count
			AudioServer.add_bus(bidx)
			AudioServer.set_bus_name(bidx, bname)
			AudioServer.set_bus_send(bidx, BUS_MASTER)
			var rev := AudioEffectReverb.new()
			rev.room_size = float(sb["room"])
			rev.damping = 0.45
			rev.spread = 0.80
			rev.wet = float(sb["wet"])
			rev.dry = 0.92
			AudioServer.add_bus_effect(bidx, rev)


func _load_sfx_streams() -> void:
	var sfx_map := {
		"jump": "res://assets/audio/sfx_jump.wav",
		"double_jump": "res://assets/audio/sfx_double_jump.wav",
		"land": "res://assets/audio/sfx_land.wav",
		"light_burst": "res://assets/audio/sfx_light_burst.wav",
		"sanctuary": "res://assets/audio/sfx_sanctuary.wav",
		"vine_grab": "res://assets/audio/sfx_vine_grab.wav",
		"dodge": "res://assets/audio/sfx_dodge.wav",
		"hurt": "res://assets/audio/sfx_hurt.wav",
		"unlock": "res://assets/audio/sfx_unlock.wav",
		"step": "res://assets/audio/sfx_step.wav",
		"step_moss": "res://assets/audio/sfx_step_moss.wav",
		"step_wood": "res://assets/audio/sfx_step_wood.wav",
		"step_wet_rock": "res://assets/audio/sfx_step_wet_rock.wav",
		"step_crystal": "res://assets/audio/sfx_step_crystal.wav",
		"mushroom_bounce": "res://assets/audio/sfx_mushroom_bounce.wav",
		"flower_chime": "res://assets/audio/sfx_flower_chime.wav",
		"droplet_1": "res://assets/audio/sfx_droplet_1.wav",
		"droplet_2": "res://assets/audio/sfx_droplet_2.wav",
		"droplet_3": "res://assets/audio/sfx_droplet_3.wav",
		"bird_1": "res://assets/audio/sfx_bird_1.wav",
		"bird_2": "res://assets/audio/sfx_bird_2.wav",
		"insect_1": "res://assets/audio/sfx_insect_1.wav",
		"branch_creak": "res://assets/audio/sfx_branch_creak.wav",
		"magic_energy": "res://assets/audio/sfx_magic_energy.wav",
		"breath_soft": "res://assets/audio/sfx_breath_soft.wav",
		"wing_flutter": "res://assets/audio/sfx_wing_flutter.wav",
		"glide_loop": "res://assets/audio/sfx_glide_loop.wav",
		# Spiritual Combat Expansion SFX & Dialogue
		"orb_charge": "res://assets/audio/sfx_orb_charge.wav",
		"orb_cast": "res://assets/audio/sfx_orb_cast.wav",
		"orb_impact": "res://assets/audio/sfx_orb_impact.wav",
		"blade_1": "res://assets/audio/sfx_blade_1.wav",
		"blade_2": "res://assets/audio/sfx_blade_2.wav",
		"blade_3": "res://assets/audio/sfx_blade_3.wav",
		"blade_hit": "res://assets/audio/sfx_blade_hit.wav",
		"shield_on": "res://assets/audio/sfx_shield_on.wav",
		"shield_hum": "res://assets/audio/sfx_shield_hum.wav",
		"shield_ripple": "res://assets/audio/sfx_shield_ripple.wav",
		"shield_parry": "res://assets/audio/sfx_shield_parry.wav",
		"shield_break": "res://assets/audio/sfx_shield_break.wav",
		"dash_whoosh": "res://assets/audio/sfx_dash_whoosh.wav",
		"dash_shimmer": "res://assets/audio/sfx_dash_shimmer.wav",
		"explosion_charge": "res://assets/audio/sfx_explosion_charge.wav",
		"explosion_release": "res://assets/audio/sfx_explosion_release.wav",
		"ultimate_swell": "res://assets/audio/sfx_ultimate_swell.wav",
		"ultimate_wave": "res://assets/audio/sfx_ultimate_wave.wav",
		"vo_mother_embrace": "res://assets/audio/vo_mother_embrace.ogg",
		"enemy_dark_cast": "res://assets/audio/sfx_enemy_dark_cast.wav",
		"enemy_dark_hit": "res://assets/audio/sfx_enemy_dark_hit.wav",
		"enemy_purify": "res://assets/audio/sfx_enemy_purify.wav",
		"boss_roar": "res://assets/audio/sfx_boss_roar.wav",
		"boss_slam": "res://assets/audio/sfx_boss_slam.wav",
		"boss_wave": "res://assets/audio/sfx_boss_wave.wav",
		"boss_purify": "res://assets/audio/sfx_boss_purify.wav",
		"ability_locked": "res://assets/audio/sfx_ability_locked.wav",
		# Section 09: Spirit Thread 3D positional audio
		"thread_glass_resonance": "res://assets/audio/sfx_thread_glass_resonance.wav",
		"thread_silk_stretch": "res://assets/audio/sfx_thread_silk_stretch.wav",
		"thread_magic_wind": "res://assets/audio/sfx_thread_magic_wind.wav",
		# Section 27: Second Major Story Clue — Childhood Cottage Memory SFX
		"rain_cottage": "res://assets/audio/sfx_rain_cottage.wav",
		"table_strike": "res://assets/audio/sfx_table_strike.wav",
		"door_knock": "res://assets/audio/sfx_door_knock.wav",
		"memory_shatter": "res://assets/audio/sfx_memory_shatter.wav",
		"thread_crystal_release": "res://assets/audio/sfx_thread_crystal_release.wav",
		# Sections 10 & 11: Memory Vision & Silver Reflection
		"memory_vision_on": "res://assets/audio/sfx_memory_vision_on.wav",
		"memory_vision_off": "res://assets/audio/sfx_memory_vision_off.wav",
		"silver_reflection": "res://assets/audio/sfx_silver_reflection.wav",
		# Section 12: Silent Passage Mother Echo & Faint Laughter
		"vo_ch2_mother_whisper": "res://assets/audio/vo_ch2_mother_whisper.ogg",
		"vo_ch2_girl_laughter": "res://assets/audio/vo_ch2_girl_laughter.ogg",
		# Section 15: Abandoned Nursery Old Music Box Lullaby
		"music_box_lullaby": "res://assets/audio/sfx_music_box_lullaby.wav",
		# Section 18: Forest of Lost Voices — Father's Voice & Distant Past Whispers
		"vo_ch2_father_voice_1": "res://assets/audio/vo_ch2_father_voice_1.ogg",
		"vo_ch2_father_voice_2": "res://assets/audio/vo_ch2_father_voice_2.ogg",
		"vo_ch2_distant_whisper_1": "res://assets/audio/vo_ch2_distant_whisper_1.ogg",
		"vo_ch2_distant_whisper_2": "res://assets/audio/vo_ch2_distant_whisper_2.ogg",
		# Section 29: Chapter 02 Positional 3D Environmental & Creature SFX
		"ch2_silk_vibrate": "res://assets/audio/sfx_ch2_silk_vibrate.wav",
		"ch2_spider_step": "res://assets/audio/sfx_ch2_spider_step.wav",
		"ch2_spider_skitter": "res://assets/audio/sfx_ch2_spider_skitter.wav",
		"ch2_white_leaves_rustle": "res://assets/audio/sfx_ch2_white_leaves_rustle.wav",
		"ch2_spiritual_memory": "res://assets/audio/sfx_ch2_spiritual_memory.wav",
		"ch2_crystal_reflection": "res://assets/audio/sfx_ch2_crystal_reflection.wav",
	}
	for key in sfx_map.keys():
		var path: String = sfx_map[key]
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			if (key == "glide_loop" or key == "shield_hum") and stream is AudioStreamWAV:
				(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			_streams[key] = stream


func _setup_players() -> void:
	for stem_key in ["base", "pads", "piano", "tension", "memory"]:
		var p := AudioStreamPlayer.new()
		p.name = "MusicStem_" + stem_key
		p.bus = BUS_MUSIC
		p.volume_db = SILENT_DB
		p.autoplay = false
		add_child(p)
		_stem_players[stem_key] = p

	# Section 29: Chapter 02 exclusive adaptive soundtrack bank (Regions 01-03, 04-06, 07-09, 10-11, 4-Layer Boss, Ending)
	for ch2_key in CH2_TRACKS.keys():
		var p2 := AudioStreamPlayer.new()
		p2.name = "Ch2Music_" + str(ch2_key)
		p2.bus = BUS_MUSIC
		p2.volume_db = SILENT_DB
		p2.autoplay = false
		var tpath: String = str(CH2_TRACKS[ch2_key])
		if ResourceLoader.exists(tpath):
			var st: AudioStream = load(tpath)
			if st is AudioStreamOggVorbis:
				(st as AudioStreamOggVorbis).loop = true
			p2.stream = st
		add_child(p2)
		_ch2_players[ch2_key] = p2

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbienceBase"
	_ambience_player.bus = BUS_AMBIENCE
	_ambience_player.volume_db = -18.0
	_ambience_player.autoplay = false
	add_child(_ambience_player)

	if ResourceLoader.exists("res://assets/audio/ambience_awakening.ogg"):
		var amb: AudioStream = load("res://assets/audio/ambience_awakening.ogg")
		if amb is AudioStreamOggVorbis:
			(amb as AudioStreamOggVorbis).loop = true
		_ambience_player.stream = amb

	_glide_player = AudioStreamPlayer.new()
	_glide_player.name = "WingGlideLoop"
	_glide_player.bus = BUS_SFX
	_glide_player.volume_db = SILENT_DB
	_glide_player.autoplay = false
	if _streams.has("glide_loop"):
		_glide_player.stream = _streams["glide_loop"]
	add_child(_glide_player)

	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = BUS_SFX
		p.volume_db = -6.0
		add_child(p)
		_sfx_players.append(p)

	for i in range(16):
		var p3 := AudioStreamPlayer3D.new()
		p3.bus = BUS_SFX
		p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p3.unit_size = 5.5
		p3.max_distance = 34.0
		p3.panning_strength = 1.35
		p3.max_db = -2.0
		p3.autoplay = false
		add_child(p3)
		_sfx_3d_players.append(p3)


func register_chapter_identity(chapter_num: int, identity_config: Dictionary) -> void:
	_chapter_identities[chapter_num] = identity_config


func get_chapter_identity(chapter_num: int) -> Dictionary:
	if _chapter_identities.has(chapter_num):
		return _chapter_identities[chapter_num]
	return _chapter_identities[1]


func set_active_chapter(chapter_num: int) -> void:
	active_chapter = chapter_num
	if chapter_num != 2:
		_ch2_boss_phase = 0
		_ch2_ending_mode = false
	var identity: Dictionary = get_chapter_identity(chapter_num)
	var stems: Dictionary = identity.get("stems", {})
	if stems.is_empty():
		stems = (_chapter_identities[1] as Dictionary).get("stems", {})

	for stem_key in _stem_players.keys():
		var player: AudioStreamPlayer = _stem_players[stem_key]
		var path: String = str(stems.get(stem_key, ""))
		if not path.is_empty() and ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			if stream is AudioStreamOggVorbis:
				(stream as AudioStreamOggVorbis).loop = true
			if player.stream != stream:
				player.stream = stream
				if _music_started and not muted:
					player.play()
	if _music_started and not muted:
		_ensure_stems_playing()


func _defer_audio_start() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if not muted:
		_ensure_stems_playing()


func _ensure_stems_playing() -> void:
	_music_started = true
	if active_chapter == 2:
		# Only start the currently needed Chapter 02 band/layer(s) to save mobile/WebGL decoder CPU
		var start_keys: Array[String] = []
		if _ch2_ending_mode:
			start_keys.append("ending")
		elif _ch2_boss_phase > 0:
			for bi in range(1, mini(_ch2_boss_phase, 4) + 1):
				start_keys.append("boss_%d" % bi)
		else:
			var band: String = str(CH2_REGION_TO_BAND.get(current_region, "r01_03"))
			if band == "r12":
				start_keys.append("r10_11")
				start_keys.append("boss_1")
			else:
				start_keys.append(band)
		for k in start_keys:
			if _ch2_players.has(k):
				var p2: AudioStreamPlayer = _ch2_players[k]
				if p2.stream != null and not p2.playing:
					p2.play()
	else:
		for stem_key in _stem_players.keys():
			var player: AudioStreamPlayer = _stem_players[stem_key]
			if player.stream != null and not player.playing:
				player.play()


func _input(event: InputEvent) -> void:
	if muted:
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		_ensure_stems_playing()
		if _ambience_started and _ambience_player.stream != null and not _ambience_player.playing:
			_ambience_player.play()
		if _glide_active and _glide_player.stream != null and not _glide_player.playing:
			_glide_player.play()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.1)
	if muted:
		return

	# Smoothly track emotional states (gradual, never abrupt)
	_danger_smooth = lerpf(_danger_smooth, _danger_target, minf(1.0, dt * 1.15))
	var profile: Dictionary = REGION_MUSIC_PROFILES.get(current_region, REGION_MUSIC_PROFILES["The Awakening"])
	var mem_floor := float(profile.get("memory_floor", 0.0))
	var target_mem := 1.0 if _memory_active else mem_floor
	_memory_smooth = lerpf(_memory_smooth, target_mem, minf(1.0, dt * 0.95))

	_master_music_offset_db = lerpf(_master_music_offset_db, _target_music_offset_db, minf(1.0, dt * _music_offset_speed))
	_ambience_player.volume_db = lerpf(_ambience_player.volume_db, _ambience_target_db, minf(1.0, dt * _ambience_speed))

	# Combine region floor tension with nearby active enemy danger (subtle emotional tension, never loud)
	var eff_tension := clampf(maxf(float(profile.get("tension_floor", 0.0)), _danger_smooth), 0.0, 1.0)
	if _memory_smooth > 0.2:
		eff_tension *= (1.0 - _memory_smooth * 0.75)

	var crossfade_rate := minf(1.0, dt * 1.1)
	var target_pitch := float(profile.get("pitch", 1.0))

	if active_chapter == 2:
		# Silence Chapter 01 stems cleanly while Chapter 02's exclusive original soundtrack plays
		for stem_key in _stem_players.keys():
			var p1: AudioStreamPlayer = _stem_players[stem_key]
			p1.volume_db = lerpf(p1.volume_db, SILENT_DB, minf(1.0, dt * 2.2))
			if p1.playing and p1.volume_db < -68.0:
				p1.stop()

		# Compute smooth crossfade targets for Chapter 02's adaptive environments & 4-phase boss layers
		var ch2_targets: Dictionary = {}
		for k in CH2_TRACKS.keys():
			ch2_targets[k] = SILENT_DB

		if _ch2_ending_mode:
			# ENDING: Minimal emotional ambient arrangement with soft piano & fading glass harmonics
			ch2_targets["ending"] = -9.0 + _master_music_offset_db
		elif _ch2_boss_phase > 0:
			# REGION 12 BOSS: 4 adaptive intensity layers corresponding to Arachna's 4 boss phases
			ch2_targets["boss_1"] = -10.0 + _master_music_offset_db
			if _ch2_boss_phase >= 2:
				ch2_targets["boss_2"] = -11.0 + _master_music_offset_db
			if _ch2_boss_phase >= 3:
				ch2_targets["boss_3"] = -10.5 + _master_music_offset_db
			if _ch2_boss_phase >= 4:
				ch2_targets["boss_4"] = -9.5 + _master_music_offset_db
		else:
			var band: String = str(CH2_REGION_TO_BAND.get(current_region, "r01_03"))
			var mem_soften := -3.5 * _memory_smooth
			match band:
				"r01_03":
					ch2_targets["r01_03"] = -10.0 + mem_soften + _master_music_offset_db
					if eff_tension > 0.15:
						ch2_targets["r07_09"] = lerpf(SILENT_DB, -19.5, eff_tension) + _master_music_offset_db
				"r04_06":
					ch2_targets["r04_06"] = -9.8 + mem_soften + _master_music_offset_db
					if eff_tension > 0.18:
						ch2_targets["r07_09"] = lerpf(SILENT_DB, -18.5, eff_tension) + _master_music_offset_db
				"r07_09":
					ch2_targets["r07_09"] = -10.2 + mem_soften + _master_music_offset_db
					if _memory_smooth > 0.15:
						ch2_targets["r04_06"] = lerpf(SILENT_DB, -15.5, _memory_smooth) + _master_music_offset_db
				"r10_11":
					ch2_targets["r10_11"] = -9.5 + mem_soften * 0.5 + _master_music_offset_db
				"r12":
					# Palace exploration before/after Arachna fight: lonely palace strings + distant boss_1 resonance
					ch2_targets["r10_11"] = -11.0 + mem_soften * 0.5 + _master_music_offset_db
					ch2_targets["boss_1"] = (-16.5 if not _memory_active else SILENT_DB) + _master_music_offset_db

		var ch2_rate := minf(1.0, dt * (1.35 if _ch2_boss_phase > 0 else 0.95))
		var boss1_pos := 0.0
		if _ch2_boss_phase > 0 and _ch2_players.has("boss_1"):
			var b1: AudioStreamPlayer = _ch2_players["boss_1"]
			if b1.playing:
				boss1_pos = b1.get_playback_position()
		for ch2_key in _ch2_players.keys():
			var p2: AudioStreamPlayer = _ch2_players[ch2_key]
			var t_db: float = clampf(float(ch2_targets.get(ch2_key, SILENT_DB)), SILENT_DB, -4.0)
			p2.volume_db = lerpf(p2.volume_db, t_db, ch2_rate)
			p2.pitch_scale = lerpf(p2.pitch_scale, 1.0, minf(1.0, dt * 0.5))
			if t_db > -64.0 and p2.stream != null and not p2.playing and _music_started:
				if str(ch2_key).begins_with("boss_") and str(ch2_key) != "boss_1" and boss1_pos > 0.01:
					p2.play(boss1_pos)
				else:
					p2.play()
			elif t_db <= -68.0 and p2.playing and p2.volume_db < -68.0:
				# Stop silent Vorbis decoders so mobile/WebGL only decodes active region/boss layers
				p2.stop()
	else:
		# Silence Chapter 02 stems when in Chapter 01 or Title Screen
		for ch2_key in _ch2_players.keys():
			var p2: AudioStreamPlayer = _ch2_players[ch2_key]
			p2.volume_db = lerpf(p2.volume_db, SILENT_DB, minf(1.0, dt * 2.2))
			if p2.playing and p2.volume_db < -68.0:
				p2.stop()

		# Compute smooth per-stem target volumes for Chapter 01
		var mem_duck := _memory_smooth * 16.0
		var danger_bright_duck := eff_tension * 5.5

		var base_target := float(profile.get("base_db", -12.0)) - mem_duck - eff_tension * 4.5 + _master_music_offset_db
		var pads_target := float(profile.get("pads_db", -12.5)) - _memory_smooth * 7.5 + _master_music_offset_db
		var piano_target := float(profile.get("piano_db", -13.0)) - mem_duck - danger_bright_duck + _master_music_offset_db
		var tension_target := lerpf(SILENT_DB, -13.5, pow(eff_tension, 0.65)) + _master_music_offset_db
		var memory_target := lerpf(SILENT_DB, -9.5, pow(_memory_smooth, 0.65)) + _master_music_offset_db

		var targets := {
			"base": clampf(base_target, SILENT_DB, -4.0),
			"pads": clampf(pads_target, SILENT_DB, -5.0),
			"piano": clampf(piano_target, SILENT_DB, -5.0),
			"tension": clampf(tension_target, SILENT_DB, -12.0),
			"memory": clampf(memory_target, SILENT_DB, -7.0),
		}

		for stem_key in _stem_players.keys():
			var player: AudioStreamPlayer = _stem_players[stem_key]
			var t_db: float = float(targets[stem_key])
			player.volume_db = lerpf(player.volume_db, t_db, crossfade_rate)
			var p_target := 1.0 if stem_key == "memory" else target_pitch
			player.pitch_scale = lerpf(player.pitch_scale, p_target, minf(1.0, dt * 0.45))

	# Smoothly adapt bus reverb & low-pass warmth per region + emotional state
	var target_lpf := float(profile.get("lpf_hz", 12000.0))
	target_lpf = lerpf(target_lpf, 5400.0, eff_tension * 0.45)
	target_lpf = lerpf(target_lpf, 8200.0, _memory_smooth * 0.5)
	if _ch2_boss_phase > 0:
		target_lpf = lerpf(11500.0, 15500.0, float(_ch2_boss_phase - 1) / 3.0)
	_cur_lpf_hz = lerpf(_cur_lpf_hz, target_lpf, minf(1.0, dt * 0.9))
	if _music_lpf != null:
		_music_lpf.cutoff_hz = _cur_lpf_hz

	var target_room := float(profile.get("reverb_room", 0.78))
	var target_wet := float(profile.get("reverb_wet", 0.34))
	if _memory_smooth > 0.05:
		target_room = lerpf(target_room, 0.88, _memory_smooth)
		target_wet = lerpf(target_wet, 0.44, _memory_smooth)
	_cur_reverb_room = lerpf(_cur_reverb_room, target_room, minf(1.0, dt * 0.65))
	_cur_reverb_wet = lerpf(_cur_reverb_wet, target_wet, minf(1.0, dt * 0.65))
	if _music_reverb != null:
		_music_reverb.room_size = _cur_reverb_room
		_music_reverb.wet = _cur_reverb_wet

	# Smooth glass-wing glide shimmer loop
	var glide_target_db := -18.5 if _glide_active else SILENT_DB
	_glide_db = lerpf(_glide_db, glide_target_db, minf(1.0, dt * (7.5 if _glide_active else 5.0)))
	_glide_player.volume_db = _glide_db
	if _glide_active and _glide_player.stream != null and not _glide_player.playing:
		_glide_player.play()
	elif not _glide_active and _glide_db < -65.0 and _glide_player.playing:
		_glide_player.stop()


# --- Adaptive State APIs ---

func set_region(region_name: String) -> void:
	if REGION_MUSIC_PROFILES.has(region_name):
		current_region = region_name


func set_boss_phase(phase_num: int) -> void:
	_ch2_boss_phase = clampi(phase_num, 0, 4)
	if _ch2_boss_phase > 0 and active_chapter == 2 and not muted:
		_ensure_stems_playing()


func set_ch2_ending_mode(active: bool) -> void:
	_ch2_ending_mode = active
	if active:
		_ch2_boss_phase = 0
		if active_chapter == 2 and not muted:
			_ensure_stems_playing()


func set_master_volume(val: float) -> void:
	master_volume = clampf(val, 0.0, 1.0)
	_apply_bus_volumes()


func set_music_volume(val: float) -> void:
	music_volume = clampf(val, 0.0, 1.0)
	_apply_bus_volumes()


func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	_apply_bus_volumes()


func _apply_bus_volumes() -> void:
	_set_bus_linear(BUS_MASTER, master_volume)
	_set_bus_linear(BUS_MUSIC, music_volume)
	_set_bus_linear(BUS_AMBIENCE, music_volume)
	for b in [BUS_SFX, BUS_PLAYER_ATTACKS, BUS_ENEMY_ATTACKS, BUS_MAGICAL_ABILITIES, BUS_ENVIRONMENTAL, BUS_BOSS_COMBAT, BUS_DIALOGUE]:
		_set_bus_linear(b, sfx_volume)


func _set_bus_linear(bus_name: String, lin: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped := clampf(lin, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.001)))


func set_danger_level(level: float) -> void:
	_danger_target = clampf(level, 0.0, 1.0)


func set_memory_mode(active: bool) -> void:
	_memory_active = active


func set_wing_glide_active(active: bool) -> void:
	_glide_active = active and not muted


# --- Cinematic & Existing Compatibility APIs ---

func set_awakening_audio_start() -> void:
	_master_music_offset_db = -32.0
	_target_music_offset_db = -30.0
	_music_offset_speed = 1.5
	_ambience_started = true
	if not muted and _ambience_player.stream != null:
		_ambience_player.volume_db = -36.0
		if not _ambience_player.playing:
			_ambience_player.play()
		fade_ambience(-10.5, 2.4)


func fade_ambience(target_db: float, duration: float = 2.0) -> void:
	_ambience_target_db = target_db
	_ambience_speed = 1.0 / maxf(duration * 0.35, 0.05)
	if duration <= 0.01:
		_ambience_player.volume_db = target_db


func fade_music(target_db: float, duration: float = 2.5) -> void:
	if not muted:
		_ensure_stems_playing()
	# Map legacy -8.0 dB baseline to 0.0 dB offset
	_target_music_offset_db = target_db + 8.0
	_music_offset_speed = 1.0 / maxf(duration * 0.35, 0.05)
	if duration <= 0.01:
		_master_music_offset_db = _target_music_offset_db


func restore_normal_audio(duration: float = 2.8) -> void:
	_memory_active = false
	fade_music(-8.0, duration)
	if _ambience_started:
		fade_ambience(-18.5, duration)


func fade_to_silence(duration: float = 3.2) -> void:
	_target_music_offset_db = -64.0
	_music_offset_speed = 1.0 / maxf(duration * 0.35, 0.05)
	_ambience_target_db = SILENT_DB
	_ambience_speed = 1.0 / maxf(duration * 0.35, 0.05)
	if duration <= 0.01:
		_master_music_offset_db = -64.0
		_ambience_player.volume_db = SILENT_DB


# --- 2D & 3D Positional SFX APIs ---

func play_sfx(sfx_name: String, volume_db: float = -6.0, pitch_scale: float = 1.0) -> void:
	if muted or not _streams.has(sfx_name):
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	p.stream = _streams[sfx_name]
	p.volume_db = clampf(volume_db, -48.0, -1.0)
	p.pitch_scale = clampf(pitch_scale, 0.45, 2.2)
	p.play()


func play_sfx_3d(
	sfx_name: String,
	world_pos: Vector3,
	volume_db: float = -6.0,
	pitch_scale: float = 1.0,
	max_dist: float = 32.0,
	unit_sz: float = 5.5
) -> void:
	if muted or not _streams.has(sfx_name) or not is_inside_tree():
		return
	var p3: AudioStreamPlayer3D = _sfx_3d_players[_sfx_3d_idx]
	_sfx_3d_idx = (_sfx_3d_idx + 1) % _sfx_3d_players.size()
	p3.bus = BUS_SFX
	p3.global_position = world_pos
	p3.stream = _streams[sfx_name]
	p3.volume_db = clampf(volume_db, -48.0, -1.0)
	p3.pitch_scale = clampf(pitch_scale, 0.45, 2.2)
	p3.max_distance = max_dist
	p3.unit_size = unit_sz
	p3.play()


## Positional 3D combat audio with dedicated sub-bus routing and 3-6% randomized pitch variation.
func play_combat_sfx_3d(
	sfx_name: String,
	world_pos: Vector3,
	bus_name: String = BUS_PLAYER_ATTACKS,
	volume_db: float = -6.0,
	base_pitch: float = 1.0,
	pitch_jitter: float = 0.05
) -> void:
	if muted or not _streams.has(sfx_name) or not is_inside_tree():
		return
	var p3: AudioStreamPlayer3D = _sfx_3d_players[_sfx_3d_idx]
	_sfx_3d_idx = (_sfx_3d_idx + 1) % _sfx_3d_players.size()
	p3.bus = bus_name if AudioServer.get_bus_index(bus_name) >= 0 else BUS_SFX
	p3.global_position = world_pos
	p3.stream = _streams[sfx_name]
	p3.volume_db = clampf(volume_db, -48.0, -1.0)
	var varied := base_pitch * randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p3.pitch_scale = clampf(varied, 0.45, 2.2)
	p3.max_distance = 38.0
	p3.unit_size = 7.0
	p3.play()


func play_combat_sfx(
	sfx_name: String,
	bus_name: String = BUS_MAGICAL_ABILITIES,
	volume_db: float = -5.5,
	base_pitch: float = 1.0,
	pitch_jitter: float = 0.045
) -> void:
	if muted or not _streams.has(sfx_name):
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	p.bus = bus_name if AudioServer.get_bus_index(bus_name) >= 0 else BUS_SFX
	p.stream = _streams[sfx_name]
	p.volume_db = clampf(volume_db, -48.0, -1.0)
	var varied := base_pitch * randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.pitch_scale = clampf(varied, 0.45, 2.2)
	p.play()


## Temporarily lowers background ambience & music slightly during important magical attacks.
func duck_ambience(duck_db: float = -6.0, hold_seconds: float = 1.4) -> void:
	if muted:
		return
	fade_music(-8.0 + duck_db, 0.25)
	if _ambience_started:
		fade_ambience(-18.5 + duck_db, 0.25)
	_restore_duck_after(hold_seconds)


func _restore_duck_after(delay: float) -> void:
	await get_tree().create_timer(maxf(0.15, delay)).timeout
	if not is_inside_tree():
		return
	restore_normal_audio(1.2)


func play_footstep(surface: String, world_pos: Vector3, is_running: bool = false) -> void:
	var key := "step_moss"
	match surface:
		"wood":
			key = "step_wood"
		"wet_rock":
			key = "step_wet_rock"
		"crystal":
			key = "step_crystal"
		_:
			key = "step_moss"
	if not _streams.has(key):
		key = "step"
	var vol := -12.5 if is_running else -16.5
	var pitch := randf_range(0.94, 1.10) if is_running else randf_range(0.88, 1.04)
	play_sfx_3d(key, world_pos, vol, pitch, 18.0, 4.0)


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		for stem_key in _stem_players.keys():
			(_stem_players[stem_key] as AudioStreamPlayer).stop()
		for ch2_key in _ch2_players.keys():
			(_ch2_players[ch2_key] as AudioStreamPlayer).stop()
		_ambience_player.stop()
		_glide_player.stop()
		for p3 in _sfx_3d_players:
			p3.stop()
	else:
		_ensure_stems_playing()
		if _ambience_started and _ambience_player.stream != null:
			_ambience_player.play()
		if _glide_active and _glide_player.stream != null:
			_glide_player.play()
