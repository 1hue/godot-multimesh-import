# SPDX-FileCopyrightText: © 2026 1hue
# SPDX-License-Identifier: MIT

@tool
class_name GPUInstancingGLTFExtension
extends GLTFDocumentExtension

const EXTENSION_NAME = "EXT_mesh_gpu_instancing"

const COMPONENT_COUNTS: Dictionary[GLTFAccessor.GLTFAccessorType, int] = {
	GLTFAccessor.TYPE_SCALAR: 1,
	GLTFAccessor.TYPE_VEC2: 2,
	GLTFAccessor.TYPE_VEC3: 3,
	GLTFAccessor.TYPE_VEC4: 4,
}

static var detected_attribute_names := PackedStringArray()


func _get_supported_extensions() -> PackedStringArray:
	return [EXTENSION_NAME]


func _import_preflight(state: GLTFState, extensions: PackedStringArray) -> Error:
	detected_attribute_names.clear()

	return OK


func _parse_node_extensions(state: GLTFState, gltf_node: GLTFNode, extensions: Dictionary) -> Error:
	if extensions.has(EXTENSION_NAME):
		gltf_node.set_additional_data(EXTENSION_NAME, extensions[EXTENSION_NAME])

	return OK


func _generate_scene_node(state: GLTFState, gltf_node: GLTFNode, scene_parent: Node) -> Node3D:
	if not gltf_node.get_additional_data(EXTENSION_NAME):
		return null

	var accessors := find_float_accessors(state, gltf_node)

	if not accessors:
		return null

	var importer_mesh: ImporterMesh = state.get_meshes()[gltf_node.mesh].mesh
	var multimesh_instance := MultiMeshInstance3D.new()
	multimesh_instance.multimesh = create_multimesh(state, accessors, importer_mesh)
	multimesh_instance.set_meta(&"importer_mesh", importer_mesh)

	var instance_attributes := read_custom_attributes(state, accessors)

	if instance_attributes:
		multimesh_instance.set_meta(&"instance_attributes", instance_attributes)

	return multimesh_instance


func find_float_accessors(state: GLTFState, gltf_node: GLTFNode) -> Dictionary[String, GLTFAccessor]:
	var instancing: Dictionary = gltf_node.get_additional_data(EXTENSION_NAME)
	var accessor_indices: Dictionary[String, int] = {}
	accessor_indices.assign(instancing["attributes"]) # Cast misleading floats from JSON

	var accessors: Dictionary[String, GLTFAccessor] = {}

	for attribute_name in accessor_indices:
		var accessor: GLTFAccessor = state.get_accessors()[accessor_indices[attribute_name]]

		if accessor.component_type != GLTFAccessor.COMPONENT_TYPE_SINGLE_FLOAT:
			push_warning("%s skipping non-float %s on %s" % [EXTENSION_NAME, attribute_name, gltf_node.resource_name])
			continue

		accessors[attribute_name] = accessor

	return accessors


func create_multimesh(state: GLTFState, accessors: Dictionary[String, GLTFAccessor], importer_mesh: ImporterMesh) -> MultiMesh:
	var translations := read_bytes(state, accessors.get("TRANSLATION")).to_vector3_array()
	var rotations := read_bytes(state, accessors.get("ROTATION")).to_vector4_array()
	var scales := read_bytes(state, accessors.get("SCALE")).to_vector3_array()

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = importer_mesh.duplicate().get_mesh()
	multimesh.instance_count = accessors.values()[0].count

	for instance in multimesh.instance_count:
		var translation := translations[instance] if translations else Vector3.ZERO
		var scale := scales[instance] if scales else Vector3.ONE
		var rotation := Quaternion.IDENTITY

		if rotations:
			var components := rotations[instance]
			rotation = Quaternion(components.x, components.y, components.z, components.w)

		multimesh.set_instance_transform(instance, Transform3D(Basis(rotation).scaled_local(scale), translation))

	return multimesh


func read_custom_attributes(state: GLTFState, accessors: Dictionary[String, GLTFAccessor]) -> Dictionary[String, PackedFloat32Array]:
	var instance_attributes: Dictionary[String, PackedFloat32Array] = {}

	for attribute_name in accessors:
		if not attribute_name.begins_with("_"):
			continue

		instance_attributes[attribute_name] = read_bytes(state, accessors[attribute_name]).to_float32_array()

		if attribute_name not in detected_attribute_names:
			detected_attribute_names.append(attribute_name)

	return instance_attributes


func read_bytes(state: GLTFState, accessor: GLTFAccessor) -> PackedByteArray:
	if not accessor:
		return PackedByteArray()

	var buffer_view: GLTFBufferView = state.get_buffer_views()[accessor.buffer_view]
	var buffer: PackedByteArray = state.get_buffers()[buffer_view.buffer]
	var start := buffer_view.byte_offset + accessor.byte_offset
	var float_count := accessor.count * COMPONENT_COUNTS[accessor.accessor_type]

	return buffer.slice(start, start + float_count * 4)


func _import_post(state: GLTFState, root: Node) -> Error:
	for multimesh_instance: MultiMeshInstance3D in root.find_children("*", "MultiMeshInstance3D", true, false):
		var parent := multimesh_instance.get_parent() as ImporterMeshInstance3D

		if not parent or parent == root or parent.get_child_count() != 1:
			continue

		if not is_same_mesh(parent.mesh, multimesh_instance.get_meta(&"importer_mesh")):
			continue

		multimesh_instance.owner = null
		parent.remove_child(multimesh_instance)
		multimesh_instance.transform = parent.transform * multimesh_instance.transform
		multimesh_instance.name = parent.name

		parent.replace_by(multimesh_instance)
		parent.free()

	share_regular_meshes(root)

	return OK


func share_regular_meshes(root: Node) -> void:
	var regular_meshes := root.find_children("*", "ImporterMeshInstance3D", true, false).map(
			func(mesh_instance: ImporterMeshInstance3D): return mesh_instance.mesh)

	for multimesh_instance: MultiMeshInstance3D in root.find_children("*", "MultiMeshInstance3D", true, false):
		var importer_mesh: ImporterMesh = multimesh_instance.get_meta(&"importer_mesh")

		for regular_mesh: ImporterMesh in regular_meshes:
			if is_same_mesh(regular_mesh, importer_mesh):
				multimesh_instance.set_meta(&"importer_mesh", regular_mesh)
				break


func is_same_mesh(mesh: ImporterMesh, other_mesh: ImporterMesh) -> bool:
	if mesh.get_surface_count() != other_mesh.get_surface_count():
		return false

	for surface in mesh.get_surface_count():
		var is_same_geometry := mesh.get_surface_arrays(surface) == other_mesh.get_surface_arrays(surface)
		var is_same_material := mesh.get_surface_material(surface) == other_mesh.get_surface_material(surface)

		if not is_same_geometry or not is_same_material:
			return false

	return true
