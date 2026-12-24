shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D texture_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
varying flat float age;
varying flat float depth;
varying flat vec2 seed;
void vertex() {
	age=clamp(INSTANCE_CUSTOM.y,0.,1.);
	float theta=INSTANCE_CUSTOM.x;
	float scale=length(MODEL_MATRIX[0].xyz);
	vec4 center=VIEW_MATRIX*MODEL_MATRIX[3];
	depth=-center.z;
	seed=fract(vec2(float(INSTANCE_ID)*.234,float(INSTANCE_ID)*.726));
	vec2 corner=mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)))*VERTEX.xy;
	POSITION=PROJECTION_MATRIX*(center+vec4(corner*scale*(.67+.62*age),0.,0.));
}

void fragment() {
	vec2 uv=UV-.5;
	float dist=dot(uv,uv)*4.;
	vec2 point=vec2(.36,.51)*uv+seed+vec2(.0,age*.19);
	float roll=texture(texture_noise,point).r;
	float fine=texture(texture_noise,point*4.2+roll*.07-vec2(0.,age*.41)).r;
	float pattern=.56*roll+.44*fine;
	float foam=smoothstep(.21,.61,pattern-.28*dist);
	vec4 world=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,textureLod(depth_map,SCREEN_UV,0.).r,1.);
	float soft=smoothstep(.0,1.8,-world.z/world.w-depth)*smoothstep(.0,5.,depth);
	ALBEDO=mix(vec3(.30,.59,.67),vec3(1.26,1.32,1.39),smoothstep(.24,.73,pattern));
	ALPHA=.71*foam*soft*(1.-smoothstep(.14,1.,dist))*(1.-smoothstep(.36,.98,age));
}
