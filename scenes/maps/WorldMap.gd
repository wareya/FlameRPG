tool
extends Node


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    if Engine.editor_hint:
        tile_copy()
    
    for _tile in get_tree().get_nodes_in_group("LandTile"):
        var tile : TileMap = _tile
        tile.script = TilemapSignaller.new().get_script()
        # warning-ignore:return_value_discarded
        tile.connect("cell_set", self, "update_land_collision")
    for _tile in get_tree().get_nodes_in_group("ObstacleTile"):
        var tile : TileMap = _tile
        tile.script = TilemapSignaller.new().get_script()
        # warning-ignore:return_value_discarded
        tile.connect("cell_set", self, "update_obstacle_collision")
    
    if !Engine.editor_hint:
        play_bgm(preload("res://assets/bgm/wm4.ogg"))
    pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#    pass

func play_bgm(bgm : AudioStream):
    var player = AudioStreamPlayer.new()
    player.stream = bgm
    player.bus = "BGM"
    player.play()
    add_child(player)

func _process(_delta):
    if Engine.editor_hint:
        #tile_copy()
        pass

func update_land_collision(x : int, y : int, tile : int):
    print("signal handled")
    var collision_map : TileMap = get_tree().get_nodes_in_group("LandCollision")[0]
    collision_map.set_cell(x, y, 0 if tile >= 0 else -1)
    collision_map.update_bitmask_area(Vector2(x, y))
    collision_map.update_dirty_quadrants()

func update_obstacle_collision(x : int, y : int, tile : int):
    var collision_map : TileMap = get_tree().get_nodes_in_group("ObstacleCollision")[0]
    collision_map.set_cell(x, y, 0 if tile >= 0 else -1)
    collision_map.update_bitmask_area(Vector2(x, y))
    collision_map.update_dirty_quadrants()


func tile_copy():
    var collision_map : TileMap = get_tree().get_nodes_in_group("LandCollision")[0]
    collision_map.clear()
    var topleft : Vector2 = Vector2.INF
    var bottomright : Vector2 = Vector2.INF
    for _tile in get_tree().get_nodes_in_group("LandTile"):
        var tile_map : TileMap = _tile
        for tile in tile_map.get_used_cells():
            if topleft == Vector2.INF:
                topleft = tile
                bottomright = tile
            topleft.x = min(topleft.x, tile.x)
            topleft.y = min(topleft.y, tile.y)
            bottomright.x = max(bottomright.x, tile.x)
            bottomright.y = max(bottomright.y, tile.y)
            collision_map.set_cellv(tile, 0)
    collision_map.update_bitmask_region(topleft, bottomright)
    collision_map.update_dirty_quadrants()
    
    collision_map = get_tree().get_nodes_in_group("ObstacleCollision")[0]
    collision_map.clear()
    topleft = Vector2.INF
    bottomright = Vector2.INF
    for _tile in get_tree().get_nodes_in_group("ObstacleTile"):
        var tile_map : TileMap = _tile
        for tile in tile_map.get_used_cells():
            if topleft == Vector2.INF:
                topleft = tile
                bottomright = tile
            topleft.x = min(topleft.x, tile.x)
            topleft.y = min(topleft.y, tile.y)
            bottomright.x = max(bottomright.x, tile.x)
            bottomright.y = max(bottomright.y, tile.y)
            collision_map.set_cellv(tile, 0)
    collision_map.update_bitmask_region(topleft, bottomright)
    collision_map.update_dirty_quadrants()
    pass
