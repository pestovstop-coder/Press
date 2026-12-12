shader_type sky;

uniform float star_scale : hint_range(0.0, 10.0) = 2.0;
uniform float star_brightness : hint_range(0.0, 5.0) = 1.5;
uniform float dust_intensity : hint_range(0.0, 1.0) = 0.15;
uniform vec4 deep_color : source_color = vec4(0.01, 0.015, 0.045, 1.0);
uniform vec4 edge_color : source_color = vec4(0.06, 0.09, 0.14, 1.0);

float hash(vec3 p) {
    p  = fract(p * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

void sky() {
    vec3 dir = normalize(NORMAL);

    // Soft vertical gradient: darker at zenith, slightly lighter near horizon
    float elevation = dir.y;
    float horizon = smoothstep(-0.2, 0.1, elevation);

    // Subtle color variation by azimuth for depth
    float az = abs(dir.x) * 0.3 + abs(dir.z) * 0.2;
    vec3 base = mix(deep_color.rgb, edge_color.rgb, horizon * 0.7 + az * 0.3);

    // Very distant faint stars (small, sparse) based on direction
    float stars = 0.0;
    float seed = 7.13;
    for (int i = 0; i < 3; i++) {
        float layer = float(i) * 1.7;
        vec3 p = dir * (250.0 + layer) + vec3(seed + float(i)*13.3, seed + float(i)*8.7, seed + float(i)*21.1);
        float h = hash(p);
        float bright = hash(p + vec3(1.7, 3.3, 9.1));
        float thresh = 0.985 - star_scale * 0.015;
        float s = step(thresh, h) * (0.2 + 0.8 * bright) * star_brightness * 0.15;
        stars += s;
    }
    // Small glowing core for bright stars (approximate via brightness only)
    base += vec3(0.85, 0.9, 1.0) * stars * 0.18;

    // Soft gas/dust structures — very low intensity, broad noise
    float dust = hash(dir * 4.0 + vec3(11.1, 22.2, 33.3));
    dust = smoothstep(0.3, 0.7, dust);
    base += mix(vec3(0.1, 0.15, 0.2), vec3(0.05, 0.08, 0.15), dust) * dust_intensity;

    COLOR = vec4(base, 1.0);
}
