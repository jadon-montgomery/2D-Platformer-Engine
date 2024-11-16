extends KinematicBody2D

var velocity = Vector2(0,0)
const ACCELERATION = 100
const GRAVITY = 20
const JUMPFORCE = -400
var isJumping = false

func _physics_process(delta):
	if Input.is_action_pressed("Right"):
		velocity.x = ACCELERATION
		$Sprite.flip_h = false
		
	elif Input.is_action_pressed("Left"):
		velocity.x = -ACCELERATION
		$Sprite.flip_h = true
		
	if is_on_floor():
		if Input.is_action_pressed("Right"):
			$Sprite.play("Mario Run")
		elif Input.is_action_pressed("Left"):
			$Sprite.play("Mario Run")
		elif Input.is_action_pressed("Down"):
			$Sprite.play("Mario Crouch Hold")
		else:
			$Sprite.play("Mario Idle")
			isJumping = false
		
	if not is_on_floor() and !isJumping:
		$Sprite.play("Mario Fall")
		
	velocity.y += GRAVITY 
	if Input.is_action_just_pressed("ActionA") and is_on_floor():
		velocity.y = JUMPFORCE
		isJumping = true
		$Sprite.play("Mario Jump Midair")
		
	velocity = move_and_slide(velocity, Vector2.UP)
	velocity.x = lerp(velocity.x, 0, 0.2)
