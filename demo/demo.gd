extends Node3D

const MultiMeshLabel = preload("res://demo/multimesh_label.tscn")
const WireframeMaterial = preload("res://demo/materials/wireframe.tres")

@export var labels_enabled := true


func _ready() -> void:
	show_labels()


func show_labels() -> void:
	if not labels_enabled:
		return

	# Show label flat on the ground under each multimesh
	for multimesh_instance: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", true, false):
		var label: Label3D = MultiMeshLabel.instantiate()
		label.text = multimesh_instance.name
		add_child(label, true)

		label.global_position += multimesh_instance.global_position


func show_wireframes(enabled: bool) -> void:
	for multimesh_instance: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", true, false):
		multimesh_instance.material_override = WireframeMaterial if enabled else null
