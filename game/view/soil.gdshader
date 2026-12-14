shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool grid = false;
uniform float zone;
varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	vec2 warp = vec2(texture(grain,p/391.0).r,texture(grain,p.yx/287.0).r);
	float coarse = texture(grain,p/132.0+warp*0.17).r;
	coarse = mix(coarse,warp.x,0.42);
	float fine = texture(grain,p/9.3).r;
	float dust = texture(grain,p/2.1).r;
	float n = 0.87*coarse + 0.09*fine + 0.04*dust;
	vec3 soil = mix(vec3(0.046,0.042,0.036),vec3(0.177,0.132,0.086),smoothstep(0.19,0.81,n));
	float u = p.x - 10.0 - 0.18*p.y - 4.0*sin(p.y*0.047);
	float v = p.y - 17.0 - 0.12*p.x - 3.0*sin(p.x*0.08);
	float lane = abs(u)<4.4 ? abs(u) : abs(v);
	float tread = 1.0-smoothstep(0.15,0.38,abs(lane-1.32+0.12*(fine-0.5)));
	float joints = step(0.972,fract(p.y*0.24+fine*0.04));
	vec3 road = mix(vec3(0.17,0.12,0.073),vec3(0.061,0.062,0.059),smoothstep(0.68,0.98,COLOR.r));
	road *= 1.0-0.32*tread-0.48*joints*step(0.85,COLOR.r);
	road += vec3(0.22,0.14,0.04)*step(abs(lane-2.85),0.09)*step(0.9,COLOR.r)*step(0.46,fine);
	soil = mix(soil,road,COLOR.r*smoothstep(0.2,0.48,n));
	soil *= (0.8+0.38*fine)*(0.85+0.29*dust)*(1.0-0.83*max(COLOR.g,COLOR.b));
	if(grid){
		vec2 aa = max(fwidth(p),vec2(0.001));
		vec2 line = abs(fract(p+0.5)-0.5)/aa;
		float edge = abs(max(abs(p.x),abs(p.y))-zone);
		soil = mix(soil,vec3(0.52,0.57,0.47),0.38*(1.0-smoothstep(0.0,0.85,min(line.x,line.y))));
		soil = mix(soil,vec3(1.0,0.53,0.12),1.0-smoothstep(0.1,0.32,edge));
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(soil,vec3(1.0/2.2)) : soil;
	ROUGHNESS = 0.94;
}
