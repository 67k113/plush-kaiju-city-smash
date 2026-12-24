shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaf: source_color, filter_linear_mipmap;
uniform sampler2D mask: filter_linear_mipmap;
uniform sampler2D bark: source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain: hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool distant=false;
uniform float turbulence=1.;
varying vec3 trunk;
varying float distance_m;
varying float tint;

void vertex(){
	trunk=VERTEX;
	vec3 at=MODEL_MATRIX[3].xyz;
	float seed=dot(at.xz,vec2(.4312,.0671));
	tint=fract(sin(seed)*761.72);
	distance_m=distance(CAMERA_POSITION_WORLD,at);
	if(UV.x>=0.){
		float breeze=sin(TIME*1.87+seed+VERTEX.y*.69)+.27*cos(TIME*3.15+VERTEX.z*3.);
		VERTEX.x+=.065*turbulence*breeze*UV.x;
		VERTEX.z+=.045*turbulence*breeze*UV.x;
	}
}

void fragment(){
	if(UV.x<0.){
		vec2 q=vec2(atan(trunk.x,trunk.z+.00001)*.149,trunk.y*.2);
		ALBEDO=mix(COLOR.rgb,texture(bark,q).rgb,.7)*1.26;
		NORMAL=normalize(NORMAL+vec3(texture(grain,q).rg-.5,0.)*.47);
		ROUGHNESS=.89;
	}else{
		float alpha=texture(mask,UV).r;
		float far=smoothstep(21.,96.,distance_m);
		if(alpha<mix(.34,distant?.195:.229,far)) discard;
		vec3 sample_rgb=texture(leaf,UV).rgb/max(.31,alpha);
		vec3 color=mix(sample_rgb,vec3(.108,.175,.051),far*.25);
		color*=mix(vec3(.68,.94,1.45),vec3(1.18,1.,1.15),tint);
		float dapple=.88+.12*sin(4.4*trunk.x+2.1*trunk.y+cos(4.7*trunk.z));
		ALBEDO=COLOR.rgb*color*1.46*dapple;
		EMISSION=ALBEDO*vec3(.125,.145,.18);
		ROUGHNESS=.75;
	}
	SPECULAR=.19;
}
