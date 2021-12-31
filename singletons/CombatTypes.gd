extends Node

class Encounter extends Reference:
    var name = "dummy_encounter"
    var enemies = []
    static func from_dict(val : Dictionary):
        var ret = Encounter.new()
        ret.name = val["internal_name"]
        for slot in ["a", "b", "c", "d", "e", "f", "g", "h"]:
            var enemy = val[slot]
            if enemy in CombatDB.enemies:
                ret.enemies.push_back(CombatDB.enemies[enemy])
        return ret

class EncounterTable extends Reference:
    var name = "dummy_region"
    var rate_modifier = 1.0
    var encounters = []
    var weights = []
    static func from_dict(val : Dictionary, _weights : Dictionary):
        var ret = EncounterTable.new()
        ret.name = val["internal_name"]
        ret.rate_modifier = float(val["rate_modifier"])
        for slot in _weights.keys():
            if slot == "internal_name" or slot == "rate_modifier":
                continue
            var enc_name = val[slot]
            var weight = float(_weights[slot])
            print(enc_name)
            if enc_name != "" and weight > 0:
                ret.encounters.push_back(CombatDB.encounters[enc_name])
                ret.weights.push_back(weight)
        return ret
    func pick_random():
        var r : Encounter = _pick_random()
        for i in range(len(r.enemies)):
            r.enemies[i] = r.enemies[i].clone()
        return r
    func _pick_random():
        var total_weight = 0
        for w in weights:
            total_weight += w
        if total_weight == 0:
            return null
        var r = rand_range(0, total_weight)
        total_weight = 0
        for i in range(len(weights)):
            var w = weights[i]
            total_weight += w
            if r < total_weight:
                return encounters[i]
        return encounters.back()


class Item extends Reference:
    var internal_name : String = "dummy"
    var name : String = "Dummy"
    var icon : String = ""
    var action : Action = null
    var desc : String = "<dummy item>"
    var money_value : float = 0
    var datums = []

func action_from_name(_name : String):
    return null

class ItemGear extends Item:
    var stats : Stats = Stats.new()
    var equip_slot : String = "head"
    var effects : Array = [] # passive equip effects
    func _init():
        internal_name = "hairbow"
        name = "Hair Bow"
        desc = "A cute bow.\nSaid to protect the wearer from extreme weather."
        stats.speed = 1000
        stats.strength = 1000
        stats.endurance = 1000
        money_value = 20000
    func clone():
        var ret = ItemGear.new()
        ret.internal_name = internal_name
        ret.name = name
        ret.action = action
        ret.icon = icon
        ret.desc = desc
        ret.money_value = money_value
        ret.datums = datums.duplicate(true)
        
        ret.stats = stats.clone()
        ret.equip_slot = equip_slot
        ret.effects = effects.duplicate(true)
        
        return ret
    
    static func from_dict(dict : Dictionary):
        var ret = ItemGear.new()
        ret.internal_name = dict["internal_name"]
        ret.name = dict["name"]
        ret.icon = dict["icon"]
        ret.action = CombatTypes.action_from_name(dict["action"])
        ret.money_value = dict["money"]
        
        ret.stats = CombatTypes.Stats.from_dict(dict)
        ret.datums = []
        for stat in CombatTypes.Stats.keys():
            if ret.stats[stat] == 0:
                continue
            ret.datums.push_back([stat, ret.stats.get(stat)])
        
        ret.equip_slot = dict["slot"]
        ret.effects = [] # TODO
        
        return ret

