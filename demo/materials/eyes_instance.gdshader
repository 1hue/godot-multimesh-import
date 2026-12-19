// SPDX-FileCopyrightText: © 2026 1hue
// SPDX-License-Identifier: MIT

shader_type spatial;

uniform vec3 albedo : source_color = vec3(0.44);
uniform float roughness : hint_range(0.0, 1.0) = 0.0;
uniform float emission_energy : hint_range(0.0, 16.0, 0.1) = 4.0;

/** Only PointsCustom0 animates per CUSTOM_x instance attributes */
instance uniform bool custom_data_eyes : instance_index(1) = false;

void vertex() {
	if (custom_data_eyes) {
		/**
		 * In a multimesh, glTF CUSTOM_0 attribute is available as INSTANCE_CUSTOM. See the multimesh buffer.
		 * Entries in the buffer are: (Transform, COLOR, CUSTOM_0)[]
		 */
		float period = max(INSTANCE_CUSTOM.x, 0.05);
		COLOR.a = 0.5 - 0.5 * cos(TAU * TIME / period);
	}
}

void fragment() {
	ROUGHNESS = roughness;

	if (custom_data_eyes) {
		ALBEDO = COLOR.rgb;
		EMISSION = COLOR.rgb * COLOR.a * emission_energy;
	} else {
		ALBEDO = albedo;
	}
}
