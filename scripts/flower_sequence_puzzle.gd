extends Node3D
## Controller for Region 03's Three-Flower Spiritual Light Sequence Puzzle.
## Communicates the 1 -> 2 -> 3 solution through periodic visual petal ripples & harmonic chimes,
## validates Lumi's Light Burst sequence, gently resets on wrong order, and opens the garden gate.

@export var puzzle_id: String = "puzzle_3"
@export var puzzle_title: String = "Glowing Garden Blossom Seal"
@export var hint_interval: float = 6.2
@export var player_detect_min_x: float = 472.0
@export var player_detect_max_x: float = 516.0
@export var target_memory_root_branch: String = ""

var _flowers: Array[Node3D] = []
var _next_expected: int = 1
var _hint_timer: float = 2.2
var _is_resetting: bool = false
var _hint_playing: bool = false
var _wrong_attempts: int = 0


func _ready() -> void:
	call_deferred("_discover_flowers")


func _discover_flowers() -> void:
	if not is_inside_tree():
		return
	_flowers.clear()
	var nodes := get_tree().get_nodes_in_group("puzzle_" + puzzle_id)
	for n in nodes:
		if n is Node3D and n.has_signal("flower_pulsed"):
			_flowers.append(n as Node3D)
			if not n.is_connected("flower_pulsed", _on_flower_pulsed):
				n.connect("flower_pulsed", _on_flower_pulsed)
	_flowers.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return int(a.get("sequence_index")) < int(b.get("sequence_index"))
	)
	if GameState.is_puzzle_solved(puzzle_id):
		_next_expected = _flowers.size() + 1


func _process(delta: float) -> void:
	if GameState.is_puzzle_solved(puzzle_id) or _is_resetting or _hint_playing or _flowers.is_empty():
		return
	var player := _get_player()
	if player == null:
		return
	var px := player.global_position.x
	if px < player_detect_min_x or px > player_detect_max_x:
		return

	_hint_timer -= delta
	if _hint_timer <= 0.0:
		_hint_timer = hint_interval
		_play_sequence_hint()


func _play_sequence_hint() -> void:
	if _hint_playing or GameState.is_puzzle_solved(puzzle_id):
		return
	_hint_playing = true
	for fl in _flowers:
		if not is_inside_tree() or GameState.is_puzzle_solved(puzzle_id) or _is_resetting:
			break
		if is_instance_valid(fl) and fl.has_method("play_hint_pulse"):
			fl.call("play_hint_pulse", true)
		await get_tree().create_timer(0.62).timeout
		if not is_inside_tree():
			return
	_hint_playing = false


func _on_flower_pulsed(flower: Node3D) -> void:
	if GameState.is_puzzle_solved(puzzle_id) or _is_resetting:
		return
	var seq_idx := int(flower.get("sequence_index"))
	if bool(flower.get("is_active")):
		return

	if seq_idx == _next_expected:
		if flower.has_method("set_lit"):
			flower.call("set_lit", true, true)
		_next_expected += 1
		_hint_timer = hint_interval + 2.5

		if _next_expected > _flowers.size():
			_solve_puzzle()
	else:
		_trigger_gentle_reset()


func _trigger_gentle_reset() -> void:
	if _is_resetting:
		return
	_is_resetting = true
	_wrong_attempts += 1
	_next_expected = 1
	AudioManager.play_sfx("flower_chime", -6.5, 0.62)
	for fl in _flowers:
		if is_instance_valid(fl) and fl.has_method("play_reset_flash"):
			fl.call("play_reset_flash")
	if _wrong_attempts == 1:
		GameState.lore_whisper.emit("Listen to the blossoms' chimes — awaken them from one rune to three.")
	else:
		GameState.lore_whisper.emit("Follow the rising melody: 1 rune, then 2, then 3.")

	await get_tree().create_timer(0.75).timeout
	if not is_inside_tree():
		return
	_is_resetting = false
	_hint_timer = 0.85


func _solve_puzzle() -> void:
	GameState.mark_puzzle_solved(puzzle_id, puzzle_title)
	# Notify any RootGate listening to puzzle_3
	var listeners := get_tree().get_nodes_in_group("puzzle_listener_" + puzzle_id)
	for node in listeners:
		if is_instance_valid(node) and node.has_method("evaluate_puzzle"):
			node.call("evaluate_puzzle")

	# Optional: awaken a Memory Tree branch root (Region 07 Branch B)
	if not target_memory_root_branch.is_empty():
		for rnode in get_tree().get_nodes_in_group("memory_root_nodes"):
			if is_instance_valid(rnode) and str(rnode.get("branch_id")) == target_memory_root_branch:
				if rnode.has_method("unlock_and_awaken"):
					rnode.call("unlock_and_awaken")
				break

	# Celebratory ascending triad chord
	var pitches := [0.85, 1.06, 1.32]
	for i in range(pitches.size()):
		if not is_inside_tree():
			return
		AudioManager.play_sfx("flower_chime", -2.5, float(pitches[i]))
		await get_tree().create_timer(0.16).timeout
		if not is_inside_tree():
			return


func _get_player() -> Node3D:
	var nodes := get_tree().get_nodes_in_group("player")
	if nodes.size() > 0 and nodes[0] is Node3D:
		return nodes[0] as Node3D
	return null
