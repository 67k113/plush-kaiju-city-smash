shader_type sky;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
void sky() {
	vec3 ray=EYEDIR;
	float elevation=clamp(ray.y,0.,1.);
	vec3 lit=normalize(vec3(.68,.42,.58));
	float halo=max(dot(ray,lit),0.);
	vec3 blue=mix(vec3(.85,.91,.98),vec3(.16,.42,.76),smoothstep(.0,.31,elevation));
	blue=mix(blue,vec3(.048,.195,.51),smoothstep(.16,.97,elevation));
	vec2 uv=vec2(.37,.33)+ray.xz*(.071/max(.04,elevation+.068));
	float cloudy=.64*textureLod(weather,uv,0.).r+.36*textureLod(weather,uv*2.39,0.).r;
	float veil=smoothstep(.48,.73,cloudy)*smoothstep(.04,.19,elevation);
	blue=mix(blue,vec3(1.14,1.12,1.08),veil*.66);
	blue+=vec3(.94,.71,.42)*pow(halo,12.)+vec3(3.9,3.,1.8)*pow(halo,470.);
	blue+=vec3(10.,8.,6.)*smoothstep(.99966,.99978,halo);
	// Continue the distant sea below the visible geometry on high camera angles.
	if(ray.y<0.){
		blue=mix(vec3(.85,.91,.98),vec3(.37,.53,.67),smoothstep(0.,.065,-ray.y));
		blue=mix(blue,vec3(.06,.19,.31),smoothstep(.066,.30,-ray.y));
	}
	COLOR=blue;
}
