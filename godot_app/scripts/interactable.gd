extends Node

signal interacted

var prompt_text: String = "Press E to interact"

func interact():
	interacted.emit()
