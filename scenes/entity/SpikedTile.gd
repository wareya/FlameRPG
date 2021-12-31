extends Area2D


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


export var enemies : Array = ["rat", "rabbit"]

func triggers_for(is_player : bool):
    return is_player

func triggers_stop():
    return true

func trigger():
    var encounter : Array = []
    for enemy in enemies:
        encounter.push_back(CombatDB.enemies[enemy].clone())
    var new_scene : BattleScene = preload("res://scenes/abstract/BattleScene.tscn").instance()
    new_scene.enemies = encounter
    
    # FIXME make a unified system for pausifying the gameworld
    
    var root = get_tree().get_root()
    var world : Node = get_parent()
    while world.get_parent() and not world.get_parent() == get_tree().get_root():
        world = world.get_parent()
    
    #root.remove_child(world)
    var old_mode = world.pause_mode
    new_scene.pause_mode = PAUSE_MODE_PROCESS
    world.pause_mode = PAUSE_MODE_STOP
    get_tree().paused = true
    root.add_child(new_scene)
    
    new_scene.run_combat()
    yield(new_scene, "battle_over")
    if new_scene.outcome == "win":
        root.remove_child(new_scene)
        world.pause_mode = old_mode
        #root.add_child(world)
        get_tree().paused = false
    
    #get_parent().remove_child(self)
    #queue_free()
