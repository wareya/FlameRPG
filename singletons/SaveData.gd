extends Node

var flags : Dictionary = {}
func set_flag(flag):
    if !flags.has(flag):
        flags[flag] = null
func clear_flag(flag):
    if flags.has(flag):
        var _x = flags.erase(flag)

onready var party : Array = [
    CombatTypes.Entity.new_pc("pc_cirno"),
    CombatTypes.Entity.new_pc("pc_rumia"),
    CombatTypes.Entity.new_pc("pc_youmu"),
    CombatTypes.Entity.new_pc("pc_clownpiece"),
    CombatTypes.Entity.new_pc("pc_mystia"),
]

var inventory_gear : Array = []
var inventory_items : Array = []
var inventory_key_items : Array = []

func _ready():
    print(CombatDB.items)
    inventory_items = [CombatDB.items["potion"].clone()]
    inventory_gear = [CombatDB.gear["hairbow"].clone()]
    pass # Replace with function body.

