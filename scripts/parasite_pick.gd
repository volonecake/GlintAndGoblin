extends Control

@onready var cards: HBoxContainer = $Center/VBox/Cards

func _ready() -> void:
	var first: Button
	for p in RunState.random_choices(3):
		var b := Button.new()
		b.custom_minimum_size = Vector2(110, 90)
		b.text = "%s\n\n%s" % [p.display_name, p.description]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.icon = p.icon
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.pressed.connect(RunState.pick_parasite.bind(p))
		cards.add_child(b)
		if first == null:
			first = b
	first.grab_focus()
