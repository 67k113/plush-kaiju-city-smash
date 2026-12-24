shader_type spatial;
// Worn steel turntable with a painted hazard stripe and a raised inner rail.
uniform sampler2D plate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 loc;
void vertex(){loc=VERTEX;}
void fragment(){
	float r=length(loc.xz);
	float a=atan(loc.x,loc.z+.0001)/TAU;
	vec3 metal=texture(plate,loc.xz/5.).rgb;
	float scuff=clamp(metal.r*1.62+.21,.29,.94);
	vec3 coat=mix(vec3(.021,.031,.045),vec3(.104,.139,.159),step(5.,r));
	float warning=step(6.34,r)*step(r,7.68);
	float stripe=step(.48,fract(a*23.+r*.38));
	coat=mix(coat,mix(vec3(.029,.03,.033),vec3(.94,.476,.042),stripe),warning);
	coat*=1.-.66*step(.967,fract(a*16.))*step(4.8,r);
	float ledge=1.-smoothstep(.08,.12,min(abs(r-5.7),abs(r-8.16)));
	ALBEDO=mix(coat,vec3(.43,.47,.49),ledge)*scuff;
	ROUGHNESS=.36+.26*scuff;
	METALLIC=.61-.44*warning;
}
