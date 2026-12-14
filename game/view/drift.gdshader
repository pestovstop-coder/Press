shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float strength;
uniform vec3 tint : source_color;
varying vec2 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 wind = vec2(0.52*world.x,world.y+0.15*world.x);
	float banks = texture(grain,wind/143.0).r;
	float dust = texture(grain,wind/42.0).r;
	float edge = 1.0 - smoothstep(116.0,128.0,max(abs(world.x),abs(world.y)));
	ALBEDO = tint;
	ALPHA = strength*edge*smoothstep(0.51,0.86,0.72*banks+0.28*dust);
}
