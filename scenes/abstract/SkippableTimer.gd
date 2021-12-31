extends Node
class_name SkippableTimer

signal timeout

func signaller(time : float):
    yield(get_tree().create_timer(time), "timeout")
    emit_signal("timeout")
    queue_free()

func _process(_delta):
    if Input.is_action_pressed("skip"):
        yield(get_tree().create_timer(0.075), "timeout")
        emit_signal("timeout")
        queue_free()

func _init(time : float).():
    pause_mode = PAUSE_MODE_PROCESS
    var tree : SceneTree = get_tree()
    if !tree:
        tree = CombatDB.get_tree()
    tree.get_root().add_child(self)
    signaller(time)
