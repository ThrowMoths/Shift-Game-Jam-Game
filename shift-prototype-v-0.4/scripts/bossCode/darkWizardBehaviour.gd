extends Node2D

var player: Object = null

@export var attackDamage: float

@export var baseAttackCooldown: float
var attackCooldown: float
var attackOffCooldown: bool = false

var inAttack: bool = false
@export var baseAttackPrepare: float
var attackPrepare: float

@export var baseShiftCooldown: float
var shiftCooldown: float

var tpCooldown: float
var revCooldown: float

var intensity: float = 0.75
var intensityCooldown: float

var frequency: int = 8
var frequencyCooldown: float

var targetPosition: Vector2
var camera: Object

var rng: RandomNumberGenerator
var attackRNG: int

var theta: float = 0
var direction: float = 1

@export var attackSpeed: float

@onready var teleportIndicator := preload("res://scenes/boss/teleportIndicator.tscn")

@onready var meleeAttack := preload("res://scenes/minibosses/MinibossMeleeAttack.tscn")
@onready var spearAttack := preload("res://scenes/boss/spear.tscn")

@onready var daggerAttack := preload("res://scenes/minibosses/dagger.tscn")

@onready var spellAttack := preload("res://scenes/enemies/EnemySpellcasterAttack.tscn")

func _ready() -> void:
	await get_tree().process_frame
	
	rng = RandomNumberGenerator.new()
	
	# Gets the player pointer from the parent Area2D
	player = get_parent().player
	camera = get_tree().current_scene.camera
	
	get_parent().type = EnemyTypeWrapper.Type.MONSTER
	get_parent().sprite.modulate = Color(1,0,0)
	
	attackCooldown = baseAttackCooldown
	attackPrepare = baseAttackPrepare
	shiftCooldown = baseShiftCooldown
	tpCooldown = rng.randf_range(4.0, 12.0)
	revCooldown = rng.randf_range(4.0, 12.0)
	
	intensity = rng.randf_range(0.45, 0.95)
	intensityCooldown = rng.randf_range(4.0, 12.0)
	
	frequency = rng.randi_range(5, 11)
	frequencyCooldown = rng.randf_range(4.0, 12.0)
	
	# Gets base theta
	theta = getEllipseAngle()
	
func checkInBounds(point: Vector2) -> bool:
	var halfSize = (camera.get_viewport_rect().size / camera.zoom) * 0.5
	var cornerPos = camera.get_screen_center_position() - halfSize
	
	var localPos = point - cornerPos

	if localPos.x >= 100 and localPos.x <= 2150 and localPos.y >= 100 and localPos.y <= 1150:
		return true
	return false
	
func getEllipseAngle() -> float:
	var centrePos: Vector2 = camera.get_screen_center_position()
	return atan2(get_parent().position.y - centrePos.y, (get_parent().position.x - centrePos.x) / 2)
	
func getEllipseCoords(t: float, radius: float) -> Vector2:
	var centrePos: Vector2 = camera.get_screen_center_position()
	var x: float = radius * (4 + intensity * sin(frequency * t)) * cos(t)
	var y: float = radius * (2 + intensity * sin(frequency * t)) * sin(t)
	return Vector2(centrePos.x + x, centrePos.y + y)
	
func mirrorPosition(pos: Vector2) -> Vector2:
	var centrePos: Vector2 = camera.get_screen_center_position()
	var x: float
	var y: float
	
	var xdiff: float = abs(centrePos.x - pos.x)
	var ydiff: float = abs(centrePos.y - pos.y)
	
	if pos.x <= centrePos.x: x = centrePos.x + xdiff
	else: x = centrePos.x - xdiff
	
	if pos.y <= centrePos.y: y = centrePos.y + ydiff
	else: y = centrePos.y - ydiff
	
	return Vector2(x, y)
	
func teleport() -> void:
	var teleportInd = teleportIndicator.instantiate()
	self.add_child(teleportInd)
	
	await get_tree().create_timer(1).timeout
	
	get_parent().position = mirrorPosition(get_parent().position)
	
	# Resets base theta now that teleport has ocurred
	theta = getEllipseAngle()

# Does some weird wavy ellipse shit www.desmos.com/calculator/tizoab7t2u
# Switches directions sometimes
# Oh and also teleports (reflected in both axes) sometimes
# Do that funky movement white boy
func _process(delta: float) -> void:
	get_parent().moveVelocity = Vector2.ZERO
	
	# Movement Code
	theta += delta * direction * 2
	targetPosition = getEllipseCoords(theta, 150)
	
	if get_parent().position.distance_to(targetPosition) >= 20 and checkInBounds(targetPosition):
		get_parent().moveVelocity = Vector2(1200,0).rotated(self.get_angle_to(targetPosition))
		
	shiftCooldown -= delta
	if shiftCooldown <= 0:
		shift()
		shiftCooldown = baseShiftCooldown
		
	tpCooldown -= delta
	if tpCooldown <= 0:
		teleport()
		tpCooldown = rng.randf_range(4.0, 12.0)
		
	revCooldown -= delta
	if revCooldown <= 0:
		direction *= -1
		revCooldown = rng.randf_range(4.0, 12.0)
		
	intensityCooldown -= delta
	if intensityCooldown <= 0:
		intensity = rng.randf_range(0.45, 0.95)
		intensityCooldown = rng.randf_range(4.0, 12.0)
		
	frequencyCooldown -= delta
	if frequencyCooldown <= 0:
		frequency = rng.randi_range(5, 11)
		frequencyCooldown = rng.randf_range(4.0, 12.0)
		
	if !attackOffCooldown:
		attackCooldown -= delta
		if attackCooldown <= 0:
			attackOffCooldown = true
			
	if attackOffCooldown and !inAttack:
		get_parent().modulate = Color(0, 0, 0)
		attackRNG = rng.randi_range(0, 5)
		inAttack = true
		get_parent().text.set_text(str(attackRNG))
	
	if inAttack:
		get_parent().moveVelocity = Vector2.ZERO
		attackPrepare -= delta
		if attackPrepare <= 0:
			match attackRNG:
				0: slash()
				1: spearThrust()
				2: spellKnife()
				3: trackerKnife()
				4: lightningStorm()
				5: blackHole()

