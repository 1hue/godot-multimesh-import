# SPDX-FileCopyrightText: © 2026 1hue
# SPDX-License-Identifier: MIT

@tool
extends EditorPlugin

var gltf_extension := GPUInstancingGLTFExtension.new()
var import_plugin := MultiMeshImportPlugin.new()


func _enter_tree() -> void:
	GLTFDocument.register_gltf_document_extension(gltf_extension)
	add_scene_post_import_plugin(import_plugin)


func _exit_tree() -> void:
	GLTFDocument.unregister_gltf_document_extension(gltf_extension)
	remove_scene_post_import_plugin(import_plugin)
