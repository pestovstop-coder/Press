shader_type spatial;
render_mode cull_disabled;
varying float tip;
void vertex() {
	tip = UV.y;
}
void fragment() {
	vec3 base = COLOR.rgb * mix(0.19,1.42,tip);
	ALBEDO = OUTPUT_IS_SRGB ? pow(base,vec3(1.0/2.2)) : base;
	NORMAL = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
	ROUGHNESS = 0.96;
}
