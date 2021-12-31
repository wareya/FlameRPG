extends Control


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    # warning-ignore:return_value_discarded
    $List.connect("item_focused", self, "focus_skill")
    # warning-ignore:return_value_discarded
    $List.connect("item_picked", self, "emit_skill")
    pass # Replace with function body.


var anim_rank = 1.0
var showing = false
var hiding = false

func show():
    if anim_rank != 0.0:
        anim_rank = 1.0
        showing = true
        visible = true
    
func hide():
    if anim_rank != 1.0:
        anim_rank = 0.0
        hiding = true
        #visible = true

func boink(_x):
    var x = 1.0-_x
    #return 1.0-sqrt(abs(1.0-pow(x*sqrt(2.0), 2.0))*(1.0-x))
    return 1.0-(abs(1.0-pow(sqrt(x)*2.0,2.0))*(1.0-sqrt(x)))

func _process(delta):
    #print("----")
    #print(anim_rank)
    #print(hiding)
    #print(showing)
    
    if hiding:
        anim_rank += delta*8
    if showing:
        anim_rank -= delta*4
    
    anim_rank = clamp(anim_rank, 0.0, 1.0)
    
    if anim_rank == 0.0 and showing:
        showing = false
    elif anim_rank == 1.0 and hiding:
        hiding = false
        visible = false
    
    #rect_position.y = -anim_rank*720
    #rect_scale.y = sqrt(1.0-anim_rank)
    if showing:
        rect_scale.y = boink(anim_rank)
    else:
        #rect_scale.y = 1.0-boink(1.0-anim_rank)
        rect_scale.y = 1.0-pow(anim_rank, 2.0)
    
    pass

signal rebuilt
func rebuild(user : CombatTypes.Entity, skills : Array):
    $List.clear_list()
    #yield(get_tree(), "idle_frame")
    for _skill in skills:
        var skill : CombatTypes.SimpleSkill = _skill
        var item : ListItem = $List.add_button(skill.name, skill, skill.mp_cost(null))
        if skill.type == "physical":
            item.set_icon(0)
        elif skill.type == "magic":
            item.set_icon(1)
        if !skill.can_use(user):
            item.disabled = true
    $List.focus_first()
    emit_signal("rebuilt")

signal item_picked
func emit_skill(_item : ListItem):
    if _item:
        var skill : CombatTypes.SimpleSkill = _item.carrydata
        emit_signal("item_picked", skill)
    else:
        emit_signal("item_picked", null)

signal item_focused
func focus_skill(skill_item : ListItem, _is_mouse : bool = false):
    var skill : CombatTypes.SimpleSkill = skill_item.carrydata
    $Desc.bbcode_enabled = true
    $Desc.bbcode_text = skill.desc
    
    var array = []
    #array.push_back(["Datum", "Value"])
    array.push_back(["Skill Data", skill.name])
    array.push_back(["Type", skill.type])
    array.push_back(["Power", skill.power])
    array.push_back(["MP Cost", skill.mp])
    array.push_back(["Delay", skill.wait_factor])
    array.push_back(["Element", skill.element])
    array.push_back(["Target Type", skill.target_type])
    array.push_back(["Target Mode", skill.target_mode])
    $ListTable.set_array(array)
    
    emit_signal("item_focused", skill)
    

# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#    pass
