# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

class_name InstanceDebug
extends Node3D

const EMPTY = "-"

@onready var label: Label3D = %Label3D
@onready var text_template: String = label.text


func show_instance(multimesh_instance: MultiMeshInstance3D, index: int) -> void:
	var multimesh := multimesh_instance.multimesh
	var instance_basis := multimesh.get_instance_transform(index).basis
	var color := format_color(multimesh.get_instance_color(index)) if multimesh.use_colors else EMPTY
	var euler_degrees := instance_basis.get_euler() * (180.0 / PI)
	var attributes: Dictionary = multimesh_instance.get_meta(&"instance_attributes", {})

	label.text = text_template % [
		index, color, "%.0v" % euler_degrees, "%.2v" % instance_basis.get_scale()
	]

	for attribute_name: String in attributes:
		var values: PackedFloat32Array = attributes[attribute_name]
		var vectors := values.to_byte_array().to_vector4_array()

		label.text += "\n%s: %.2v" % [attribute_name.trim_prefix("_"), vectors[index]]


func format_color(color: Color) -> String:
	return "%.2v" % Vector4(color.r, color.g, color.b, color.a)
