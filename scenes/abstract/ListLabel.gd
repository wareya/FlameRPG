extends RichTextLabel


# Called when the node enters the scene tree for the first time.
func _ready():
    pass # Replace with function body.

var rescale = false
var original_scale
var original_size
var original_position
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta):
    #if !bbcode_enabled:
    #    bbcode_enabled = true
    #    bbcode_text = text
    if get_content_height() > 50 or rescale == true:
        if rescale == false:
            original_scale = rect_scale
            original_size = rect_size
            original_position = rect_position
        rescale = true
        
        var font : Font = get_theme().get_default_font()
        # this still works if the size gotten here is larger than is actually rendered
        var size = font.get_string_size(text)
        var size2 = font.get_wordwrap_string_size(text, rect_size.x)
        var base_width = get_parent().rect_size.x
        if base_width <= 0:
            return
        var ratio = size.x / base_width
        rect_position = original_position
        if ratio <= 1.0:
            rect_scale.x = original_scale.x
            rect_scale.y = original_scale.y
        elif ratio > 1.0 and ratio <= 3.0/2.0:
            rect_scale.x = original_scale.x * 2.0/3.0
            rect_scale.y = original_scale.y
        elif ratio > 3.0/2.0 and ratio <= 3.0:
            rect_scale.x = original_scale.x * 1.0/3.0
            rect_scale.y = original_scale.y * 2.0/3.0
            rect_position.y += 4
        elif ratio > 3.0 and size2.y < 100:
            rect_scale.x = original_scale.x * 1.0/3.0
            rect_scale.y = original_scale.y * 2.0/3.0
            rect_position.y -= 6
        elif ratio > 3.0:
            rect_scale.x = original_scale.x * 1.0/3.0
            rect_scale.y = original_scale.y * 1.0/3.0
            rect_position.y -= 2
            
        
        rect_size.x = base_width / rect_scale.x
        rect_size.y = original_size.y
        if rect_position.y == original_position.y - 6:
            rect_size.y = original_size.y * 2
        #if rect_position.y == original_position.y - 9:
        #    rect_size.y = original_size.y * 2
        if rect_position.y == original_position.y - 2:
            rect_size.y = original_size.y * 3
        #if xscale == 1:
        #    xscale += 1
        #    rect_scale.x = 2.0/3.0
        #    rect_size.x = original_size / rect_scale.x
        #elif xscale == 2:
        #    xscale += 1
        #    rect_scale.x = original_scale
        #    rect_size.x = original_size
        #    rect_scale.x = 1.0/3.0
        #    rect_size.x = original_size / rect_scale.x
    pass
