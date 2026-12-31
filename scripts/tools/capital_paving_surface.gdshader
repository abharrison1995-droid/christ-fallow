shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform int surface_kind=1;
uniform vec2 block_size=vec2(.82,.52);

float grain(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

void fragment(){
	vec2 p=UV/block_size;
	float row=floor(p.y);
	p.x+=mod(row,2.0)*.5;
	vec2 cell=floor(p);
	vec2 uv=fract(p);
	float jitter=(grain(cell)*2.0-1.0)*.018;
	float edge=min(min(uv.x,1.0-uv.x),min(uv.y,1.0-uv.y));
	float mortar=smoothstep(.025+jitter,.065+jitter,edge);
	float variation=.85+grain(cell+vec2(17.7,23.4))*.27;
	float weather=grain(floor(UV*14.0))*.09+.91;
	vec3 base=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2))*.70;
	if(surface_kind==2){
		float reeds=.86+.14*grain(vec2(floor(UV.x*23.0),floor(UV.y*4.0)));
		float seam=smoothstep(.028,.06,min(uv.y,1.0-uv.y));
		ALBEDO=base*variation*weather*reeds*mix(.60,1.0,seam);
	}else{
		ALBEDO=base*variation*weather*mix(.43,1.0,mortar);
	}
	ROUGHNESS=1.0;
}
