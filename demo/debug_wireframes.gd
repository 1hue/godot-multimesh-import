extends Node


func _init() -> void:
	# For Compatibility mode, needs to happen before any scene is loaded
	RenderingServer.set_debug_generate_wireframes(true)
