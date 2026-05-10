tool
extends KinematicBody2D

# Declare member variables here. Examples:
# var a = 2
# var b = "text"


func build_anims():
    for y in range(4):
        var anim_walk = Animation.new()
        var track_index = anim_walk.add_track(Animation.TYPE_VALUE)
        anim_walk.track_set_path(track_index, "Sprite:frame")
        anim_walk.value_track_set_update_mode(track_index, Animation.UPDATE_DISCRETE)
        anim_walk.track_insert_key(track_index, 0.0, y*4+1)
        anim_walk.track_insert_key(track_index, 0.1, y*4+2)
        anim_walk.track_insert_key(track_index, 0.2, y*4+3)
        anim_walk.track_insert_key(track_index, 0.3, y*4)
        anim_walk.length = 0.4
        anim_walk.loop = true
        $AnimationPlayer.add_animation("dir"+str(y)+"_walk", anim_walk)
        
        var anim_stand = Animation.new()
        track_index = anim_stand.add_track(Animation.TYPE_VALUE)
        anim_stand.track_set_path(track_index, "Sprite:frame")
        anim_stand.track_insert_key(track_index, 0, y*4)
        anim_walk.loop = true
        $AnimationPlayer.add_animation("dir"+str(y)+"_stand", anim_stand)

export var player_controlled : bool = false
export var is_player : bool = false
#export var sprite : StreamTexture = preload("res://assets/charaset/CharsetA-0.png")
export var sprite : StreamTexture = preload("res://assets/dev art/debug sotai 2.png")

var wishdir_h : int = 0
var wishdir_v : int = 0
var moving_destination = null
export var movespeed : float = 7.5 # tiles per second
export var animspeed : float = 1.0
export var speedmod : float = 0.75
export var wander_range : Vector2 = Vector2()

var tile_size : Vector2 = Vector2(16, 16)

var last_motion_direction : Vector2 = Vector2(0, 1)

var spawn_location = Vector2()

# Called when the node enters the scene tree for the first time.
func _ready():
    spawn_location = global_position
    if Engine.editor_hint:
        return
    if is_player:
        add_to_group("Player")
        $Sprite/Camera.current = true
    else:
        $Sprite/Camera.current = false
    build_anims()
    $Sprite.texture = sprite
    pass # Replace with function body.

func read_player_movement():
    if Input.is_action_just_pressed("ui_left"):
        wishdir_h = -1
    elif Input.is_action_just_pressed("ui_right"):
        wishdir_h = 1
    elif Input.is_action_pressed("ui_left") and !Input.is_action_pressed("ui_right"):
        wishdir_h = -1
    elif Input.is_action_pressed("ui_right") and !Input.is_action_pressed("ui_left"):
        wishdir_h = 1
    elif !Input.is_action_pressed("ui_left") and !Input.is_action_pressed("ui_right"):
        wishdir_h = 0
    
    if Input.is_action_just_pressed("ui_up"):
        wishdir_v = -1
    elif Input.is_action_just_pressed("ui_down"):
        wishdir_v = 1
    elif Input.is_action_pressed("ui_up") and !Input.is_action_pressed("ui_down"):
        wishdir_v = -1
    elif Input.is_action_pressed("ui_down") and !Input.is_action_pressed("ui_up"):
        wishdir_v = 1
    elif !Input.is_action_pressed("ui_up") and !Input.is_action_pressed("ui_down"):
        wishdir_v = 0

export var interactable : bool = false
export var dialogue_text : String = ""
export var dialogue_cutscene : GDScript = null
func maybe_parse_cutscene():
    if !Engine.editor_hint:
        return Manager.parse_cutscene(dialogue_cutscene)
onready var dialogue_cutscene_node : Node = maybe_parse_cutscene()

class DialogueScene extends Node:
    var bbcode : String = ""
    func cutscene():
        Manager.textbox_set_identity("", null)
        Manager.textbox_set_bbcode(bbcode)
        Manager.textbox_set_continue_icon('done')
        yield(Manager, 'cutscene_continue')
    
    static func build(_bbcode : String):
        var this = DialogueScene.new()
        this.bbcode = _bbcode
        return this

func interaction_interrupts():
    return true

