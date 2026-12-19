// SPDX-FileCopyrightText: © 2026 1hue
// SPDX-License-Identifier: MIT

shader_type spatial;

uniform vec3 albedo : source_color = vec3(0.8, 0.8, 0.8); // vec3(0.278, 0.549, 0.748); // godot blue
instance uniform bool use_vertex_color : instance_index(0) = false;

void fragment() {
	bool is_first_swatch = UV2.x < 0.125;
	/**
	 * In a multimesh, Godot merges vertex color as follows:
	 *   COLOR = instance_color * mesh_vertex_color
	 * where:
	 *   instance_color = per-instance within the multimesh, think a variant of the mesh
	 *   mesh_vertex_color = per-vertex, think different colors for body and arms
	 */
	ALBEDO = use_vertex_color && is_first_swatch ? COLOR.rgb : albedo;
}
