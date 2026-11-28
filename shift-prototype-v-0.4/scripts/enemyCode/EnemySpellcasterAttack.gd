extends Area2D

var damage: float
var timeToAttack: float
var active: bool = false
var doScale: bool = false
var deactivateTime: float = 0.5

var suckFlag: bool = false
var sucking: bool = false
var camera: Object

func _ready() -> void:
	modulate = Color(0, 0, 0)
	if suckFlag: sucking = true
	await get_tree().create_timer(timeToAttack).timeout
	sucking = false
	modulate = Color(1, 1, 1)
	active = true
	await get_tree().create_timer(deactivateTime).timeout
	call_deferred("queue_free")

func _process(delta: float) -> void:
	if sucking:
		get_parent().Player.position += Vector2(4, 0).rotated(get_parent().Player.position.angle_to_point(camera.get_screen_center_position()))
	
	if active: 
		modulate.a -= delta * (1 / deactivateTime)
		if doScale: scale += Vector2(0.02, 0.02)
	
		for body: Node2D in get_overlapping_bodies():
			if body.is_in_group("Player"):
				contact(body)

func contact(body: Node2D) -> void:
	if !body.dashing:
		body.take_damage(damage)
