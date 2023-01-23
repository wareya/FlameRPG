extends CanvasLayer


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


var room = null
var entrance = null
signal room_changed

func get_sec():
    return OS.get_ticks_usec()/1_000_000.0

signal fade_completed
func do_fade_anim(invert = false, fadein = false, fade_time = 0.35):
    var start_time = get_sec()
    var progress = 0.0
    while progress < 1.0:
        progress = (get_sec() - start_time)/fade_time
        $ScreenFader.invert = invert
        if fadein:
            $ScreenFader.fadeamount = clamp(1.0-progress, 0.0, 1.0)
        else:
            $ScreenFader.fadeamount = clamp(progress, 0.0, 1.0)
        
        yield(get_tree(), "idle_frame")
    emit_signal("fade_completed")

func wipe_fade_out():
    return do_fade_anim()

func wipe_fade_in():
    return do_fade_anim(true, true)
    
class ThreadedLoader:
    signal done
    signal progress
    var thread : Thread = null
    var resource : Resource = null
    var mutex : Mutex = Mutex.new()
    var state = OK
    var load_time = -1
    var is_done = false
    
    var _node : Node = null
    var _progress = 0.0
    var _instantiate_scenes = false
    var _start_time = -1
    
    func get_progress():
        mutex.lock()
        var ret = _progress
        mutex.unlock()
        return ret
    
    func is_active() -> bool:
        if thread:
            var ret = thread.is_active()
            return ret
        else:
            return false

    func wait_to_finish():
        if thread:
            return thread.wait_to_finish()
            
    func load(path : String, instantiate_scenes = true):
        _start_time = Manager.get_sec()
        _instantiate_scenes = instantiate_scenes
        if ResourceLoader.exists(path):
            thread = Thread.new()
            if thread.start(self, "_load", path) != OK:
                state = ERR_CANT_CREATE
                is_done = true
        else:
            state = ERR_DOES_NOT_EXIST
            is_done = true

    func _load(path : String):
        print("starting loading")
        var loader = ResourceLoader.load_interactive(path)
        print("got loader, waiting")
        state = loader.poll()
        while state == OK:
            _progress = float(loader.get_stage())/loader.get_stage_count()
            #print("progress! ", progress)
            emit_signal("progress")
            state = loader.poll()
        print("done loading ", state)
        if state == ERR_FILE_EOF:
            print("checking file state")
            resource = loader.get_resource()
            print("got resource: ", resource)
            # FIXME:
            # this is supposed to be safe, but is not actually safe, and can cause
            # the main thread to freeze if the main thread wait_to_finish-es this thread before it completes
            # so it SHOULD be commented out...
            if _instantiate_scenes and resource is PackedScene:
                var scene : PackedScene = resource
                printt("instantiating", scene)
                _node = scene.instance()
                printt("instantiated", _node)
        load_time = Manager.get_sec() - _start_time
        
        mutex.lock()
        is_done = true
        emit_signal("done")
        mutex.unlock()
        
        print("done with thread")
    
    func get_is_done():
        mutex.lock()
        var ret = is_done
        mutex.unlock()
        return ret
    
    # all this because we can't `wait_to_finish()` while a scene is instantiating...
    # so we basically need to idle-wait until the thread is done, THEN we can wait_to_finish() it.
    func ensure_done():
        if !thread:
            return
        while !get_is_done():
            yield(Manager.get_tree(), "idle_frame")
        wait_to_finish()
    
    func get_node():
        if !get_is_done():
            return null
        if !resource:
            return null
        if !_node:
            _node = resource.instance()
        return _node
    
    # this implementation moves the coroutine onto another thread, which can cause Problems
    #func ensure_done():
    #    mutex.lock()
    #    if !is_done:
    #        mutex.call_deferred("unlock") # won't go through until after we yield
    #        yield(self, "done") # safe because we're still locked despite the above
    #        yield(Manager.get_tree(), "idle_frame") # need to ensure we're on the mainloop thread for wait_to_finish() to work properly
    #    else:
    #        # this is PROBABLY on the mainloop, so we don't need to waste a frame here, just release our mutex
    #        # (it would be nice if we could check, though...)
    #        mutex.unlock()
    #    wait_to_finish()

