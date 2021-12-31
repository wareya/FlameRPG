extends TextureRect


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    pass # Replace with function body.

func change_bg(newbg : Texture, instant : bool = false):
    if !visible:
        texture = null
    show()
    if !instant:
        $BgHolder2.texture = newbg
        $BgHolder2.show()
        $BgHolder2.modulate.a = 0
        $Fader.play("Fade")
    else:
        texture = newbg
        modulate.a = 1.0
        get_parent().emit_signal("bg_transition_done")

func finish_fading():
    texture = $BgHolder2.texture
    modulate.a = 1.0
    $BgHolder2.modulate.a = 0.0
    get_parent().emit_signal("bg_transition_done")

# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#    pass
