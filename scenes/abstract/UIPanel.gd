extends Control


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    focus_mode = 2
    push_button("LIST OF STUFF")
    var x = push_button("Sword")
    x.icon = preload("res://assets/dev art/testiconsword.png")
    x.tag = "1/20"
    push_button("Sword")
    push_button("Not Sword")
    x = push_button("Sword with a really really long name")
    x.icon = preload("res://assets/dev art/testiconsword.png")
    x.tag = "9999/9999"
    x = push_button_squishy("Sword with a really long name except it squishes")
    x.icon = preload("res://assets/dev art/testiconsword.png")
    x.tag = "99/99"
    x = push_button_squishy("Sword with a really long name except it squishes")
    x.tag = "99/99"
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    push_button_squishy("Sword with a really long name except it squishes")
    for i in range(14):
        push_text_squishy("Trash item " + str(i+1), "auto", Vector2())
    
    var _unused = connect("picked", self, "print_confirmed")
    _unused = connect("focused", self, "print_focused")
    _unused = connect("cancelled", self, "print_cancelled")
    _unused = $Scroller.get_v_scrollbar().connect("scrolling", self, "_grab_focus")

func _grab_focus():
    grab_focus()

func print_confirmed(dict):
    print("confirmed: ", dict)
    $Confirm.play()

func print_focused(dict):
    print("focused: ", dict)

func print_cancelled():
    print("cancelled")

# Called every frame. 'delta' is the elapsed time since the previous frame.
var process_time = 0.0
var last_scroll = -1
var flow_dirty = false
func _process(delta):
    process_time += delta
    if has_focus():
        if focused < 0 and buttons.size() > 0:
            focused = 0
        if buttons.size() < 0:
            focused = -1
    else:
        pass
    
    if has_focus():
        $Scroller.update()
    if flow_dirty:# or last_scroll != $Scroller.scroll_vertical:
        do_reflow()
    
    last_scroll = $Scroller.scroll_vertical

func _notification(notif : int):
    if notif in [NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT]:
        update()
        $Scroller.update()

var focus_wrap = false
signal picked
signal focused
signal cancelled
var click_target = null
var click_target_confirmed = true
func _gui_input(_e):
    var e : InputEvent = _e
    if buttons.size() == 0:
        return
    var focus_changed = false
    var rescroll_nobuffer = false
    var old_focused = focused
    if e.is_action_pressed("ui_down", true):
        process_time = 0.0
        focused += 1
        focus_changed = true
    if e.is_action_pressed("ui_up", true):
        process_time = 0.0
        focused -= 1
        focus_changed = true
    if e.is_action_pressed("ui_page_down", true):
        process_time = 0.0
        focused += 8
        focus_changed = true
    if e.is_action_pressed("ui_page_up", true):
        process_time = 0.0
        focused -= 8
        focus_changed = true
    if e.is_action_pressed("ui_accept"):
        emit_signal("picked", {"entry" : buttons[focused], "in_buttons" : focused, "in_entries" : entries.find(buttons[focused]) })
        pass
    if e.is_action_pressed("ui_cancel"):
        emit_signal("cancelled")
    if e.is_action_pressed("ui_m1") and e is InputEventMouse:
        var target = null
        # TODO support multiple scroll fields
        var mouse_pos = $Scroller.get_local_mouse_position()
        if mouse_pos.y < $Scroller.rect_size.y:
            for _entry in entries:
                var entry : UIEntry = _entry
                if !entry.focusable:
                    continue
                if entry.real_pos_adj().has_point(mouse_pos):
                    target = entry
                    break
            if target:
                focused = buttons.find(target)
                process_time = 0.0
                focus_changed = true
                rescroll_nobuffer = true
                click_target = focused
    if e.is_action_released("ui_m1") and !Input.is_mouse_button_pressed(1) and e is InputEventMouse and focused >= 0 and buttons.size() > 0:
        var entry = buttons[focused]
        var mouse_pos = $Scroller.get_local_mouse_position()
        if entry.real_pos_adj().has_point(mouse_pos) and click_target == focused:
            emit_signal("picked", {"entry" : buttons[focused], "in_buttons" : focused, "in_entries" : entries.find(buttons[focused]) })
    if e.is_action_released("ui_mscroll_down"):
        grab_focus()
        # TODO support multiple scroll fields
        $Scroller.scroll_vertical += 32 * (1.0 if not "factor" in e else e.factor)
    if e.is_action_released("ui_mscroll_up"):
        grab_focus()
        $Scroller.scroll_vertical -= 32 * (1.0 if not "factor" in e else e.factor)
    if focus_changed:
        if focus_wrap:
            $Move.play()
            focused = focused % buttons.size()
            fix_scroll(rescroll_nobuffer)
        else:
            var diff = float(focused - old_focused)
            focused = clamp(focused, 0, buttons.size()-1)
            var scrollpast_amount = min(buttons[focused].target.rect_size.y*0.8, abs(font_height*diff))
            if old_focused != focused:
                $Move.play()
                fix_scroll(rescroll_nobuffer)
            elif diff != 0.0:
                $Scroller.scroll_vertical += sign(diff) * scrollpast_amount
            else:
                $Move.play()
        emit_signal("focused", {"entry" : buttons[focused], "in_buttons" : focused, "in_entries" : entries.find(buttons[focused]) })
    pass