func change_to(target_level, target_node : String, dir):
    if target_level != null and target_level != "":
        var loader = ThreadedLoader.new()
        loader.load(target_level, true)
        
        push_input_mode("transition")
        
        yield(Helpers.yield_all([wipe_fade_out(), loader.ensure_done()]), "completed")
        
        printt("load time:", loader.load_time)
        
        var start = get_sec()
        
        var scene = loader.get_node()
        
        _change_to(scene, target_node, dir)
        var end = get_sec()
        printt("change time:", end-start)
        
        emit_signal("room_changed")
        
        wipe_fade_in()
        yield(self, "fade_completed")
        # warning-ignore:return_value_discarded
        pop_input_mode()
        #call_deferred("_change_to", scene, target_node) # wrong
    else:
        entrance = target_node
        place_player(entrance, dir)

func _change_to(scene, target_node, dir):
    if get_tree().current_scene:
        get_tree().current_scene.free()
    get_tree().get_root().add_child(scene)
    get_tree().set_current_scene(scene)
    entrance = target_node
    place_player(target_node, dir)

func change_map(map : PackedScene):
    if viewport != null:
        for child in viewport.get_children():
            child.queue_free()
        yield(get_tree(), "idle_frame")
        viewport.add_child(map.instance())
    else:
        # warning-ignore:return_value_discarded
        get_tree().change_scene_to(map)

func get_player():
    for node in get_tree().get_nodes_in_group("Player"):
        return node
    return null


var _dirs = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
func place_player(target_node, dir):
    var player = get_player()
    if player == null:
        print("failed to find player")
        print(player)
        player = preload("res://scenes/entity/WorldCharacter.tscn").instance()
        player.is_player = true
        player.player_controlled = true
        get_tree().get_root().add_child(player)
    player.last_anim_dir = dir
    player.last_used_wish = _dirs[dir]
    player.last_animated_wish = _dirs[dir]
    print(player.last_anim_dir)
    print(player.last_used_wish)
    print(player.last_animated_wish)
    var spawn = get_tree().get_root().find_node(target_node, true, false)
    if spawn:
        entrance = target_node
        player.global_position = spawn.global_position


var input_mode_stack = []
var input_mode = "overworld"
func push_input_mode(mode : String):
    input_mode_stack.push_back(input_mode)
    input_mode = mode

func pop_input_mode() -> String:
    var ret = input_mode
    input_mode = input_mode_stack.pop_back()
    return ret

var textbox_visibility_intent = false

var battle_result = null
var battle_result_target : Node = null

signal cutscene_continue

# utility functions

func reparent_to_root(node : Node):
    node.get_parent().remove_child(node)
    get_map().get_tree().get_root().add_child(node)

func set_textbox(image : StreamTexture):
    $Textbox/Sprite.texture = image
    pass

signal cutscene_completed
func end_cutscene():
    if do_logging:
        logfile.store_line("END SCENE")
        logfile.store_line("")
    
    # warning-ignore:return_value_discarded
    pop_input_mode()
    textbox_hide()
    hide_bg()
    hide_all_tachie()
    emit_signal("cutscene_completed")

var current_cutscene = null
func call_cutscene(target : Object, function : String):
    Manager.textbox_default()
    set_fade_color(Color.white)
    push_input_mode("cutscene")
    var _ref = target.call(function)
    current_cutscene = _ref
    if not _ref is GDScriptFunctionState:
        yield(get_tree(), "idle_frame")
    while _ref is GDScriptFunctionState:
        var ref : GDScriptFunctionState = _ref
        _ref = yield(ref, "completed")
        current_cutscene = _ref
    
    end_cutscene()    

func move_towards(node : Node2D, dest : Vector2, dist : float) -> float:
    var delta = dest - node.global_position
    if delta.length_squared() <= dist*dist:
        node.global_position = dest
        return dist - delta.length()
    node.global_position += delta.normalized() * dist
    return 0.0

func follow_path(actor : Node2D, speed : float, path : Path2D, final : bool = true):
    var curve = path.curve
    var index = 0
    var dest = curve.get_point_position(index) + path.global_position
    while index < curve.get_point_count():
        if actor.has_method("animate_by_motion"):
            actor.animate_by_motion(dest - actor.global_position, speed*1.5)
        var remain = move_towards(actor, dest, speed*get_process_delta_time())
        if remain > 0:
            index += 1
            if index < curve.get_point_count():
                dest = curve.get_point_position(index) + path.global_position
        yield(get_tree(), "idle_frame")
    if final:
        actor.animate_by_motion(Vector2())

