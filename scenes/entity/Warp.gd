tool
extends Area2D

func _ready():
    pass # Replace with function body.

export (String, FILE, "*.tscn,*.scn") var target_scene : String = "res://scenes/maps/WorldMap.tscn"
export var target_node : String = "PlayerSpawn"
export var sprite : int = 1
export var size = Vector2(1, 1)

enum LOOKDIR { up, down, left, right }
export(LOOKDIR) var lookdir = LOOKDIR.down
#var lookdir = LOOKDIR.up

func triggers_for(is_player):
    return is_player

func triggers_stop():
    return true

func trigger():
    var dir = 0
    if lookdir == LOOKDIR.up:
        dir = 0
    elif lookdir == LOOKDIR.right:
        dir = 1
    elif lookdir == LOOKDIR.down:
        dir = 2
    elif lookdir == LOOKDIR.left:
        dir = 3
    print(dir)
    Manager.change_to(target_scene, target_node, dir)
    print("adkawfeidsf")
    pass
# Called every frame. 'delta' is the elapsed time since the previous frame.
var prev_size = null
func _process(_delta):
    $Sprite.frame = sprite
    #print(shape_owner_get_transform(0))
    if size != prev_size:
        for id in get_shape_owners():
            shape_owner_set_transform(id, Transform2D.IDENTITY.scaled(size))
        $CollisionShape2D.scale = size
        prev_size = size
    pass
