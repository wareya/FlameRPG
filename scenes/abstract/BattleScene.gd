extends Node
class_name BattleScene

#signal notify_attack
#signal notify_skill
#signal notify_defend
#signal notify_item

signal notify_combat_progress

var health_factor : float = 10.0

var party   : Array = SaveData.party.duplicate()
var enemies : Array = [CombatTypes.Entity.new_enemy("rat")]
var party_sprites : Array = []
var enemy_sprites : Array = []

var schedule : Array = []
var schedule_sprites : Array = []

signal battle_over
var outcome : String = ""
func battle_over(victory : bool = true):
    disable_buttons()
    
    #"name" > "asdf"
    SaveData.party = party
    if victory:
        outcome = "win"
    else:
        outcome = "loss"
    
    $InputBlocker.grab_focus()
    $InputBlocker.release_focus()
    $InputBlocker.grab_click_focus()
    $FinishPanel.visible = true
    
    #battle_bgm.fade
    #while(
    battle_bgm_fader.play("fadeout")
    print("yielding to bgm fader")
    yield(battle_bgm_fader, "animation_finished")
    print("back from yielding")
    var bgm : AudioStreamPlayer = play_bgm(preload("res://assets/bgm/battle victory jingle.ogg"))
    print("bgm name: ", str(bgm.name))
    while true:
        yield(get_tree(), "idle_frame")
        if !bgm.playing:
            break
        if Input.is_action_pressed("ui_cancel"):
            break
        if Input.is_action_pressed("ui_accept"):
            break
        if Input.is_mouse_button_pressed(1):
            break
    emit_signal("battle_over")

var input_mode = []
func check_mode(check : String):
    return len(input_mode) > 0 and input_mode.front() == check


var previous_focus : Button = null
func enable_buttons():
    for _button in $Buttons.get_children():
        var button : Button = _button
        button.disabled = false
    if previous_focus:
        previous_focus.grab_focus()
    else:
        var first : Button = $Buttons.get_children()[0]
        first.grab_focus()

func disable_buttons():
    for _button in $Buttons.get_children():
        var button : Button = _button
        if button.has_focus():
            previous_focus = button
        button.disabled = true
        button.release_focus()

func _ready():
    #run_combat()
    pass


func power_to_db(f : float):
    if f == 0.0:
        return -200.0
    var x = log(f)/log(10)*10.0
    return max(-200.0, x)

func voltage_to_db(f : float):
    if f == 0.0:
        return -200.0
    var x = log(f)/log(10)*20.0
    return max(-200.0, x)

func volume_to_db(f : float):
    if f == 0.0:
        return -200.0
    var x = log(f)/log(10)*30.0
    return max(-200.0, x)

var battle_bgm_fader : AnimationPlayer
var battle_bgm : AudioStreamPlayer
func play_bgm(bgm : AudioStream):
    if battle_bgm_fader == null:
        battle_bgm_fader = AnimationPlayer.new()
        var anim_fadeout = Animation.new()
        var track_index = anim_fadeout.add_track(Animation.TYPE_VALUE)
        anim_fadeout.set_length(0.20)
        anim_fadeout.track_set_path(track_index, "BattleBGM:volume_db")
        anim_fadeout.value_track_set_update_mode(track_index, Animation.UPDATE_CONTINUOUS)
        anim_fadeout.track_insert_key(track_index, anim_fadeout.length*0.00, volume_to_db(1.00))
        anim_fadeout.track_insert_key(track_index, anim_fadeout.length*0.25, volume_to_db(0.75))
        anim_fadeout.track_insert_key(track_index, anim_fadeout.length*0.50, volume_to_db(0.50))
        anim_fadeout.track_insert_key(track_index, anim_fadeout.length*0.75, volume_to_db(0.25))
        anim_fadeout.track_insert_key(track_index, anim_fadeout.length*1.00, volume_to_db(0.00))
        #warning-ignore:return_value_discarded
        battle_bgm_fader.add_animation("fadeout", anim_fadeout)
        add_child(battle_bgm_fader)
    
    battle_bgm = AudioStreamPlayer.new()
    battle_bgm.stream = bgm
    battle_bgm.bus = "BGM"
    battle_bgm.play()
    battle_bgm.name = "BattleBGM"
    add_child(battle_bgm)
    return battle_bgm

func attach_signals():
    for _hud in $Party.get_children():
        var hud : Control = _hud
        #warning-ignore:return_value_discarded
        hud.connect("mouse_input", self, "friendly_mouseover")

