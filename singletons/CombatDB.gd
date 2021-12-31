extends Node

var items : Dictionary = {}
var gear : Dictionary = {}
var key_items : Dictionary = {}
var enemies : Dictionary = {}
var players : Dictionary = {}
var skills : Dictionary = {}

var encounter_tables : Dictionary = {}
var encounters : Dictionary = {}

func tsv_to_dict(tsv) -> Dictionary:
    var rows = tsv.rows
    var dict = {}
    var header = rows.pop_front()
    for row in rows:
        if len(row) < len(header):
            continue
        var entry = {}
        for i in range(len(header)):
            entry[header[i]] = row[i]
        if dict.has(entry["internal_name"]):
            printerr("entity %{0} declared twice in TSV" % entry["internal_name"])
        dict[entry["internal_name"]] = entry
    return dict


var sprite_cache = {}
func cache_sprites():
    for entity in enemies.values()+players.values():
        if !sprite_cache.has(entity.sprite):
            sprite_cache[entity.sprite] = load("res://assets/" + entity.sprite)
        if !sprite_cache.has(entity.altsprite):
            sprite_cache[entity.altsprite] = load("res://assets/" + entity.altsprite)
    pass

func _ready():
    print("loading CombatDB...")
    var items_dict : Dictionary = tsv_to_dict(preload("res://data/combat/items.tsv"))
    for item_name in items_dict.keys():
        var item = CombatTypes.ItemNormal.from_dict(items_dict[item_name])
        items[item_name] = item
    
    var gear_dict : Dictionary = tsv_to_dict(preload("res://data/combat/gear.tsv"))
    for gear_name in gear_dict.keys():
        var gear_item = CombatTypes.ItemGear.from_dict(gear_dict[gear_name])
        gear[gear_name] = gear_item
    
    var enemies_dict : Dictionary = tsv_to_dict(preload("res://data/combat/enemies.tsv"))
    for enemy in enemies_dict.keys():
        var stats = CombatTypes.Stats.from_dict(enemies_dict[enemy])
        var entity = CombatTypes.Entity.new()
        entity.name = enemies_dict[enemy]["name"]
        entity.sprite = enemies_dict[enemy]["sprite"]
        entity.altsprite = entity.sprite
        entity.is_ai_controlled = true
        entity.is_enemy = true
        entity.stats = stats
        entity.modified_stats = stats.clone()
        enemies[enemy] = entity
    
    var players_dict : Dictionary = tsv_to_dict(preload("res://data/combat/players.tsv"))
    for player in players_dict.keys():
        var stats = CombatTypes.Stats.from_dict(players_dict[player])
        var entity = CombatTypes.Entity.new()
        entity.name = players_dict[player]["name"]
        entity.sprite = players_dict[player]["icon"]
        entity.altsprite = entity.sprite.replace(".png", "-pow2.png")
        entity.is_ai_controlled = false
        entity.is_enemy = false
        entity.stats = stats
        entity.modified_stats = stats.clone()
        
        players[player] = entity
    
    cache_sprites()
    
    var skills_dict : Dictionary = tsv_to_dict(preload("res://data/combat/simple skills.tsv"))
    for skill in skills_dict.keys():
        var action = CombatTypes.SimpleSkill.from_dict(skills_dict[skill])
        skills[skill] = action
    
    var encounters_dict : Dictionary = tsv_to_dict(preload("res://data/combat/encounters.tsv"))
    for enc_name in encounters_dict.keys():
        var encounter = CombatTypes.Encounter.from_dict(encounters_dict[enc_name])
        encounters[enc_name] = encounter
    
    var encounter_tables_dict : Dictionary = tsv_to_dict(preload("res://data/combat/encounter_tables.tsv"))
    var table_weights
    for table_name in encounter_tables_dict.keys():
        if table_name == "_rates":
            table_weights = encounter_tables_dict[table_name]
            continue
        var table = CombatTypes.EncounterTable.from_dict(encounter_tables_dict[table_name], table_weights)
        encounter_tables[table_name] = table
    pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#    pass
