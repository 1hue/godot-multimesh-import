// SPDX-FileCopyrightText: © 2026 1hue
// SPDX-License-Identifier: MIT

shader_type spatial;

uniform vec3 albedo : source_color = vec3(1.0); // vec3(0.278, 0.549, 0.748); // godot blue
uniform sampler2D albedo_texture : source_color, hint_default_white, filter_nearest;
group_uniforms gloss;
uniform bool gloss_enabled = false;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
group_uniforms;

instance uniform bool use_vertex_color : instance_index(0) = false;

/**
 * In a multimesh, Godot merges vertex color as follows:
 *   COLOR = instance_color * mesh_vertex_color
 * where:
 *   instance_color = per-instance within the multimesh, think a variant of the mesh
 *   mesh_vertex_color = per-vertex, think different colors for body and arms
 */
void fragment() {
	// Replace arms and legs from palette_godot.png with instance color
	bool is_limb_swatch = UV.x > 0.125 && UV.x < 0.375;

	ALBEDO = use_vertex_color && is_limb_swatch ? COLOR.rgb : albedo * texture(albedo_texture, UV).rgb;

	METALLIC = gloss_enabled ? metallic : 0.0;
	ROUGHNESS = gloss_enabled ? roughness : 1.0;
}
