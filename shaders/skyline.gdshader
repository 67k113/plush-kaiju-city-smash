shader_type spatial;
// Samples are in facade metres. Distant glazing has one analytic reflected
// streetscape per elevation, in addition to Godot's environment reflections.
uniform int style;
uniform vec4 tint : source_color;
uniform sampler2D concrete_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D glass_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D glass_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D gravel_color : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D steel_color : source_color, repeat_enable, filter_linear_mipmap;
instance uniform vec4 facade_dims = vec4(36.,76.,.5,0.);
varying vec3 world;
varying vec3 loc;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	loc=VERTEX;
}
float rand2(vec2 v){
	vec3 p = fract(v.xyx * vec3(.1031,.1030,.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float stripe(float x, float span, float pixel) {
	return 1.-smoothstep(span-pixel,span+pixel,abs(x));
}
void fragment(){
	vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	float seed=facade_dims.z;
	bool curved=facade_dims.w>.5;
	float length_m=facade_dims.x*(curved?PI:1.);
	float height_m=facade_dims.y;
	float across=abs(n.x)>.5?-loc.z*sign(n.x):loc.x*sign(n.z);
	vec2 m=vec2(curved ? UV.x*length_m : across+length_m*.5,loc.y+height_m*.5);
	vec3 tangent=normalize(cross(vec3(0.,1.,0.),n)+vec3(.00001,0.,0.));
	bool heavy=(style==1 || style==4 || style==6);
	bool ribbon=(style==2 || style==5);
	float span_m=(heavy?2.68:1.78)+.52*seed;
	vec2 units=vec2(max(4.,round(length_m/span_m)),max(6.,round(height_m/(3.28+.67*seed))));
	vec2 grid=m*units/vec2(length_m,height_m);
	vec2 panel=floor(grid)+vec2(1238.*seed,round(dot(n.xz,vec2(25.,21.))));
	if(curved) panel.y=floor(grid.y);
	vec2 uv=fract(grid);
	vec2 edge=min(uv,1.-uv);
	vec2 px=clamp(.58*fwidth(grid),vec2(.001),vec2(.32));
	float room=rand2(panel);
	float suite=rand2(floor(panel/vec2(4.,1.)));
	float level=rand2(vec2(floor(grid.y),seed));
	float mech=1.-step(1.,mod(floor(grid.y)+floor(5.*seed),12.+floor(seed*6.)));
	float inset=heavy?.16:.032;
	float sill=heavy?.17:(ribbon?.178:.078);
	float window_x=smoothstep(inset-px.x,inset+px.x,edge.x);
	float window_y=smoothstep(sill-px.y,sill+px.y,edge.y);
	float glass=window_x*window_y*(1.-mech);
	float joint=max(stripe(edge.x,.017,px.x),stripe(edge.y,.009,px.y));
	float liner=max(stripe(edge.x-inset,.018,px.x),stripe(edge.y-sill,.015,px.y));
	float ledge=stripe(uv.y-1.+sill+.027,.044,px.y)*window_x;
	float frost=texture(glass_rough,vec2(m.x*.19,m.y*.16)).r;
	vec2 ripple=(texture(glass_normal,m/5.9).rg-.5)*.038;
	float altitude=smoothstep(4.,159.,world.y);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
	vec3 spec=reflect(-eye,n);
	vec2 ray=vec2(dot(spec,tangent),spec.y);
	vec2 through=ray/max(.27,dot(spec,n));
	vec2 image=vec2(across,world.y)+through*(52.+seed*41.)+vec2(room-.5,suite-.5)*.54+ripple*28.;
	float shaft=floor((image.x+seed*72.)/36.);
	float spire=20.+rand2(vec2(shaft,seed))*115.;
	float land=1.-smoothstep(spire-.68,spire+.68,image.y);
	float ghost=rand2(floor(image/vec2(3.2,3.82)));
	vec3 shade=mix(vec3(.021,.035,.057),tint.rgb,.48+seed*.18);
	vec3 sky=mix(vec3(.42,.53,.60),vec3(.055,.165,.29),smoothstep(-.18,.76,spec.y));
	vec3 mirror=mix(sky,shade*(.49+ghost*.88),land);
	float blind=step(.63,suite)*smoothstep(.36+room*.56-px.y,.36+room*.56+px.y,uv.y);
	float slats=step(.52,fract(uv.y*20.))*(1.-smoothstep(.012,.047,px.y));
	vec3 pane=shade*(.46+.40*room+.25*suite+altitude*.38);
	pane=mix(pane,mirror,.26+.38*pow(1.-clamp(dot(eye,n),.0,1.),2.));
	pane=mix(pane,vec3(.26,.254,.228)*(1.-.28*slats),.65*blind);
	pane*=1.-.35*ledge;
	float sill_shade=stripe(uv.y-sill+.028,.022,px.y)*window_x;
	vec3 stone=texture(concrete_color,vec2(m.x/4.,m.y/4.)).rgb;
	vec3 metal=texture(steel_color,m/7.8).rgb;
	vec3 trim=heavy?mix(tint.rgb*1.65,stone,.44):mix(tint.rgb*(ribbon?.84:1.16),metal,.17);
	trim*=.86+level*.24;
	trim=mix(trim,shade*(.49+.35*step(.51,fract(m.y*4.3))),mech);
	vec3 paint=mix(trim,pane,glass);
	paint=mix(paint,vec3(.014,.022,.029),max(.76*liner,.38*joint));
	paint+=sill_shade*(heavy?.16:.08);
	float crown=smoothstep(1.,7.,m.y+seed);
	paint*=.73+.27*crown;
	ALBEDO=paint;
	ROUGHNESS=mix(.69,.123+.19*frost,glass);
	METALLIC=mix(heavy?.035:.25,.36,glass);
	float occupied=step(.888,suite*.54+room*.22+level*.24);
	float lamp=stripe(uv.y-.754,.023,px.y)*stripe(uv.x-.5,.26,px.x);
	EMISSION=(vec3(.45,.259,.122)*(.61+.62*room)+lamp*vec3(.53,.36,.22))*glass*occupied;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(tangent*(ripple.x+.009*(room-.5))+vec3(0.,ripple.y,0.))*glass);
	if(abs(n.y)>.65){
		ALBEDO=texture(gravel_color,world.xz/6.).rgb*.94;
		METALLIC=.01;
		ROUGHNESS=.83;
		EMISSION=vec3(0.);
	}
}
