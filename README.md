# `EXT_mesh_gpu_instancing` support for Godot

**Import `MultiMeshInstance3D` nodes directly from glTF/GLB files** (glTF "GPU Instancing")

## Features

- All the vanilla `MeshInstance3D` import options

- Physics-ready
  - Option to spawn a single physics node or per-instance nodes:
    - Single StaticBody3D - becomes a cheaper StaticCompoundShape
    - Multiple RigidBody3Ds - facilitate per-instance physics

- Support for custom attributes
  - Per-vertex and per-instance `COLOR` and `CUSTOM_0`
  - Free-text - easy remapping
  - Note that Godot merges colors, so a shader gets only the final `COLOR` - remap instance color onto `CUSTOM_0`

- Mitigates duplicate meshes
  - Same mesh can exist on a `MeshInstance3D` and `MultiMeshInstance3D`
