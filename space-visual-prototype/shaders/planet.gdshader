shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 sun_direction : hint_vector = vec3(0.4, 0.6, -0.7);
uniform float sun_intensity : hint_range(0.0, 10.0) = 3.0;
uniform float atmosphere_intensity : hint_range(0.0, 5.0) = 2.5;
uniform vec4 atmos_color : source_color = vec4(0.4, 0.75, 1.0, 1.0);

float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
    vec3 normal = normalize(NORMAL);
    vec3 sun_n = normalize(sun_direction);
    float NdotL = max(dot(normal, sun_n), 0.0);
    float NdotL_smooth = smoothstep(-0.15, 0.35, NdotL);

    // Procedural surface using world position (approximate via vertex in local space, assuming sphere at origin)
    vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float n1 = hash(vec2(world_pos.x * 0.03, world_pos.z * 0.03));
    float n2 = hash(vec2(world_pos.x * 0.08 + 5.0, world_pos.z * 0.08 + 3.0));
    float n3 = hash(vec2(world_pos.x * 0.15 + 1.0, world_pos.z * 0.15 + 7.0));
    float continent = n1 * 0.5 + n2 * 0.3 + n3 * 0.2;
    continent = smoothstep(0.35, 0.65, continent);

    // Base surface colors (hard sci-fi: muted blues, steel greys, dark greens)
    vec3 day = mix(vec3(0.25, 0.35, 0.55), vec3(0.35, 0.45, 0.35), continent);
    vec3 night = mix(vec3(0.02, 0.03, 0.08), vec3(0.06, 0.04, 0.12), continent * 0.4);
    // Subtle city/structure glow on dark side
    float city = step(0.75, n1) * (1.0 - NdotL_smooth) * 0.35;
    night += vec3(0.15, 0.08, 0.04) * city;

    vec3 col = mix(night, day, NdotL_smooth);

    // Soft atmospheric glow at terminator / edges (fresnel approximation)
    vec3 view_dir = normalize(VIEW);
    float fresnel = pow(1.0 - max(dot(normal, view_dir), 0.0), 3.0);
    float edge = fresnel * (0.7 + 0.3 * NdotL_smooth);
    col += atmos_color.rgb * atmosphere_intensity * edge;

    // Very subtle specular from sun
    vec3 half_vec = normalize(sun_n - view_dir);
    float spec = pow(max(dot(normal, half_vec), 0.0), 60.0);
    col += vec3(0.95, 0.95, 0.85) * spec * 0.08;

    COLOR = vec4(col, 1.0);
}