var force_update_anim = true
var bypass_behavior = false
func interact():
    if !interactable:
        return
    var player = Manager.get_player()
    if player:
        var relative = player.global_position - global_position
        relative = relative.normalized()
        if abs(relative.x) > abs(relative.y):
            last_animated_wish.x = sign(relative.x)
            last_animated_wish.y = 0
        else:
            last_animated_wish.y = sign(relative.y)
            last_animated_wish.x = 0
        last_anim_dir = Manager._dirs.find(last_animated_wish)
        force_update_anim = true
        if walk_idle:
            $AnimationPlayer.play("dir"+str(last_anim_dir)+"_walk")
        else:
            $AnimationPlayer.play("dir"+str(last_anim_dir)+"_walk")
        $AnimationPlayer.advance(0)
        bypass_behavior = true
    if dialogue_text != "":
        var cutscene = DialogueScene.build(dialogue_text)
        Manager.call_cutscene(cutscene, "cutscene")
    else:
        Manager.call_cutscene(dialogue_cutscene_node, "cutscene")
    yield(Manager, "cutscene_completed")
    bypass_behavior = false

var current_thought = null
var previous_thought = null
onready var thought_timer = 1.0/(movespeed*speedmod)*rand_range(1.0, 2.0)
export var thinking = false
export var walk_idle = false
func think_ai_movement(delta):
    if !thinking:
        return
    var move_chance = 0.25
    var change_chance = 0.5
    var time_between_thoughts = 1.0/(movespeed*speedmod)
    if current_thought == null:
        #if moving_destination == null:
        wishdir_h = 0
        wishdir_v = 0
        thought_timer -= delta
        if thought_timer <= 0.0:
            thought_timer = time_between_thoughts#*rand_range(1.0, 2.0)
            if wander_range.length_squared() > 1:
                var area = Rect2(spawn_location-wander_range*16, wander_range*32)
                area = area.grow(1)
                
                var dir = randi() % 4
                var dir_vec = Manager._dirs[dir]
                
                var want_to_move = false
                if change_chance > rand_range(0.0, 1.0):
                    want_to_move = move_chance > rand_range(0.0, 1.0)
                elif previous_thought is Vector2:
                    want_to_move = true
                    dir_vec = previous_thought
                
                if !want_to_move:
                    previous_thought = null
                if want_to_move:
                    var breakout = 10
                    while !area.has_point(global_position+dir_vec*16) or move_and_collide(dir_vec*16, false, true, true):
                        breakout -= 1
                        if breakout <= 0:
                            break
                        dir = randi() % 4
                        dir_vec = Manager._dirs[dir]
                    
                    if area.has_point(global_position+dir_vec*16):
                        current_thought = dir_vec
                    else:
                        current_thought = (spawn_location-global_position) * Vector2(abs(dir_vec.x), abs(dir_vec.y))
                        current_thought.x = clamp(current_thought.x, -1, 1)
                        current_thought.y = clamp(current_thought.y, -1, 1)
                        if current_thought == Vector2():
                            current_thought = null
    if current_thought != null:
        if current_thought is Vector2:
            var dir : Vector2 = current_thought
            #var angle = round(dir.angle()/PI*4)/4*PI
            #printt("in angle", dir.angle()/PI*180)
            #dir = Vector2.RIGHT.rotated(angle)
            #printt("out angle", dir.angle()/PI*180)
            dir.x = round(dir.x)
            dir.y = round(dir.y)
            wishdir_h = int(dir.x)
            wishdir_v = int(dir.y)
            #printt(wishdir_h, wishdir_v)
            previous_thought = current_thought
            current_thought = null
    pass


