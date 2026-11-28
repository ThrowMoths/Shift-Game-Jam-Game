extends Node2D

var scaleTimer: float = 0

func _ready() -> void:
	scale = Vector2.ZERO
	await get_tree().create_timer(2).timeout
	call_deferred("queue_free")

func _process(delta: float) -> void:
	scaleTimer += delta
	if scaleTimer <= 1: scale = Vector2(scaleTimer, scaleTimer) 
	else: scale = Vector2(2 - scaleTimer, 2 - scaleTimer)
	rotation = scaleTimer * PI
