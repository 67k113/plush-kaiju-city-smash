shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D eddies : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform bool reduced = false;
uniform bool soot = false;
uniform bool refinery_smoke = false;
varying flat float phase;
varying flat float depth;
varying flat vec2 offset;

void vertex() {
	phase = clamp(INSTANCE_CUSTOM.y,0.,1.);
	float theta = INSTANCE_CUSTOM.x;
	float scale = length(MODEL_MATRIX[0].xyz);
	vec4 center = VIEW_MATRIX*MODEL_MATRIX[3];
	depth = -center.z;
	offset = fract(MODEL_MATRIX[3].xz*.013 + vec2(float(INSTANCE_ID)*.27,float(INSTANCE_ID)*.752));
	vec2 corner = mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)))*VERTEX.xy;
	float growth = soot ? mix(.37,1.34,sqrt(phase)) : (.14+.88*smoothstep(.0,.31,phase))*(1.-.26*phase);
	POSITION = PROJECTION_MATRIX*(center + vec4(corner*growth*scale,0.,0.));
}

void fragment() {
	vec2 uv = UV-.5;
	float dist = dot(uv,uv)*4.;
	vec2 point = uv*.51+offset+vec2(0.,phase*(soot?.15:.36));
	float curl = texture(eddies,point).r;
	float fine = texture(eddies,point*2.72+curl*.13-vec2(0.,phase*.47)).r;
	float hot = .65*curl+.35*fine;
	// Let thin tendrils cool first. The core turns to smoke before
	// the hot fragments disappear, uncovering the impact point.
	float plume = hot*.96-.57*dist;
	float z = textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 view = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float fade = smoothstep(.0,2.2,-view.z/view.w-depth)*smoothstep(2.,8.,depth);
	float a = 0.;
	vec3 col;
	if (soot) {
		float shade = clamp(hot+.24*(.5-uv.y)+phase*.22,.0,1.);
		col = mix(vec3(.014,.011,.010),vec3(.24,.22,.19),shade*shade);
		if(refinery_smoke){
			col=mix(vec3(.008,.006,.005),vec3(.16,.14,.13),shade*shade);
			a=.82*smoothstep(.09,.44,plume)*smoothstep(.0,.08,phase)*(1.-smoothstep(.46,1.,phase));
		} else a = .58*smoothstep(.13,.49,plume)*smoothstep(.01,.18,phase)*(1.-smoothstep(.44,1.,phase));
	} else {
		float heat = plume-.44*phase+.14;
		col = mix(vec3(.075,.032,.012),vec3(2.8,.244,.009),smoothstep(.14,.35,heat));
		col = mix(col,vec3(5.7,1.82,.15),smoothstep(.35,.54,heat));
		col = mix(col,vec3(8.6,5.6,2.75),smoothstep(.50,.71,heat));
		a = smoothstep(.035,.32,heat)*(1.-smoothstep(.46,.98,phase));
	}
	ALBEDO = reduced && !soot ? min(col*.42, vec3(.96,.43,.18)) : col;
	ALPHA = a*fade*(1.-smoothstep(.64,1.,dist));
}
