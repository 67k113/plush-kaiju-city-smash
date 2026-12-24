shader_type sky;
uniform vec3 sun_dir = vec3(-.93,.18,-.47);
void sky() {
	vec3 v=EYEDIR;
	float y=max(0.,v.y);
	float glow=max(0.,dot(v,normalize(sun_dir)));
	vec3 blush=mix(vec3(1.09,.60,.32),vec3(.62,.43,.48),smoothstep(0.,.26,y));
	vec3 c=mix(blush,vec3(.09,.22,.48),smoothstep(.10,.56,y));
	c+=vec3(.94,.5,.19)*pow(glow,19.);
	c+=vec3(2.4,1.8,.74)*pow(glow,560.);
	c+=vec3(12.,10.,6.)*smoothstep(.99916,.99929,glow);
	if (v.y<0.) c=mix(c,vec3(.16,.14,.17),smoothstep(0.,.14,-v.y));
	COLOR=c;
}
