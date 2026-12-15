# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

class_name CameraRig
extends Node3D

@export_range(0.1, 30.0, 0.1, "or_greater") var smoothing := 12.0

@export_group("Auto Rotation")
@export var is_paused := false
@export_range(-180.0, 180.0, 0.1, "radians_as_degrees", "suffix:°/s") var rotation_speed := deg_to_rad(20.0)
@export_range(0.0, 5.0, 0.01, "or_greater") var return_speed := 0.7

@export_group("Drag")
@export_range(0.001, 0.05, 0.001, "or_greater", "suffix:rad/px") var sensitivity := 0.01
@export_range(-90.0, 90.0, 0.1, "radians_as_degrees") var min_pitch := deg_to_rad(-60.0)
@export_range(-90.0, 90.0, 0.1, "radians_as_degrees") var max_pitch := deg_to_rad(20.0)

@export_group("Zoom")
@export_range(0.5, 0.99, 0.01) var zoom_step := 0.9
@export_range(0.0, 1.0, 0.01, "suffix:×") var min_zoom := 0.0
@export_range(1.0, 20.0, 0.1, "or_greater", "suffix:×") var max_zoom := 10.0

@onready var camera: Camera3D = $Arm/Camera3D
@onready var camera_distance: float = camera.position.z

var is_dragging := false
var yaw := 0.0
var pitch := 0.0
var target_yaw := 0.0
var target_pitch := 0.0
var zoom := 1.0
var target_zoom := 1.0


func _process(delta: float) -> void:
	var weight := 1.0 - exp(-smoothing * delta)

	if not is_dragging and not is_paused:
		target_yaw += rotation_speed * delta
		target_pitch = lerpf(target_pitch, 0.0, 1.0 - exp(-return_speed * delta))

	yaw = lerpf(yaw, target_yaw, weight)
	pitch = lerpf(pitch, target_pitch, weight)
	zoom = lerpf(zoom, target_zoom, weight)

	rotation = Vector3(pitch, yaw, 0.0)
	camera.position.z = camera_distance * zoom


func reset_zoom() -> void:
	target_zoom = 1.0


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion

	if button:
		match button.button_index:
			MOUSE_BUTTON_LEFT:
				is_dragging = button.pressed
			MOUSE_BUTTON_WHEEL_UP when button.pressed:
				target_zoom = maxf(target_zoom * zoom_step, min_zoom)
			MOUSE_BUTTON_WHEEL_DOWN when button.pressed:
				target_zoom = minf(target_zoom / zoom_step, max_zoom)

	elif motion and is_dragging:
		target_yaw -= motion.relative.x * sensitivity
		target_pitch = clampf(target_pitch - motion.relative.y * sensitivity, min_pitch, max_pitch)
