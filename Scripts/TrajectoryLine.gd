extends Line2D
onready var RCollisionTestBody = $CollisionTestBody
var maxPoints = 30
var velocity: Vector2
var collision
var linePosition: Vector2 = Vector2.ZERO #position is relative to parent

func _refresh() -> void:
	maxPoints = 30
	clear_points()
	linePosition = Vector2.ZERO 
	
	#Spawn all points at position 0 (relative) 
	for i in maxPoints:
		add_point(linePosition)	
	RCollisionTestBody.position = linePosition
	collision = null

func update_trajectory(direction, force: float, gravity: float, delta: float) -> void:
	linePosition = Vector2.ZERO
	velocity.y = force
	if direction == "right":
		velocity.x = -500
	else:
		velocity.x = 500
	#draw line
	for i in get_point_count():
	 
		if collision:
			if i <= get_point_count() - 1:
				maxPoints -=1
				remove_point(i)
		else:
			if i <= get_point_count() - 1:
				set_point_position(i, linePosition)
			if direction == "right" :
				linePosition.x += -4
			else:
				linePosition.x += 4
			velocity.y += gravity 
			linePosition.y += velocity.y * delta
	
		collision = RCollisionTestBody.move_and_collide(velocity * delta, false, true, true)
		#we place this here and not specifically where collision == true because if we try to update the position (up/down) 
		#and it's being gatekept by collision being true, then the endpoint won't follow the trajectory
		RCollisionTestBody.position.x = linePosition.x
		RCollisionTestBody.position.y = linePosition.y
		
	#Reset max points (this doesn't conflict with removed points as we will add more points (up to 30) if allowed 
	maxPoints = 30
	if get_point_count() < maxPoints and !collision:
		var remainingPoints = maxPoints - get_point_count()
		for i in remainingPoints:
			if collision:
				break
				
			add_point(linePosition)
	
			velocity.y += gravity 
			collision = RCollisionTestBody.move_and_collide(velocity * delta, false, true, true)
			
			linePosition.y += velocity.y * delta
			if direction == "right":
				linePosition.x += -4
			else:
				linePosition.x += 4
			RCollisionTestBody.position = linePosition
			
