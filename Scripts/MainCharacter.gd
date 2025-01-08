extends KinematicBody2D

#Fine tuning
export var accelerateBy = 4
export var friction = .12 
export var groundedTurnAroundBoost = 15 #temporarily boosts acceleration so that we come to a halt/reverse directions quickly
export var jogSpeed = 100
export var midAirTurnAroundBoost = 12
export var maxSpeed = 150
export var wallJumpPushBack = 500 
export var wallJumpChargeMin = -500
export var wallJumpChargeMax = -300
export var jumpForce = -200

#Base values
const GRAVITY = 10
const WALLSLIDEFRICTION = 30
var activateCrouch = false
var activateSprint = false
var forcedCrouch = false
var reverseMidAirDirection = false #boosted acceleration if direction is changed in air (false = left, true = right)
var wasOnFloor = false #must be set BEFORE move_and_slide to get intended results
var isWallSliding = false
var defaultAcceleration
var defaultMaxSpeed
var direction = "right"
var isJumping
var velocity = Vector2(0,0)
var wallJumpForce = jumpForce
var allowTrajectoryRefresh = false
var activateWallSlide = false

#References
onready var RForcedCrouchDetector = $ForcedCrouchDetector
onready var RFrontSlopeDetector = $FrontSlopeDetector
onready var RBackSlopeDetector = $BackSlopeDetector
onready var RWallDetector = $WallDetector
onready var RCoyoteTimer = $CoyoteTimer
onready var RTrajectoryLine = $TrajectoryLine
onready var RMovementDisabled = $MovementDisabled
onready var RAnimatedSprite = $AnimatedSprite

#Test Variables 
onready var RLabel = $Text
var groundRotation #currently unused, but may need later 
func _ready():
	RTrajectoryLine._refresh()
	
func _init(_playerType = "player1"):
	defaultAcceleration = accelerateBy
	defaultMaxSpeed = maxSpeed
	
func _physics_process(delta):
	
	groundRotation = rad2deg(atan2($FrontSlopeDetector.get_collision_normal().y,$FrontSlopeDetector.get_collision_normal().x)) #normals -> radians -> degrees
	
	if is_on_wall() and RMovementDisabled.is_stopped():
		velocity.x = 0
	
	if is_on_floor():
		reverseMidAirDirection = false
		isJumping = false

	_action_B()
	_action_A(delta)	
	if RMovementDisabled.is_stopped() and !isWallSliding:	
		_horizontal_movement()

	_debug_logs()
	_determine_forced_crouch()
	_trajectory_line(delta)
	_neutral()
	_handle_animations()
	
	#UNCROUCH
	if activateCrouch && !Input.is_action_pressed("Down") && !forcedCrouch:
		RAnimatedSprite.play("Uncrouch")
		RAnimatedSprite.speed_scale = 3
		$CrouchingCollision.disabled = true
		$CollisionShape2D.disabled = false
	
	wasOnFloor = is_on_floor() #is_on_floor updates every time move_and_slide is called, so we store the previous value here
	velocity.y += GRAVITY 
	velocity.y = move_and_slide(velocity, Vector2.UP,false).y #Puts velocity into motion
	
	if (wasOnFloor && !is_on_floor()):
		RCoyoteTimer.start()
		
func _debug_logs():
	#print(groundRotation)
	#print(global_position.distance_to(RForcedCrouchDetector.get_collision_point()))
	pass
	
func _neutral():
	if !Input.is_action_pressed("Left") and !Input.is_action_pressed("Right") or Input.is_action_pressed("Down") and is_on_floor() and !forcedCrouch: #Behave as if control stick is in neutral
		if RMovementDisabled.is_stopped() and !isWallSliding:
			velocity.x = lerp(velocity.x, 0, friction)
	elif forcedCrouch:
		velocity.x = lerp(velocity.x, 0, friction)
	
func _handle_animations():
	
	if isWallSliding:
		RAnimatedSprite.play("WallSlide")
	
	if Input.is_action_just_pressed("ActionA") and is_on_floor() or Input.is_action_just_pressed("ActionA") and !is_on_floor() and !RCoyoteTimer.is_stopped():
			RAnimatedSprite.speed_scale = 2.5
			RAnimatedSprite.play("Jump")
		
	if is_on_floor() and !activateCrouch and !isJumping:
			
		if  velocity.x > 15 and !Input.is_action_pressed("Down") and !forcedCrouch or velocity.x < -15 and !Input.is_action_pressed("Down"):
			RAnimatedSprite.play("Walk")
			RAnimatedSprite.speed_scale = velocity.length() / maxSpeed *1.2
	
		elif Input.is_action_pressed("Down"):
			_crouch()
			
		elif !Input.is_action_just_pressed("ActionA") and !Input.is_action_pressed("Down") and !Input.is_action_pressed("Right") and !Input.is_action_pressed("Left") and !forcedCrouch:
			RAnimatedSprite.speed_scale = 1
			RAnimatedSprite.play("Idle")
			
	if !is_on_floor() and !isJumping and !isWallSliding and RMovementDisabled.is_stopped() and RCoyoteTimer.is_stopped():
		RAnimatedSprite.speed_scale = 1.5
		RAnimatedSprite.play("Falling")
		
