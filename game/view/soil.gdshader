shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D meadow : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D meadow_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D strata : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D strata_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D loam : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D powder : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pavement : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D footprints : repeat_disable, filter_linear_mipmap;
uniform bool grid = false;
uniform bool contact = true;
uniform float map_size;
uniform float zone;
uniform float detail = 1.0;
uniform float normals = 1.0;
uniform float variation = 1.0;
varying vec3 world;
varying float steepness;

void vertex() {
	world = VERTEX;
	steepness = 1.0-NORMAL.y;
}

float luminance_linear(vec3 rgb) {
	return dot(OUTPUT_IS_SRGB ? pow(rgb,vec3(2.2)) : rgb,vec3(0.25,0.65,0.10));
}

void fragment() {
	vec2 p = world.xz;
	vec2 uv = p/detail;
	vec2 wear = texture(footprints,p/map_size+0.5).rg;
	vec4 fines = texture(mineral,uv/6.7);
	vec2 field_uv = uv/9.3;
	vec2 rock_uv = mat2(vec2(0.94,0.342),vec2(-0.342,0.94))*uv/13.6;
	vec4 grass = texture(meadow,field_uv);
	vec4 gn = texture(meadow_n,field_uv);
	vec4 rock = texture(strata,rock_uv);
	vec4 rn = texture(strata_n,rock_uv);
	float patch = texture(grain,p/87.0).r-0.5;
	float macro = texture(grain,p/390.0).r-0.5;
	float edge = (fines.a-0.5)*0.63+patch*0.52;
	float scuff = texture(grain,p/17.6).r-0.5;
	float chips = fines.r-0.47;
	float sediment = luminance_linear(grass.rgb);
	float stone = luminance_linear(rock.rgb);
	float peat = luminance_linear(texture(loam,uv/11.9).rgb);
	float granules = luminance_linear(texture(loam,vec2(uv.y,-uv.x)/24.7).rgb);
	float sand = luminance_linear(texture(powder,uv/9.3).rgb);
	float silt = luminance_linear(texture(loam,vec2(-uv.y,uv.x)/18.6).rgb);
	float fines_tone = clamp(0.56+0.98*sand+1.83*peat+1.13*silt,0.44,1.52);
	float grassland = smoothstep(0.04,0.32,patch+0.25*macro+0.46*(grass.a-0.5));
	float bank = smoothstep(0.08,0.86,COLOR.g+edge*0.52-world.y*0.042+0.31*patch+0.59*grassland+0.24*scuff);
	float slab = smoothstep(0.25,0.77,COLOR.r + steepness*2.7 + 0.63*(rock.a-0.58)+edge*0.45);
	vec3 clay = mix(vec3(0.054,0.052,0.056),vec3(0.146,0.114,0.088),
		clamp(0.45+variation*(1.42*macro+0.036*world.y+patch*0.33),0.0,1.0));
	clay *= fines_tone;
	clay *= 0.59+3.94*mix(peat,granules,smoothstep(-0.15,0.18,patch))+0.81*silt;
	vec3 moss = vec3(0.071,0.077,0.046)*(0.16+2.45*sediment);
	vec3 soil = mix(clay,moss,bank);
	soil = mix(soil,vec3(0.073,0.074,0.082)*(0.27+stone*2.63),slab);
	// Мелкая осыпь сходит с граней плит сланца на сухую глину.
	float shale = smoothstep(0.05,0.45,COLOR.r+0.35*edge+0.18*scuff)*(1.0-slab);
	soil = mix(soil,vec3(0.074,0.065,0.059)*clamp(0.32+stone*2.86,0.34,1.67),shale*0.8);
	vec2 slope = mix((fines.gb-0.5)*0.35+(gn.xy-0.5)*0.2,(gn.xy-0.5)*0.83,bank);
	slope = mix(slope,(rn.xy-0.5)*1.24,slab);
	float rough = mix(mix(0.85,gn.a,bank),rn.a,slab);

	// Бетонный проезд и съезд к западной террасе.
	float u = p.x-6.0+0.18*p.y-8.0*sin(0.042*p.y+2.7);
	float v = p.y-8.0-0.08*p.x+2.7*sin(p.x*0.095);
	float shoulder = abs(u)+edge*1.35+0.53*scuff;
	float failed = smoothstep(1.82,3.52,shoulder+0.42*edge);
	float broken = failed*(1.0-smoothstep(3.2,5.5,shoulder))*smoothstep(-0.02,0.34,scuff+edge*0.53+0.16-stone);
	shoulder += broken*0.79;
	float road = 1.0-smoothstep(3.07,3.34,shoulder-edge*0.95);
	float verge = 1.0-smoothstep(3.1,5.75,shoulder);
	float spur = (1.0-smoothstep(1.7,3.35,abs(v)+edge*2.1))*(1.0-smoothstep(3.0,7.0,p.x));
	float dirt = max(verge,spur);
	soil = mix(soil,vec3(0.134,0.103,0.075)*(0.42+1.28*sand+0.14*edge+1.88*peat),dirt);
	float segment = fract((p.y+0.08*edge+broken*0.24)/3.7);
	float joint = 1.0-smoothstep(0.002,0.015,min(segment,1.0-segment));
	float crack = 1.0-smoothstep(0.015,0.06,abs(u+edge*0.06));
	float track = smoothstep(0.08,0.32,abs(abs(u)-1.31+edge*0.13));
	float fault = smoothstep(0.39,0.78,1.0-stone*1.75+0.34*edge);
	float distress = max(1.0-smoothstep(0.0,2.8,length(vec2(u+2.7,p.y+4.0))),
		1.0-smoothstep(0.0,3.4,length(vec2(u-2.6,p.y-21.7))))*fault;
	float dust = smoothstep(0.19,0.99,spur*0.86+edge*0.25+0.83*patch+0.13+0.14*abs(u));
	float cement = luminance_linear(texture(pavement,vec2(u,p.y)/6.43).rgb);
	vec3 paving = mix(vec3(0.068,0.072,0.077),vec3(0.119,0.094,0.078),dust);
	paving *= (0.9+track*0.1)*(1.0-0.48*max(joint,crack))*(0.46+2.42*cement+1.06*peat);
	float paint = (1.0-smoothstep(0.054,0.092,abs(abs(u)-2.89)))*smoothstep(0.36,0.62,fines.a);
	paving = mix(paving,vec3(0.29,0.22,0.12),paint*(1.0-spur)*(1.0-broken));
	paving = mix(paving,vec3(0.048,0.044,0.039)*(0.4+stone*2.7),distress);
	float wheel = 1.0-smoothstep(0.08,0.18,abs(abs(u+0.26*sin(p.y*0.14))-1.0+edge*0.13));
	// Разбитые швы и песок на сколах у кромки.
	float fissure = abs(p.y+3.1-0.51*u+0.43*scuff+0.18*edge);
	float fracture = (1.0-smoothstep(0.01,0.072,fissure))*(1.0-smoothstep(-1.6,0.2,u));
	paving *= 1.0-0.23*wheel-0.63*fracture-0.21*failed*joint;
	paving *= clamp(0.99+scuff*0.32+0.06*cos(floor(p.y/3.7)*3.9+step(0.0,u)),0.73,1.29);
	soil = mix(soil,paving,road);
	float gravel = smoothstep(0.19,0.57,abs(u)-2.89)*(1.0-smoothstep(3.54,4.76,shoulder));
	soil *= 1.0-gravel*(0.25-1.6*peat+0.21*edge);
	soil *= 1.0-0.27*spur*smoothstep(0.26,0.85,patch+2.1*silt+0.09);

	float rut = (1.0-smoothstep(0.16,0.38,abs(abs(v+0.13*sin(0.54*p.x))-1.16+0.08*edge)))*spur;
	float bars = smoothstep(0.1,0.55,cos(19.0*p.x+abs(v)*2.3+edge));
	float faded = smoothstep(0.16,0.74,0.56+patch+edge*0.38);
	soil *= 1.0-rut*(0.16+0.28*bars)*faded;
	// Узкий накат тянется от съезда к открытой стороне площадки.
	float strip = v+2.1+2.7*sin(0.121*(p.x+21.0));
	float access = smoothstep(-24.0,-13.0,p.x)*(1.0-smoothstep(-3.0,4.0,p.x));
	float pair = abs(abs(strip+edge*0.24)-0.93);
	soil *= 1.0-access*(1.0-smoothstep(0.075,0.26,pair))*0.24*faded;
	float grit = smoothstep(0.2,0.74,0.46+edge+0.3*patch);
	soil *= 1.0-gravel*(0.37*grit-0.7*chips);
	float scree = smoothstep(0.13,0.68,0.32*COLOR.g+0.6*COLOR.r+patch+0.11);
	float flakes = scree*smoothstep(-0.02,0.34,scuff+edge*0.53+0.16-stone);
	float rubble = clamp(gravel*(0.49+scuff)+broken*0.84+flakes*0.68,0.0,1.0);
	soil = mix(soil,vec3(0.102,0.082,0.061)*(stone*2.96+0.19),rubble);
	slope += (rn.xy-0.5)*rubble;
	// Сырая глина у съезда, сухие выступы между колеями.
	float slick = smoothstep(0.24,0.45,0.11+0.45*edge+scuff+0.16*rut)*spur;
	soil *= 1.0-0.45*slick;
	rough = mix(rough,0.46,slick);
	// Стертые жёлтые полосы у обломанного края плит.
	float hatch = step(0.62,fract((p.y+u*0.71)*1.32));
	float caution = (1.0-smoothstep(0.39,0.46,abs(u-2.27)))*(1.0-smoothstep(2.1,2.26,abs(p.y-2.9)));
	soil = mix(soil,vec3(0.26,0.171,0.072),caution*hatch*grit);
	slope *= 1.0-0.58*dirt;

	// Вода собирается в понижениях, а не случайными пятнами по всему полю.
	float mire = smoothstep(0.58,0.91,COLOR.g-0.105*world.y+0.23*edge+0.19*patch);
	float shore = COLOR.g-0.10*world.y+0.17*edge+0.6*(silt-0.061)+0.091*scuff;
	float water = smoothstep(0.968,1.019,shore);
	water *= (1.0-dirt)*(1.0-slab)*(1.0-wear.g);
	soil = mix(soil,vec3(0.039,0.035,0.03)*fines_tone,mire*0.81);
	float ripple = texture(grain,vec2(p.x*0.7,p.y*5.0+p.x*0.39)/19.0).r-0.5;
	vec3 reflection = mix(vec3(0.029,0.034,0.033),vec3(0.095,0.123,0.146),
		smoothstep(0.94,1.27,shore+0.11*ripple+0.22*patch));
	soil = mix(soil,reflection*(1.0+0.29*ripple),water);
	slope *= 1.0-water*0.94;
	rough = mix(rough,0.46,mire);
	rough = mix(rough,0.54+0.16*ripple,water);
	// Масляный след на примыкании. Визуальный слой не затрагивает высоту.
	float spill = length(vec2((u+2.13)*1.76,p.y-5.8))+edge*1.71+1.1*(sediment-0.38);
	float oil = (1.0-smoothstep(0.4,1.45,spill))*road;
	soil = mix(soil,vec3(0.028,0.03,0.034),oil*0.8);
	float scar = smoothstep(0.02,0.94,COLOR.b+edge*0.3);
	float cast = smoothstep(0.03,0.76,COLOR.a+edge*0.36);
	soil = mix(soil,vec3(0.053,0.041,0.034)*(0.58+0.68*stone+2.4*peat),scar);
	soil = mix(soil,vec3(0.145,0.098,0.069)*(0.45+1.8*stone+chips),cast);
	slope += (fines.gb-0.5)*(scar+cast);
	float packed = wear.g*(1.0-smoothstep(0.72,1.0,wear.r));
	soil = mix(soil,vec3(0.105,0.083,0.068)*(0.58+2.1*peat+1.38*silt+0.36*sediment),packed);
	rough = mix(rough,0.61,wear.g);
	soil *= 1.0-wear.g*(0.09+0.38*smoothstep(-0.14,0.32,edge));
	if(contact) soil *= 1.0-0.82*wear.r;
	// Гасим тонкие блики за пределами сектора.
	float horizon = smoothstep(121.0,178.0,max(abs(p.x),abs(p.y)));
	slope *= 1.0-0.8*horizon;
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(slope.x,0.0,slope.y,0.0)).xyz*normals);
	ROUGHNESS = mix(mix(rough,0.77,road)-0.29*oil,0.94,horizon);
	if(grid && max(abs(p.x),abs(p.y))<map_size*0.5) {
		vec2 line = abs(fract(p+0.5)-0.5)/max(fwidth(p),vec2(0.001));
		soil = mix(soil,vec3(0.52,0.57,0.47),0.38*(1.0-smoothstep(0.0,0.85,min(line.x,line.y))));
		soil = mix(soil,vec3(1.0,0.53,0.12),1.0-smoothstep(0.1,0.32,abs(max(abs(p.x),abs(p.y))-zone)));
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(soil,vec3(0.0)),vec3(1.0/2.2)) : soil;
}
