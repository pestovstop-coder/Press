shader_type spatial;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D bump : repeat_enable, filter_linear_mipmap;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 uv = vec2(world.x+world.z*0.32,world.z*0.6-world.y)/4.3;
	vec3 tex = texture(stone,uv).rgb;
	vec4 n = texture(bump,uv);
	ALBEDO = tex*COLOR.rgb*(OUTPUT_IS_SRGB?2.45:3.26);
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4((n.xyz-vec3(0.5,0.5,1.0))*0.56,0.0)).xyz);
	ROUGHNESS = n.a;
}
