# MultiMesh Import

[Demo](https://1hue.dev/demos/godot-multimesh-import)

The missing MultiMesh support for Godot's glTF importer. Seamless GPU Instancing.

Get `MultiMeshInstance3D` straight from a `.glb` file.

[`EXT_mesh_gpu_instancing`](https://github.com/KhronosGroup/glTF/blob/main/extensions/2.0/Vendor/EXT_mesh_gpu_instancing/README.md) support in Godot.

> [!NOTE]
>
> This addon was made to conform to glTF2.0 spec and align with vanilla Godot.

## What is this and why

3D models/assets often contain many repeating meshes. Tree leaves, grass, foliage, railings, streetlights. This addon allows the Godot Importer to handle it correctly.

3D work should be authored, not coded.

## Features

- All the vanilla `MeshInstance3D` import options

- Physics-ready
  - Option to spawn a single physics node or per-instance nodes:
    - Single `StaticBody3D` - becomes a cheaper StaticCompoundShape
    - Multiple `RigidBody3D`s - facilitates per-instance physics

- Support for custom attributes
  - Per-vertex and per-instance `COLOR` and `CUSTOM_0`
  - Remapping
  - Note that Godot merges colors, so a shader gets only the final `COLOR` - remap instance color onto `CUSTOM_0`

- Duplicate mesh mitigation
  - Same mesh can exist on a `MeshInstance3D` and `MultiMeshInstance3D`

## How to use

Ensure your glTF/glb file uses `EXT_mesh_gpu_instancing`. One mesh with a list of instance transforms, rather than copies of the mesh.

Then just import in Godot.

Demo [`point_grid.glb`](addons/multimesh_import/demo/models/point_grid.glb) is included.

> [!TIP]
>
> [Instance Shader Parameters](addons/multimesh_import/demo/materials/eyes_instance.gdshader#L10) are [accessible in the Inspector](./.github/assets/instance_shader_parameters.jpg) on the MultiMeshInstance3D.

### Blender guidelines (optional)

Export your model as glTF2.0 with these options:

- Data -> Scene Graph -> GPU Instancing
- Data -> Scene Graph -> Geometry Nodes Instances
- Data -> Mesh -> Apply Modifiers (if using Geometry Nodes)

> [!IMPORTANT]
>
> Blender's glTF exporter [can't write](https://projects.blender.org/blender/blender/src/branch/main/scripts/addons_core/io_scene_gltf2/blender/exp/exporter.py#L330) per-instance custom attributes, only transforms (position, rotation, scale). For colours or custom data, use [`export_glb.py`](addons/multimesh_import/demo/models/export_glb.py) included - simply open it the Text Editor and Run.

> [!IMPORTANT]
>
> In Geometry Nodes or Modifiers, always switch off "realize instances".

### How to use demo

The demo showcases various import options like:

- Exporting the MultiMesh resource to file (.glb -> [`point_grid.tres`](addons/multimesh_import/demo/models/point_grid.tres))
- Remapping CUSTOM attributes
- How to utilise the data - check [`eyes_instance.gdshader`](addons/multimesh_import/demo/materials/eyes_instance.gdshader) and [`robot_body.gdshader`](addons/multimesh_import/demo/materials/robot_body.gdshader)

Open the project in godot and double click on `addons/multimesh_import/demo/models/point_grid.glb` -> `Points` node, to see all the import options.

![Screenshot of MultiMesh Importer glTF2.0 import options in Godot Editor](/.github/assets/import_options_crop.webp)

## Credits

- Demo model: [Godot Robot](https://github.com/1hue/3d-assets) by 1hue, based on the [Godot logo](https://godotengine.org/press/) by Andrea Calabró (CC BY 4.0)
