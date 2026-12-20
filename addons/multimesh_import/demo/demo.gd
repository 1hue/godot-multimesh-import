# SPDX-FileCopyrightText: © 2026 1hue
# SPDX-License-Identifier: MIT

extends Node3D

const WireframeMaterial = preload("res://addons/multimesh_import/demo/materials/wireframe.tres")
const RobotBodyMaterial = preload("res://addons/multimesh_import/demo/materials/robot_body.tres")

@onready var reference_multimesh: MultiMeshInstance3D = $Points
@onready var reference_label: Label3D = %MultiMeshLabel


func _ready() -> void:
	var instance_count := reference_multimesh.multimesh.instance_count
	var per_side := sqrt(instance_count)
	reference_label.text = reference_label.text % "%d x %d" % [per_side, per_side]


func show_wireframes(enabled: bool) -> void:
	for multimesh_instance: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", true, false):
		multimesh_instance.material_override = WireframeMaterial if enabled else null


func show_gloss(enabled: bool) -> void:
	RobotBodyMaterial.set_shader_parameter(&"gloss_enabled", enabled)