func parse_cutscene(script : GDScript):
    if script == null:
        return null
    script = CutsceneParser.parsify(script)
    var node = Node.new()
    node.set_script(script)
    return node

# Called when the node enters the scene tree for the first time.

const do_logging : bool = false
onready var logfile : File = null

var viewport : Viewport = null

func _ready():
    var _viewport = get_tree().get_nodes_in_group("Viewport")
    if _viewport.size() > 0:
        viewport = _viewport[0]
    if do_logging:
        logfile = File.new()
        # warning-ignore:return_value_discarded
        logfile.open("__flamerpg_story_log.txt", File.WRITE)
    randomize()
    process_priority = -100
    $Textbox/FacePanelTop.hide()
    $Textbox/FacePanelBottom.hide()
    $Textbox/Face.hide()
    $Textbox/Name.hide()
    $Textbox/Label.margin_left = 0
    $Textbox.hide()
    backlog_hide()
    $Tachie1.hide()
    $Tachie2.hide()
    $Tachie3.hide()
    $Fadeout.hide()
    $FadeoutUnder.hide()
    $CampMenu.hide()
    pass # Replace with function body.

func get_map():
    return get_tree().get_nodes_in_group("World")[0]

func get_map_node(name : NodePath):
    var world : Node = get_map()
    return world.get_node(name)

func map_find_node(name : NodePath):
    var world : Node = get_map()
    return world.find_node(name)

func textbox_default():
    Manager.textbox_show()
    Manager.textbox_set_typin(true)
    Manager.textbox_set_continue_icon("next")

func textbox_set_speaker(name : String = "???", face : Texture = preload("res://assets/charart/FaceD-0.png")):
    $Textbox/FacePanelTop.show()
    $Textbox/FacePanelBottom.show()
    $Textbox/Face.show()
    $Textbox/Face.textuer = face
    $Textbox/Name.show()
    $Textbox/Name.label = name
    $Textbox/Label.margin_left = 144

func textbox_set_no_speaker():
    $Textbox/FacePanelTop.hide()
    $Textbox/FacePanelBottom.hide()
    $Textbox/Face.hide()
    $Textbox/Name.hide()
    $Textbox/Label.margin_left = 0

func textbox_show():
    textbox_visibility_intent = true
    $Textbox.show()

func textbox_hide():
    textbox_visibility_intent = false
    $Textbox.hide()

func set_fade_color(color : Color):
    $Fadeout.modulate = color

signal faded_in
func fadein(time : float = 1.0):
    $Fadeout.visible = true
    if time < 0.00001:
        time = 0.00001
    $Fadeout/AnimationPlayer.play("fadein", -1, 1/time)
    $Fadeout/AnimationPlayer.advance(0)
    yield($Fadeout/AnimationPlayer, "animation_finished")
    emit_signal("faded_in")

signal faded_out
func fadeout(time : float = 1.0):
    $Fadeout.visible = true
    $Fadeout/AnimationPlayer.play("fadeout", -1, 1/time)
    $Fadeout/AnimationPlayer.advance(0)
    yield($Fadeout/AnimationPlayer, "animation_finished")
    emit_signal("faded_out")

signal faded_in_under
func fadein_under(time : float = 1.0):
    $FadeoutUnder.visible = true
    if time < 0.00001:
        time = 0.00001
    $FadeoutUnder/AnimationPlayer.play("fadein", -1, 1/time)
    $FadeoutUnder/AnimationPlayer.advance(0)
    yield($FadeoutUnder/AnimationPlayer, "animation_finished")
    emit_signal("faded_in_under")

signal faded_out_under
func fadeout_under(time : float = 1.0):
    $FadeoutUnder.visible = true
    if time < 0.00001:
        time = 0.00001
    $FadeoutUnder/AnimationPlayer.play("fadeout", -1, 1/time)
    $FadeoutUnder/AnimationPlayer.advance(0)
    yield($FadeoutUnder/AnimationPlayer, "animation_finished")
    emit_signal("faded_out_under")

func delayed_emit_signal(sig : String, delay : float = 1.0):
    yield(get_tree().create_timer(delay), "timeout")
    emit_signal(sig)

