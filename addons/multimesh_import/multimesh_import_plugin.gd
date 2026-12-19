# SPDX-FileCopyrightText: © 2026 1hue
# SPDX-License-Identifier: MIT

@tool
class_name MultiMeshImportPlugin
extends EditorScenePostImportPlugin

enum BodyType { STATIC, RIGID, AREA }
enum ShapeType { SINGLE_CONVEX, TRIMESH, BOX, SPHERE, CYLINDER, CAPSULE, AUTOMATIC }

const PRIMITIVE_SHAPE_TYPES: Array[ShapeType] = [ShapeType.BOX, ShapeType.SPHERE, ShapeType.CYLINDER, ShapeType.CAPSULE]
const DISTANCE_HINT = "0.0,4096.0,0.01,or_greater,suffix:m"
const UPDATE_ON_CHANGE = PROPERTY_USAGE_DEFAULT | PROPERTY_USAGE_UPDATE_ALL_IF_MODIFIED
const LOD_NORMAL_MERGE_ANGLE = 20.0
const DEFAULT_COLOR_ATTR = "_COLOR_0"
const DEFAULT_CUSTOM_DATA_ATTR = "_CUSTOM_0"
const SCENE_EXTENSIONS: PackedStringArray = ["glb", "gltf"]


func _get_import_options(path: String) -> void:
	if not uses_gpu_instancing(path):
		return

	add_import_option(&"multimesh/deduplicate_meshes", true)


func uses_gpu_instancing(path: String) -> bool:
	match path.get_extension().to_lower():
		"gltf":
			return GPUInstancingGLTFExtension.EXTENSION_NAME in FileAccess.get_file_as_string(path)

		"glb":
			var file := FileAccess.open(path, FileAccess.READ)

			if not file:
				push_warning("Can't read %s: %s" % [path, error_string(FileAccess.get_open_error())])
				return false

			file.seek(12) # Skip GLB header
			var json_length := file.get_32() # First glb chunk is always JSON
			file.seek(20) # Skip chunk type definition (JSON or BIN)

			return GPUInstancingGLTFExtension.EXTENSION_NAME in file.get_buffer(json_length).get_string_from_utf8()

	return false


