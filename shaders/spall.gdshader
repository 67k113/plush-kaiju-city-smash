shader_type spatial;
render_mode cull_disabled;
uniform bool glass;
instance uniform float age;
instance uniform float spread;
instance uniform vec3 push;

vec3 spin(vec3 p, vec3 axis, float a){
	return p*cos(a)+cross(axis,p)*sin(a)+axis*dot(p,axis)*(1.-cos(a));
}
void vertex(){
	float t = max(0.,age-.13*UV.x);
	float angle = TAU*UV.y;
	vec3 radial = vec3(sin(angle),0.,cos(angle));
	vec3 axis = normalize(radial+vec3(.0,UV.x,.0));
	float phase = angle+t*(4.+21.*UV.x);
	vec3 origin = radial*spread*sqrt(UV.x);
	origin.y = max(.0,MODEL_MATRIX[3].y+spread*(fract(UV.x*19.)-.5));
	vec3 v = radial*(3.+fract(UV.y*43.)*15.)+push*(3.+UV.x*11.);
	v.y += fract(UV.x*7.)*15.;
	// Solve the first ballistic contact and damp the rebound at street level.
	float impact = (v.y+sqrt(v.y*v.y+86.*origin.y))/43.;
	float bounce = max(0.,t-impact);
	float y = max(0.,origin.y+v.y*t-21.5*t*t)+max(0.,(impact*43.-v.y)*.22*bounce-21.5*bounce*bounce);
	vec3 offset = origin+v*(min(t,impact)+min(.38,bounce)*.38);
	offset.y = y-MODEL_MATRIX[3].y+.22;
	phase -= max(0.,bounce-.38)*(4.+21.*UV.x);
	float size = smoothstep(.0,.06,t)*(1.-smoothstep(2.3,3.56,t));
	VERTEX = spin(VERTEX,axis,phase)*size+offset;
	NORMAL = spin(NORMAL,axis,phase);
}
void fragment(){
	ALBEDO = COLOR.rgb;
	ROUGHNESS = glass?.13:.83;
	METALLIC = glass?.68:.03;
}