func run_combat():
    play_bgm(preload("res://assets/bgm/battle draft.ogg"))
    $SceneAnim.play("Encounter")
    $SceneAnim.advance(0)
    $FinishPanel.visible = false
    rebuild_sprites()
    init_turn_times()
    recalculate_schedule()
    attach_signals()
    for _unit in party+enemies:
        var unit : CombatTypes.Entity = _unit
        unit.recalculate_modified_stats()
    
    $SkillMenu.visible = false
    $SkillMenu.hide()
    $ItemMenu.visible = false
    $ItemMenu.hide()
    yield(get_tree(), "idle_frame")
    combat_program()
    

class CTBthingy extends Panel:
    var sprite : TextureRect = null
    var spritebox : Control = null
    func set_sprite(texture : Texture):
        var w = 100
        var h = 50
        var rect_container = Panel.new()
        rect_size = Vector2(w, h)
        rect_min_size = rect_size
        rect_clip_content = true
        var rect = TextureRect.new()
        rect_container.add_child(rect)
        add_child(rect_container)
        rect_container.rect_size = rect_size
        rect_container.rect_clip_content = true
        #rect.expand = true
        rect.expand = true
        rect.texture = texture
        rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        rect.anchor_right = 1
        rect.anchor_bottom = 1
        rect.margin_right = 0
        rect.margin_bottom = 0
        var margin_amount = max(100 - w, 0)/2
        #print(margin_amount)
        rect.margin_left  = -margin_amount
        rect.margin_right = margin_amount
        #rect.rect_scale = Vector2(3, 3)
        #rect.rect_position = rect_size/2 - texture.get_size()/2 + Vector2(2, 6)
        #rect.rect_position = Vector2(w/2, h/2)
        sprite = rect
        spritebox = rect_container
        #self_modulate.a = 0
    func set_time(time : float, _arg_max_time : float):
        var max_time = 30*8#min(_arg_max_time, 30*5)
        var num_ranks = 6
        var parent : Control = get_parent()
        var room = parent.rect_size.x - rect_size.x
        
        var rank = time/(max_time/num_ranks)
        var nudge = min(room, rank*room)
        spritebox.rect_position.x += 3
        spritebox.rect_position.x += floor(nudge/3)*3
        
        var subrank = min(room, (rank)*room)
        var boxA = ColorRect.new()
        boxA.color = Color.mediumslateblue
        boxA.modulate.a = 0.35
        boxA.rect_position = Vector2(0, 0)
        boxA.rect_size = Vector2(floor(subrank/3)*3, rect_size.y)
        add_child(boxA)
        
        if rank > 1:
            subrank = min(room, (rank-1)*room)
            boxA = ColorRect.new()
            boxA.color = Color.orchid
            boxA.modulate.a = 0.35
            boxA.rect_position = Vector2(0, 0)
            boxA.rect_size = Vector2(floor(subrank/3)*3, rect_size.y)
            add_child(boxA)
        if rank > 2:
            subrank = min(room, (rank-2)*room)
            boxA = ColorRect.new()
            boxA.color = Color.orchid
            boxA.modulate.a = 0.6
            boxA.rect_position = Vector2(0, 0)
            boxA.rect_size = Vector2(floor(subrank/3)*3, rect_size.y)
            add_child(boxA)
        if rank > 3:
            subrank = min(room, (rank-3)*room)
            boxA = ColorRect.new()
            boxA.color = Color.hotpink
            boxA.rect_position = Vector2(0, 0)
            boxA.rect_size = Vector2(floor(subrank/3)*3, rect_size.y)
            add_child(boxA)
        if rank > 4:
            subrank = min(room, (rank-4)*room)
            boxA = ColorRect.new()
            boxA.color = Color.white
            boxA.modulate.a = 0.45
            boxA.rect_position = Vector2(0, 0)
            boxA.rect_size = Vector2(floor(subrank/3)*3, rect_size.y)
            add_child(boxA)
        if rank > 5:
            subrank = min(room, (rank-5)*room)
            boxA = ColorRect.new()
            boxA.color = Color.white
            boxA.rect_position = Vector2(0, 0)
            boxA.rect_size = Vector2(floor(subrank/3)*3, rect_size.y)
            add_child(boxA)
        pass
    pass

func preview_ctb(actor : CombatTypes.Entity = null, override : Dictionary = {}):
    rebuild_ctb_preview(shift_schedule(get_new_schedule(actor, override)))
    pass

