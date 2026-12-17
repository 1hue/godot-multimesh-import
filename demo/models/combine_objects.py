"""
Join various parts into one combined mesh with preserved Shape Keys
"""

import bpy
from bpy.types import Collection, Object

SOURCE_COLLECTION = "Parts"
OUTPUT_COLLECTION = "Combined"
OUTPUT_OBJECT = "Robot"


def clear_collection(collection: Collection) -> None:
	for old_object in list(collection.all_objects):
		old_data = old_object.data
		bpy.data.objects.remove(old_object)

		if old_data and old_data.users == 0:
			bpy.data.batch_remove([old_data])


def has_shape_keys(source: Object) -> bool:
	return source.type == "MESH" and source.data.shape_keys is not None


def bake_modifiers(source: Object, collection: Collection) -> Object:
	visible_copy = source.copy()
	visible_copy.hide_viewport = False
	collection.objects.link(visible_copy)

	depsgraph = bpy.context.evaluated_depsgraph_get()
	evaluated_copy = visible_copy.evaluated_get(depsgraph)
	assert evaluated_copy.is_evaluated, f"Unhide the {collection.name} collection"

	mesh = bpy.data.meshes.new_from_object(evaluated_copy, preserve_all_data_layers=True, depsgraph=depsgraph)
	mesh.transform(visible_copy.matrix_world)
	bpy.data.objects.remove(visible_copy)

	part = bpy.data.objects.new(source.name, mesh)
	collection.objects.link(part)
	return part


def copy_with_shape_keys(source: Object, collection: Collection) -> Object:
	part = source.copy()
	part.data = source.data.copy()
	part.hide_viewport = False
	collection.objects.link(part)
	return part


def copy_modifiers(source: Object, target: Object) -> None:
	with bpy.context.temp_override(
		active_object=source, object=source, selected_objects=[target], selected_editable_objects=[target]
	):
		for modifier in source.modifiers:
			bpy.ops.object.modifier_copy_to_selected(modifier=modifier.name)


def combine(sources: list[Object], collection: Collection) -> None:
	parts = []
	for source in sources:
		make_part = copy_with_shape_keys if has_shape_keys(source) else bake_modifiers
		part = make_part(source, collection)
		parts.append(part)

		if not part.data.materials:
			part.data.materials.append(None)

	combined = bpy.data.objects.new(OUTPUT_OBJECT, bpy.data.meshes.new(OUTPUT_OBJECT.lower()))
	collection.objects.link(combined)
	bpy.context.view_layer.update()

	part_meshes = [part.data for part in parts]
	with bpy.context.temp_override(
		active_object=combined, object=combined, selected_editable_objects=[combined, *parts]
	):
		bpy.ops.object.join()

	bpy.data.batch_remove(part_meshes)

	materials = combined.data.materials
	used_slots = {polygon.material_index for polygon in combined.data.polygons}
	for slot in reversed(range(len(materials))):
		if slot not in used_slots:
			materials.pop(index=slot)

	uv_layers = combined.data.uv_layers
	if uv_layers:
		uv_layers.active_index = 0
		uv_layers[0].active_render = True

	for source in filter(has_shape_keys, sources):
		copy_modifiers(source, combined)


if bpy.context.mode != "OBJECT":
	bpy.ops.object.mode_set(mode="OBJECT")

output_collection = bpy.data.collections[OUTPUT_COLLECTION]
clear_collection(output_collection)
combine(list(bpy.data.collections[SOURCE_COLLECTION].all_objects), output_collection)