var window_is_focused = true
func _notification(what):
    if what == MainLoop.NOTIFICATION_WM_FOCUS_IN:
        window_is_focused = true
    elif what == MainLoop.NOTIFICATION_WM_FOCUS_OUT:
        window_is_focused = false

# Called every frame. 'delta' is the elapsed time since the previous frame.
var time_passed = 0.0
func _process(delta):
    time_passed += get_process_delta_time()
    if input_mode == "overworld":
        if Input.is_action_just_pressed("ui_menu"):
            print("ey2")
            $CampMenu.show()
            $CampMenu.focus()
            # FIXME make a unified system for pausifying the gameworld
            push_input_mode("menu")
            Input.action_release("ui_menu")
    #if Engine.get_idle_frames()%100 == 0:
    #    print(Engine.get_frames_per_second())
    var player = get_tree().get_nodes_in_group("Player")
    if len(player) > 0:
        player = player[0]
        if false:#!player.retain_camera:
            var camera = player.get_node("Camera")
            camera.zoom = Vector2(0.5, 0.5)
            camera.force_update_scroll()

    if input_mode == "cutscene":
        process_cutscene(delta)
    
    
    #ProjectSettings.set("rendering/quality/dynamic_fonts/use_oversampling", bool((Engine.get_frames_drawn()/100)%2))
    #ProjectSettings.set("display/window/stretch/mode", "2d" if (Engine.get_frames_drawn()/200)%2 else "viewport")
    #print(ProjectSettings.get("rendering/quality/dynamic_fonts/use_oversampling"))
    #print(ProjectSettings.get("display/window/stretch/mode"))
    

var chars_per_sec = 120
func process_cutscene(delta):
    if $ScrollbackBG.visible:
        if Input.is_action_just_pressed("ui_up") or Input.is_action_just_released("ui_mscroll_up"):
            $Scrollback.scroll_vertical -= backlog_entry_size
        if Input.is_action_just_pressed("ui_down") or Input.is_action_just_released("ui_mscroll_down"):
            var old = $Scrollback.scroll_vertical
            $Scrollback.scroll_vertical += backlog_entry_size
            if $Scrollback.scroll_vertical == old:
                backlog_hide()
        if Input.is_action_just_pressed("ui_end"):
            scroll_backlog_to_end()
        if Input.is_action_just_pressed("ui_home"):
            $Scrollback.scroll_vertical = 0
        if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept"):
            backlog_hide()
        return
    
    if Input.is_action_just_pressed("ui_home") or Input.is_action_just_pressed("ui_up") or Input.is_action_just_released("ui_mscroll_up"):
        backlog_show()
    if Input.is_action_pressed("skip") and typein_chars >= 0:
        typein_chars = -1
        $Textbox/Label.visible_characters = -1
        delayed_emit_signal("cutscene_continue", 1/20.0)
    elif Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_m1") or Input.is_action_just_pressed("skip"):
        if $Textbox/Label.visible_characters < 0 or $Textbox/Label.visible_characters >= $Textbox/Label.get_total_character_count():
            emit_signal("cutscene_continue")
        else:
            typein_chars = -1
            $Textbox/Label.visible_characters = -1
        if Input.is_action_just_pressed("ui_accept"):
            Input.action_release("ui_accept")
        #if Input.is_action_just_pressed("ui_jump"):
        #    Input.action_release("ui_jump")
        if Input.is_action_just_pressed("ui_m1"):
            Input.action_release("ui_m1")
    if typein_chars >= 0 and typein_chars < $Textbox/Label.get_total_character_count():
        #if $Textbox/Name.visible or $Textbox/Face.texture != null:
        #    $BleepPlayer.playing = true
        #else:
        #    $BleepPlayer.playing = false
        typein_chars += delta*chars_per_sec
        $Textbox/Label.visible_characters = floor(typein_chars)
        $Textbox/NextAnim.hide()
    else:
        #$BleepPlayer.playing = false
        if $Textbox/Label.bbcode_text != "":
            $Textbox/NextAnim.show()
        else:
            $Textbox/NextAnim.hide()

func textbox_set_continue_icon(mode : String):
    if mode == "done":
        $Textbox/NextAnim.animation = "done"
    elif mode == "next":
        $Textbox/NextAnim.animation = "next"

var typein_mode = false
var typein_chars = -1

