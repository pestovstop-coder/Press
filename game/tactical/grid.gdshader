shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color;
uniform float step_m = 20.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float lines(vec2 p) {
	vec2 pixel = max(fwidth(p), vec2(0.00001));
	vec2 edge = abs(fract(p - 0.5) - 0.5) / pixel;
	vec2 line = (1.0 - smoothstep(vec2(0.0), vec2(1.05), edge))
		* (1.0 - smoothstep(vec2(0.055), vec2(0.18), pixel));
	return max(line.x, line.y);
}

void fragment() {
	vec2 coords = world.xz / step_m;
	float fade = 1.0 - smoothstep(0.06, 0.43, length(UV - 0.5));
	float coverage = 0.085 * lines(coords) + 0.095 * lines(coords / 5.0);
	ALBEDO = tint;
	ALPHA = fade * coverage;
}
