extends Node
class_name CutsceneParser

const identities = {
    "Cirno": ["Cirno", preload("res://assets/charart/FaceA-0.png")],
    "Clownpiece": ["Clownpiece", preload("res://assets/charart/FaceD-0.png")]
}

static func parsify(script : GDScript): 
    var code : String = script.source_code
    var new_code : Array = []
    for _line in code.split("\n"):
        var line : String = _line
        if line.find('"') < 0 and line.find("'") < 0:
            new_code += [line]
            continue
        var indentation = ""
        var skip = true
        for c in line:
            if c == " " or c == "\t":
                indentation += c
            elif c == '"' or c == "'":
                skip = false
                break
            else:
                break
        
        if skip:
            new_code += [line]
            continue
        
        var strings = []
        var string_types = []
        var write_string = ""
        var mode = ""
        var multistring_type_markers = []
        for c in line:
            if mode == "":
                if c == "#":
                    break
                elif c == '"':
                    mode = 'grab_"'
                elif c == "'":
                    mode = "grab_'"
                elif c == ">" and multistring_type_markers.size()+1 == strings.size():
                    multistring_type_markers += [c]
            elif mode == 'grab_"':
                if c == "\\":
                    mode = 'escape_"'
                    write_string += c
                elif c == '"':
                    mode = ""
                    strings += [write_string]
                    string_types += ['"']
                    write_string = ""
                else:
                    write_string += c
            elif mode == "grab_'":
                if c == "\\":
                    mode = "escape_'"
                    write_string += c
                elif c == "'":
                    mode = ""
                    strings += [write_string]
                    string_types += ["'"]
                    write_string = ""
                else:
                    write_string += c
            elif mode == "escape_'":
                write_string += c
                mode = "grab_'"
            elif mode == 'escape_"':
                write_string += c
                mode = 'grab_"'
            pass
        
        for i in range(strings.size()):
            strings[i] = "%s%s%s" % [string_types[i], strings[i], string_types[i]]
        
        if strings.size() == 1:
            new_code.push_back("%sManager.textbox_set_identity()" % [indentation])
            new_code.push_back("%sManager.textbox_set_bbcode(%s)" % [indentation, strings[0]])
            new_code.push_back("%sManager.textbox_set_continue_icon('next')" % [indentation])
            new_code.push_back("%syield(Manager, 'cutscene_continue')" % [indentation])
            new_code.push_back("")
        elif strings.size() == 2:
            var identity = strings[0].substr(1, strings[0].length()-2)
            var stored_ident = null
            if identity in identities:
                stored_ident = identities[identity]
            else:
                stored_ident = [identity, null]
            var text_name = stored_ident[0]
            var resource : Resource = stored_ident[1]
            if resource:
                var resource_path = resource.resource_path
                new_code.push_back("%sManager.textbox_set_identity(\"%s\", preload(\"%s\"))"
                                   % [indentation, text_name, resource_path])
            else:
                new_code.push_back("%sManager.textbox_set_identity(\"%s\", null)"
                                   % [indentation, text_name])
            new_code.push_back("%sManager.textbox_set_bbcode(%s)" % [indentation, strings[1]])
            new_code.push_back("%sManager.textbox_set_continue_icon('next')" % [indentation])
            new_code.push_back("%syield(Manager, 'cutscene_continue')" % [indentation])
            new_code.push_back("")
        
    for i in range(new_code.size()):
        i = new_code.size() - 1 - i
        if new_code[i].find("Manager.textbox_set_continue_icon('next')") >= 0:
            new_code[i] = new_code[i].replace("next", "done")
            break
    
    var new_source_code = PoolStringArray(new_code).join("\n")
    #print(new_source_code)
    
    script = GDScript.new()
    script.set_source_code(new_source_code)
    #warning-ignore:return_value_discarded
    script.reload()
    return script