func _input(e : InputEvent):
    if has_focus() and e.is_action_released("ui_m2") and !Input.is_mouse_button_pressed(2):
        release_focus()
        emit_signal("cancelled")

func fix_scroll(nobuffer):
    if buttons.size() == 0:
        return
    var focus_location = buttons[focused].real_pos
    var buffer = min(focus_location.size.y*1.5, 64) if !nobuffer else 0.0
    focus_location.position.y -= buffer
    focus_location.end.y      += buffer*2
    #var focus_region = flow_target.rect_size.y
    var scroller = buttons[focused].target.get_parent()
    var visible_start = scroller.scroll_vertical
    var visible_end = scroller.scroll_vertical + scroller.rect_size.y
    if visible_end < focus_location.end.y:
        scroller.scroll_vertical = focus_location.end.y - scroller.rect_size.y
    if visible_start > focus_location.position.y:
        scroller.scroll_vertical = focus_location.position.y

var fontdata = preload("res://assets/font/Quantico-Regular.ttf")
onready var font = makefont()
var font_height = 0.0
func makefont():
    fontdata.hinting = DynamicFontData.HINTING_NONE
    var dynfont = DynamicFont.new()
    dynfont.font_data = fontdata
    dynfont.size = 24
    dynfont.outline_size = 1
    dynfont.outline_color = Color(0, 0, 0, 0.5)
    dynfont.extra_spacing_top = 1
    dynfont.extra_spacing_bottom = -1
    dynfont.use_filter = true
    font_height = float(dynfont.get_height())
    return dynfont

onready var flow_target = $Scroller/Container

func flow_text(entry : UIEntry, pos : Vector2 = Vector2()):
    if entry.text == "":
        return
    var label = RichTextLabel.new()
    flow_target.add_child(label)
    label.add_font_override("normal_font", font)
    label.bbcode_enabled = true
    label.bbcode_text = entry.text
    label.rect_position = pos + Vector2(16, 4)
    label.rect_clip_content = false
    label.scroll_active = false
    label.focus_mode = 0
    label.mouse_filter = MOUSE_FILTER_IGNORE
    
    var bounds = entry.bounds
    if bounds.x == 0 or bounds.y == 0:
        bounds = flow_target.rect_size - pos - Vector2(16, 4)
    #bounds.x = min(bounds.x, flow_target.rect_size.x)
    #bounds.y = min(bounds.y, flow_target.rect_size.y)
    
    #label.rect_size = font.get_wordwrap_string_size(entry.text, bounds.x)
    #print(font.get_wordwrap_string_size("", bounds.x))
    
    var string_size = font.get_string_size(entry.text)
    var string_size_wordwrap = font.get_wordwrap_string_size(entry.text, bounds.x)
    label.rect_size = Vector2(min(string_size.x, string_size_wordwrap.x), string_size_wordwrap.y)
    
    var sprite = null
    if entry.icon:
        sprite = Sprite.new()
        flow_target.add_child(sprite)
        sprite.texture = entry.icon
        var scale = floor(font_height / float(sprite.texture.get_size().y))
        sprite.scale = Vector2(1,1)*scale
        var actual_size = sprite.texture.get_size().x * sprite.scale.x
        sprite.position = label.rect_position
        sprite.position.x += actual_size/2.0
        sprite.position.y += label.rect_size.y/2.0
        bounds.x -= actual_size + 4
        label.rect_position.x += actual_size + 4
        label.rect_size.x = min(label.rect_size.x, bounds.x)
    
    var tag
    if entry.tag != "" and entry.tag is String:
        var tag_size = font.get_string_size(entry.tag)
        var scale_x = min(1.0, 74.0/tag_size.x)
        tag = RichTextLabel.new()
        flow_target.add_child(tag)
        tag.mouse_filter = MOUSE_FILTER_IGNORE
        tag.add_font_override("normal_font", font)
        tag.scroll_active = false
        tag.bbcode_enabled = true
        tag.bbcode_text = entry.tag
        tag.rect_position = label.rect_position
        tag.rect_size = tag_size
        #tag.rect_pivot_offset = tag_size
        tag.rect_scale.x *= scale_x
        var actual_size = tag.rect_size.x * tag.rect_scale.x
        tag.rect_position.x = label.rect_position.x + bounds.x - actual_size - 10
        #tag.rect_position.y += flow_target.rect_size.x - actual_size
        bounds.x -= actual_size + 10
        label.rect_size.x = min(label.rect_size.x, bounds.x)
        
    string_size_wordwrap = font.get_wordwrap_string_size(entry.text, label.rect_size.x)
    label.rect_size.y = string_size_wordwrap.y
    
    if entry.squish:
        var available_width = min(bounds.x, label.rect_size.x)
        var actual_size = font.get_string_size(entry.text)
        var actual_width = actual_size.x
        var scale_x = min(1.0, available_width/actual_width)
        if scale_x > 0:
            label.rect_size.x  /= scale_x
            label.rect_scale.x *= scale_x
        label.rect_size.y = actual_size.y
    
        if entry.icon:
            sprite.position.y = label.rect_position.y + label.rect_size.y/2.0
    else:
        if tag:
            tag.rect_position.y += (label.rect_size.y - font_height)/2.0
    
    var effective_size = label.rect_size * label.rect_scale
    return effective_size


