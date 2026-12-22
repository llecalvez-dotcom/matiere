extends Node3D
## Rotation accélérée des planètes d'un système miniature.
var rate:=.2
func _process(dt:float): rotate_y(dt*rate)
