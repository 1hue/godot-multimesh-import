# MultiMesh Import - [`EXT_mesh_gpu_instancing`](https://github.com/KhronosGroup/glTF/blob/main/extensions/2.0/Vendor/EXT_mesh_gpu_instancing/README.md) for Godot

[ [Demo](https://1hue.dev/demos/godot-multimesh-import/view) ] &nbsp; [ [Asset Store](https://store.godotengine.org/asset/1hue/multimesh-import/) ]

**The missing MultiMesh support for Godot's glTF importer. Seamless GPU Instancing.**

Get `MultiMeshInstance3D` straight from a `.glb` file.

## What is this and why

3D models/assets often contain many repeating meshes. Tree leaves, grass, foliage, railings, streetlights. This addon allows the Godot Importer to handle it correctly.

3D work should be authored, not coded.

## Features

- **Looks vanilla, feels vanilla**
  - Implemented to support the official [`EXT_mesh_gpu_instancing`](https://github.com/KhronosGroup/glTF/blob/main/extensions/2.0/Vendor/EXT_mesh_gpu_instancing/README.md) spec
  - Matches Godot's UI language

- **Made to fit actual work pipelines**
  - Overrides for mesh, position, rotation, scale
  - "Save to file" any node as .tscn and multimesh as .tres - helps organize multiple MultiMeshes in the same .glb (via inherited scenes), so you can author and export once, then mix-and-match multimeshes for combined variants of your model, e.g. `MM_Branches01` + `MM_Leaves01` = `Tree01`, `MM_Branches02` + `MM_Leaves01` = `Tree02`.

- **Physics-ready** - a single physics node for the whole MultiMesh or a node per-instance:
  - Single `StaticBody3D` - becomes a cheaper StaticCompoundShape
  - Multiple `RigidBody3D`s - facilitates per-instance physics

- Extensive support for **custom glTF attributes**
  - Remapping: Choose which glTF attributes fill `COLOR` and `INSTANCE_CUSTOM`
  - Note that Godot merges vertex and instance color, so a shader gets only the final `COLOR` - remap instance color onto `CUSTOM_0`

- Duplicate mesh mitigation:
  - Same mesh can exist on a `MeshInstance3D` and `MultiMeshInstance3D`

## How to use

Install from Asset Store or grab the zip. Only the `addons/*` folder is essential.

Ensure your glTF/glb file uses `EXT_mesh_gpu_instancing`. One mesh with a list of instance transforms, rather than copies of the mesh.

Then just import in Godot.

Demo [`point_grid.glb`](demo/multimesh_import/models/point_grid.glb) is included.

> [!TIP]
>
> [Instance Shader Parameters](demo/multimesh_import/materials/eyes_instance.gdshader#L10) are [accessible in the Inspector](./.github/assets/instance_shader_parameters.jpg) on the MultiMeshInstance3D. "Instance" here refers to the whole node - useful for reusing the same shader material.

### Blender guidelines (optional)

Export your model as glTF2.0 with these options:

- [x] _Data_ → _Scene Graph_ → _GPU Instancing_
- [x] _Data_ → _Scene Graph_ → _Geometry Nodes Instances_
- [x] _Data_ → _Mesh_ → _Apply Modifiers_ (if using Geometry Nodes)

> [!IMPORTANT]
>
> Blender's glTF exporter [can't write](https://projects.blender.org/blender/blender/src/branch/main/scripts/addons_core/io_scene_gltf2/blender/exp/exporter.py#L330) per-instance custom attributes, only transforms (position, rotation, scale). For colours or custom data, use [`export_glb.py`](demo/multimesh_import/models/export_glb.py) included - simply open it the Text Editor and Run.

> [!IMPORTANT]
>
> In Geometry Nodes or Modifiers, always switch off "realize instances".

### How to use demo

The demo showcases various import options like:

- Exporting the MultiMesh resource to file (.glb → [`point_grid.tres`](demo/multimesh_import/models/point_grid.tres))
- Remapping CUSTOM attributes
- How to utilise the data - check [`eyes_instance.gdshader`](demo/multimesh_import/materials/eyes_instance.gdshader) and [`robot_body.gdshader`](demo/multimesh_import/materials/robot_body.gdshader)

Open the project in godot and double click on `demo/multimesh_import/models/point_grid.glb` → `Points` node, to see all the import options.

![Screenshot of MultiMesh Importer glTF2.0 import options in Godot Editor](/.github/assets/import_options_crop.webp)

## Credits

- Demo model: [Godot Robot](https://github.com/1hue/3d-assets) by 1hue, based on the [Godot logo](https://godotengine.org/press/) by Andrea Calabró (CC BY 4.0)
