// SPDX-FileCopyrightText: © 2026 1hue
// SPDX-License-Identifier: MIT

shader_type spatial;

uniform vec3 albedo : source_color = vec3(0.8, 0.8, 0.8); // vec3(0.278, 0.549, 0.748); // godot blue
uniform sampler2D palette : source_color, filter_nearest, hint_default_white;
instance uniform bool use_vertex_color : instance_index(0) = false;

void fragment() {
	vec3 base_color = albedo * texture(palette, UV).rgb;
	bool is_first_swatch = UV.x < 0.125;
	ALBEDO = use_vertex_color && is_first_swatch ? COLOR.rgb : base_color;
}
