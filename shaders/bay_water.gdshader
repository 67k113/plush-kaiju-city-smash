shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap_anisotropic;

void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y+=.24*sin(world.x*.26+world.z*.092+TIME*1.51)+.17*cos(world.z*.35-TIME*.86);
}

// The same seamless noise used for the smoke also defines the sea surface.
// Independent wind directions keep the swell and its small ripples apart.
vec2 swell(vec2 t){
	return vec2(texture(waves,t).r,texture(waves,t+vec2(.297,.311)).r)-.5;
}
void fragment() {
	vec2 p=world.xz;
	vec2 a=swell(p*vec2(.005,.008)+TIME*vec2(.006,.002));
	vec2 b=swell(p.yx*vec2(.026,.013)+TIME*vec2(.007,-.011)+.06*a);
	vec2 c=swell(p*vec2(.033,.07)+TIME*vec2(-.024,.003)+.09*b);
	float distant=smoothstep(48.,780.,distance(world,CAMERA_POSITION_WORLD));
	vec2 slope=(.31*a+.65*b+.54*c)*(1.-.6*distant);
	NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(slope.x,1.,slope.y));
	float fres=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float d=max(0.,world.x-192.);
	float rolling=sin(d*1.37-TIME*1.58+7.*a.x+b.y*2.);
	float wake=(1.-smoothstep(0.,10.,d))*smoothstep(.12,.54,.86*c.x+.5*b.x+.3*rolling+.21);
	float shelf=smoothstep(0.,105.,d+19.*a.y);
	vec3 water=mix(vec3(.008,.154,.186),vec3(.002,.035,.083),shelf);
	ALBEDO=mix(water*(1.+a.x+.5*b.x),vec3(.76,.92,.98),wake);
	vec3 sun=normalize(mat3(VIEW_MATRIX)*vec3(.78,.41,-.39));
	float glitter=pow(max(0.,dot(reflect(-VIEW,NORMAL),sun)),180.);
	EMISSION=vec3(.035,.095,.145)*fres+vec3(.83,.93,1.)*glitter+.10*max(0.,slope.x)+vec3(.179,.197,.185)*distant*distant;
	ROUGHNESS=.23+.09*b.y+.32*wake;
	SPECULAR=.63;
	METALLIC=.29;
}
