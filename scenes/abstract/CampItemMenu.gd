extends Control


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    # warning-ignore:return_value_discarded
    $List.connect("item_focused", self, "item_focused")
    # warning-ignore:return_value_discarded
    $List.connect("item_picked", self, "item_picked")
    
    for _button in get_children():
        if _button is ListItem:
            var button : ListItem = _button
            button.set_icon(-1)
            button.set_count(-1)
            button.set_label(button.name)
            button.set_notifier(self)
    
    pass # Replace with function body.

var anim_rank = 1.0
var showing = false
var hiding = false

func show():
    current_itemset = "Inventory"
    if anim_rank != 0.0:
        anim_rank = 1.0
        showing = true
        visible = true
    
func hide():
    if anim_rank != 1.0:
        $ListTable.set_array([], true)
        $Desc.bbcode_text = ""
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
        $List.focus_first()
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
func rebuild(user : CombatTypes.Entity, items : Array, mode = "battle_use"):
    $List.clear_list()
    #yield(get_tree(), "idle_frame")
    for _item in items:
        var item : CombatTypes.Item = _item
        var listitem : ListItem
        if "max_count" in item and item.max_count > 1:
            listitem = $List.add_button(item.name, item, item.count, item.max_count)
        else:
            listitem = $List.add_button(item.name, item)
        listitem.set_icon(2)
        if mode == "battle_use" and user and !item.action.can_use(user):
            listitem.disabled = true
        elif mode == "camp":
            pass
    #$List.focus_first()
    for _item in $List/Buttons/List.get_children():
        _item.eat_focus_change_lr = true
    $ListTable.show()
    emit_signal("rebuilt")

var current_itemset = "Inventory"
func switch_page_to(_item : ListItem):
    $ListTable.set_array([], true)
    $Desc.bbcode_text = ""
    if _item == $Inventory:
        rebuild(null, SaveData.inventory_items)
    elif _item == $Equipment:
        rebuild(null, SaveData.inventory_gear)
    elif _item == $"Key Items":
        rebuild(null, SaveData.inventory_key_items)

signal item_picked
func item_picked(_item : ListItem):
    if !_item:
        return
    if _item in get_children():
        switch_page_to(_item)
        return
    if _item:
        var item : CombatTypes.Item = _item.carrydata
        emit_signal("item_picked", item)
    else:
        emit_signal("item_picked", null)

signal item_focused
func item_focused(_item : ListItem, is_mouse : bool = false):
    print("focused!")
    if is_mouse:
        return
    if !_item:
        return
    if showing or hiding:
        return
    _item.grab_focus()
    if _item in get_children():
        switch_page_to(_item)
        return
    print("still focused!")
    $ListTable.show()
    var item : CombatTypes.Item = _item.carrydata
    $Desc.bbcode_enabled = true
    $Desc.bbcode_text = item.desc
    
    var array = []
    array.push_back(["Item Data", item.name])
    for datum in item.datums:
        array.push_back(datum)
    $ListTable.set_array(array)
    
    emit_signal("item_focused", item)

# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#    pass