func begin_reflow():
    for child in flow_target.get_children():
        flow_target.remove_child(child)
        child.queue_free()
    #flow_target.rect_position = Vector2()
    flow_target.rect_min_size = flow_target.get_parent().rect_size

func finish_reflow():
    if entries.size() > 0:
        var min_pos = entries[0].real_pos.position
        var max_pos = entries[0].real_pos.end
        min_pos -= flow_target.rect_position
        max_pos -= flow_target.rect_position
        for entry in entries:
            min_pos.x = min(min_pos.x, entry.real_pos.position.x)
            min_pos.y = min(min_pos.y, entry.real_pos.position.y)
            max_pos.x = max(max_pos.x, entry.real_pos.end.x)
            max_pos.y = max(max_pos.y, entry.real_pos.end.y)
        flow_target.rect_size = max_pos
    flow_target.rect_min_size.y = flow_target.rect_size.y

class UIEntry extends Reference:
    var text = ""
    var pos = Vector2()
    var bounds = Vector2()
    var squish = false
    var userdata = null
    var focusable = false
    var real_pos : Rect2
    var icon = null
    var target = null
    var tag = ""
    func _init(_text : String, _pos = "auto", _bounds : Vector2 = Vector2(), _userdata = null):
        text = _text
        pos  = _pos
        bounds = _bounds
        userdata = _userdata

    func real_pos_adj():
        var ret = real_pos
        ret.position.x -= 12
        ret.position.y += target.rect_position.y
        ret.size.x = target.rect_size.x - 8
        return ret


var entries = []

func push_text(text : String, pos = "auto", bounds : Vector2 = Vector2(), userdata = null):
    var ret = UIEntry.new(text, pos, bounds, userdata)
    ret.target = flow_target
    entries.push_back(ret)
    flow_dirty = true
    return ret
func push_text_squishy(text : String, pos = "auto", bounds : Vector2 = Vector2(), userdata = null):
    var ret = push_text(text, pos, bounds, userdata)
    ret.squish = true
    return ret

var buttons = []
var focused = -1

func push_button(text : String, pos = "auto", bounds : Vector2 = Vector2(), userdata = null):
    var ret = push_text(text, pos, bounds, userdata)
    ret.focusable = true
    buttons.push_back(ret)
    return ret
func push_button_squishy(text : String, pos = "auto", bounds : Vector2 = Vector2(), userdata = null):
    var ret = push_text(text, pos, bounds, userdata)
    ret.focusable = true
    ret.squish = true
    buttons.push_back(ret)
    return ret

func triwave(x : float):
    x = fmod(x, 2.0)
    return x if x < 1.0 else 2.0 - x

func do_reflow():
    print("reflowing...")
    flow_dirty = false
    begin_reflow()
    var walking_pos = null
    for entry in entries:
        if entry.pos != "auto":
            walking_pos = entry.pos
        elif walking_pos == null:
            walking_pos = Vector2()
        var size = flow_text(entry, walking_pos)
        entry.real_pos = Rect2(walking_pos + Vector2(16, 4), size)
        walking_pos.y += size.y
    finish_reflow()

func _draw():
    if has_focus():
        #var colorA = Color(1.0, 1.0, 0.0, 0.25*(1.0-triwave(process_time)))
        #var colorB = colorA
        #colorB.a = 0.0
        #draw_rect(Rect2(Vector2(5,5), rect_size - Vector2(8,8)), Color(1.0, 1.0, 1.0, 0.5), false, 1, true)
        modulate.a = 1.0
    else:
        modulate.a = 0.7

func draw_highlight():
    if has_focus() and focused >= 0 and buttons.size() > 0:
        var rect : Rect2 = buttons[focused].real_pos_adj()
        var poly_verts = PoolVector2Array([
          rect.position, Vector2(rect.position.x, rect.end.y), rect.end, Vector2(rect.end.x, rect.position.y)
        ])
        var colorA = Color(1.0, 1.0, 0.0, 0.25*(1.0-triwave(process_time)))
        var colorB = colorA
        colorB.a = 0.0
        var poly_color = PoolColorArray([colorA, colorA, colorB, colorB])
        
        $Scroller.draw_polygon(poly_verts, poly_color, PoolVector2Array(), null, null, true)
