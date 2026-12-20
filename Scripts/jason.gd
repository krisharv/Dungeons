extends CharacterBody2D
signal health_changed(hp, max_hp)
signal died

@export var speed = 80
@export var max_hp = 5
@onready var hitbox = $hitbox
@onready var hurtbox = $hurtbox
@onready var sfx = $AudioStreamPlayer2D
@onready var spr = $AnimatedSprite2D
var look = "down"
var hp = 5
var moving = false
var attacking = false
var hurt = false
var invincible = false
var dead = false
var knock = Vector2.ZERO

func _ready():
	hp = max_hp
	collision_layer = 2
	collision_mask = 1
	hitbox.collision_layer = 8
	hitbox.collision_mask = 4
	hurtbox.collision_layer = 0
	hurtbox.collision_mask = 8
	spr.animation_finished.connect(_on_anim_done)
	hitbox.body_entered.connect(_on_hit)
	hurtbox.area_entered.connect(_on_hurt)
	health_changed.emit(hp, max_hp)
	hitbox.monitoring = false
func _physics_process(delta):
	if dead:
		return
	if hurt:
		knock = knock.move_toward(Vector2.ZERO, 600* delta)
		velocity = knock
		move_and_slide()
		return
	if attacking:
		return

	if Input.is_action_just_pressed("attack"):
		attack()
		return

	var inp = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if inp.length() > 0:
		moving = true
		velocity = inp * speed

		if abs(inp.x) >= abs(inp.y):
			look = "side"
			spr.flip_h = inp.x < 0
		elif inp.y > 0:
			look = "down"
		else:
			look = "up"
	else:
		moving = false
		velocity = Vector2.ZERO

	move_and_slide()
	do_anim()

func attack():
	attacking = true
	velocity = Vector2.ZERO
	sfx.play()
	spr.play("attack_" + look)
	place_hitbox()
	hitbox.monitoring = true

func _on_anim_done():
	if attacking:
		attacking = false
		hitbox.monitoring = false

func place_hitbox():
	if look == "side":
		if spr.flip_h:
			hitbox.position = Vector2(-8, 0)
		else:
			hitbox.position = Vector2(8, 0)
	elif look == "down":
		hitbox.position = Vector2(0, 8)
	else:
		hitbox.position = Vector2(0, -8)

func _on_hit(body):
	if body.has_method("take_damage"):
		body.take_damage(1)
		
func _on_hurt(area):
	if area == hitbox:
		return
	var dmg = area.get("damage")
	if dmg == null:
		dmg = 1
	take_damage(dmg, area.global_position)
	
func take_damage(amount, from_pos = Vector2.ZERO):
	if invincible or dead:
		return
	hp = max(hp - amount, 0)
	health_changed.emit(hp, max_hp)
	
	# cancel attack
	attacking = false
	hitbox.set_deferred("monitoring", false)
	
	if hp <=0:
		die()
		return
		
	hurt = true
	invincible = true
	moving = false
	var dir = (global_position - from_pos).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.DOWN
	knock = dir * 120
	spr.play("idle_" + look)
	flash()
	
	await get_tree().create_timer(0.2).timeout
	hurt = false
	await get_tree().create_timer(0.2).timeout
	invincible = false
func flash():
	var t = create_tween()
	for i in 4:
		t.tween_property(spr, "modulate", Color(1,0.3,0.3), 0.05)
		t.tween_property(spr, "modulate", Color.WHITE, 0.05)
		t.tween_interval(0.05)
		
func die():
	dead = true
	velocity = Vector2.ZERO
	hurtbox.set_deferred("monitoring", false)
	spr.modulate = Color(1, 0.3, 0.3)
	died.emit()
	await get_tree().create_timer(1.5).timeout
	get_tree().reload_current_scene()
	
func heal(amount):
	hp = min(hp + amount, max_hp)
	health_changed.emit(hp, max_hp)

func do_anim():
	if moving:
		spr.play("run_" + look)
	else:
		spr.play("idle_" + look)
