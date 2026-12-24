shader_type spatial;
varying vec3 pos;
void vertex(){
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
float noise(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment() {
	vec3 normal = mat3(INV_VIEW_MATRIX)*NORMAL;
	vec3 eye = mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 axis = abs(normal.x)>.5 ? vec3(0.,0.,1.) : vec3(1.,0.,0.);
	float ndv = max(.18,dot(eye,normal));
	vec2 wall = vec2(dot(pos,axis),pos.y)-vec2(dot(eye,axis),eye.y)*1.7/ndv;
	vec2 uv = fract(wall*vec2(.34,.18));
	float rack = step(.16,uv.x)*step(uv.x,.94)*step(.22,uv.y)*step(uv.y,.68);
	float stock = noise(floor(wall*vec2(4.,1.8)));
	float shelf = step(.88,fract(wall.y*1.8));
	float light = step(.86,uv.y)*step(uv.y,.91)*step(.18,uv.x)*step(uv.x,.87);
	vec3 warm = vec3(1.,.51,.187);
	vec3 display = warm*(.042+.15*uv.y+light*1.8);
	display += rack*mix(vec3(.28,.18,.11)*stock,vec3(.035),shelf);
	ALBEDO = vec3(.067,.109,.148);
	EMISSION = display*ndv*.77;
	METALLIC = .53;
	ROUGHNESS = .147;
	SPECULAR = .86;
}
