extends Line2D
onready var RCollisionTestBody = $CollisionTestBody
export var maxPointsDefault = 25
var maxPoints: int
var velocity: Vector2
var collision
var linePosition: Vector2 = Vector2.ZERO #position is relative to parent

func _refresh() -> void:
	maxPoints = maxPointsDefault
	clear_points()
	linePosition = Vector2.ZERO 
	velocity = Vector2.ZERO
	
	#Spawn all points at position 0 (relative) 
	for i in maxPoints:
		add_point(linePosition)	
	RCollisionTestBody.position = linePosition
	collision = null

func update_trajectory(direction, force: float, gravity: float, delta: float, characterVelocity) -> void:
	linePosition = Vector2.ZERO
	RCollisionTestBody.position = linePosition
	velocity.y = force + 30

	if direction == "right":
		velocity.x = -characterVelocity
	else:
		velocity.x = characterVelocity
		
	#draw line
	for i in get_point_count():
		print(RCollisionTestBody.position)
		if collision:
			if i <= get_point_count() - 1:
				maxPoints -=1
				remove_point(i)
				RCollisionTestBody.move_and_slide(velocity.slide(collision.normal) * collision.normal, Vector2.UP, true, 1, 0)
		else:
			if i <= get_point_count() - 1:
				set_point_position(i, RCollisionTestBody.position)
			velocity.y += gravity 
			RCollisionTestBody.move_and_slide(velocity, Vector2.UP, true, 1)
			
		collision = RCollisionTestBody.get_last_slide_collision()
		
#Reset max points (this doesn't conflict with removed points as we will add more points (up to 30) if allowed 
	maxPoints = maxPointsDefault
	if get_point_count() < maxPoints and !collision:
		var remainingPoints = maxPoints - get_point_count()
		for i in remainingPoints:
			if collision:
				break
			add_point(RCollisionTestBody.position)
			velocity.y += gravity 
			RCollisionTestBody.move_and_slide(velocity, Vector2.UP,false, 1)
			collision = RCollisionTestBody.get_last_slide_collision()