func textbox_set_typin(onoff : bool):
    typein_mode = onoff

#signal bg_transition_done
func set_bg(bg : Texture, instant : bool = false):
    $BgLayer/BgHolder.change_bg(bg, instant)

onready var tachie_slots = [
    null,
    $Tachie1,
    $Tachie2,
    $Tachie3,
]

func set_tachie_flipped(slot: int, flipped : bool = true):
    tachie_slots[slot].flip_h = flipped

func set_tachie(slot : int, tachie : Texture, animation : String = ""):
    var tachie_slot : TextureRect = tachie_slots[slot]
    tachie_slot.texture = tachie
    tachie_slot.play_animation(animation)
    if tachie_slot.modulate.a < 1 or !tachie_slot.visible:
        tachie_slot.fadein()
        tachie_slots[slot].finish_animation()

func animate_tachie(slot : int, animation : String = ""):
    tachie_slots[slot].play_animation(animation)

func stop_tachie(slot : int):
    tachie_slots[slot].finish_animation()

func hide_tachie(slot : int):
    var tachie_slot : TextureRect = tachie_slots[slot]
    if tachie_slot.modulate.a > 1 or tachie_slot.visible:
        tachie_slot.fadeout()

func hide_all_tachie():
    for tachie_slot in tachie_slots:
        if tachie_slot != null:
            if tachie_slot.modulate.a > 1 or tachie_slot.visible:
                tachie_slot.fadeout()

func hide_bg():
    $BgLayer/BgHolder.hide()

var name_first_person_whitelist = ["Me"]

var _textbox_dialogue  : StreamTexture = preload("res://assets/cutscene/textbox.png")
var _textbox_narration : StreamTexture = preload("res://assets/cutscene/textbox narration 2.png")

func set_font_outline_color(color : Color):
    for _font in ["bold_italics_font", "bold_font", "italics_font", "normal_font", "mono_font"]:
        var font : Font = $Textbox/Label.get_font(_font)
        if font and font is DynamicFont:
            font.outline_color = color
func set_font_outline_size(size : int):
    for _font in ["bold_italics_font", "bold_font", "italics_font", "normal_font", "mono_font"]:
        var font : Font = $Textbox/Label.get_font(_font)
        if font and font is DynamicFont:
            font.outline_size = size

func set_light_on_dark():
    # shadow: 393a49
    # color: ffffff
    $Textbox/NextAnim.modulate = Color("#ffffff")
    $Textbox/Label.add_color_override("default_color", Color("#ffffff"))
    $Textbox/Label.add_color_override("font_color_shadow", Color("#393a49"))
    $Textbox/Label.add_constant_override("shadow_offset_x", 3)
    $Textbox/Label.add_constant_override("shadow_offset_y", 1)
    set_font_outline_size(2)
    set_font_outline_color("#393a49")
    pass
func set_dark_on_light():
    $Textbox/NextAnim.modulate = Color("#261810")
    $Textbox/Label.add_color_override("default_color", Color("#261810"))
    $Textbox/Label.add_color_override("font_color_shadow", Color("#261810"))
    $Textbox/Label.add_constant_override("shadow_offset_x", 0)
    $Textbox/Label.add_constant_override("shadow_offset_y", 0)
    set_font_outline_size(2)
    set_font_outline_color(Color("#C0FFFFFF"))
    pass


var is_narration = false
func textbox_set_identity(name : String = "<<NARRATOR>>", icon : Texture = null):
    if name_first_person_whitelist.find(name) >= 0:
        is_narration = false
        set_light_on_dark()
        $Textbox/Sprite.texture = _textbox_dialogue
        $Textbox/Name.bbcode_text = name
        $Textbox/Face.texture = null
        $Textbox/FacePanelTop.hide()
        $Textbox/FacePanelBottom.hide()
        $Textbox/Face.hide()
        $Textbox/Name.hide()
        $Textbox/Label.margin_left = 0
    elif name != "<<NARRATOR>>":
        is_narration = false
        set_light_on_dark()
        $Textbox/Sprite.texture = _textbox_dialogue
        $Textbox/Name.bbcode_text = name
        if icon != null:
            $Textbox/Face.texture = icon
            $Textbox/FacePanelTop.show()
            $Textbox/FacePanelBottom.show()
            $Textbox/Face.show()
            $Textbox/Label.margin_left = 144
        else:
            $Textbox/Face.texture = null
            $Textbox/FacePanelTop.hide()
            $Textbox/FacePanelBottom.hide()
            $Textbox/Face.hide()
            $Textbox/Label.margin_left = 0
        $Textbox/Name.show()
    else:
        is_narration = true
        set_dark_on_light()
        $Textbox/Sprite.texture = _textbox_narration
        $Textbox/Name.bbcode_text = ""
        $Textbox/Face.texture = null
        $Textbox/FacePanelTop.hide()
        $Textbox/FacePanelBottom.hide()
        $Textbox/Face.hide()
        $Textbox/Name.hide()
        $Textbox/Label.margin_left = 0