func _get_internal_import_options(category: int) -> void:
	if category != INTERNAL_IMPORT_CATEGORY_NODE:
		return

	add_import_option_advanced(TYPE_INT, "mesh_instance/layers", 1, PROPERTY_HINT_LAYERS_3D_RENDER)
	add_import_option_advanced(TYPE_FLOAT, "mesh_instance/visibility_range_begin", 0.0, PROPERTY_HINT_RANGE, DISTANCE_HINT)
	add_import_option_advanced(TYPE_FLOAT, "mesh_instance/visibility_range_begin_margin", 0.0, PROPERTY_HINT_RANGE, DISTANCE_HINT)
	add_import_option_advanced(TYPE_FLOAT, "mesh_instance/visibility_range_end", 0.0, PROPERTY_HINT_RANGE, DISTANCE_HINT)
	add_import_option_advanced(TYPE_FLOAT, "mesh_instance/visibility_range_end_margin", 0.0, PROPERTY_HINT_RANGE, DISTANCE_HINT)
	add_import_option_advanced(TYPE_INT, "mesh_instance/visibility_range_fade_mode", GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED, PROPERTY_HINT_ENUM, "Disabled,Self,Dependencies")
	add_import_option_advanced(TYPE_INT, "mesh_instance/cast_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_ON, PROPERTY_HINT_ENUM, "Off,On,Double-Sided,Shadows Only")

	var attr_names := GPUInstancingGLTFExtension.detected_attribute_names
	var attr_hint := PROPERTY_HINT_ENUM_SUGGESTION if attr_names else PROPERTY_HINT_PLACEHOLDER_TEXT
	var color_attr := DEFAULT_COLOR_ATTR if DEFAULT_COLOR_ATTR in attr_names else ""
	var custom_data_attr := DEFAULT_CUSTOM_DATA_ATTR if DEFAULT_CUSTOM_DATA_ATTR in attr_names else ""

	add_import_option_advanced(TYPE_OBJECT, "multimesh_instance/mesh_override", null, PROPERTY_HINT_RESOURCE_TYPE, "Mesh")
	add_import_option_advanced(TYPE_INT, "multimesh_instance/physics_interpolation_quality", MultiMesh.INTERP_QUALITY_FAST, PROPERTY_HINT_ENUM, "Fast,High")
	add_import_option_advanced(TYPE_STRING, "multimesh_instance/color_attribute", color_attr, attr_hint, ",".join(attr_names) if attr_names else DEFAULT_COLOR_ATTR)
	add_import_option_advanced(TYPE_STRING, "multimesh_instance/custom_data_attribute", custom_data_attr, attr_hint, ",".join(attr_names) if attr_names else DEFAULT_CUSTOM_DATA_ATTR)

	add_import_option_advanced(TYPE_BOOL, "generate/physics", false, PROPERTY_HINT_NONE, "", UPDATE_ON_CHANGE)
	add_import_option_advanced(TYPE_BOOL, "physics/per_instance", false)
	add_import_option_advanced(TYPE_INT, "physics/body_type", BodyType.STATIC, PROPERTY_HINT_ENUM, "StaticBody3D,RigidBody3D,Area3D")
	add_import_option_advanced(TYPE_INT, "physics/shape_type", ShapeType.AUTOMATIC, PROPERTY_HINT_ENUM, "Single Convex,Trimesh,Box,Sphere,Cylinder,Capsule,Automatic", UPDATE_ON_CHANGE)
	add_import_option_advanced(TYPE_OBJECT, "physics/physics_material_override", null, PROPERTY_HINT_RESOURCE_TYPE, "PhysicsMaterial")
	add_import_option_advanced(TYPE_INT, "physics/layer", 1, PROPERTY_HINT_LAYERS_3D_PHYSICS)
	add_import_option_advanced(TYPE_INT, "physics/mask", 1, PROPERTY_HINT_LAYERS_3D_PHYSICS)

	add_import_option_advanced(TYPE_VECTOR3, "primitive/size", Vector3(2.0, 2.0, 2.0), PROPERTY_HINT_NONE, "suffix:m")
	add_import_option_advanced(TYPE_FLOAT, "primitive/height", 1.0, PROPERTY_HINT_NONE, "suffix:m")
	add_import_option_advanced(TYPE_FLOAT, "primitive/radius", 1.0, PROPERTY_HINT_NONE, "suffix:m")
	add_import_option_advanced(TYPE_VECTOR3, "primitive/position", Vector3.ZERO, PROPERTY_HINT_NONE, "suffix:m")
	add_import_option_advanced(TYPE_VECTOR3, "primitive/rotation", Vector3.ZERO, PROPERTY_HINT_NONE, "suffix:°")


func _get_internal_option_visibility(category: int, for_animation: bool, option: String) -> Variant:
	if category != INTERNAL_IMPORT_CATEGORY_NODE:
		return null

	if option.begins_with("physics/"):
		return get_option_value(&"generate/physics")

	if not option.begins_with("primitive/"):
		return null

	if not get_option_value(&"generate/physics"):
		return false

	var shape_type: ShapeType = get_option_value(&"physics/shape_type")

	match option:
		"primitive/size":
			return shape_type == ShapeType.BOX
		"primitive/height":
			return shape_type in [ShapeType.CYLINDER, ShapeType.CAPSULE]
		"primitive/radius":
			return shape_type in [ShapeType.SPHERE, ShapeType.CYLINDER, ShapeType.CAPSULE]

	return shape_type in PRIMITIVE_SHAPE_TYPES


func _internal_process(category: int, base_node: Node, node: Node, resource: Resource) -> void:
	if category != INTERNAL_IMPORT_CATEGORY_NODE or node is not MultiMeshInstance3D:
		return

	var multimesh_instance: MultiMeshInstance3D = node

	multimesh_instance.layers = get_option_value(&"mesh_instance/layers")
	multimesh_instance.visibility_range_begin = get_option_value(&"mesh_instance/visibility_range_begin")
	multimesh_instance.visibility_range_begin_margin = get_option_value(&"mesh_instance/visibility_range_begin_margin")
	multimesh_instance.visibility_range_end = get_option_value(&"mesh_instance/visibility_range_end")
	multimesh_instance.visibility_range_end_margin = get_option_value(&"mesh_instance/visibility_range_end_margin")
	multimesh_instance.visibility_range_fade_mode = get_option_value(&"mesh_instance/visibility_range_fade_mode")
	multimesh_instance.cast_shadow = get_option_value(&"mesh_instance/cast_shadow")
	multimesh_instance.multimesh.physics_interpolation_quality = get_option_value(&"multimesh_instance/physics_interpolation_quality")

	var mesh_override: Mesh = get_option_value(&"multimesh_instance/mesh_override")

	if mesh_override:
		multimesh_instance.multimesh.mesh = mesh_override
		multimesh_instance.remove_meta(&"importer_mesh")

	var attributes: Dictionary = multimesh_instance.get_meta(&"instance_attributes", {})
	var colors := find_attribute(attributes, get_option_value(&"multimesh_instance/color_attribute"), multimesh_instance)
	var custom_data := find_attribute(attributes, get_option_value(&"multimesh_instance/custom_data_attribute"), multimesh_instance)

	if colors or custom_data:
		fill_instance_data(multimesh_instance.multimesh, colors, custom_data)

	if get_option_value(&"generate/physics"):
		add_collision(multimesh_instance, base_node)


func _pre_process(scene: Node) -> void:
	for multimesh_instance: MultiMeshInstance3D in scene.find_children("*", "MultiMeshInstance3D", true, false):
		if not multimesh_instance.has_meta(&"shared_mesh"):
			continue

		var shared_mesh: ImporterMesh = multimesh_instance.get_meta(&"shared_mesh")
		multimesh_instance.remove_meta(&"shared_mesh")

		if get_option_value(&"multimesh/deduplicate_meshes"):
			multimesh_instance.set_meta(&"importer_mesh", shared_mesh)

	if not get_option_value(&"meshes/generate_lods"):
		return

	var meshes_with_lods := scene.find_children("*", "ImporterMeshInstance3D", true, false).map(
			func(mesh_instance: ImporterMeshInstance3D): return mesh_instance.mesh)

	for multimesh_instance: MultiMeshInstance3D in scene.find_children("*", "MultiMeshInstance3D", true, false):
		var importer_mesh: ImporterMesh = multimesh_instance.get_meta(&"importer_mesh")

		if importer_mesh in meshes_with_lods:
			continue

		importer_mesh.generate_lods(LOD_NORMAL_MERGE_ANGLE, 0.0, [])
		meshes_with_lods.append(importer_mesh)


func _post_process(scene: Node) -> void:
	clear_cached_multimeshes(scene)

	for multimesh_instance: MultiMeshInstance3D in scene.find_children("*", "MultiMeshInstance3D", true, false):
		if not multimesh_instance.has_meta(&"importer_mesh"):
			continue

		var importer_mesh: ImporterMesh = multimesh_instance.get_meta(&"importer_mesh")
		var mesh := importer_mesh.get_mesh()

		if importer_mesh.has_meta(&"extras"):
			mesh.set_meta(&"extras", importer_mesh.get_meta(&"extras"))

		multimesh_instance.multimesh.mesh = mesh
		multimesh_instance.remove_meta(&"importer_mesh")


# NOTE: Workaround for "Instance count must be 0" errors when reimporting and an open scene has those multimeshes
# Editor reloads stale MultiMeshes. Remove once MultiMesh resets its own state (engine fix).
func clear_cached_multimeshes(scene: Node) -> void:
	var stem := GPUInstancingGLTFExtension.last_imported_stem
	GPUInstancingGLTFExtension.last_imported_stem = ""

	var is_this_import := not stem.is_empty() and scene.name == stem.get_file()

	if not Engine.is_editor_hint() or not is_this_import:
		return

	for extension in SCENE_EXTENSIONS:
		var source_path := "%s.%s" % [stem, extension]

		if not ResourceLoader.has_cached(source_path):
			continue

		var cached_scene := ResourceLoader.get_cached_ref(source_path) as PackedScene

		if not cached_scene:
			continue

		var state := cached_scene.get_state()

		for node in state.get_node_count():
			for property in state.get_node_property_count(node):
				var value: Variant = state.get_node_property_value(node, property)

				if value is MultiMesh:
					value.instance_count = 0


func find_attribute(attributes: Dictionary, attr_name: String, multimesh_instance: MultiMeshInstance3D) -> PackedFloat32Array:
	var is_chosen := attr_name not in ["", DEFAULT_COLOR_ATTR, DEFAULT_CUSTOM_DATA_ATTR]

	if is_chosen and not attributes.has(attr_name):
		push_warning("No instance attribute %s on %s" % [attr_name, multimesh_instance.name])

	return attributes.get(attr_name, PackedFloat32Array())


func fill_instance_data(multimesh: MultiMesh, colors: PackedFloat32Array, custom_data: PackedFloat32Array) -> void:
	var instance_count := multimesh.instance_count
	var transforms: Array[Transform3D] = []

	for instance in instance_count:
		transforms.append(multimesh.get_instance_transform(instance))

	multimesh.instance_count = 0
	multimesh.use_colors = not colors.is_empty()
	multimesh.use_custom_data = not custom_data.is_empty()
	multimesh.instance_count = instance_count

	for instance in instance_count:
		multimesh.set_instance_transform(instance, transforms[instance])

		if colors:
			multimesh.set_instance_color(instance, to_color(colors, instance, instance_count, Color.WHITE))

		if custom_data:
			multimesh.set_instance_custom_data(instance, to_color(custom_data, instance, instance_count, Color(0, 0, 0, 0)))


func to_color(values: PackedFloat32Array, instance: int, instance_count: int, color: Color) -> Color:
	var component_count := values.size() / instance_count

	for component in component_count:
		color[component] = values[instance * component_count + component]

	return color


func add_collision(multimesh_instance: MultiMeshInstance3D, base_node: Node) -> void:
	var body_type: BodyType = get_option_value(&"physics/body_type")
	var shape_type: ShapeType = get_option_value(&"physics/shape_type")

	if shape_type == ShapeType.AUTOMATIC:
		shape_type = ShapeType.SINGLE_CONVEX if body_type == BodyType.RIGID else ShapeType.TRIMESH

	var multimesh := multimesh_instance.multimesh
	var shape := create_shape(shape_type, multimesh.mesh)
	var shape_transform := Transform3D.IDENTITY

	if shape_type in PRIMITIVE_SHAPE_TYPES:
		var rotation: Vector3 = get_option_value(&"primitive/rotation")
		shape_transform = Transform3D(Basis.from_euler(rotation * PI / 180.0), get_option_value(&"primitive/position"))

	if get_option_value(&"physics/per_instance"):
		for instance in multimesh.instance_count:
			var instance_transform := multimesh.get_instance_transform(instance)
			var instance_scale := Transform3D(Basis.from_scale(instance_transform.basis.get_scale()))

			var body := create_body(body_type)
			body.transform = instance_transform.orthonormalized()
			multimesh_instance.add_child(body, true)
			body.owner = base_node
			add_collision_shape(body, shape, instance_scale * shape_transform, base_node)

		return

	var body := create_body(body_type)

	if body is RigidBody3D:
		wrap_in_body(multimesh_instance, body, base_node)
	else:
		multimesh_instance.add_child(body, true)
		body.owner = base_node

	for instance in multimesh.instance_count:
		add_collision_shape(body, shape, multimesh.get_instance_transform(instance) * shape_transform, base_node)


func create_body(body_type: BodyType) -> CollisionObject3D:
	var material: PhysicsMaterial = get_option_value(&"physics/physics_material_override")
	var body: CollisionObject3D

	match body_type:
		BodyType.RIGID:
			var rigid_body := RigidBody3D.new()
			rigid_body.physics_material_override = material
			body = rigid_body

		BodyType.AREA:
			body = Area3D.new()

		_:
			var static_body := StaticBody3D.new()
			static_body.physics_material_override = material
			body = static_body

	body.collision_layer = get_option_value(&"physics/layer")
	body.collision_mask = get_option_value(&"physics/mask")

	return body


func wrap_in_body(multimesh_instance: MultiMeshInstance3D, body: CollisionObject3D, base_node: Node) -> void:
	body.name = multimesh_instance.name
	multimesh_instance.replace_by(body)
	body.transform = multimesh_instance.transform
	body.owner = base_node

	multimesh_instance.transform = Transform3D.IDENTITY
	multimesh_instance.owner = null
	body.add_child(multimesh_instance, true)
	multimesh_instance.owner = base_node


func add_collision_shape(body: CollisionObject3D, shape: Shape3D, transform: Transform3D, base_node: Node) -> void:
	var collision_shape := CollisionShape3D.new()
	collision_shape.shape = shape
	collision_shape.transform = transform
	body.add_child(collision_shape, true)
	collision_shape.owner = base_node


func create_shape(shape_type: ShapeType, mesh: Mesh) -> Shape3D:
	match shape_type:
		ShapeType.SINGLE_CONVEX:
			return mesh.create_convex_shape(true, false)

		ShapeType.BOX:
			var box := BoxShape3D.new()
			box.size = get_option_value(&"primitive/size")
			return box

		ShapeType.SPHERE:
			var sphere := SphereShape3D.new()
			sphere.radius = get_option_value(&"primitive/radius")
			return sphere

		ShapeType.CYLINDER:
			var cylinder := CylinderShape3D.new()
			cylinder.height = get_option_value(&"primitive/height")
			cylinder.radius = get_option_value(&"primitive/radius")
			return cylinder

		ShapeType.CAPSULE:
			var capsule := CapsuleShape3D.new()
			capsule.height = get_option_value(&"primitive/height")
			capsule.radius = get_option_value(&"primitive/radius")
			return capsule

	return mesh.create_trimesh_shape()
