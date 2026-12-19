shader_type spatial;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 n = mat3(INV_VIEW_MATRIX)*NORMAL;
	vec2 p = vec2(abs(n.x)>0.5?world.z:world.x,world.y)*vec2(1.14,2.55);
	p.x += mod(floor(p.y),2.)*.5;
	float variation = fract(sin(dot(floor(p),vec2(12.989,78.233)))*413.1);
	vec2 seam = abs(fract(p)-.5);
	float mortar = smoothstep(.43,.5,max(seam.x,seam.y))*(1.-smoothstep(.2,1.,length(fwidth(p))));
	ALBEDO = mix(vec3(.44,.114,.055)*(.78+variation*.36),vec3(.47,.32,.22),mortar);
	ROUGHNESS = .83;
}