class ItemNormal extends Item:
    var consume_on_use : bool = true
    var count = 1
    var max_count = 20
    var can_have_multiple_stacks = true
    
    func _init():
        internal_name = "potion"
        name = "Potion"
        action = PotionHeal.new()
        desc = "A health potion. Heals 20 HP."
        money_value = 20
        datums = [["HP", "20"]]
    func clone_with_count(_count : int):
        var ret = self.clone()
        ret.count = _count
        return ret
    func clone():
        var ret = ItemNormal.new()
        ret.internal_name = internal_name
        ret.name = name
        ret.action = action
        ret.icon = icon
        ret.desc = desc
        ret.money_value = money_value
        ret.datums = datums.duplicate(true)
        
        ret.consume_on_use = consume_on_use
        ret.count = count
        ret.max_count = max_count
        ret.can_have_multiple_stacks = can_have_multiple_stacks
        
        return ret
    
    static func from_dict(dict : Dictionary):
        var ret = ItemNormal.new()
        ret.internal_name = dict["internal_name"]
        ret.name = dict["name"]
        ret.icon = dict["icon"]
        ret.action = CombatTypes.action_from_name(dict["action"])
        ret.money_value = dict["money"]
        
        ret.datums = []
        for line in dict["datums"].split("\\n"):
            ret.datums.push_back(line.split(";"))
        
        ret.consume_on_use = bool(dict["consume"])
        ret.count = 0
        ret.max_count = dict["max_count"]
        ret.can_have_multiple_stacks = dict["multistack"]
        
        return ret

class ItemKey extends Item:
    func _init():
        internal_name = "bouquet"
        name = "Withered Bouquet"
        desc = "An old bundle of flowers that's all dried up. Covered in mildew. Might work as kindling."


class Entity extends Reference:
    var name = "Nameless"
    var sprite : String = ""
    var altsprite : String = ""
    var stats : Stats = Stats.new()
    var modified_stats : Stats = Stats.new()
    
    # equipped equipment
    var gear : Dictionary = {
        "head" : null,
        "neck" : null,
        "body" : null,
        "legs" : null,
        "etc" : null,
    }
    # ailments, buffs, debuffs, etc
    var effects : Array = []
    
    # elemental resistances
    var resists : Array = []
    # elemental immunities
    var immunes : Array = []
    # elemental absorptions
    var absorbs : Array = []
    
    var next_turn_time : float = get_wait_time(1.0)

    var is_ai_controlled : bool = true
    var is_enemy : bool = true
    
    static func new_pc(internal_name : String = ""):
        if internal_name == "" or !CombatDB.players.has(internal_name):
            var asdf = Entity.new()
            asdf.is_ai_controlled = false
            asdf.name = "Player"
            asdf.is_enemy = false
            return asdf
        else:
            return CombatDB.players[internal_name].clone()
    
    static func new_enemy(internal_name : String = ""):
        if internal_name == "" or !CombatDB.enemies.has(internal_name):
            var asdf = Entity.new()
            asdf.is_ai_controlled = true
            asdf.name = "Enemy"
            asdf.is_enemy = true
            return asdf
        else:
            return CombatDB.enemies[internal_name].clone()
    
    func recalculate_modified_stats():
        print("recalculating stats for " + name)
        var new_stats : Stats = stats.clone()
        
        for _item in gear.values():
            if not _item:
                continue
            print("found an item!")
            var item : ItemGear = _item
            new_stats.add_as_gear(item.stats)
        
        new_stats.attack = new_stats.strength
        new_stats.defense = new_stats.endurance
        new_stats.hp = modified_stats.hp
        new_stats.mp = modified_stats.mp
        modified_stats = new_stats
        pass
    
    func get_wait_time(modifier : float):
        #print(modified_stats.speed)
        return ((176)/(modified_stats.speed+1)+10)*modifier
    
    func can_act():
        return modified_stats.hp > 0
    
    func targetable():
        return modified_stats.hp > 0
    
    # called at start of own turn
    func notify_turn():
        var i = 0
        while i < len(effects):
            if effects[i] == "defend":
                effects.remove(i)
        pass

    func apply_damage(damage : float):
        modified_stats.hp = max(0, min(stats.hp, modified_stats.hp-ceil(damage)))
    
    func get_base_damage(other : Entity):
        #var base = attack*attack / (attack+otherStats.defense)
        #return attack - otherStats.defense/2
        var atk = modified_stats.attack
        var def = other.modified_stats.defense
        for _i in range(other.effects.count("defend")):
            def *= 1.35
        var dmg = ceil(2*atk*atk / (atk+def) - (atk/2))
        if dmg <= 0: # max doesn't fix negative 0 to be positive, do this instead
            dmg = 0
        dmg *= rand_range(1.0, 1.25)
        return dmg
    
    func is_dead():
        return modified_stats.hp <= 0
    
    func can_be_targeted():
        return !is_dead()
    
    func clone() -> Entity:
        var ret = Entity.new()
        ret.name = name
        ret.sprite = sprite
        ret.altsprite = altsprite
        ret.stats = stats.clone()
        ret.modified_stats = modified_stats.clone()
        ret.gear = gear.duplicate(true)
        ret.effects = effects.duplicate(true)
        ret.resists = resists.duplicate(true)
        ret.immunes = immunes.duplicate(true)
        ret.absorbs = absorbs.duplicate(true)
        ret.next_turn_time = next_turn_time
        ret.is_ai_controlled = is_ai_controlled
        ret.is_enemy = is_enemy
        return ret


