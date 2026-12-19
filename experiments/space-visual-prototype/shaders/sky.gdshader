shader_type sky;

// Направление задаёт адрес на небесной сфере. Положение камеры не участвует.
uniform sampler2D fields : filter_linear_mipmap, repeat_enable;
uniform float star_brightness : hint_range(0.0, 3.0) = 1.0;
uniform float dust_strength : hint_range(0.0, 2.0) = 1.0;
uniform bool faint_stars = true;
uniform vec3 to_sun;
uniform float sunlight = 1.0;

vec3 random_cell(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yxz + 33.33);
	return fract((v.xxy + v.yzz) * v.zyx);
}

// Шесть граней без полярного растяжения. Угловая координата уменьшает
// различия плотности между краями и центром грани.
vec3 star_field(vec2 uv, float cells, float density, float size) {
	vec2 grid = uv * cells;
	vec3 seed = random_cell(floor(grid));
	vec2 offset = fract(grid) - 0.5 - (seed.xy - 0.5) * 0.72;
	float d2 = dot(offset, offset) / (size * size);
	float power = pow(seed.z, 7.0);
	float core = exp2(-d2 / (0.32 + power)) * (0.22 + 1.35 * power);
	float halo = 0.085 * power * exp2(-d2 * 0.055);
	float visible = step(fract(seed.y * 237.71), density);
	vec3 tint = mix(vec3(0.62, 0.77, 1.0), vec3(1.0, 0.87, 0.69), fract(seed.x * 312.4));
	return tint * (core + halo) * visible;
}

void sky() {
	vec3 ray = EYEDIR;
	vec3 a = abs(ray);
	vec3 face = ray.xyz;
	float id = 0.0;
	if (a.x > max(a.y, a.z)) {
		face = ray.zyx;
		id = 2.0;
	} else if (a.y > a.z) {
		face = ray.xzy;
		id = 4.0;
	}
	vec2 uv = atan(face.xy / abs(face.z)) * (2.0 / PI) + 0.5;
	uv.x += id + step(0.0, face.z);
	float lane = dot(ray, normalize(vec3(-0.49, 1.0, -0.02)));
	vec2 sphere = vec2(atan(ray.x, -ray.z) / TAU + 0.5, acos(clamp(ray.y, -1.0, 1.0)) / PI);
	vec3 noise = textureLod(fields, sphere, 0.35).rgb;
	float band = exp2(-23.0 * lane * lane);
	float veil = exp2(-110.0 * pow(abs(lane + 0.13 * (noise.b - 0.5)), 2.0));
	float dust = band * (0.23 + noise.g) + veil * noise.b * 1.65;
	dust *= smoothstep(0.18, 0.95, noise.r + noise.b * 0.44);
	vec3 color = vec3(0.013, 0.023, 0.042);
	color += mix(vec3(0.032, 0.065, 0.095), vec3(0.106, 0.081, 0.066), noise.g) * dust * dust_strength;
	color += star_field(uv, 63.0, 0.24 + 0.16 * band, 0.039) * star_brightness;
	if (faint_stars) {
		color += star_field(uv, 161.0, 0.065 + 0.32 * dust, 0.06) * star_brightness * 0.45;
	}
	// Угловой радиус диска около 0,45°. Хорда устойчива у центра диска.
	float arc = length(ray - to_sun);
	float disk = 1.0 - smoothstep(0.0071, 0.0083, arc);
	float glow = 0.74 * exp(-arc * 75.0) + 0.22 * exp(-arc * 14.0);
	COLOR = color + sunlight * (disk * vec3(1.6, 1.5, 1.35) + glow * vec3(1.0, 0.805, 0.57));
}
