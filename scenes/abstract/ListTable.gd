extends Tree


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    pass # Replace with function body.

func set_array(array : Array, headerless : bool = false):
    clear()
    set_column_titles_visible(false)
    
    if !headerless:
        var headers = array.pop_front()
        
        set_column_titles_visible(true)
        for i in range(headers.size()):
            set_column_title(i, headers[i])
    
    var root = create_item()
    
    for row in array:
        var child = create_item(root)
        for i in range(row.size()):
            child.set_text(i, str(row[i]))
    
# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#    pass
