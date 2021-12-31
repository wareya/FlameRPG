extends Control


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    for _child in $Main/CampButtons.get_children():
        var child : ListItem = _child
        child.set_icon(-2)
        child.set_max_count(-1)
        child.set_count(-1)
        child.set_label(child.name)
        child.set_notifier(self)
    $Main/CampButtons.get_children()[0].grab_focus()
    init_chars()
    recalculate_slide()
    rebuild_submenus()
    hide()
    visible = false
    $ItemMenu.hide()
    pass # Replace with function body.

func rebuild_submenus():
    $ItemMenu.rebuild(null, SaveData.inventory_items)

func init_chars():
    var char_UIs = $Main/Chars.get_children()
    for i in range(SaveData.party.size()):
        var character : CombatTypes.Entity = SaveData.party[i]
        var ui : Control = char_UIs[i]
        
        var rect : TextureRect = ui.find_node("TextureRect")
        rect.texture = CombatDB.sprite_cache[character.altsprite]
        var label : Label = ui.find_node("Label")
        label.text = character.name
        var hpbar : TextureProgress = ui.find_node("HPBar")
        hpbar.max_value = character.stats.hp
        hpbar.value = character.modified_stats.hp
        var mpbar : TextureProgress = ui.find_node("MPBar")
        mpbar.max_value = character.stats.mp
        mpbar.value = character.modified_stats.mp
    pass

func focus():
    $Main/CampButtons/Items.grab_focus()

var visibility_intent = false

func hide():
    visibility_intent = false

func show():
    visible = true
    visibility_intent = true

# Called every frame. 'delta' is the elapsed time since the previous frame.

var slide_amount = 0.0

func recalculate_slide():
    modulate.a = slide_amount
    pass

onready var vis_stack = [$Main]
onready var focus_stack = []
func push_vis(newly_opened : Node):
    focus_stack.push_back(get_focus_owner())
    vis_stack.back().hide()
    vis_stack.push_back(newly_opened)
    vis_stack.back().show()

func pop_vis():
    if vis_stack == [$Main]:
        hide()
        return
    vis_stack.back().hide()
    vis_stack.pop_back()
    var focus_owner = focus_stack.pop_back()
    if focus_owner:
        focus_owner.grab_focus()
    vis_stack.back().show()

func item_picked(item : ListItem):
    if item == $Main/CampButtons/Items:
        push_vis($ItemMenu)
    pass

func item_focused(item : ListItem, _is_mouse : bool = false):
    $Main/HelpLabel.bbcode_enabled = true
    if item == $Main/CampButtons/Items:
        $Main/HelpLabel.bbcode_text = "Manage and use items."
    elif item == $Main/CampButtons/Skills:
        $Main/HelpLabel.bbcode_text = "Check and use skills."
    elif item == $Main/CampButtons/Equip:
        $Main/HelpLabel.bbcode_text = "Equip and unequip gear."
    elif item == $Main/CampButtons/Status:
        $Main/HelpLabel.bbcode_text = "Check everyone's stats and status in detail."
    else:
        $Main/HelpLabel.bbcode_text = "TODO"
    pass

func _process(delta):
    if Manager.input_mode == "menu" and visible and slide_amount > 0.0:
        if Input.is_action_just_pressed("ui_menu") or Input.is_action_just_pressed("ui_cancel"):
            pop_vis()
    
    var slide_speed = 1.0/0.20
    
    if !visibility_intent and slide_amount > 0:
        slide_amount -= slide_speed*delta
    if visibility_intent and slide_amount < 1:
        slide_amount += slide_speed*delta
    
    slide_amount = clamp(slide_amount, 0, 1)
    
    if visible:
        recalculate_slide()
    
    if slide_amount == 0.0 and visible and Manager.input_mode == "menu":
        visible = false
        var _unused = Manager.pop_input_mode()
    