class BacklogEntry:
    var name : String
    var icon : Texture
    var bbcode : String
    var is_narration : bool
    # warning-ignore:shadowed_variable
    # warning-ignore:shadowed_variable
    # warning-ignore:shadowed_variable
    # warning-ignore:shadowed_variable
    # warning-ignore:shadowed_variable
    static func build(name : String, icon : Texture, bbcode : String, is_narration : bool):
        var ret = BacklogEntry.new()
        ret.name = name
        ret.icon = icon
        ret.bbcode = bbcode
        ret.is_narration = is_narration
        return ret

var backlog_entry_size = 128+8*2

var cutscene_paused = false

func scroll_backlog_to_end():
    $Scrollback.scroll_vertical = $Scrollback/List.rect_size.y#+$Scrollback.rect_size.y

func backlog_hide():
    cutscene_paused = false
    $ScrollbackBG.hide()
    # scrolling doesn't update properly if we hide the scroll container, so we have to emulate hiding it with modulation and input mode stuff instead
#$Scrollback.show()
    $Scrollback.rect_position.y = -$Scrollback.rect_size.y
    $Scrollback.modulate.a = 0.0
    $Scrollback.mouse_filter = Control.MOUSE_FILTER_IGNORE
    $Textbox.visible = textbox_visibility_intent

func backlog_show():
    cutscene_paused = true
    textbox_visibility_intent = $Textbox.visible
    $Textbox.hide()
    $ScrollbackBG.show()
    $Scrollback.show()
    $Scrollback.rect_position.y = 0
    $Scrollback.modulate.a = 1.0
    $Scrollback.mouse_filter = Control.MOUSE_FILTER_IGNORE
    $Scrollback.force_update_transform()
    scroll_backlog_to_end()
    #print("----")
    #print($Scrollback/List.rect_size.y)
    #print($Scrollback.scroll_vertical)

var backlog_style = preload("res://resources/BacklogBox9patch.tres")
var backlog_style_narration = preload("res://resources/BacklogBox9patchNarration.tres")
class BacklogTextbox extends Panel:
    static func build(entry : BacklogEntry):
        var ret = BacklogTextbox.new()
        ret._build(entry)
        return ret
    var icon : TextureRect = null
    var namelabel : RichTextLabel = null
    var label : RichTextLabel = null
    var icon_size = 100.0
    var icon_margin = Vector2(16, 8)
    func _build(entry : BacklogEntry):
        
        if entry.icon:
            #icon_size = 256/2.0
            icon = TextureRect.new()
            icon.texture = entry.icon
            icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
            icon.expand = true
            icon.rect_size = Vector2(icon_size, icon_size)
            add_child(icon)
        elif entry.name != "":
            namelabel = RichTextLabel.new()
            namelabel.bbcode_enabled = true
            namelabel.bbcode_text = entry.name
            namelabel.theme = preload("res://resources/BacklogTextTheme.tres")
            add_child(label)
        print("-----")
        print(entry.name)
        
        #rect_min_size.x = 900
        rect_min_size.y = icon_size+icon_margin.y*2
        
        label = RichTextLabel.new()
        label.bbcode_enabled = true
        label.bbcode_text = entry.bbcode
        if entry.is_narration:
            label.theme = preload("res://resources/BacklogTextThemeNarration.tres")
        else:
            label.theme = preload("res://resources/BacklogTextTheme.tres")
        add_child(label)
        
        fix_flow()
        material = CanvasItemMaterial.new()
        material.blend_mode = BLEND_MODE_MIX
        if entry.is_narration:
            add_stylebox_override("panel", Manager.backlog_style_narration)
        else:
            add_stylebox_override("panel", Manager.backlog_style)
    func fix_flow():
        if namelabel != null or icon != null:
            label.margin_left = icon_size+icon_margin.x*2
        else:
            label.margin_left = icon_margin.x
        
        label.margin_right = -icon_margin.x
        label.margin_top = icon_margin.y
        label.margin_bottom = -icon_margin.y
        label.anchor_right = 1
        label.anchor_bottom = 1
        
        if icon != null:
            icon.margin_left = icon_margin.x
            icon.margin_top = icon_margin.y+3
            icon.rect_size = Vector2(icon_size, icon_size)
        elif namelabel != null:
            namelabel.margin_left = icon_margin.x
            namelabel.margin_top = icon_margin.y+3
            namelabel.rect_size = Vector2(icon_size, icon_size)
            
        #print(label.margin_left)

