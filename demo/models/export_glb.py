"""
- Run this instead of the export button under Collection properties > Exporters
- Blender's glTF exporter writes only instance transforms
- Adds Geometry Nodes instance attributes starting with _ to EXT_mesh_gpu_instancing, like _COLOR_0
- Exports every collection that has a glTF exporter, with the path and settings saved there
"""

import json
import struct
from array import array
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import bpy

GLB_MAGIC = b"glTF"
GLB_VERSION = 2
GLB_HEADER_SIZE = 12
GLB_CHUNK_HEADER_SIZE = 8
FLOAT_COMPONENT_TYPE = 5126
INSTANCING_EXTENSION = "EXT_mesh_gpu_instancing"

type Gltf = dict[str, Any]


@dataclass(frozen=True)
class AttributeLayout:
	field: str
	component_count: int
	accessor_type: str


@dataclass(frozen=True)
class InstanceAttribute:
	values: array[float]
	layout: AttributeLayout

	@property
	def instance_count(self) -> int:
		return len(self.values) // self.layout.component_count


type AttributesByObject = dict[str, dict[str, InstanceAttribute]]

ATTRIBUTE_LAYOUTS: dict[str, AttributeLayout] = {
	'FLOAT': AttributeLayout("value", 1, "SCALAR"),
	'FLOAT2': AttributeLayout("vector", 2, "VEC2"),
	'FLOAT_VECTOR': AttributeLayout("vector", 3, "VEC3"),
	'FLOAT_COLOR': AttributeLayout("color", 4, "VEC4"),
	'BYTE_COLOR': AttributeLayout("color", 4, "VEC4"),
}


def is_gltf_exporter(exporter: bpy.types.CollectionExport) -> bool:
	return exporter.export_properties.bl_rna.identifier == "EXPORT_SCENE_OT_gltf"


def export_collection(collection: bpy.types.Collection, exporter: bpy.types.CollectionExport) -> Path:
	path = Path(bpy.path.abspath(exporter.filepath)).with_suffix(".glb")
	properties = exporter.export_properties
	saved_settings = {
		name: getattr(properties, name)
		for name in properties.bl_rna.properties.keys()
		if name != "rna_type" and properties.is_property_set(name)
	}

	bpy.ops.export_scene.gltf(**{"export_vertex_color": 'ACTIVE'} | saved_settings | {
		"filepath": str(path),
		"collection": collection.name,
		"export_format": 'GLB',
	})

	return path


def read_instance_attributes(depsgraph: bpy.types.Depsgraph, problems: list[str]) -> AttributesByObject:
	attributes_by_object: AttributesByObject = {}

	for obj in depsgraph.objects:
		has_geometry_nodes = any(modifier.type == 'NODES' for modifier in obj.modifiers)

		if not has_geometry_nodes:
			continue

		geometry = obj.evaluated_geometry()
		instances = geometry.instances_pointcloud()

		if instances is None:
			continue

		for attribute in instances.attributes:
			if not attribute.name.startswith("_"):
				continue

			layout = ATTRIBUTE_LAYOUTS.get(attribute.data_type)

			if layout is None:
				problems.append(f"{obj.name} {attribute.name}: unsupported type {attribute.data_type}")
				continue

			values = array('f', [0.0]) * (len(attribute.data) * layout.component_count)
			attribute.data.foreach_get(layout.field, values)
			attributes_by_object.setdefault(obj.name, {})[attribute.name] = InstanceAttribute(values, layout)

	return attributes_by_object


def read_glb(path: Path) -> tuple[Gltf, bytearray]:
	data = path.read_bytes()
	json_start = GLB_HEADER_SIZE + GLB_CHUNK_HEADER_SIZE
	json_length: int = struct.unpack_from("<I", data, GLB_HEADER_SIZE)[0]
	binary_header = json_start + json_length
	binary_start = binary_header + GLB_CHUNK_HEADER_SIZE

	return json.loads(data[json_start:binary_header]), bytearray(data[binary_start:])


