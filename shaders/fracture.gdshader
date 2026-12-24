shader_type spatial;
uniform bool masonry;
varying vec3 local;
varying vec3 axis;
void vertex(){
	local = VERTEX;
	axis = NORMAL;
}
float hash(vec2 p){
	vec3 q = fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float value(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p = abs(axis.y)>.6 ? local.xz : (abs(axis.x)>.6 ? local.zy : local.xy);
	float dust = value(p*.77)*.4 + value(p*2.91)*.32 + value(p*8.3)*.28;
	float crack = abs(value(p*.34)+dust*.31-.56);
	float dark = mix(.41,1.,smoothstep(.0,.041,crack));
	if (masonry) {
		vec2 brick = p*vec2(1.14,2.55);
		brick.x+=.5*mod(floor(brick.y),2.);
		vec2 d=abs(fract(brick)-.5);
		float grout = smoothstep(.426,.499,max(d.x,d.y));
		ALBEDO = mix(vec3(.32,.083,.043)*(.62+.65*hash(floor(brick))),vec3(.34,.29,.24),grout);
	} else {
		ALBEDO = vec3(.24,.221,.195);
	}
	ALBEDO *= (.23+1.33*dust)*dark;
	ROUGHNESS = .91;
}
