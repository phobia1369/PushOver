extends Node2D

signal level_won
enum Tile {EMPTY, WALL, CRATE, GOAL}

var game_board = []
var player_pos: Vector2i
var move_history = []

var top_left_cord

@onready var floor_layer: TileMapLayer = $FloorLayer
@onready var walls_layer: TileMapLayer = $WallsLayer
@onready var goals_layer: TileMapLayer = $GoalsLayer
@onready var player_start: Marker2D = $PlayerStart

func _ready():
	var total_rect = floor_layer.get_used_rect()
	var board_size = total_rect.size
	top_left_cord = total_rect.position
	
	game_board.resize(board_size.y)
	
	for y in range(board_size.y): 
		game_board[y] = [] 
		game_board[y].resize(board_size.x) 
		for x in range(board_size.x): 
			game_board[y][x] = Tile.EMPTY 
			
	for cell in goals_layer.get_used_cells():
		var board_pos = cell - top_left_cord
		if is_valid_board_pos(board_pos):
			game_board[board_pos.y][board_pos.x] = Tile.GOAL
			
	for cell in walls_layer.get_used_cells():
		var board_pos = cell - top_left_cord
		if is_valid_board_pos(board_pos):
			game_board[board_pos.y][board_pos.x] = Tile.WALL
				
	for crate in get_tree().get_nodes_in_group("crates"):
		var crate_pos = get_grid_coords(crate.position)
		if get_tile_at(crate_pos) != Tile.WALL:
			update_tile_at(crate_pos, Tile.CRATE)

func get_player_start_position() -> Vector2:
	return player_start.position

# --- Public Functions for the Player to Call ---

func is_valid_board_pos(grid_pos: Vector2i) -> bool:
	if grid_pos.y < 0 or grid_pos.y >= game_board.size(): return false
	if grid_pos.x < 0 or grid_pos.x >= game_board[0].size(): return false
	return true

func get_grid_coords(pixel_pos: Vector2) -> Vector2i:
	return floor_layer.local_to_map(pixel_pos)

func get_pixel_coords(grid_pos: Vector2i) -> Vector2:
	return floor_layer.map_to_local(grid_pos)

func get_tile_at(grid_pos: Vector2i) -> Tile:
	var board_pos = grid_pos - top_left_cord
	if not is_valid_board_pos(board_pos):
		return Tile.WALL
	return game_board[board_pos.y][board_pos.x]

func update_tile_at(grid_pos: Vector2i, new_tile: Tile):
	var board_pos = grid_pos - top_left_cord
	if is_valid_board_pos(board_pos):
		game_board[board_pos.y][board_pos.x] = new_tile

func request_push(crate_grid_pos: Vector2i, dir: Vector2i) -> bool:
	var pos_after_crate = crate_grid_pos + dir
	
	if get_tile_at(pos_after_crate) in [Tile.WALL, Tile.CRATE]:
		return false
	
	for crate in get_tree().get_nodes_in_group("crates"):
		
		#checks every crate if that crate is dee right crate
		if get_grid_coords(crate.position) == crate_grid_pos:
			var target_pixel_pos = get_pixel_coords(pos_after_crate)
			crate.move_to(target_pixel_pos, 0.2)
			
			update_tile_at(crate_grid_pos, Tile.EMPTY)
			update_tile_at(pos_after_crate, Tile.CRATE)
			return true
			
	return false

func check_for_win():
	for cell in goals_layer.get_used_cells():
		var goal_tile_data = goals_layer.get_cell_tile_data(cell)
		if not goal_tile_data:
			print("Warning: goal tile at ", cell, " has no custom data!")
			continue
		var required_color = goal_tile_data.get_custom_data("goal_color")
		
		var crate_on_goal
		for crate in get_tree().get_nodes_in_group("crates"):
			if get_grid_coords(crate.position) == cell:
				crate_on_goal = crate
				break
		
		if not crate_on_goal or crate_on_goal.color != required_color:
			return

	level_won.emit()

# --- Undo Logic ---

func save_state_for_undo(player_grid_pos):
	var current_state = {
		"board": game_board.duplicate(true),
		"player_pos": player_grid_pos
	}
	move_history.push_back(current_state)

func undo_move():
	if move_history.is_empty():
		return

	var last_state = move_history.pop_back()
	game_board = last_state.board
	var restored_player_pos = last_state.player_pos
	
	var player = get_tree().get_nodes_in_group("player")[0]
	player.grid_pos = restored_player_pos
	player.move_to(get_pixel_coords(restored_player_pos), 0.1)
	
	var crates = get_tree().get_nodes_in_group("crates")
	var crate_index = 0
	
	for y in range(game_board.size()):
		for x in range(game_board[y].size()):
			if game_board[y][x] == Tile.CRATE:
				if crate_index < crates.size():
					var crate_node = crates[crate_index]
					var crate_pixel_pos = get_pixel_coords(Vector2i(x,y) + top_left_cord)
					crate_node.move_to(crate_pixel_pos, 0.1)
					crate_index += 1