def write_glb(path: Path, gltf: Gltf, binary: bytearray) -> None:
	binary.extend(bytes(-len(binary) % 4))
	gltf["buffers"][0]["byteLength"] = len(binary)

	json_bytes = json.dumps(gltf, separators=(",", ":")).encode()
	json_bytes += b" " * (-len(json_bytes) % 4)
	total_length = GLB_HEADER_SIZE + 2 * GLB_CHUNK_HEADER_SIZE + len(json_bytes) + len(binary)

	with path.open("wb") as glb:
		glb.write(struct.pack("<4sII", GLB_MAGIC, GLB_VERSION, total_length))
		glb.write(struct.pack("<I4s", len(json_bytes), b"JSON") + json_bytes)
		glb.write(struct.pack("<I4s", len(binary), b"BIN\0") + binary)


def add_accessor(gltf: Gltf, binary: bytearray, attribute: InstanceAttribute) -> int:
	binary.extend(bytes(-len(binary) % 4))
	byte_length = len(attribute.values) * attribute.values.itemsize
	gltf.setdefault("bufferViews", []).append({"buffer": 0, "byteOffset": len(binary), "byteLength": byte_length})
	binary.extend(attribute.values.tobytes())

	gltf["accessors"].append({
		"bufferView": len(gltf["bufferViews"]) - 1,
		"componentType": FLOAT_COMPONENT_TYPE,
		"count": attribute.instance_count,
		"type": attribute.layout.accessor_type,
	})

	return len(gltf["accessors"]) - 1


def append_attributes(path: Path, attributes_by_object: AttributesByObject, problems: list[str]) -> int:
	gltf, binary = read_glb(path)
	written = 0

	for node in gltf["nodes"]:
		instancing: dict[str, Any] | None = node.get("extensions", {}).get(INSTANCING_EXTENSION)

		if instancing is None:
			continue

		node_name: str = node["name"]
		object_name = node_name if node_name in attributes_by_object else node_name.rsplit(".", 1)[0]
		instance_count: int = gltf["accessors"][instancing["attributes"]["TRANSLATION"]]["count"]

		for attribute_name, attribute in attributes_by_object.get(object_name, {}).items():
			if attribute.instance_count != instance_count:
				problems.append(f"{node_name} {attribute_name}: count doesn't match {instance_count} instances")
				continue

			instancing["attributes"][attribute_name] = add_accessor(gltf, binary, attribute)
			written += 1

	if written:
		write_glb(path, gltf, binary)

	return written


class EXPORT_SCENE_OT_gltf_instance_attributes(bpy.types.Operator):
	bl_idname = "export_scene.gltf_instance_attributes"
	bl_label = "Export glTF with Instance Attributes"

	def execute(self, context: bpy.types.Context) -> set[str]:
		if not bpy.data.filepath:
			self.report({'ERROR'}, "Save the .blend first - export paths are relative to it")
			return {'CANCELLED'}

		problems: list[str] = []
		paths: list[Path] = []

		for collection in context.scene.collection.children_recursive:
			for exporter in filter(is_gltf_exporter, collection.exporters):
				if not exporter.filepath:
					problems.append(f"{collection.name}: exporter has no file path")
					continue

				paths.append(export_collection(collection, exporter))

		attributes_by_object = read_instance_attributes(context.evaluated_depsgraph_get(), problems)
		written = sum(append_attributes(path, attributes_by_object, problems) for path in paths)

		for problem in problems:
			self.report({'WARNING'}, f"Skipped {problem}")

		if not paths:
			self.report({'ERROR'}, "Nothing exported - add a glTF exporter under Collection properties > Exporters")
			return {'CANCELLED'}

		file_names = ", ".join(path.name for path in paths)

		if attributes_by_object and not written:
			found_on = ", ".join(sorted(attributes_by_object))
			self.report({'ERROR'}, f"Exported {file_names} without the instance attributes found on {found_on}")
			return {'CANCELLED'}

		self.report({'INFO'}, f"Exported {file_names} with {written} instance attributes")
		return {'FINISHED'}


registered = getattr(bpy.types, EXPORT_SCENE_OT_gltf_instance_attributes.__name__, None)

if registered:
	bpy.utils.unregister_class(registered)

bpy.utils.register_class(EXPORT_SCENE_OT_gltf_instance_attributes)
bpy.ops.export_scene.gltf_instance_attributes()
