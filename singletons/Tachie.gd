extends TextureRect


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    pass # Replace with function body.

func generate_animation(current_x : float, dest_x : float, anim_name : String):
    var animation = Animation.new()
    var track_index = animation.add_track(Animation.TYPE_VALUE)
    animation.track_set_path(track_index, ":rect_position:x")
    animation.track_insert_key(track_index, 0.0, current_x)
    animation.track_insert_key(track_index, 0.5, dest_x)
    animation.track_set_key_transition(track_index, 0, -1.65)
    $PositionController.add_animation(anim_name, animation)

func play_animation(anim : String):
    var current_x = rect_position.x
    var dest_x = 0
    if anim == "left":
        dest_x = -300
    elif anim == "right":
        dest_x = 300
    var anim_name = str(current_x) + "to" + str(dest_x)
    print(anim_name)
    if $PositionController.get_animation(anim_name) == null:
        generate_animation(current_x, dest_x, anim_name)
    
    $PositionController.play(anim_name)

func finish_animation():
    $PositionController.advance($PositionController.current_animation_length - $PositionController.current_animation_position)
    pass

func fadein():
    $FadeController.play("FadeIn")
    pass

func fadeout():
    $FadeController.play("FadeOut")
    pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#    pass
