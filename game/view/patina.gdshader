shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 local;
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	local = VERTEX;
}
void fragment(){
	vec2 uv = world.xz + world.y * vec2(0.61,0.83);
	float dirt = texture(grain,uv/8.5).r;
	float speck = texture(grain,uv/1.6).r;
	float streak = texture(grain,(world.xz+world.y*0.055)/3.2).r;
	vec3 edge = abs(local);
	float seam = smoothstep(0.476,0.5,max(min(edge.x,edge.y),min(edge.z,max(edge.x,edge.y))));
	vec3 base = COLOR.rgb * (0.33 + 0.4*dirt + 0.45*speck + 0.27*streak);
	base = mix(base,vec3(0.055,0.032,0.017),smoothstep(0.63,0.88,streak*0.65+dirt*0.35)*0.63);
	ALBEDO = base + vec3(0.043,0.038,0.03)*seam*smoothstep(0.42,0.66,speck);
	if(OUTPUT_IS_SRGB){
		ALBEDO = pow(ALBEDO,vec3(1.0/2.2));
	}
	ROUGHNESS = 0.86;
}
