shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D footprints : repeat_disable, filter_linear_mipmap;
uniform bool contact = true;
uniform bool grid = false;
uniform float zone;
uniform float map_size;
uniform float detail = 1.0;
uniform float normals = 1.0;
uniform float variation = 1.0;
varying vec2 p;
void vertex() { p = VERTEX.xz; }

void fragment() {
	vec2 q = p/detail;
	vec4 fines = texture(mineral,q/5.3);
	vec4 shale = texture(mineral,vec2(q.y,-q.x)/13.72);
	float broad = texture(grain,p/244.0).r;
	float patch = texture(grain,p/53.0).r;
	float grit = (fines.r-0.46) + 0.34*(shale.r-0.46);
	float scuff = fines.a*0.52+shale.a*0.48-0.5;
	float biome = 0.5+variation*(broad*0.62+patch*0.38 + scuff*0.17 - 0.5);
	vec3 soil = mix(vec3(0.056,0.057,0.065),vec3(0.119,0.097,0.081),smoothstep(0.23,0.79,biome));
	float u = p.x - 10.0 - 0.18*p.y - 4.0*sin(p.y*0.047);
	float v = p.y - 17.0 - 0.12*p.x - 3.0*sin(p.x*0.08);
	vec2 wear = texture(footprints,p/map_size+0.5).rg;
	float offset = min(abs(u),abs(v));
	float lane = offset + scuff*0.16;
	float shoulder = 1.0-smoothstep(0.1,0.87,abs(lane-3.57)+0.4*scuff);
	float parallel = abs(v+10.2+0.5*sin(p.x*0.26));
	float spur = (1.0-smoothstep(1.3,2.8,parallel+scuff))*smoothstep(-34.0,-15.0,p.x)*(1.0-smoothstep(10.0,18.0,p.x));
	float road = COLOR.r * smoothstep(0.0,0.7,COLOR.r + scuff);
	float tread = 1.0-smoothstep(0.17,0.37,abs(lane-1.23));
	float bar = smoothstep(0.25,0.8,cos((abs(u)<abs(v)?p.y:p.x)*21.0 + lane*3.4));
	vec3 packed = mix(vec3(0.13,0.11,0.089),vec3(0.079,0.078,0.08),smoothstep(0.7,1.0,road));
	soil = mix(soil,packed*(1.0-0.37*tread*(0.6+bar)),road);
	float rut = (1.0-smoothstep(0.12,0.33,abs(parallel-1.08+scuff*0.25)))*spur;
	soil = mix(soil,vec3(0.091,0.074,0.059)*(1.0-0.44*rut),spur*0.9);
	soil *= 1.0-0.31*shoulder;
	// Плиты со стёртыми стыками и остатки краски. Сбитые края пропадают в пыли.
	float pavement = smoothstep(0.7,1.0,road)*smoothstep(0.25,0.64,patch+scuff);
	float seam = 1.0-smoothstep(0.012,0.031,abs(fract(p.y/3.65+0.013*scuff)-0.5));
	float paint = (1.0-smoothstep(0.05,0.095,abs(abs(u)-2.94)))*smoothstep(0.46,0.66,fines.a);
	soil *= 1.0 - pavement*seam*0.49;
	soil = mix(soil,vec3(0.33,0.235,0.12),paint*pavement);
	float damage = max(COLOR.g,COLOR.b);
	float broken = smoothstep(0.08,0.77,damage+scuff*0.179);
	soil = mix(soil,vec3(0.047,0.034,0.029),broken);
	// Светлая полоса сухого выброса прерывается тёмной, обнажённой породой.
	float cut = COLOR.b + scuff*0.55 + grit*0.26;
	float lip = smoothstep(0.16,0.43,cut)*(1.0-smoothstep(0.46,0.77,cut));
	soil = mix(soil,vec3(0.16,0.119,0.091),lip*smoothstep(0.32,0.62,shale.a)*0.82);
	float water = 0.43-biome-scuff*0.23+0.094*(tread*road+rut)+0.11*broken;
	water -= 0.21*wear.g+0.3*COLOR.g+0.24*COLOR.b;
	float wet = smoothstep(0.045,0.18,water);
	float pooling = smoothstep(0.153,0.174,water);
	float loose = clamp(0.53+0.28*patch+0.43*damage+0.45*shoulder-0.5*max(spur,road),0.17,1.0);
	soil = mix(soil,vec3(0.054,0.063,0.075),wet*0.68);
	soil *= clamp(1.0+(grit*1.42+scuff*0.21)*loose,0.36,1.85);
	vec2 slope = fines.gb-0.5 + vec2(-shale.b+0.5,shale.g-0.5)*0.75;
	slope *= normals*(1.65*loose+broken*1.5)*(1.0-0.78*wet)*(1.0-0.46*road);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX*vec4(slope.x,0.0,slope.y,0.0)).xyz);
	float film = pooling*(1.0-smoothstep(0.08,0.24,length(slope)));
	soil = mix(soil,vec3(0.086,0.096,0.113),film);
	ROUGHNESS = mix(0.89,0.44,wet);
	float stain = smoothstep(0.38,0.72,patch+scuff*0.63)*wear.g;
	soil = mix(soil,vec3(0.028,0.024,0.022),stain*0.64);
	soil *= 1.0-0.18*wear.g;
	if(contact) {
		soil *= 1.0-0.83*wear.r;
	}
	soil *= mix(0.74,1.12,smoothstep(0.29,0.81,texture(grain,p/470.0).r));

	if(grid){
		vec2 aa = max(fwidth(p),vec2(0.001));
		vec2 line = abs(fract(p+0.5)-0.5)/aa;
		float edge = abs(max(abs(p.x),abs(p.y))-zone);
		soil = mix(soil,vec3(0.52,0.57,0.47),0.38*(1.0-smoothstep(0.0,0.85,min(line.x,line.y))));
		soil = mix(soil,vec3(1.0,0.53,0.12),1.0-smoothstep(0.1,0.32,edge));
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(soil,vec3(1.0/2.2)) : soil;
}
