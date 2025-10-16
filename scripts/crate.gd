extends CharacterBody2D


@export var color = "default"


@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	if anim_sprite.sprite_frames.has_animation(color):  
		anim_sprite.play(color)


func move_to(target_pixel_pos: Vector2, duration: float): 
	var tween = create_tween().set_trans(Tween.TRANS_SINE)  
	tween.tween_property(self, "position", target_pixel_pos, duration)
