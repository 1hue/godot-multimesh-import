# MultiMesh Import

The missing `MultiMesh` support for Godot's glTF importer. Seamless GPU Instancing. Get `MultiMeshInstance3D` straight from a `.glb` file.

This effectively adds [`EXT_mesh_gpu_instancing`](https://github.com/KhronosGroup/glTF/blob/main/extensions/2.0/Vendor/EXT_mesh_gpu_instancing/README.md) support to Godot.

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

Ensure your gltf/glb file contains _instances_ of your mesh, and not actual copies.

Then just import in Godot.

[Demo `.glb`](/demo/gpu_instances.glb) is included.

### Blender guidelines (optional)

Export your model as glTF2.0 with these options:

- Data -> Scene Graph -> GPU Instancing
- Data -> Scene Graph -> Geometry Nodes Instances
- Data -> Mesh -> Apply Modifiers (if using Geometry Nodes)

In Geometry Nodes or Modifiers, always switch off "realize instances".

## Screenshots

<details>
<summary>View</summary>

![Screenshot of MultiMesh Importer with StaticBody3D](/.github/assets/overriden.jpg)

![Screenshot of MultiMesh Importer with StaticBody3D](/.github/assets/scaled.jpg)

![Screenshot of MultiMesh Importer with RigidBody3D](/.github/assets/colored.jpg)

![Screenshot of MultiMesh Importer with RigidBody3D](/.github/assets/killerbots.jpg)

</details>
