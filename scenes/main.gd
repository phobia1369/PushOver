extends Node2D

@export var starting_level: PackedScene

@onready var player: CharacterBody2D = $Player
@onready var level_container: Node2D = $LevelContainer

func _ready() -> void:
	if starting_level:
		load_level(starting_level)

func load_level(level_scene):
	for child in level_container.get_children():
		child.queue_free()
		
	var level_instance = level_scene.instantiate()
	level_container.add_child(level_instance)
	
	level_instance.level_won.connect(on_level_won)
	
	player.set_current_level(level_instance)

func on_level_won():
	player.on_win()
	print("Bictory !!!")
