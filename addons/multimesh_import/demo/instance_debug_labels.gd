# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

extends Node3D

const InstanceDebug = preload("res://addons/multimesh_import/demo/instance_debug.gd")
const LABEL_SCENE: PackedScene = preload("res://addons/multimesh_import/demo/instance_debug.tscn")


func _ready() -> void:
	var multimesh_instances := get_parent().find_children("*", "MultiMeshInstance3D", true, false)

	for multimesh_instance: MultiMeshInstance3D in multimesh_instances:
		add_labels(multimesh_instance)


func add_labels(multimesh_instance: MultiMeshInstance3D) -> void:
	var multimesh := multimesh_instance.multimesh

	for index in multimesh.instance_count:
		var label: InstanceDebug = LABEL_SCENE.instantiate()
		add_child(label, true)

		label.global_position = multimesh_instance.global_transform * multimesh.get_instance_transform(index).origin
		label.show_instance(multimesh_instance, index)