#$Scrollback.propagate_notification(Container.NOTIFICATION_VISIBILITY_CHANGED)
#$Scrollback.propagate_notification(Container.NOTIFICATION_RESIZED)
#$Scrollback.propagate_notification(Container.NOTIFICATION_SORT_CHILDREN)

func make_dummy():
    var dummy = Control.new()
    dummy.rect_min_size.y = 16
    return dummy

onready var dummyA = make_dummy()

var backlog = []
func backlog_add(bbcode : String, is_narration : bool):
    if len($Scrollback/List.get_children()) == 0:
        $Scrollback/List.add_child(make_dummy())
    backlog.push_back(BacklogEntry.build($Textbox/Name.bbcode_text, $Textbox/Face.texture, bbcode, is_narration))
    while backlog.size() > 200:
        backlog.pop_front()
        var dead = $Scrollback/List.get_children()[1]
        dead.queue_free()
        $Scrollback/List.remove_child(dead)
    #print(backlog.size())
    var new_entry = BacklogTextbox.build(backlog.back())
    $Scrollback/List.add_child(new_entry)
    scroll_backlog_to_end()
    if dummyA.get_parent() == $Scrollback/List:
        $Scrollback/List.remove_child(dummyA)
    $Scrollback/List.add_child(dummyA)


func textbox_set_bbcode(bbcode : String):
    backlog_add(bbcode, is_narration)
    
    if do_logging:
        var logline = ""
        if $Textbox/Name.visible:
            logline += $Textbox/Name.bbcode_text + ": "
        logline += bbcode
        logfile.store_line(logline)
    
    textbox_show()
    $Textbox/Label.bbcode_text = bbcode
    if typein_mode:
        $Textbox/Label.visible_characters = 0
        typein_chars = 0
        $Textbox/NextAnim.stop()
        $Textbox/NextAnim.play()
        $Textbox/NextAnim.hide()
    else:
        $Textbox/Label.visible_characters = -1
        typein_chars = -1
        $Textbox/NextAnim.stop()
        $Textbox/NextAnim.play()
        $Textbox/NextAnim.show()

var encounter_rate = 30
var encounter_timer = rand_range(encounter_rate*0.5, encounter_rate*1.5)

func check_encounters(player : Node2D, was_diagonal : bool):
    for _node in get_tree().get_nodes_in_group("EncounterArea"):
        var node : CollisionObject2D = _node
        if node.is_inside_tree():
            if Helpers.overlaps_point(node, player):
                var enc_table : CombatTypes.EncounterTable = CombatDB.encounter_tables[node.encounter_table_set]
                var modifier = enc_table.rate_modifier
                if !was_diagonal:
                    encounter_timer -= modifier*1.0
                else:
                    encounter_timer -= modifier*sqrt(2.0)
                if encounter_timer < 0:
                    encounter_timer = rand_range(encounter_rate*0.5, encounter_rate*1.5)
                    var encounter = enc_table.pick_random()
                    Manager.battle_init(encounter)
                    return true
                break # don't support overlapping encounter tables
    return false

func battle_init(encounter : CombatTypes.Encounter):
    var enemies : Array = []
    for enemy in encounter.enemies:
        enemies.push_back(enemy.clone())
    var new_scene : BattleScene = preload("res://scenes/abstract/BattleScene.tscn").instance()
    new_scene.enemies = enemies
    
    # FIXME make a unified system for pausifying the gameworld
    
    var root = get_tree().get_root()
    var world = get_tree().current_scene
    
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
