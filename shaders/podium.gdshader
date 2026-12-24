shader_type spatial;
varying vec3 loc;
instance uniform vec4 tint : source_color=vec4(.52,.4,.31,1.);
void vertex(){loc=VERTEX;}
void fragment(){
	float x;
	vec3 n=mat3(INV_VIEW_MATRIX)*NORMAL;
	x=abs(n.z)>.5?loc.x:loc.z;
	vec2 q=vec2(x/3.6,loc.y/3.4);
	vec2 p=abs(fract(q)-.5);
	float light=fract(sin(dot(floor(q),vec2(27.1,89.4)))*912.);
	float window=step(p.x,.32)*step(p.y,.355);
	vec3 brick=tint.rgb*(.84+.12*light);
	vec3 glass=vec3(.041,.067,.084)*(.74+light*.88);
	float inner=step(p.x,.27)*step(p.y,.31);
	ALBEDO=mix(brick,mix(vec3(.033),glass,inner),window);
	ROUGHNESS=.76-.43*inner;
	METALLIC=.34*inner;
	EMISSION=vec3(.18,.115,.048)*inner*step(.92,light);
}
