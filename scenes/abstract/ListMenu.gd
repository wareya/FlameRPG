extends Control


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    add_test_items()
    pass # Replace with function body.

func add_test_items():
    var texts = ["Ma-ken", "Blade of Regicide", '"Sunder" of Undying Darkness', "Former Heroic Sword of the Kingdom of Four Elements", "Kitchen knife from that one movie where that one guy in the kitchen peels potatos for 15 minutes"]
    var _descs = [
        "Let's talk about swords.",
        "Even someone from the middle of nowhere like her knew what Ra Vente was supposed to be like. It was where most travelers were headed to or from, and the place they were the most excited to talk about, the most important city in all of Northland.",
        "Star to land to star again, tear this world asunder! The light that shines in this abyss will bow before my thunder!",
        "Wait, you mean you DON'T eat your tacos bottom-up? What's WRONG with you????",
        "i wish this movie existed so i could shitpost about it"
        ]
        
    for i in range(len(texts)):
        var button = preload("res://scenes/abstract/ListItem.tscn").instance()
        $Buttons/List.add_child(button)
        button.set_notifier(self)
        #button.set_index(i)
        button.set_label(texts[i])
        button.set_count(999)
        button.set_max_count(999)
        pass

func add_button(text : String, carrydata, count = -1, max_count = -1) -> ListItem:
    var button = preload("res://scenes/abstract/ListItem.tscn").instance()
    $Buttons/List.add_child(button)
    button.set_notifier(self)
    button.set_label(text)
    button.set_count(count)
    button.set_max_count(max_count)
    button.set_carrydata(carrydata)
    return button

func remove_button(button : Button):
    $Buttons/List.remove_child(button)
    button.queue_free()

func clear_list():
    for button in $Buttons/List.get_children():
        $Buttons/List.remove_child(button)
        button.queue_free()

func swap_buttons(buttonA : Button, buttonB : Button):
    var posA = buttonA.get_index()
    var posB = buttonB.get_index()
    if posB > posA:
        $Buttons/List.move_child(buttonB, posA)
        $Buttons/List.move_child(buttonA, posB)
    else:
        $Buttons/List.move_child(buttonA, posB)
        $Buttons/List.move_child(buttonB, posA)

func swap_buttons_index(posA : int, posB : int):
    var buttonA = $Buttons/List.get_children()[posA]
    var buttonB = $Buttons/List.get_children()[posB]
    if posB > posA:
        $Buttons/List.move_child(buttonB, posA)
        $Buttons/List.move_child(buttonA, posB)
    else:
        $Buttons/List.move_child(buttonA, posB)
        $Buttons/List.move_child(buttonB, posA)

func focus_first():
    if $Buttons/List.get_child_count() > 0:
        $Buttons/List.get_children()[0].grab_focus()
        $Buttons.scroll_vertical = 0
    pass

signal item_picked
func item_picked(which : Button):
    emit_signal("item_picked", which)
    pass

signal item_focused
func item_focused(which : Button, is_mouse : bool = false):
    emit_signal("item_focused", which, is_mouse)
    pass

func _input(event : InputEvent):
    var rmb = event is InputEventMouseButton and event.button_index == 2 and !event.pressed
    var esc = event.is_action_pressed("ui_cancel")
    if is_visible_in_tree() and (rmb or esc):
        accept_event()
        emit_signal("item_picked", null)


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#    pass
