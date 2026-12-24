shader_type spatial;
render_mode cull_back;
// The card is deep inside the bay, behind the actual surviving slabs and beams.
instance uniform vec3 room_params = vec3(4.,9.,1.);
instance uniform float dissolve_amount = 0.;
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.103,.101,.093));
	q+=dot(q,q.yzx+17.31);
	return fract((q.x+q.y)*q.z);
}
float panel(vec2 p,vec2 half_extent){
	vec2 aa=max(fwidth(p),vec2(.004));
	vec2 v=1.-smoothstep(half_extent-aa,half_extent+aa,abs(p));
	return v.x*v.y;
}
void fragment(){
	if (dissolve_amount>0. && hash(FRAGCOORD.xy)<dissolve_amount) discard;
	vec2 rooms=vec2(UV.x,1.-UV.y)*room_params.xy;
	vec2 cell=floor(rooms);
	float id=hash(cell+room_params.z);
	vec2 p=fract(rooms);
	vec2 shift=vec2(dot(VIEW,TANGENT),dot(VIEW,BINORMAL))*.048/max(.32,dot(VIEW,NORMAL));
	vec2 wall=p-shift;
	float lintel=smoothstep(.73,.9,p.y);
	float aperture=panel(wall-vec2(.5,.57),vec2(.382,.306));
	float frost=step(.6,id)*.25;
	vec3 inside=mix(vec3(.079,.097,.108),vec3(.27,.215,.14),step(.61,id));
	vec3 back=mix(vec3(.026,.038,.046),inside,aperture);
	back*=.64+.29*wall.y+frost;
	float desk=panel(p-vec2(.34,.27),vec2(.31,.042));
	desk+=panel(p-vec2(.146,.14),vec2(.02,.13))+panel(p-vec2(.54,.14),vec2(.02,.13));
	float laptop=panel(p-vec2(.35,.42),vec2(.113,.087));
	float cabinet=panel(p-vec2(.84,.32),vec2(.125,.31));
	float pin=panel(p-vec2(.81,.46),vec2(.021));
	back=mix(back,vec3(.012,.018,.021),clamp(desk+laptop+cabinet,0.,1.));
	back+=vec3(.045,.085,.106)*laptop*step(.3,id)+pin*.14;
	float strip=panel(p-vec2(.5,.902),vec2(.275,.019));
	vec3 light=mix(vec3(.76,.88,.93),vec3(1.,.72,.37),step(.61,id));
	float on=smoothstep(.32,.38,id);
	ALBEDO=back;
	ROUGHNESS=.82;
	EMISSION=back*.46+light*(on*(strip*1.44+lintel*.105)+strip*.035);
}
