shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/belts.gdshaderinc"

uniform vec3 to_sun;
uniform float sunlight = 1.0;
uniform bool detailed = true;
varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	float r = length(local_point);
	float pixel = max(fwidth(r), 0.0001);
	float density = belt_density(r, min(pixel, 0.015));
	float grain = 0.83 + 0.11 * sin(135.0 * r + 2.0 * sin(r * 47.0));
	if (detailed) {
		grain += (0.14 * sin(472.0 * r + 1.8 * cos(87.0 * r)) + 0.12 * cos(311.0 * r)) * exp(-pixel * 255.0);
		grain += 0.13 * sin(1130.0 * r + 5.0 * sin(142.0 * r)) * exp(-pixel * 525.0);
	}
	// В тени, если луч от частицы к светилу проходит через планету.
	vec3 p = mat3(MODEL_MATRIX) * local_point / length(MODEL_MATRIX[0].xyz);
	vec3 axis = normalize(MODEL_MATRIX[1].xyz);
	float nearest = length(p + to_sun * max(0.0, -dot(p, to_sun)));
	float lit = smoothstep(0.97, 1.03, nearest);
	float incidence = abs(dot(axis, to_sun));
	vec3 rock = mix(vec3(0.56, 0.56, 0.55), vec3(0.83, 0.755, 0.65), smoothstep(1.24, 1.49, r));
	ALBEDO = vec3(0.042, 0.052, 0.067) + rock * (0.18 + 0.57 * incidence) * lit * sunlight * grain;
	ALPHA = density * grain;
}
