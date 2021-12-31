extends Control


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
    var texts = ["Ma-ken", "Blade of Regicide", '"Sunder" of Undying Darkness', "Former Heroic Sword of the Kingdom of Four Elements", "Kitchen knife from that one movie where that one guy in the kitchen peels potatos for 15 minutes"]
    var descs = [
        "Let's talk about swords.",
        """"As a knight," the king said, "it is your duty to kill dragons."
"Very well, my liege," the knight said. "Um. May I ask why?"
"Because they hoard wealth without sharing, and people live in fear of their capricious moods."
"Very well, my liege," the knight said and drew his sword.""",
        "Star to mountain to star again, tear this world asunder! The light that shines in this abyss will bow before my thunder!",
        "Wait, you mean you DON'T eat your tacos bottom-up? What's WRONG with you???? (this is a shitpost)",
        "i wish this movie existed so i could shitpost about it"
        ]
    
    for i in range(len(texts)):
        var text = texts[i]
        var desc = descs[i]
        $ListMenu.add_button(text, desc, 999, 999)
    
    $ListMenu.connect("item_focused", self, "update_desc")
    pass # Replace with function body.

func update_desc(button):
    $Desc.bbcode_enabled = true
    $Desc.bbcode_text = button.carrydata
    pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#    pass