# warning-ignore:shadowed_variable
func rebuild_ctb_preview(arg_schedule : Array = schedule):
    var schedule : Array = arg_schedule
    for child in $CTB/List.get_children():
        child.queue_free()
        child.visible = false
    for i in range(len(schedule)):
        var s = schedule[i]
        var entity : CombatTypes.Entity = s[1]
        var thingy = CTBthingy.new()
        thingy.size_flags_horizontal |= Control.SIZE_EXPAND
        $CTB/List.add_child(thingy)
        thingy.set_sprite(CombatDB.sprite_cache[entity.altsprite])
        thingy.set_time(s[0], schedule.back()[0])
    $CTB/List.rect_size.y = len(schedule)*96
    pass

func _process(_delta):
    update_huds()

func update_huds():
    for _hud in $Party.get_children():
        var hud : Object = _hud
        if not hud.is_class("BattleCharHUD"):
            continue
        var entity = hud.entity
        hud.set_hp(entity.modified_stats.hp, entity.stats.hp)
        hud.set_mp(entity.modified_stats.mp, entity.stats.mp)
    for hud in $Enemies.get_children():
        if hud.entity.is_dead():
            hud.modulate.a = 0.5

signal enemy_picked
signal friendly_picked

class Cursor extends Node2D:
    var target : CombatTypes.Entity
    func _init():
        var arrows : StreamTexture = preload("res://assets/ui/arrow.png")
        var rect : Sprite = Sprite.new()
        rect.texture = arrows
        rect.hframes = 4
        rect.frame = 2
        rect.centered = true
        rect.scale = Vector2(3, 3)
        add_child(rect)
        rect.position.y = arrows.get_height()/2.0
        rect.position.x = arrows.get_height()/2.0
    pass

var cursors = []
func clear_cursors():
    for cursor in cursors:
        cursor.queue_free()
    cursors = []

func move_cursor(dir : int):
    if len(cursors) != 1:
        return
    var target = cursors[0].target
    #var target_index = -1
    var _enemies = $Enemies.get_children()
    for i in range(len(_enemies)):
        if _enemies[i].entity == target:
            if i + dir >= 0 and i + dir < len(_enemies):
                clear_cursors()
                _enemies[i+dir].spawn_cursor()
            return
    
    var _players = $Party.get_children()
    for i in range(len(_players)):
        if _players[i].entity == target:
            if i + dir >= 0 and i + dir + 1 < len(_players):
                clear_cursors()
                spawn_cursor(_players[i+dir])
            return
    
    pass
    
var selection_mode = "single"
class EnemyRect extends TextureRect:
    var entity : CombatTypes.Entity = null
    var clicked_down_on : bool = false
    func spawn_cursor():
        var battlesystem = get_tree().get_nodes_in_group("Combat")[0]
        var cursor = battlesystem.Cursor.new()
        cursor.target = entity
        add_child(cursor)
        cursor.position = rect_pivot_offset
        cursor.position += Vector2(-140, -260)
        #rect.position.y = -240
        #rect.position.x = -140
        battlesystem.cursors.push_back(cursor)
    
    func _gui_input(event : InputEvent):
        var battlesystem = get_tree().get_nodes_in_group("Combat")[0]
        if !battlesystem.check_mode("pick_enemy"):
            return
        if not event is InputEventMouseMotion && not event is InputEventMouseButton:
            return
        if battlesystem.selection_mode == "single":
            battlesystem.clear_cursors()
            spawn_cursor()
        get_tree().set_input_as_handled()
        if !entity.can_be_targeted():
            return
        if event is InputEventMouseButton:
            if event.pressed and event.button_index == 1:
                clicked_down_on = true
            if clicked_down_on and !event.pressed and event.button_index == 1:
                battlesystem.emit_signal("enemy_picked", entity)
                clicked_down_on = false

func spawn_cursor(_parent, offset = Vector2(-58, -100)):
    var parent : Control = _parent
    var cursor = Cursor.new()
    cursor.target = parent.entity
    parent.get_parent().add_child(cursor)
    cursor.position = parent.rect_position + parent.rect_size/2 + offset
    cursor.z_index = 1
    cursors.push_back(cursor)
        