var running_delta = 0.0
func _process(delta):
    
    if $Sprite.texture != sprite:
        $Sprite.texture = sprite
    $Polygon2D.visible = true
    #print(spawn_location)
    $Polygon2D.global_position = spawn_location
    $Polygon2D.visible = true
    $Polygon2D.scale = (wander_range+Vector2(0.5,0.5))*16.0
    if min(wander_range.x+0.5, wander_range.y+0.5) > 0:
        $Polygon2D.invert_border = 1.0/(min(wander_range.x+0.5, wander_range.y+0.5)*16.0)
    else:
        $Polygon2D.invert_border = 0.0
    
    if Engine.editor_hint:
        return
    
    if player_controlled:
        if Manager.input_mode == "overworld":
            read_player_movement()
        else:
            wishdir_h = 0
            wishdir_v = 0
    else:
        if Manager.input_mode == "overworld" and !bypass_behavior:
            think_ai_movement(delta)
    
    running_delta += delta
    
    if player_controlled:
        process_motion(delta)
    elif !bypass_behavior:
        process_motion(delta)
    
    $Polygon2D.global_position = spawn_location
    
    if Manager.input_mode == "overworld" and moving_destination == null:
        if Input.is_action_just_pressed("ui_accept"):
            check_interactables()
    
    
    $AnimationPlayer.playback_speed = animspeed*speedmod
    var bypass = !player_controlled and thinking and thought_timer > 0.0
    if force_update_anim:
        bypass = false
        force_update_anim = false
    var suffix = "_stand" if !walk_idle  else "_walk"
    if moving_destination == null and !bypass:
        if wishdir_h != 0 and wishdir_v != 0:
            if wishdir_h == 1 and last_anim_dir == 3:
                last_anim_dir = 1
            elif wishdir_h == -1 and last_anim_dir == 1:
                last_anim_dir = 3
            elif wishdir_v == 1 and last_anim_dir == 0:
                last_anim_dir = 2
            elif wishdir_v == -1 and last_anim_dir == 2:
                last_anim_dir = 0
            $AnimationPlayer.play("dir"+str(last_anim_dir)+"_stand")
            $AnimationPlayer.playback_speed = animspeed*speedmod
            $AnimationPlayer.advance(0)
        elif wishdir_h != 0 or wishdir_v != 0:
            if wishdir_h == 1:# and last_anim_dir == 3: #FIXME: what was the logic behind this `and`?
                last_anim_dir = 1
            elif wishdir_h == -1:# and last_anim_dir == 1:
                last_anim_dir = 3
            elif wishdir_v == 1:
                last_anim_dir = 2
            elif wishdir_v == -1:
                last_anim_dir = 0
            $AnimationPlayer.play("dir"+str(last_anim_dir)+"_stand")
            $AnimationPlayer.playback_speed = animspeed*speedmod
            $AnimationPlayer.advance(0)
        else:
            $AnimationPlayer.play("dir"+str(last_anim_dir)+suffix)
            $AnimationPlayer.playback_speed = animspeed*speedmod
            $AnimationPlayer.advance(0)
    
    #$AnimationPlayer.play("dir"+str(int(floor(running_delta/1.0))%4)+"_walk")
    
    $Sprite.material.set_shader_param("bottom_opacity_cutoff", 22.0)
    $Sprite.material.set_shader_param("bottom_opacity", 1.0)
    for _forest_sheet in get_tree().get_nodes_in_group("ForestTiles"):
        var forest_sheet : TileMap = _forest_sheet
        var vpos = forest_sheet.world_to_map(forest_sheet.to_local(global_position))
        if forest_sheet.get_cellv(vpos) != TileMap.INVALID_CELL:
            var broke = false
            for v in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
                if forest_sheet.get_cellv(vpos + v) != TileMap.INVALID_CELL:
                    $Sprite.material.set_shader_param("bottom_opacity", 0.4)
                    break
            for v in [Vector2.UP]:
                if forest_sheet.get_cellv(vpos + v) == TileMap.INVALID_CELL:
                    $Sprite.material.set_shader_param("bottom_opacity_cutoff", 24.0)
                    broke = true
            if broke:
                break

var last_anim_dir = 2 # down
var last_used_wish = Vector2(0, 1)
var last_animated_wish = Vector2(0, 1)
# warning-ignore:unused_signal
signal tile_step
# warning-ignore:unused_signal
signal tile_step_stop
func has_connection(name : String):
    return len(get_signal_connection_list(name)) > 0

func check_bump(_collision : KinematicCollision2D):
    pass

