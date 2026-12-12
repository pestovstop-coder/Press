shader_type spatial;
render_mode unshaded, cull_front, blend_add, depth_draw_never, shadows_disabled;

// Дальняя стенка оболочки скрыта глубиной планеты. Видна только узкая кайма.
uniform vec3 to_sun = vec3(0.674, 0.66, -0.342);
uniform float thickness : hint_range(0.005, 0.06) = 0.038;
uniform float strength : hint_range(0.0, 1.0) = 0.85;
uniform float brightness = 1.0;
varying vec3 radial;

void vertex() {
	VERTEX *= 1.0 + thickness;
	radial = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 n = normalize(radial);
	float cosine = dot(n, VIEW);
	vec3 tangent = normalize(n - VIEW * cosine);
	float height = (1.0 + thickness) * sqrt(max(1.0 - cosine * cosine, 0.0)) - 1.0;
	float sun = dot(tangent, normalize((VIEW_MATRIX * vec4(to_sun, 0.0)).xyz));
	float fraction = clamp(height / thickness, 0.0, 1.0);
	float density = exp2(-7.0 * fraction) * (1.0 - fraction);
	ALBEDO = mix(vec3(0.105, 0.29, 0.78), vec3(0.70, 0.90, 1.0), density);
	ALPHA = brightness * strength * density * smoothstep(-0.28, 0.2, sun);
}
