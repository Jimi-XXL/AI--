extends Resource
## Shared step profiles. A negative delay consumes the target permanently.
@export var lift: float
@export var boost: float
@export var delay: float

func _init(up := 570.0, speed := 325.0, reset := -1.0):
	lift = up
	boost = speed
	delay = reset

static func profiles() -> Dictionary:
	return {
		"paper": new(505, 420, -1), "lamp": new(740, 300, 1.8),
		"bier": new(635, 330, 1.0), "enemy": new(645, 330, 1.4),
		"tile": new(635, 340, -1), "bolt": new(460, 540, -1),
	}