func friendly_mouseover(control : Control, event : InputEvent):
    if !check_mode("pick_friendly"):
        return
    if not event is InputEventMouseMotion && not event is InputEventMouseButton:
        return
    if selection_mode == "single":
        clear_cursors()
        spawn_cursor(control)
    get_tree().set_input_as_handled()
    if event is InputEventMouseButton:
        if event.pressed and event.button_index == 1:
            control.clicked_down_on = true
        if control.clicked_down_on and !event.pressed and event.button_index == 1:
            emit_signal("friendly_picked", control.entity)
            control.clicked_down_on = false

func rebuild_sprites():
    for child in $Enemies.get_children():
        child.queue_free()
        child.visible = false
    var new_enemy_sprites = []
    for entity in enemies:
        var sprite = EnemyRect.new()
        sprite.expand = true
        sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        sprite.texture = CombatDB.sprite_cache[entity.altsprite]
        sprite.anchor_top = 0.5
        sprite.anchor_right = 0.5
        sprite.anchor_bottom = 0.5
        sprite.anchor_left = 0.5
        sprite.rect_pivot_offset = sprite.texture.get_size()/2
        sprite.rect_size = Vector2(256, 256)
        new_enemy_sprites.push_back(sprite)
        sprite.entity = entity
    var origin = $Enemies.rect_size/2
    for i in range(len(new_enemy_sprites)):
        var sprite : EnemyRect = new_enemy_sprites[i]
        $Enemies.add_child(sprite)
        var max_per_row = 4
        var column = i%max_per_row
        # warning-ignore:integer_division
        var row = floor(i/max_per_row)
        var rows = floor((len(new_enemy_sprites)-1)/max_per_row)
        
        var row_size = min(max_per_row, len(new_enemy_sprites)-row*max_per_row)
        # warning-ignore:integer_division
        var spacing = sprite.rect_size*0.75
        sprite.rect_position = origin - sprite.rect_size/2
        sprite.rect_position.y += spacing.y*(row+0.125) - (rows)*spacing.y/2
        sprite.rect_position.x += spacing.x*column - (row_size-1)*spacing.x/2
    enemy_sprites = new_enemy_sprites
    
    for child in $Party.get_children():
        child.queue_free()
        child.visible = false
    var new_party_sprites = []
    for entity in party:
        var hud = preload("res://scenes/abstract/BattleCharHUD.tscn").instance()
        hud.set_icon(CombatDB.sprite_cache[entity.altsprite])
        hud.set_name(entity.name)
        hud.set_hp(entity.modified_stats.hp, entity.stats.hp)
        new_party_sprites.push_back(hud)
    origin = $Party.rect_size/2
    for i in range(len(new_party_sprites)):
        var hud : Panel = new_party_sprites[i]
        $Party.add_child(hud)
        var column = i
        var row_size = len(new_party_sprites)
        var spacing = hud.rect_size.x + 9
        hud.rect_position = origin
        hud.rect_position.y = 0
        hud.rect_position.x += spacing*column - row_size*spacing/2
        hud.entity = party[i]
    enemy_sprites = new_enemy_sprites
    
    
    pass

var next_action = []
func can_apply_action():
    if next_action == []:
        return false
    return next_action[0].can_apply_any(schedule[0][1], next_action[1])

var skip_pauses = false
func apply_action():
    var action : CombatTypes.Action = next_action[0]
    var user : CombatTypes.Entity = schedule[0][1]
    var targets : Array = next_action[1]
    if user.can_act() and action.can_apply_any(user, targets):
        # warning-ignore:return_value_discarded
        action.connect("log_text", self, "log_text")
        var out = action.apply(user, targets)
        if out is GDScriptFunctionState:
            yield(out, "completed")
        else:
            yield(SkippableTimer.new(0.5), "timeout")
        action.disconnect("log_text", self, "log_text")
    else:
        log_text(user.name + " tried to act, but can't")
        yield(SkippableTimer.new(0.5), "timeout")
    user.next_turn_time = action.time_cost(user)

func check_endstate():
    var party_all_dead = true
    for _ally in party:
        var ally : CombatTypes.Entity = _ally
        if ally.modified_stats.hp > 0:
            party_all_dead = false
            break
    if party_all_dead:
        battle_over(false)
        return
    var enemies_all_dead = true
    for _enemy in enemies:
        var enemy : CombatTypes.Entity = _enemy
        if enemy.modified_stats.hp > 0:
            enemies_all_dead = false
            break
    if enemies_all_dead:
        battle_over(true)
        return
    

