shader_type spatial;
render_mode cull_disabled;

mat2 hinge(float r){
	return mat2(vec2(cos(r),sin(r)),vec2(-sin(r),cos(r)));
}

void vertex(){
	float side=sign(UV.x);
	float limb=abs(UV.x);
	float t=INSTANCE_CUSTOM.x;
	float active=INSTANCE_CUSTOM.y;
	float age=INSTANCE_CUSTOM.z;
	float outfit=INSTANCE_CUSTOM.w;
	float wave=sin(t)*active;
	float lift=max(0.,cos(t)*side)*active;
	if(limb>.5){
		bool legs=abs(limb-1.)<.1 || abs(limb-3.)<.1;
		vec2 pivot=legs?vec2(.863,.012):vec2(1.36,-.013);
		float swing=legs?(.432*side*wave+.372*lift):(-.388*side*wave);
		if(limb>2.5){
			vec2 joint=legs?vec2(.465,-.026):vec2(1.086,.02);
			float bend=legs?-.811*lift:.13+.104*abs(wave);
			VERTEX.yz=hinge(bend)*(VERTEX.yz-joint)+joint;
			NORMAL.yz=hinge(bend)*NORMAL.yz;
		}
		VERTEX.yz=hinge(swing)*(VERTEX.yz-pivot)+pivot;
		NORMAL.yz=hinge(swing)*NORMAL.yz;
	}
	VERTEX.y-=.067*wave*wave;
	float region=UV.y;
	vec3 cloth=COLOR.rgb;
	vec3 complexion=vec3(.715,.409,.275)*(.39+.064*age);
	vec3 hair=mix(vec3(.018,.012,.01),vec3(.197,.11,.052),fract(age*.33)*.68);
	if (age==7.) hair=vec3(.41,.37,.33);
	if (region< -3.5) COLOR.rgb=cloth*.48;
	else if(region< -2.5) COLOR.rgb=outfit==3.?vec3(.39,.32,.29):vec3(.018,.021,.027);
	else if(region< -1.5) COLOR.rgb=hair;
	else if(region< -.5) COLOR.rgb=mix(cloth,vec3(.023,.036,.057),.91);
	else if(region<.5) COLOR.rgb=complexion;
	else if(region<1.5) COLOR.rgb=cloth*(.67+.029*age);
	else if(region<2.5) COLOR.rgb=vec3(.451,.418,.37);
	else if(region<3.5) {
		if(mod(outfit,3.)!=0.) VERTEX=vec3(0.,1.2,0.);
		COLOR.rgb=vec3(.018,.025,.031)+vec3(.083,.038,.021)*step(1.,outfit);
	} else {
		if(mod(age,4.)!=3.) VERTEX=vec3(0.,1.6,0.);
		COLOR.rgb=hair;
	}
	VERTEX.x*=.93+.03*mod(age,6.);
}

void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.83;
}
