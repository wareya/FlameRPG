extends Button
class_name ListItem

# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    pass # Replace with function body.

var label_offset = 0

func set_label(label : String):
    $Wrap/ListLabel.bbcode_enabled = true
    $Wrap/ListLabel.bbcode_text = label

func set_icon(icon : int):
    var texture : AtlasTexture = $Icon.texture.duplicate()
    texture.region.position = Vector2(16*icon, 0)
    $Icon.texture = texture
    label_offset = 0
    if icon < 0:
        label_offset = -8*5

var count : float = 0
var max_count : float = -1

func reset_count_text():
    $Count.bbcode_enabled = true
    var inner_text = ""
    if max_count >= 0:
        inner_text = "%s/%s"% [count, max_count]
    elif count >= 0:
        inner_text = "%s" % count
    else:
        inner_text = ""
    $Count.bbcode_text = "[right]%s[/right]" % inner_text
    
    var font : Font = $Count.get_theme().get_default_font()
    var size = font.get_string_size(inner_text)
    #print("---")
    #print(size.x)
    #print($Count.rect_size.x)
    var wrap_edge_pos = $Wrap.rect_position.x + $Wrap.rect_size.x
    var own_edge_pos = $Count.rect_position.x + $Count.rect_size.x - (size.x + 8)
    var diff = wrap_edge_pos - own_edge_pos
    #print(diff)
    #print($Wrap.rect_position.x)
    #print($Wrap.rect_size.x)
    #print($Wrap.rect_position.x + $Wrap.rect_size.x)
    #print($Count.rect_position.x)
    
    $Wrap.rect_size.x -= diff
    $Count.rect_position.x -= diff
    $Count.rect_size.x += diff
    
    $Wrap.margin_left = 64 + label_offset

func set_count(arg_count : float):
    self.count = arg_count
    reset_count_text()

func set_max_count(arg_max_count : float):
    self.max_count = arg_max_count
    reset_count_text()

var notifier : Control = null
func set_notifier(arg_notifier : Control):
    self.notifier = arg_notifier

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta):
    #var style : StyleBoxFlat = $BGMiddle.get_stylebox("panel")
    if is_hovered():
        $BGMiddle.add_stylebox_override("panel", preload("res://resources/BGMiddleStyleBlue2.tres"))
    elif has_focus():
        $BGMiddle.add_stylebox_override("panel", preload("res://resources/BGMiddleStyleBlue.tres"))
    else:
        $BGMiddle.add_stylebox_override("panel", preload("res://resources/BGMiddleStyle.tres"))
    if disabled:
        $Icon.modulate.a = 0.5
        $Wrap/ListLabel.modulate.a = 0.5
        $Count.modulate.a = 0.5
    else:
        $Icon.modulate.a = 1
        $Wrap/ListLabel.modulate.a = 1
        $Count.modulate.a = 1

var carrydata = null
func set_carrydata(arg_carrydata):
    self.carrydata = arg_carrydata

func _on_ListItem_mouse_entered():
    #grab_focus()
    if notifier and !has_focus():
        notifier.item_focused(self, true)
    pass
func _on_ListItem_focus_entered():
    if notifier:
        notifier.item_focused(self, false)
func _on_ListItem_pressed():
    if notifier:
        notifier.item_picked(self)
func _on_ListItem_mouse_exited():
    if notifier and !has_focus():
        var target = get_focus_owner()
        if target and target.has_method("yes_i_am_a_listitem"):
            notifier.item_focused(target)
func yes_i_am_a_listitem():
    pass

export var eat_focus_change_lr : bool = false
export var eat_focus_change_ud : bool = false
func _input(event : InputEvent):
    if !has_focus():
        return
    if eat_focus_change_lr and \
        (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
        print("eating input")
        get_tree().set_input_as_handled()
    if eat_focus_change_ud and \
        (event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down")):
        get_tree().set_input_as_handled()
