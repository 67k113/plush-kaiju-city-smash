// Unwrapped in building-local metres for the breakable city. World-space
// metres for roads. Rotate normal-map slopes back into the same basis.
// Axis-aligned walls and roads only fetch the dominant projection.
struct Cladding {
	vec3 base;
	vec3 slope;
	float rough;
};

Cladding project_pbr(sampler2D base_tex, sampler2D norm_tex, sampler2D rough_tex, vec3 p, vec3 n) {
	vec3 w = abs(n);
	w *= w;
	w *= w;
	w /= max(.0001,w.x+w.y+w.z);
	Cladding result = Cladding(vec3(0.),vec3(0.),0.);
	if(w.x>.001) {
		vec2 q = vec2(-sign(n.x)*p.z,-p.y);
		result.base += w.x*texture(base_tex,q).rgb;
		vec2 xy = texture(norm_tex,q).rg*2.-1.;
		result.slope += w.x*vec3(0.,xy.y,-sign(n.x)*xy.x);
		result.rough += w.x*texture(rough_tex,q).r;
	}
	if(w.y>.001) {
		vec2 q = vec2(p.x,sign(n.y)*p.z);
		result.base += w.y*texture(base_tex,q).rgb;
		vec2 xy = texture(norm_tex,q).rg*2.-1.;
		result.slope += w.y*vec3(xy.x,0.,-sign(n.y)*xy.y);
		result.rough += w.y*texture(rough_tex,q).r;
	}
	if(w.z>.001) {
		vec2 q = vec2(sign(n.z)*p.x,-p.y);
		result.base += w.z*texture(base_tex,q).rgb;
		vec2 xy = texture(norm_tex,q).rg*2.-1.;
		result.slope += w.z*vec3(sign(n.z)*xy.x,xy.y,0.);
		result.rough += w.z*texture(rough_tex,q).r;
	}
	return result;
}