func combat_program():
    while outcome == "":
        recalculate_schedule()
        next_action = []
        var actor : CombatTypes.Entity = schedule[0][1]
        actor.notify_turn()
        if actor.is_ai_controlled:
            log_text("%s is thinking..." % actor.name)
            yield(SkippableTimer.new(0.5), "timeout")
            var action = CombatTypes.Attack.new()
            var target : Array = []
            if actor.is_enemy:
                var targetable_party = []
                for member in party:
                    if member.targetable():
                        targetable_party += [member]
                if targetable_party == []:
                    next_action = [CombatTypes.Defend.new(), []]
                else:
                    var i = randi() % party.size()
                    target = [party[i]]
                    next_action = [action, target]
            else:
                var i = randi() % enemies.size()
                target = [enemies[i]]
                next_action = [action, target]
            yield(apply_action(), "completed")
            check_endstate()
        else:
            log_text("%s can now act" % actor.name)
            enable_buttons()
            input_mode.push_front("action root")
            while !can_apply_action():
                yield(self, "notify_combat_progress")
            disable_buttons()
            input_mode.pop_front()
            yield(apply_action(), "completed")
            check_endstate()

func debug_sim():
    for _i in range(20):
        recalculate_schedule()
        var action = CombatTypes.Action.new()
        var logdata = action.apply(schedule[0][1], [schedule[1][1]])
        for text in logdata:
            log_text(text)

func init_turn_times():
    for entity in party:
        entity.next_turn_time = entity.get_wait_time(1.0)
    for entity in enemies:
        entity.next_turn_time = entity.get_wait_time(1.0) * rand_range(1.0, 2.0)

# warning-ignore:shadowed_variable
func shift_schedule(schedule : Array):
    var subtime = schedule[0][0]
    for entity in party:
        entity.next_turn_time -= subtime
    for entity in enemies:
        entity.next_turn_time -= subtime
    for i in range(len(schedule)):
        schedule[i][0] -= subtime
    return schedule

# warning-ignore:shadowed_variable
const schedule_len = 40
func get_new_schedule(actor : CombatTypes.Entity = null, override : Dictionary = {}):
    var schedule = []
    var schedule_presence = {}
    for entity in party+enemies:
        schedule_presence[entity] = 0
    if actor:
        schedule.push_back([0, actor])
    while len(schedule) < schedule_len:
        var soonest_time = -1
        var soonest_entity = null
        for entity in party+enemies:
            if !entity.can_act():
                continue
            var next_turn_time = entity.next_turn_time
            if override.has(entity):
                next_turn_time = override[entity]
            var time = next_turn_time + entity.get_wait_time(1.0)*schedule_presence[entity]
            if soonest_time == -1 or time < soonest_time:
                soonest_time = time
                soonest_entity = entity
        var i = 0
        while i < len(schedule) and schedule[i]:
            i += 1
        schedule_presence[soonest_entity] += 1
        schedule.insert(i, [soonest_time, soonest_entity])
    return schedule

func recalculate_schedule():
    schedule = get_new_schedule()
    schedule = shift_schedule(schedule)
    rebuild_ctb_preview()

func log_text(text : String):
    $Log.bbcode_enabled = true
    $Log.text = ""
    $Log.bbcode_text = "[center]%s[/center]"%text

func valid_target_exists():
    for i in range(len(cursors)):
        if cursors[i].target.can_be_targeted():
            return i
    return -1

func _input(event):
    var rmb = event is InputEventMouseButton and event.button_index == 2 and !event.pressed
    var esc = event.is_action_pressed("ui_cancel")
    var confirm = event.is_action_pressed("ui_accept")
    var left = event.is_action_pressed("ui_left")
    var right = event.is_action_pressed("ui_right")
    if rmb or esc:
        if check_mode("pick_enemy"):
            emit_signal("enemy_picked")
        if check_mode("pick_friendly"):
            emit_signal("friendly_picked")
    
    if confirm and len(cursors) > 0 and valid_target_exists() >= 0:
        if check_mode("pick_enemy"):
            emit_signal("enemy_picked", cursors[valid_target_exists()].target)
        if check_mode("pick_friendly"):
            emit_signal("friendly_picked", cursors[valid_target_exists()].target)
    
    if left:
        move_cursor(-1)
    if right:
        move_cursor(1)

func _on_Attack_pressed():
    input_mode.push_front("pick_enemy")
    $Enemies.get_children()[0].spawn_cursor()
    disable_buttons()
    var pick : CombatTypes.Entity = yield(self, "enemy_picked")
    clear_cursors()
    enable_buttons()
    if pick:
        next_action = [CombatTypes.Attack.new(), [pick]]
        emit_signal("notify_combat_progress")

