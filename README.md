# Godot MultiMesh Import

Import `MultiMeshInstance3D` nodes directly from glTF/GLB files.

Basically homemade `EXT_mesh_gpu_instancing`.

## Features

- Standard `MeshInstance3D` import options

- Physics-ready
  - Option to spawn a single physics node or per-instance nodes
  - All instances get a collision shape either way, but a single StaticBody3D with many shapes becomes a cheaper StaticCompoundShape
  - Note that this importer generates the appropriate scene nodes only - the multimesh would need a script to update its instance transforms to follow any physics movements

- Support for custom attributes
  - Per-vertex and per-instance `COLOR` and `CUSTOM_0`
  - Free-text - easy remapping
  - Note that Godot merges colors, so a shader gets only the final `COLOR`

- Mitigates duplicate meshes
  - Same mesh can exist on a `MeshInstance3D` and `MultiMeshInstance3D`
