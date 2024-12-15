extends KinematicBody2D

#Fine tuning
export var accelerateBy = 4
export var friction = .12 
export var groundedTurnAroundBoost = 15 #temporarily boosts acceleration so that we come to a halt/reverse directions quickly
export var jogSpeed = 100
export var midAirTurnAroundBoost = 12
export var maxSpeed = 150

#Base values
const GRAVITY = 20
const JUMPFORCE = -400
const WALLJUMPPUSHBACK = 200 
const WALLSLIDEFRICTION = 100
var activateCrouch = false
var activateSprint = false
var defaultAcceleration
var defaultMaxSpeed
var forcedCrouch = false
var groundRotation #currently unused, but may need later 
var isWallSliding = false
var jumpAnimationTrigger = "off"
var reverseMidAirDirection = false #boosted acceleration if direction is changed in air (false = left, true = right)
var velocity = Vector2(0,0)
var wasOnFloor = false #must be set BEFORE move_and_slide to get intended results

#References
onready var RForcedCrouchDetector = $ForcedCrouchDetector
onready var RFrontSlopeDetector = $FrontSlopeDetector
onready var RBackSlopeDetector = $BackSlopeDetector
onready var RCoyoteTimer = $CoyoteTimer

func _init(_playerType = "player1"):
	defaultAcceleration = accelerateBy
	defaultMaxSpeed = maxSpeed
	
func _physics_process(delta):
	
	groundRotation = rad2deg(atan2($FrontSlopeDetector.get_collision_normal().y,$FrontSlopeDetector.get_collision_normal().x)) #normals -> radians -> degrees
	if is_on_wall():
		velocity.x = 0
		
	if is_on_floor():
		reverseMidAirDirection = false
		if Input.is_action_pressed("ActionB"):
			activateSprint = true
		else:
			activateSprint = false
			
	_wall_slide(delta)
	_action_A()	
	_horizontal_movement()
	_handle_animations()
	_debug_logs()
	_determine_forced_crouch()
	
	#UNCROUCH
	if activateCrouch && !Input.is_action_pressed("Down") && !forcedCrouch:
		activateCrouch = false
		$CrouchingCollision.disabled = true
		$CollisionShape2D.disabled = false
		
	if !Input.is_action_pressed("Left") and !Input.is_action_pressed("Right") or Input.is_action_pressed("Down") and is_on_floor() and !forcedCrouch: #Behave as if control stick is in neutral
		_neutral()
	elif forcedCrouch:
		_neutral()
	
	wasOnFloor = is_on_floor()
	velocity.y += GRAVITY 
	velocity.y = move_and_slide(velocity, Vector2.UP,true).y #Puts velocity into motion
	
	if (wasOnFloor && !is_on_floor()):
		RCoyoteTimer.start()
	
	if (groundRotation < 220 and groundRotation > 315):
		maxSpeed = 200
		accelerateBy = 6
	elif (groundRotation < -40 and groundRotation > -315):
		maxSpeed = 200
		accelerateBy = 6
	else:
		maxSpeed = 150
		accelerateBy = 4
		
func _debug_logs():
	#print(groundRotation)
	#print(global_position.distance_to(RForcedCrouchDetector.get_collision_point()))
	pass
	
func _neutral():
	velocity.x = lerp(velocity.x, 0, friction)

func _handle_animations():
	if Input.is_action_just_pressed("ActionA") and is_on_floor() or Input.is_action_just_pressed("ActionA") and !is_on_floor() and !RCoyoteTimer.is_stopped():
		if int(rand_range(1, 3)) == 1:
			$Sprite.play("Mario Jump Midair")
		else:
			$Sprite.play("Mario Jump MidairV2")
		return
		
	if is_on_floor():
			
		if velocity.x > 15 and !Input.is_action_pressed("Down") and !forcedCrouch or velocity.x < -15 and !Input.is_action_pressed("Down"):
			$Sprite.play("Mario Run")
			
		elif Input.is_action_pressed("Down"):
			_crouch()
			
		elif !Input.is_action_pressed("Down") and !Input.is_action_pressed("Right") and !Input.is_action_pressed("Left") and !forcedCrouch:
			$Sprite.play("Mario Idle")
			jumpAnimationTrigger = "off"
			
	if not is_on_floor() and jumpAnimationTrigger == "off":
		$Sprite.play("Mario Fall")
	
