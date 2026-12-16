extends Node3D

const MultiMeshLabel = preload("res://demo/multimesh_label.tscn")

@onready var camera_rig: CameraRig = $CameraRig


func _ready() -> void:
	var bounds := AABB()

	for visual_instance: VisualInstance3D in find_children("*", "VisualInstance3D", true, false):
		bounds = bounds.merge(visual_instance.global_transform * visual_instance.get_aabb())

	camera_rig.bounds = bounds

	# Show label flat on the ground under each multimesh
	for multimesh_instance: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", true, false):
		var label: Label3D = MultiMeshLabel.instantiate()
		label.text = multimesh_instance.name
		add_child(label, true)

		label.global_position += multimesh_instance.global_position
