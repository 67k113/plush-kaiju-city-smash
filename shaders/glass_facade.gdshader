shader_type spatial;
uniform vec4 tint : source_color = vec4(0.18,0.42,0.62,1.);
uniform vec2 bay = vec2(2.57143,3.51429);
uniform float sill = 12.;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float hash(vec2 p) {
	vec3 h = fract(p.xyx*vec3(.1031,.1030,.0973));
	h += dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
void fragment() {
	vec3 face = mat3(INV_VIEW_MATRIX)*NORMAL;
	vec3 eye = mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 axis = abs(face.x)>0.5 ? vec3(0.,0.,1.) : vec3(1.,0.,0.);
	vec2 grid = vec2(dot(world,axis),world.y-sill)/bay;
	vec2 index = floor(grid);
	float room = hash(index+floor(dot(world,face)));
	vec2 uv = fract(grid);
	// Recess the back wall and ceiling behind the fixed outer window grid.
	vec2 back = uv - vec2(dot(eye,axis),eye.y)*0.19/max(0.32,dot(eye,face));
	float interior = step(0.04,back.x)*step(back.x,0.96)*step(0.07,back.y)*step(back.y,0.94);
	float ceiling = smoothstep(.66,.74,back.y)*interior;
	vec2 edge = min(uv,1.-uv);
	vec2 seam = smoothstep(vec2(.008),vec2(.022)+fwidth(grid)*0.55,edge);
	float pane = seam.x*seam.y;
	float lit = step(.846,room);
	float row = smoothstep(.48,.5,abs(fract(back.y*3.)-.5));
	vec3 glass = tint.rgb*(.48+room*.42+interior*.42+row*.08);
	ALBEDO = mix(vec3(.092,.127,.155),glass,pane);
	METALLIC = .34*pane;
	SPECULAR = .84;
	ROUGHNESS = mix(.49,.135+room*.065,pane);
	EMISSION = vec3(.002,.018,.042)*pane+vec3(1.,.61,.26)*lit*(.14*interior+.53*ceiling)*pane;
}
