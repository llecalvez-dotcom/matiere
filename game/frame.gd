extends RefCounted
## Cadre de l'image. L'interface vit dans une zone centrée de 1440 × 880 ; sur un
## écran plus large, la scène et les fonds débordent de `side` de chaque côté.
const SIZE:=Vector2(1440,880)
static var side:=0.

## Rayon partant d'un point de l'interface.
static func ray(camera:Camera3D,point:Vector2)->Vector3:
	return camera.project_ray_normal(point+Vector2(side,0.))

## Zone visible, dans le repère de l'interface.
static func area()->Rect2:
	return Rect2(-side,0.,SIZE.x+2.*side,SIZE.y)

## Fond qui doit couvrir tout l'écran : son parent est posé à x = 0.
static func cover(node:Control):
	node.add_to_group("wide")
	stretch(node)
	return node

static func stretch(node:Control):
	node.position.x=-side
	node.size.x=SIZE.x+2.*side
