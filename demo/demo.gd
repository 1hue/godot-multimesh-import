extends Node3D

const WireframeMaterial = preload("res://demo/materials/wireframe.tres")

@onready var reference_multimesh: MultiMeshInstance3D = $point_grid/Points
@onready var reference_label: Label3D = %MultiMeshLabel


func _ready() -> void:
	var instance_count := reference_multimesh.multimesh.instance_count
	var per_side := sqrt(instance_count)
	reference_label.text = reference_label.text % "%d x %d" % [per_side, per_side]


func show_wireframes(enabled: bool) -> void:
	for multimesh_instance: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", true, false):
		multimesh_instance.material_override = WireframeMaterial if enabled else null