class Action extends Reference:
    var name = "idle"
    
    signal log_text
    signal wait
    func time_cost(user : Entity):
        return user.get_wait_time(1.0)
    func mp_cost(_user : Entity):
        return 0
    func can_use(_user : Entity):
        return true
    func can_apply(_user : Entity, _target : Entity):
        return true
    func can_apply_any(user : Entity, targets : Array):
        if len(targets) == 0:
            return true
        for target in targets:
            if can_apply(user, target):
                return true
        return false
    func apply(_user : Entity, _targets : Array):
        return
    func log_text(text : String):
        emit_signal("log_text", text)
    func wait(time : float):
        yield(SkippableTimer.new(time), "timeout")
        emit_signal("wait")
    #func clone():
    #    #var copy = 
    #    pass

class SimpleSkill extends Action:
    var type : String = "physical" # damage type (FIXME: unimplemented)
    var formula : String = "normal" # script to calculate and apply damage
    var power : float = 1.0
    var logic : String = "none" # script to run after applying damage
    var wait_factor : float = 1.0
    var element : String = "none"
    var target_mode : String = "single"
    var target_type : String = "enemy"
    var mp : float = 0.0
    var desc : String = ""
    
    static func from_dict(dict : Dictionary):
        var ret = SimpleSkill.new()
        ret.name = dict["name"]
        ret.type = dict["type"]
        ret.formula = dict["formula"]
        ret.power = dict["power"]
        ret.logic = dict["script"]
        ret.wait_factor = dict["wait factor"]
        ret.element = dict["element"]
        ret.target_mode = dict["target mode"]
        ret.target_type = dict["target type"]
        ret.mp = dict["mp cost"]
        ret.desc = dict["desc"]
        return ret
    
    func time_cost(user : Entity):
        return user.get_wait_time(wait_factor)
    
    func mp_cost(_user : Entity):
        return mp
    
    func can_use(user : Entity):
        return mp <= user.modified_stats.mp
    
    func can_apply(_user : Entity, target : Entity):
        if target == null:
            return false
        return target.modified_stats.hp > 0
    
    func pre_dmg_log(user : Entity):
        return user.name + " uses " + name
    
    func format_dmg_log(_user : Entity, target : Entity, dmg : float):
        return target.name + " takes " + str(dmg) + " damage"
    
    func apply(user : Entity, targets : Array):
        # TODO: handle element
        # TODO: handle formula
        # TODO: handle type (physical/magic/etc)
        # TODO: script (effects like delay action)
        user.modified_stats.mp = max(0, user.modified_stats.mp-mp)
        
        if target_mode == "single":
            targets = [targets[0]]
        var can_apply = false
        for target in targets:
            if can_apply(user, target):
                can_apply = true
                break
        if can_apply:
            if pre_dmg_log(user) != "":
                log_text(pre_dmg_log(user))
                wait(0.5)
                yield(self, "wait")
            for target in targets:
                if can_apply(user, target):
                    var dmg : float = 0.0
                    if type == "potion":
                        dmg = -power
                    else:
                        dmg = user.get_base_damage(target) * power
                    dmg = ceil(dmg)
                    log_text(format_dmg_log(user, target, dmg))
                    target.apply_damage(dmg)
                    wait(0.5)
                    yield(self, "wait")

