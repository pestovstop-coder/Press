shader_type spatial;
render_mode unshaded, depth_prepass_alpha, cull_back;

uniform float scale : hint_range(0.1, 10.0) = 2.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.35;

float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
    vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float n = hash(vec2(w.x * 0.05 * scale, w.z * 0.05 * scale) + 2.0);
    n = n * 0.5 + hash(vec2(w.x * 0.12 * scale, w.z * 0.12 * scale) + 7.0) * 0.5;
    float alpha = smoothstep(0.5, 0.75, n) * opacity;
    vec3 col = vec3(0.92, 0.94, 0.97);
    COLOR = vec4(col, alpha);
}