func refresh_ctb(skill : CombatTypes.SimpleSkill = null):
    if skill != null:
        var actor = schedule[0][1]
        var cost = skill.time_cost(actor)
        preview_ctb(actor, {actor : cost})
    else:
        preview_ctb()
    pass

func _on_Skill_pressed():
    #$Log.bbcode_text = "Skills not implemented yet!"
    disable_buttons()
    var actor = schedule[0][1]
    $SkillMenu.rebuild(actor, CombatDB.skills.values())
    $SkillMenu.show()
    if $SkillMenu.is_connected("item_focused", self, "refresh_ctb"):
        $SkillMenu.disconnect("item_focused", self, "refresh_ctb")
    # warning-ignore:return_value_discarded
    $SkillMenu.connect("item_focused", self, "refresh_ctb")
    var skill : CombatTypes.SimpleSkill = yield($SkillMenu, "item_picked")
    $SkillMenu.hide()
    # TODO handle ally target type
    if skill and skill.can_use(actor):
        input_mode.push_front("pick_enemy")
        if skill.target_mode == "all":
            selection_mode = "all"
            for enemy in $Enemies.get_children():
                enemy.spawn_cursor()
        else:
            $Enemies.get_children()[0].spawn_cursor()
            selection_mode = "single"
        var pick = yield(self, "enemy_picked")
        clear_cursors()
        if pick:
            preview_ctb(actor, {actor : skill.time_cost(actor)})
            if skill.target_mode == "all":
                pick = enemies.duplicate()
            else:
                pick = [pick]
            next_action = [skill, pick]
            emit_signal("notify_combat_progress")
            #enable_buttons()
        else:
            enable_buttons()
            refresh_ctb()
    else:
        refresh_ctb()
        enable_buttons()

func _on_Defend_pressed():
    next_action = [CombatTypes.Defend.new(), []]
    emit_signal("notify_combat_progress")

func _on_Item_pressed():
    #$Log.bbcode_text = "Skills not implemented yet!"
    disable_buttons()
    var actor = schedule[0][1]
    $ItemMenu.rebuild(actor, SaveData.inventory_items)
    $ItemMenu.show()
    if $ItemMenu.is_connected("item_focused", self, "refresh_ctb"):
        $ItemMenu.disconnect("item_focused", self, "refresh_ctb")
    # warning-ignore:return_value_discarded
    $ItemMenu.connect("item_focused", self, "refresh_ctb")
    var item : CombatTypes.ItemNormal = yield($ItemMenu, "item_picked")
    var item_index : int
    var skill : CombatTypes.SimpleSkill
    if item:
        item_index = SaveData.inventory_items.find(item)
        skill = item.action
    else:
        item_index = -1
        skill = null
    $ItemMenu.hide()
    
    if skill and skill.can_use(actor):
        input_mode.push_front("pick_friendly")
        if skill.target_mode == "all":
            selection_mode = "all"
            for friendly in $Party.get_children()[0]:
                spawn_cursor(friendly)
        else:
            spawn_cursor($Party.get_children()[0])
            selection_mode = "single"
        var pick = yield(self, "friendly_picked")
        clear_cursors()
        if pick:
            preview_ctb(actor, {actor : skill.time_cost(actor)})
            if skill.target_mode == "all":
                pick = enemies.duplicate()
            else:
                pick = [pick]
            next_action = [skill, pick]
            if item_index >= 0 and SaveData.inventory_items[item_index].count > 0:
                SaveData.inventory_items[item_index].count -= 1
            
            emit_signal("notify_combat_progress")
            #enable_buttons()
        else:
            enable_buttons()
            refresh_ctb()
    else:
        refresh_ctb()
        enable_buttons()

func def_preview():
    if check_mode("action root"):
        var actor = schedule[0][1]
        var cost = CombatTypes.Defend.new().time_cost(actor)
        preview_ctb(actor, {actor : cost})

func _on_Defend_gui_input(event):
    if event is InputEventJoypadMotion:
        return
    def_preview()

func _on_Defend_mouse_entered():
    def_preview()

func _on_Defend_mouse_exited():
    if check_mode("action root"):
        rebuild_ctb_preview()

func _on_Defend_focus_entered():
    def_preview()


func _on_Defend_focus_exited():
    if check_mode("action root"):
        rebuild_ctb_preview()