class PotionHeal extends SimpleSkill:
    func _init():
        name = "Potion"
        type = "potion"
        power = 20
        element = "heal"
        target_type = "friendly"
    
    func format_dmg_log(_user : Entity, target : Entity, dmg : float):
        return target.name + " heals for " + str(-dmg) + "HP"

class Attack extends SimpleSkill:
    func format_dmg_log(user : Entity, target : Entity, dmg : float):
        return user.name + " attacks " + target.name + " for " + str(dmg) + " damage"
    
    func pre_dmg_log(_user : Entity):
        return ""
    func _init():
        name = "Attack"

class Defend extends Action:
    func _init():
        name = "defend"
    func time_cost(user : Entity):
        return user.get_wait_time(0.5)
    func can_apply(_user : Entity, _target : Entity):
        return true
    func apply(user : Entity, _targets : Array):
        user.effects.push_back("defend")
        log_text(user.name + " defends")

class Stats extends Reference:
    # base-and-modified stats
    var hp : float = 30
    var mp : float = 30

    # base-and-derived stats
    var strength : float = 10 # attack power
    var speed : float = 10 # action frequency
    var endurance : float = 10 # controls defense, hp
    var agility : float = 10 # controls hit chance and dodge chance
    var intelligence : float = 10 # controls magic damage, mp
    var wisdom : float = 10 # controls magic resistance
    var luck : float = 10 # controls crit rate, chance to not get affected by ailments, etc

    # derived-only stats (influence from equipment etc)
    var attack : float = 10
    var defense : float = 10
    
    func recalculate_derived(_derivation_info):
        pass
    
    static func keys() -> Array:
        return ["hp", "mp", "strength", "speed", "endurance", "agility", "intelligence", "wisdom", "luck"]
    
    static func from_dict(dict : Dictionary) -> Stats:
        var ret = Stats.new()
        ret.hp = float(dict.get("hp", "0"))
        ret.mp = float(dict.get("mp", "0"))
        
        ret.strength     = float(dict.get("strength", "0"))
        ret.endurance    = float(dict.get("endurance", "0"))
        ret.intelligence = float(dict.get("intelligence", "0"))
        ret.wisdom       = float(dict.get("wisdom", "0"))
        ret.agility      = float(dict.get("agility", "0"))
        ret.speed        = float(dict.get("speed", "0"))
        ret.luck         = float(dict.get("luck", "0"))
        
        ret.attack  = ret.strength
        ret.defense = ret.endurance
        return ret
    
    func clone() -> Stats:
        var ret = Stats.new()
        ret.hp = hp
        ret.mp = mp
        
        ret.strength     = strength
        ret.endurance    = endurance
        ret.intelligence = intelligence
        ret.wisdom       = wisdom
        ret.agility      = agility
        ret.speed        = speed
        ret.luck         = luck
        
        ret.attack  = strength
        ret.defense = endurance
        return ret
    
    func add_as_gear(other : Stats):
        strength     += other.strength
        endurance    += other.endurance
        intelligence += other.intelligence
        wisdom       += other.wisdom
        agility      += other.agility
        speed        += other.speed
        luck         += other.luck
    
    func add_as_consumable(other : Stats):
        hp += other.hp
        mp += other.mp
        
    func add(other : Stats):
        add_as_gear(other)
        add_as_consumable(other)



# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#    pass
