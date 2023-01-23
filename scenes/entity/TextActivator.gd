extends Area2D


export var interactable : bool = true
export var text : String = ""
export var cutscene : GDScript = null
onready var dialogue_cutscene_node : Node = Manager.parse_cutscene(cutscene)

class DialogueScene extends Node:
    var bbcode : String = ""
    func cutscene():
        Manager.textbox_set_identity()
        Manager.textbox_set_bbcode(bbcode)
        Manager.textbox_set_continue_icon('done')
        yield(Manager, 'cutscene_continue')
    
    static func build(_bbcode : String):
        var this = DialogueScene.new()
        this.bbcode = _bbcode
        return this

func interaction_interrupts():
    return true

var bypass_behavior = false
func interact():
    if !interactable:
        return
    if text != "":
        var cutscene_object = DialogueScene.build(text)
        Manager.call_cutscene(cutscene_object, "cutscene")
    else:
        Manager.call_cutscene(dialogue_cutscene_node, "cutscene")
    yield(Manager, "cutscene_completed")
    bypass_behavior = false
