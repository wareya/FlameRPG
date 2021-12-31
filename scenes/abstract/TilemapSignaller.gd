tool
extends TileMap
class_name TilemapSignaller

# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    pass # Replace with function body.

signal cell_set_editor_only
signal cell_set
func set_cell(x : int, y : int, tile : int, flip_x : bool = false, flip_y : bool = false, transpose : bool = false, autotile_coord : Vector2 = Vector2()):
    .set_cell(x, y, tile, flip_x, flip_y, transpose, autotile_coord)
    emit_signal("cell_set", x, y, tile)
    if Engine.editor_hint:
        emit_signal("cell_set_editor_only", x, y, tile)

# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#    pass
