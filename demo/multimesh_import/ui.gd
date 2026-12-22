# SPDX-FileCopyrightText: © 2026 1hue
# SPDX-License-Identifier: MIT

extends CanvasLayer

signal previous_pressed
signal next_pressed
signal play_toggled(toggled_on: bool)
signal debug_toggled(toggled_on: bool)
signal wireframe_toggled(toggled_on: bool)
signal gloss_toggled(toggled_on: bool)

@onready var render_info: Label = %RenderInfo
@onready var render_info_template: String = %RenderInfo.text

@export var play_icon: Texture2D
@export var pause_icon: Texture2D

@onready var button_prev: Button = %ButtonPrev
@onready var button_next: Button = %ButtonNext
@onready var button_play: Button = %ButtonPlay
@onready var button_debug: Button = %ButtonDebug
@onready var button_wireframe: Button = %ButtonWireframe
@onready var button_gloss: Button = %ButtonGloss


func _ready() -> void:
	button_prev.pressed.connect(previous_pressed.emit)
	button_next.pressed.connect(next_pressed.emit)
	button_play.toggled.connect(play_toggled.emit)
	button_play.toggled.connect(show_playing)
	button_debug.toggled.connect(debug_toggled.emit)
	button_wireframe.toggled.connect(wireframe_toggled.emit)
	button_gloss.toggled.connect(gloss_toggled.emit)


func _process(_delta: float) -> void:
	var viewport := get_viewport()
	var info_type := Viewport.RENDER_INFO_TYPE_VISIBLE
	var objects := viewport.get_render_info(info_type, Viewport.RENDER_INFO_OBJECTS_IN_FRAME)
	var primitives := viewport.get_render_info(info_type, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	var draw_calls := viewport.get_render_info(info_type, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)

	render_info.text = render_info_template % [objects, primitives, draw_calls]


func show_playing(is_playing: bool) -> void:
	var action := "Pause" if is_playing else "Play"

	button_play.icon = pause_icon if is_playing else play_icon
	button_play.tooltip_text = action
	button_play.accessibility_name = action