func _handle_max_jump_height():
	if (!Input.is_action_pressed("ActionA")):
		if (velocity.y < -200 && velocity.y > -300): #Mid jump height
			velocity.y = velocity.y/2
		elif (velocity.y < -100): #Low jump height
			velocity.y = velocity.y/2.5

func _horizontal_movement():
	
	#RIGHT
	if Input.is_action_pressed("Right"):
		RAnimatedSprite.flip_h = false
		direction = "right"
		RWallDetector.rotation = deg2rad(-90)
		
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
		RAnimatedSprite.flip_h = true
		direction = "left"
		RWallDetector.rotation = deg2rad(90)
				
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
			
func _action_A(delta):
	if RMovementDisabled.is_stopped() and !isWallSliding:	
		if Input.is_action_just_pressed("ActionA"):
			#JUMP
			if is_on_floor() or !is_on_floor() and !RCoyoteTimer.is_stopped():
				velocity.y = jumpForce
				isJumping = true
				activateCrouch = false
				
		#VARING HEIGHT
		if Input.is_action_just_released("ActionA") and !is_on_wall():
			_handle_max_jump_height()		
			
	wall_jump()
		
	#This should always be checked After is_action_just_released to avoid conflict
	if Input.is_action_just_pressed("ActionA") and !is_on_floor() and RWallDetector.is_colliding():
		activateWallSlide = true
	if activateWallSlide:
		_wall_slide(delta)
		
func _action_B():
	if Input.is_action_pressed("ActionB"):
			activateSprint = true
	else:
			activateSprint = false

func wall_jump():
	
	if isWallSliding and Input.is_action_just_released("ActionA") and direction == "right":
		RAnimatedSprite.flip_h = true
		isWallSliding = false
		activateWallSlide = false
		RAnimatedSprite.speed_scale = 2.5
		RAnimatedSprite.play("Jump")
		RMovementDisabled.start()
		direction = "left"
		RWallDetector.rotation = deg2rad(90)
		velocity.x = -wallJumpPushBack	
		velocity.y = wallJumpForce
		
	elif isWallSliding and Input.is_action_just_released("ActionA") and direction == "left":
		RAnimatedSprite.flip_h = false
		isWallSliding = false
		activateWallSlide = false
		RAnimatedSprite.speed_scale = 2.5
		RAnimatedSprite.play("Jump")
		RMovementDisabled.start()
		direction = "right"
		RWallDetector.rotation = deg2rad(-90)
		velocity.x = wallJumpPushBack
		velocity.y = wallJumpForce
		
func _wall_slide(delta):
	
	if Input.is_action_pressed("ActionA") and RWallDetector.is_colliding():
		isWallSliding = true
		RAnimatedSprite.speed_scale = 1
		RAnimatedSprite.play("WallSlide")
		velocity.y += (WALLSLIDEFRICTION * delta)
		velocity.y = min(velocity.y, WALLSLIDEFRICTION)
	else:
		wallJumpForce = jumpForce
		activateWallSlide = false
		isWallSliding = false

func _restore_default_stats():
		accelerateBy = defaultAcceleration
		maxSpeed = defaultMaxSpeed
		
func _crouch():
	if !activateCrouch:
		RAnimatedSprite.speed_scale = 3
		RAnimatedSprite.play("Crouch")
	activateCrouch = true
	$CrouchingCollision.disabled = false
	$CollisionShape2D.disabled = true
	
func _determine_forced_crouch():
	if global_position.distance_to(RForcedCrouchDetector.get_collision_point()) < 9 and is_on_floor():
		forcedCrouch = true
		_crouch()
	else:
		forcedCrouch = false
		
func _trajectory_line(delta):
	if isWallSliding:
		allowTrajectoryRefresh = true
		RTrajectoryLine.update_trajectory(direction, wallJumpForce, GRAVITY, delta, wallJumpPushBack)
		RTrajectoryLine.visible = true
		
	elif allowTrajectoryRefresh:
		allowTrajectoryRefresh = false
		RTrajectoryLine.visible = false
		wallJumpForce = jumpForce
		RTrajectoryLine._refresh()

	
	if isWallSliding and Input.is_action_pressed("Up")	or Input.is_action_pressed("Down"):
		if isWallSliding and Input.is_action_pressed("Down") and wallJumpForce < wallJumpChargeMax:
			wallJumpForce += 4
		elif isWallSliding and Input.is_action_pressed("Up") and wallJumpForce > wallJumpChargeMin:
			wallJumpForce -= 4

func _on_AnimatedSprite_animation_finished():
	if RAnimatedSprite.animation == "Uncrouch":
		activateCrouch = false
