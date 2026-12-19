shader_type spatial;
uniform vec4 asphalt : source_color = vec4(.20,.24,.30,1.);
uniform bool paving = false;
varying vec2 city;
void vertex() { city = (MODEL_MATRIX*vec4(VERTEX,1.)).xz; }

float line(float d,float w) {
	float aa = clamp(fwidth(d)*.55,.01,.36);
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}

void fragment(){
	vec2 p = abs(city);
	float s = min(p.x,p.y);
	float t = max(p.x,p.y);
	float grain = fract(52.982*fract(dot(floor(city*6.),vec2(.06711,.00584))));
	vec3 base = asphalt.rgb*(.9+grain*.20);
	if (paving) {
		vec2 tile = abs(mod(city,2.)-1.);
		base *= 1.0-.22*line(min(tile.x,tile.y),.045);
	} else {
		float avenue = step(s,13.)*step(15.,t);
		float center = line(s-.29,.11)*avenue;
		float crossing = line(t-19.,2.7)*step(s,12.)*step(.88,mod(s+.25,2.1));
		float stop = line(t-23.,.29)*step(s,12.);
		float block = step(t,135.)*step(s,20.);
		float divider = line(t-72.,.14)*block+line(s-72.,.14)*block;
		float side_lane = (line(t-65.,.14)+line(t-79.,.14))*step(3.,mod(s,8.))*block;
		base = mix(base,vec3(.90,.55,.09),max(center,min(1.,divider)));
		base = mix(base,vec3(.76,.77,.72),max(max(crossing,stop),side_lane)*.91);
	}
	ALBEDO = base;
	ROUGHNESS = .82;
}
