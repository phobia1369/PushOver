extends CharacterBody2D

enum State {IDLE, MOVING, WON}

@export var move_duration = 0.2

var state = State.IDLE
var grid_pos: Vector2i
var current_level

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D

var dir_to_anim = {
	Vector2i.RIGHT: "right",
	Vector2i.LEFT:  "left",
	Vector2i.UP:    "up",
	Vector2i.DOWN:  "down"
}

func set_current_level(level_instance):
	current_level = level_instance
	position = current_level.get_player_start_position()
	grid_pos = current_level.get_grid_coords(position)
	state = State.IDLE

func _unhandled_input(_event: InputEvent) -> void:
	if state == State.IDLE:
		if Input.is_action_just_pressed("undo"):
			current_level.undo_move()
			return
		
		var dir = Input.get_vector("move_left","move_right","move_up","move_down")
		
		if dir != Vector2.ZERO:
			move(dir)

func move(dir: Vector2i):
	state = State.MOVING
	
	current_level.save_state_for_undo(grid_pos)
	
	if dir in dir_to_anim:
		anim_sprite.play(dir_to_anim[dir])
	
	var target_grid_pos = grid_pos + dir
	var target_tile = current_level.get_tile_at(target_grid_pos)
	
	var can_move = true
	if target_tile == current_level.Tile.WALL:
		can_move = false
		
	if target_tile == current_level.Tile.CRATE:
		can_move = current_level.request_push(target_grid_pos, dir)
		
	if can_move:
		current_level.update_tile_at(grid_pos, current_level.Tile.EMPTY)
		grid_pos = target_grid_pos
		
		await move_to(current_level.get_pixel_coords(grid_pos), move_duration)
		
		current_level.check_for_win()
	
	if state != State.WON:
		state = State.IDLE

func move_to(target_pixel_pos: Vector2, duration: float):
	var tween = create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position", target_pixel_pos, duration)
	await tween.finished

func on_win():
	state = State.WON
