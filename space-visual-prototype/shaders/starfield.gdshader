shader_type spatial;
render_mode unshaded, cull_front;

uniform float density : hint_range(0.0, 1.0) = 0.7;
uniform float brightness : hint_range(0.0, 10.0) = 2.0;
uniform float scale : hint_range(0.1, 10.0) = 2.5;
uniform float seed : hint_range(0.0, 100.0) = 0.0;

float hash(vec3 p) {
    p = fract(p * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

void fragment() {
    vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    vec3 dir = normalize(w);
    float h = hash(dir * scale * 30.0 + vec3(seed, seed * 1.3 + 1.0, seed * 2.7 + 3.0));
    float h2 = hash(dir * scale * 30.0 + vec3(seed + 7.0, seed * 2.5 + 19.0, seed * 5.3 + 11.0));
    float star = step(1.0 - density * 0.18, h);
    float bright = brightness * (0.3 + 0.7 * h2);
    vec3 col = mix(vec3(0.9, 0.93, 1.0), vec3(0.85, 0.88, 0.98), h2);
    COLOR = vec4(col * bright * star, 1.0);
}
