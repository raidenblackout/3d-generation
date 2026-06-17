extends CanvasLayer

var prompt_label: Label
var crosshair: Control

func _ready():
	# Setup Crosshair
	crosshair = ColorRect.new()
	crosshair.color = Color(1, 1, 1, 0.8)
	crosshair.custom_minimum_size = Vector2(4, 4)
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	
	var crosshair_container = CenterContainer.new()
	crosshair_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	crosshair_container.add_child(crosshair)
	add_child(crosshair_container)
	
	# Setup Interaction Prompt Label
	prompt_label = Label.new()
	prompt_label.text = ""
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 24)
	prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	prompt_label.add_theme_constant_override("outline_size", 4)
	
	var margin_container = MarginContainer.new()
	margin_container.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	margin_container.add_theme_constant_override("margin_bottom", 64)
	margin_container.add_child(prompt_label)
	add_child(margin_container)
	
	# Setup controls hint at the start
	var controls_hint = Label.new()
	controls_hint.text = "Controls:\nWASD - Move\nSpace - Jump\nMouse - Look\nE / Left Click - Interact\nESC - Release Mouse"
	controls_hint.add_theme_font_size_override("font_size", 16)
	controls_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	controls_hint.add_theme_constant_override("outline_size", 4)
	
	var top_margin = MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top_margin.add_theme_constant_override("margin_top", 16)
	top_margin.add_theme_constant_override("margin_left", 16)
	top_margin.add_child(controls_hint)
	add_child(top_margin)
	
	# Recursively set mouse filter to ignore so UI doesn't block player mouse look
	for child in get_children():
		_ignore_mouse(child)

func _ignore_mouse(node: Node):
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_ignore_mouse(child)

func show_prompt(text: String):
	prompt_label.text = text

func hide_prompt():
	prompt_label.text = ""
