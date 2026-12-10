extends CharacterBody2D

@export var speed = 250
@export var accel = 600
@export var friction = 800

@onready var spr = $AnimatedSprite2D
var look = "down"
var moving = false
var attacking = false

func _ready():
	spr.animation_finished.connect(_on_anim_done)

func _physics_process(delta):
	if attacking:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		move_and_slide()
		return

	if Input.is_action_just_pressed("attack"):
		attack()
		return

	var inp = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if inp.length() > 0:
		moving = true
		velocity = velocity.move_toward(inp * speed, accel * delta)

		if abs(inp.x) >= abs(inp.y):
			look = "side"
			if inp.x < 0:
				spr.flip_h = true
			else:
				spr.flip_h = false
		elif inp.y > 0:
			look = "down"
		else:
			look = "up"
	else:
		moving = false
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	move_and_slide()
	do_anim()

func attack():
	attacking = true
	spr.play("attack_" + look)

func _on_anim_done():
	if attacking:
		attacking = false

func do_anim():
	if moving:
		spr.play("run_" + look)
	else:
		spr.play("idle_" + look)