func shift() -> void:
	var type: EnemyTypeWrapper.Type = get_parent().type
	if type == EnemyTypeWrapper.Type.MONSTER:
		get_parent().type = EnemyTypeWrapper.Type.UNHOLY
		get_parent().sprite.modulate = Color(0,1,0)
	elif type == EnemyTypeWrapper.Type.UNHOLY:
		get_parent().type = EnemyTypeWrapper.Type.SPIRIT
		get_parent().sprite.modulate = Color(0,0,1)
	elif type == EnemyTypeWrapper.Type.SPIRIT:
		get_parent().type = EnemyTypeWrapper.Type.MONSTER
		get_parent().sprite.modulate = Color(1,0,0)

# Big slash, not much to it
func slash() -> void:
	get_parent().modulate = Color(0, 0, 0)
	
	var newAttack := meleeAttack.instantiate()
	
	newAttack.rotation = self.get_angle_to(player.position)
	newAttack.damage = attackDamage
	get_tree().current_scene.add_child(newAttack)
	newAttack.position = get_parent().position
	newAttack.scale = Vector2(1.2, 1.2)
	
	reset()

# Spear thrust
func spearThrust() -> void:
	get_parent().modulate = Color(0, 0, 0)	
	
	var newAttack := spearAttack.instantiate()
	newAttack.damage = attackDamage
	get_parent().add_child(newAttack)
	newAttack.show_behind_parent = true

	reset()
	
# Throws knives that summon spellcaster attacks
func spellKnife() -> void:
	get_parent().modulate = Color(0, 0, 0)	
	
	var newAttacks: Array = []
	for i in range(3):
		newAttacks.append(daggerAttack.instantiate())
		newAttacks[i].speed = attackSpeed
		# This can hit you twice
		newAttacks[i].damage = attackDamage / 2
		get_tree().current_scene.add_child(newAttacks[i])
		newAttacks[i].position = get_parent().position
		newAttacks[i].angle = self.get_angle_to(player.position) - (PI / 16) + i * (PI / 16)
		newAttacks[i].rotation = newAttacks[i].angle
		newAttacks[i].summon = true
		newAttacks[i].move = true
		
	reset()

# Throws a knife that stops and realigns to you twice
func trackerKnife() -> void:
	get_parent().modulate = Color(0, 0, 0)
	
	var newAttacks: Array = []
	for i in range(3):
		newAttacks.append(daggerAttack.instantiate())
		newAttacks[i].speed = attackSpeed * 0.75
		newAttacks[i].damage = attackDamage 
		get_tree().current_scene.add_child(newAttacks[i])
		newAttacks[i].position = get_parent().position
		newAttacks[i].angle = self.get_angle_to(player.position) - (PI / 8) + i * (PI / 8)
		newAttacks[i].rotation = newAttacks[i].angle
		newAttacks[i].move = true
		newAttacks[i].player = get_parent().player
		newAttacks[i].scale *= 1.2
	
	reset()
	
	for i in range(2):
		await get_tree().create_timer(0.6 - (0.2 * i)).timeout
	
		for j in range(3):
			if newAttacks[j]:
				newAttacks[j].move = false
				newAttacks[j].toPlayer()
			
		await get_tree().create_timer(0.2 + (0.1 * i)).timeout
	
		for j in range(3):
			if newAttacks[j]:
				newAttacks[j].speed *= 2
				newAttacks[j].move = true
			
		reset()
	
# Summons spellcaster attacks which go off in sequence
func lightningStorm() -> void:
	get_parent().modulate = Color(0, 0, 0)	
	
	var newAttacks = []
	var moveVectors = [
		Vector2(-500, -400), Vector2(500, -400), 
		Vector2(500, 400), Vector2(-500, 400)
	]
	
	for i in range(4):
		newAttacks.append(spellAttack.instantiate())
		newAttacks[i].timeToAttack = 0.5 + 0.5 * i
		newAttacks[i].damage = attackDamage
		newAttacks[i].deactivateTime = 0.1
		get_tree().current_scene.add_child(newAttacks[i])
		newAttacks[i].scale *= 2
		newAttacks[i].position = camera.get_screen_center_position() + moveVectors[i]

	reset()

# Sucks you into the centre of the screen then attacks
func blackHole() -> void:
	get_parent().modulate = Color(0, 0, 0)	
	
	var newAttack = spellAttack.instantiate()
	newAttack.suckFlag = true
	newAttack.timeToAttack = 1.8
	newAttack.damage = attackDamage
	newAttack.camera = camera
	get_tree().current_scene.add_child(newAttack)
	newAttack.position = camera.get_screen_center_position()
	
	reset()

func reset() -> void:
	inAttack = false
	attackPrepare = baseAttackPrepare
	attackCooldown = baseAttackCooldown
	attackOffCooldown = false
	get_parent().text.set_text("")
	
	# Resets base theta now that attack has ocurred
	theta = getEllipseAngle()
