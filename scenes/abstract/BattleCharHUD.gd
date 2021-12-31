extends Panel
class_name BattleCharHUD

# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#    pass

func get_class():
    return "BattleCharHUD"

func is_class(classname : String):
    return .is_class(classname) or classname == "BattleCharHUD"

var entity : CombatTypes.Entity = null
var clicked_down_on : bool = false

signal mouse_input

func _gui_input(event : InputEvent):
    emit_signal("mouse_input", self, event)

func set_icon(icon : Texture):
    $IconHolder/Icon.texture = icon

func set_name(name : String):
    $Name.text = name

func set_hp(current : float, maximum : float):
    $HPBar.max_value = maximum
    $HPBar.value = current
    $HPLabel.text = "HP: %s/%s" % [current, maximum]

func set_mp(current : float, maximum : float):
    $MPBar.max_value = maximum
    $MPBar.value = current
    $MPLabel.text = "MP: %s/%s" % [current, maximum]
