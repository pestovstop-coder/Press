shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://shaders/belts.gdshaderinc"

uniform sampler2D flows : filter_linear_mipmap, repeat_enable;
uniform int palette = 2;
uniform float band_count = 13.0;
uniform float contrast = 1.0;
uniform float vortex_strength = 1.0;
uniform float atmosphere = 1.0;
uniform float sunlight = 1.0;
uniform bool detailed = true;
uniform bool rings = true;
uniform float tilt;
uniform float phase;
uniform vec3 to_sun;
varying vec3 radial;

void vertex() {
	// Экватор полос совпадает с плоскостью колец.
	radial = NORMAL;
	radial.yz = mat2(vec2(cos(tilt), -sin(tilt)), vec2(sin(tilt), cos(tilt))) * NORMAL.yz;
}

// Эллиптический вихрь деформирует соседние струи и оставляет спокойный глаз.
void storm(inout vec2 uv, inout float eye, vec2 center, vec2 size, float spin) {
	vec2 d = uv - center;
	d.x = fract(d.x + 0.5) - 0.5;
	vec2 q = d / size;
	float r2 = dot(q, q);
	if (r2 < 4.0) {
		float angle = spin * vortex_strength * exp(-1.45 * r2) * (1.0 - smoothstep(2.5, 4.0, r2));
		vec2 spiral = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * q;
		uv += (spiral - q) * size;
		eye += vortex_strength * (0.62 * exp(-r2 * 6.0) - 0.34 * exp(-abs(r2 - 0.36) * 13.0));
	}
}

void fragment() {
	vec3 axis_pos = normalize(radial);
	float latitude = asin(clamp(axis_pos.y, -1.0, 1.0)) / PI;
	vec2 uv = vec2(0.5 + atan(axis_pos.x, axis_pos.z) / TAU + phase, 0.5 - latitude);
	uv.x += 0.008 * sin(latitude * 46.0 + phase * TAU * 8.0);
	float eye = 0.0;
	storm(uv, eye, vec2(0.558, 0.460), vec2(0.045, 0.044), 4.9);
	storm(uv, eye, vec2(0.442, 0.334), vec2(0.037, 0.039), -4.5);
	storm(uv, eye, vec2(0.595, 0.607), vec2(0.041, 0.039), 4.8);
	storm(uv, eye, vec2(0.825, 0.42), vec2(0.072, 0.075), -6.0);
	storm(uv, eye, vec2(0.154, 0.64), vec2(0.065, 0.049), 5.6);

	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	// Учитываем сжатие в спиралях и у края диска. Долгота замкнута.
	vec2 footprint = fwidth(uv);
	footprint.x = min(footprint.x, abs(1.0 - footprint.x));
	vec2 texels = footprint * vec2(textureSize(flows, 0));
	float lod = clamp(log2(max(texels.x, texels.y) + 0.001) - 0.9, 0.0, 4.0);
	uv.y = clamp(uv.y, 0.005, 0.995);
	vec3 flow = textureLod(flows, uv, lod).rgb - 0.5;
	float y = uv.y + 0.036 * flow.r + 0.006 * flow.b;
	float zone = TAU * band_count * (y + 0.012 * sin(19.0 * y) + 0.0025 * cos(96.0 * y));
	float strand = sin(zone * 3.87 + flow.r * 3.0 + 1.4 * cos(114.0 * y));
	float cloud = 0.19 * flow.g + 0.14 * flow.b;
	if (detailed) {
		vec2 fine = uv * vec2(2.0, 2.8) + vec2(0.0, 0.006 * flow.r);
		cloud += 0.12 * (textureLod(flows, fine, lod + 0.45).g - 0.5);
		float wisps = zone * 9.17 + flow.b * 1.8 + flow.r * 9.2;
		cloud += 0.036 * sin(wisps) * (1.0 - smoothstep(1.4, 3.2, fwidth(wisps)));
	}
	float value = 0.55 + contrast * (0.205 * sin(zone) + 0.116 * sin(0.42 * zone + 1.7)
		+ 0.055 * strand + cloud - 0.31 * eye);
	vec3 cool = mix(vec3(0.125, 0.255, 0.39), vec3(0.92, 0.942, 0.958), value);
	vec3 warm = mix(vec3(0.35, 0.175, 0.103), vec3(1.0, 0.926, 0.78), value);
	float belt_color = smoothstep(-0.2, 0.35, sin(zone * 0.39 + 0.8) + 0.45 * strand + eye * 3.3);
	vec3 gas = mix(cool, warm, palette == 2 ? belt_color : float(palette));
	vec3 sun = normalize((VIEW_MATRIX * vec4(to_sun, 0.0)).xyz);
	float mu = dot(n, sun);
	float light = pow(max(mu + 0.075, 0.0), 0.56) * smoothstep(-0.115, 0.19, mu);
	if (rings && detailed) {
		vec3 axis = normalize(mat3(VIEW_MATRIX * MODEL_MATRIX) * vec3(0.0, cos(tilt), sin(tilt)));
		float elevation = dot(axis, sun);
		if (abs(elevation) > 0.001) {
			float t = -dot(n, axis) / elevation;
			if (t > 0.0) {
				light *= 1.0 - 0.66 * belt_density(length(n + t * sun), 0.007);
			}
		}
	}
	float rim = pow(1.0 - facing, 3.2) * smoothstep(-0.24, 0.27, mu);
	vec3 color = vec3(0.012, 0.018, 0.033) + 0.026 * gas;
	color += max(gas, vec3(0.0)) * light * vec3(1.04, 1.0, 0.94) * sunlight;
	color += vec3(0.34, 0.54, 0.73) * rim * atmosphere * sunlight;
	ALBEDO = color;
}
