// SPDX-FileCopyrightText: © 2026 1hue
// SPDX-License-Identifier: MIT

shader_type spatial;

uniform vec3 albedo : source_color = vec3(1.0);
instance uniform bool use_vertex_color : instance_index(0) = false;

void fragment() {
	ALBEDO = mix(albedo, albedo * COLOR.rgb, float(use_vertex_color));
}
