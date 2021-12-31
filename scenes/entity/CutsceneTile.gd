extends Area2D


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


export var cutscene : GDScript = preload("res://cutscenes/Test.gd")
var cutscene_node : Node = null

func triggers_for(is_player : bool):
    return is_player

func triggers_stop():
    return true

func trigger():
    Manager.call_cutscene(cutscene_node, "cutscene")

func _ready():
    cutscene_node = Manager.parse_cutscene(cutscene)
