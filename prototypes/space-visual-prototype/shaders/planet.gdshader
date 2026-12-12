shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform sampler2D fields : filter_linear_mipmap, repeat_enable;
uniform vec3 to_sun = vec3(0.674, 0.66, -0.342);
uniform vec3 ocean : source_color = vec3(0.068, 0.204, 0.286);
uniform vec3 lowland : source_color = vec3(0.235, 0.291, 0.267);
uniform vec3 highland : source_color = vec3(0.61, 0.49, 0.365);
uniform vec3 atmosphere : source_color = vec3(0.235, 0.56, 0.91);
uniform float sea_level : hint_range(0.1, 0.9) = 0.54;
uniform float haze : hint_range(0.0, 2.0) = 1.0;
uniform float exposure : hint_range(0.1, 1.6) = 1.0;
uniform float sunlight = 1.0;
uniform float haze_scale = 1.0;
uniform bool clouds = true;
uniform float coverage : hint_range(0.0, 1.0) = 0.53;
uniform bool relief = true;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 sun = normalize((VIEW_MATRIX * vec4(to_sun, 0.0)).xyz);
	float mu = dot(n, sun);
	float v = clamp(dot(n, VIEW), 0.0, 1.0);
	float day = smoothstep(-0.15, 0.18, mu);
	vec3 sample_data = texture(fields, UV).rgb;
	float h = sample_data.r;
	float land = smoothstep(sea_level - 0.015, sea_level + 0.009, h);
	float latitude = abs(UV.y - 0.5) * 2.0;
	float arid = smoothstep(0.18, 0.85, h + sample_data.b * 0.54 - latitude * 0.4);
	vec3 ground = mix(lowland, highland, arid);
	ground *= 0.73 + sample_data.b * 0.55;
	float snow = smoothstep(0.88, 1.01, latitude + (h - 0.42) * 0.55);
	ground = mix(ground, vec3(0.78, 0.83, 0.87), snow);
	float shelf = smoothstep(sea_level - 0.12, sea_level, h);
	vec3 water = ocean * (0.66 + 0.38 * sample_data.b) + vec3(0.018, 0.134, 0.093) * shelf;
	vec3 surface = mix(water, ground, land);
	if (relief) {
		vec2 sun_uv = vec2(dot(TANGENT, sun), dot(BINORMAL, sun));
		float nearby = texture(fields, UV + sun_uv * vec2(0.00055, 0.0011)).r;
		surface *= 1.0 + land * clamp((h - nearby) * 2.8, -0.36, 0.34);
	}
	float reflection = pow(max(dot(reflect(-sun, n), VIEW), 0.0), 29.0);
	surface += vec3(0.56, 0.53, 0.45) * reflection * (1.0 - land);
	if (clouds) {
		float threshold = 0.79 - 0.60 * coverage;
		float cloud = smoothstep(threshold - 0.105, threshold + 0.24, sample_data.g);
		float shadow = texture(fields, UV + 0.002 * vec2(dot(TANGENT, sun), dot(BINORMAL, sun))).g;
		surface *= 1.0 - 0.32 * smoothstep(threshold, threshold + 0.22, shadow);
		surface = mix(surface, vec3(0.96, 0.965, 0.98), cloud * (0.65 + 0.34 * sample_data.g));
	}
	float irradiance = sqrt(max(mu * 0.89 + 0.095, 0.0)) * day;
	vec3 warmth = mix(vec3(1.0, 0.56, 0.33), vec3(1.02, 0.99, 0.96), smoothstep(-0.08, 0.27, mu));
	vec3 dark = vec3(0.009, 0.017, 0.032) + 0.028 * surface;
	vec3 color = dark + surface * warmth * irradiance * exposure;
	float scatter = pow(1.0 - v, 2.3);
	float sunset = smoothstep(-0.28, 0.2, mu);
	color = mix(color, atmosphere, clamp(haze_scale * haze * (0.14 + 0.79 * scatter) * sunset, 0.0, 1.0));
	color += vec3(0.59, 0.75, 0.98) * haze_scale * haze * pow(1.0 - v, 10.0) * sunset;
	ALBEDO = dark + (color - dark) * sunlight;
}