func _handle_max_jump_height():
	if (!Input.is_action_pressed("ActionA")):
		if (velocity.y < -200 && velocity.y > -300): #Mid jump height
			velocity.y = velocity.y/2
		elif (velocity.y < -100): #Low jump height
			velocity.y = velocity.y/2.5
			
func _wall_slide(delta):
	if is_on_wall() and !is_on_floor():
		if Input.is_action_pressed("Left") or Input.is_action_pressed("Right"):
			isWallSliding = true
		else:
			isWallSliding = false	
	else:
		isWallSliding = false
		
	if isWallSliding:
		velocity.y += (WALLSLIDEFRICTION * delta)
		velocity.y = min(velocity.y, WALLSLIDEFRICTION)

func _horizontal_movement():
	#RIGHT
	if Input.is_action_pressed("Right"):
		$Sprite.flip_h = false
		if velocity.x < 1: #accelerating left or not at all 
			
			if !is_on_floor():
				accelerateBy = midAirTurnAroundBoost	
				if reverseMidAirDirection == false: #pointing left and in air
					reverseMidAirDirection = true
			else:
				accelerateBy = groundedTurnAroundBoost
		else:
			accelerateBy = 4	

		if !Input.is_action_pressed("Down") and !forcedCrouch:
			if activateSprint:
				velocity.x = min(velocity.x + accelerateBy, maxSpeed)
			elif !activateSprint and is_on_floor() or reverseMidAirDirection:	
				velocity.x = lerp(velocity.x, jogSpeed, friction) #smoothly return to default, non-sprinting speed (right)
		#Can only move when jumping (forcedCrouch)
		elif !is_on_floor():
			velocity.x = lerp(velocity.x, jogSpeed, friction)
	
	#LEFT		
	elif Input.is_action_pressed("Left"):
		$Sprite.flip_h = true
		
		if velocity.x > 0: #accelerating right or not at all 
			if reverseMidAirDirection == false and !is_on_floor():  #pointing right and in air
				reverseMidAirDirection = true
			if !is_on_floor():
				accelerateBy = midAirTurnAroundBoost	
			else:
				accelerateBy = groundedTurnAroundBoost
		else:
			accelerateBy = 4	
			
		if !Input.is_action_pressed("Down") and !forcedCrouch:
			if activateSprint:
				velocity.x = max(velocity.x - accelerateBy, -maxSpeed)
			elif !activateSprint and is_on_floor() or reverseMidAirDirection:	
				velocity.x = lerp(velocity.x, -jogSpeed, friction) #smoothly return to default, non-sprinting speed (left)
		#Can only move when jumping (forcedCrouch)
		elif !is_on_floor():
			velocity.x = lerp(velocity.x, -jogSpeed, friction)
	
func _action_A():

	if Input.is_action_just_pressed("ActionA"):
		#JUMP
		if is_on_floor() or !is_on_floor() and !RCoyoteTimer.is_stopped():
			velocity.y = JUMPFORCE
			jumpAnimationTrigger = "on"
		#WALL JUMP
		if is_on_wall() and Input.is_action_pressed("Right"):
			velocity.x = -WALLJUMPPUSHBACK	
			velocity.y = JUMPFORCE
		if is_on_wall() and Input.is_action_pressed("Left"):
			velocity.x = WALLJUMPPUSHBACK
			velocity.y = JUMPFORCE
			
	#VARING HEIGHT
	if Input.is_action_just_released("ActionA") and !is_on_wall():
		_handle_max_jump_height()	

func _restore_default_stats():
		accelerateBy = defaultAcceleration
		maxSpeed = defaultMaxSpeed
		
func _crouch():
	$Sprite.play("Mario Crouch Hold")
	activateCrouch = true
	$CrouchingCollision.disabled = false
	$CollisionShape2D.disabled = true
	
func _determine_forced_crouch():
	if global_position.distance_to(RForcedCrouchDetector.get_collision_point()) < 14:
		forcedCrouch = true
		_crouch()
	else:
		forcedCrouch = false
