extends Area2D

var damage: float
var active: bool = true
var scaleTimer: float = 0

func _ready() -> void:
	scale = Vector2.ZERO
	rotation = get_parent().get_angle_to(get_parent().player.position)
	await get_tree().create_timer(0.5).timeout
	call_deferred("queue_free")

func _process(delta: float) -> void:
	scaleTimer += delta * 4
	if scaleTimer <= 1: scale = Vector2(1.5 * scaleTimer, 1) 
	else: scale = Vector2(1.5 * (2 - scaleTimer), 1)
	
	for body: Node2D in get_overlapping_bodies():
		if body.is_in_group("Player"):
			contact(body)

func contact(body: Node2D) -> void:
	if active:
		if !body.dashing:
			body.take_damage(damage)
			body.take_knockback(Vector2(1500,0).rotated(rotation))
		
		active = false