func process_motion(delta):
    # FIXME: move at most one tile per iteration, even at very low framerates
    
    var wish = Vector2(wishdir_h, wishdir_v)
    var wish_delta = tile_size*wish
    var just_set = false
    if (wishdir_h != 0 or wishdir_v != 0) and !moving_destination:
        var collision : KinematicCollision2D = move_and_collide(wish_delta, false, true, true)
        if !collision:
            last_used_wish = wish
            moving_destination = global_position + wish_delta
            var oldpos = global_position
            global_position = moving_destination
            $Sprite.global_position = oldpos
            just_set = true
        elif abs(wishdir_h) == abs(wishdir_v):
            var wishes : Array = [Vector2(wishdir_h, 0), Vector2(0, wishdir_v)]
            
            if last_anim_dir == 1 or last_anim_dir == 3:
                wishes.append(wishes.pop_front())
            for _wish in wishes:
                wish = _wish
                wish_delta = tile_size*wish
                collision = move_and_collide(wish_delta, false, true, true)
                if !collision:
                    last_used_wish = wish
                    moving_destination = global_position + wish_delta
                    var oldpos = global_position
                    global_position = moving_destination
                    $Sprite.global_position = oldpos
                    just_set = true
                    break
            if just_set:
                previous_thought = null
        else:
            previous_thought = null
    
    if moving_destination:
        var motion = (moving_destination-$Sprite.global_position)
        #print(motion)
        if motion.length_squared() == 0.0:
            $Sprite.global_position = moving_destination
            moving_destination = null
            return
        
        var old_last_anim_dir = last_anim_dir
        last_anim_dir = -1
        if last_used_wish.x == 1 and last_used_wish.y == 0:
            last_anim_dir = 1
        elif last_used_wish.x == -1 and last_used_wish.y == 0:
            last_anim_dir = 3
        elif last_used_wish.x == 0 and last_used_wish.y == 1:
            last_anim_dir = 2
        elif last_used_wish.x == 0 and last_used_wish.y == -1:
            last_anim_dir = 0
        elif last_used_wish.dot(last_animated_wish) <= 0:
            var test = abs(last_used_wish.x) > abs(last_used_wish.y)
            if old_last_anim_dir == 0 or old_last_anim_dir == 2:
                test = abs(last_used_wish.x) >= abs(last_used_wish.y)
            if test:
                if last_used_wish.x > 0:
                    last_anim_dir = 1
                else:
                    last_anim_dir = 3
            else:
                if last_used_wish.y > 0:
                    last_anim_dir = 2
                else:
                    last_anim_dir = 0
        elif just_set:
            #print(last_used_wish)
            #print(last_animated_wish)
            #print(last_used_wish.normalized().dot(last_animated_wish.normalized()))
            pass
        
        if last_anim_dir >= 0:
            last_animated_wish = last_used_wish
        else:
            last_anim_dir = old_last_anim_dir
        
        $AnimationPlayer.play("dir"+str(last_anim_dir)+"_walk")
        $AnimationPlayer.advance(0)
        var diff = movespeed*speedmod*tile_size.x*delta - motion.length()
        if diff < 0:
            var norm = motion.normalized()
            if abs(norm.x) == abs(norm.y):
                norm *= 1.2
            #norm /= max(abs(norm.x), abs(norm.y))
            $Sprite.global_position += norm*movespeed*speedmod*delta*tile_size
        else:
            $Sprite.global_position = moving_destination
            moving_destination = null
            var can_move = check_triggers()
            if is_player:
                if check_encounters():
                    can_move = false
            if can_move:
                process_motion(diff/(movespeed*speedmod*tile_size.x))
            else:
                wishdir_h = 0
                wishdir_v = 0
            call_deferred("emit_signal", "tile_step")

    modulate.r = 1.0
    modulate.g = 1.0
    modulate.b = 1.0
    for _node in get_tree().get_nodes_in_group("Shadow"):
        var tilemap : TileMap = _node
        if tilemap.get_cellv(tilemap.world_to_map(tilemap.to_local($Sprite.global_position))) != TileMap.INVALID_CELL:
            modulate.r = 0.7
            modulate.g = 0.7
            modulate.b = 0.7
            break

func check_triggers():
    var can_move = true
    for _node in get_tree().get_nodes_in_group("Triggers"):
        var node : CollisionObject2D = _node
        if node.is_inside_tree():
            if !node.triggers_for(is_player):
                continue
            if Helpers.overlaps_point(node, self):
                if node.has_method("triggers_stop") and node.triggers_stop():
                    print("------- stopped")
                    can_move = false
                if node.has_method("trigger"):
                    node.trigger()
                if node.has_method("triggers_interruption") and node.triggers_interruption():
                    break
    return can_move

func check_interactables():
    if !player_controlled:
        return true
    for _node in get_tree().get_nodes_in_group("Interactable"):
        var node : CollisionObject2D = _node
        var is_interactable = true
        if "interactable" in node:
            is_interactable = node.interactable
        if node.is_inside_tree() and is_interactable:
            if Helpers.overlaps_point(node, self, Manager._dirs[last_anim_dir]*16):
                if node.has_method("interact"):
                    node.interact()
                if node.has_method("interaction_interrupts") and node.interaction_interrupts():
                    break
                


func check_encounters(was_diagonal : bool = false):
    if !is_player or Manager.input_mode != "overworld":
        return
    return Manager.check_encounters(self, was_diagonal)
        
    
