shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D nap : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 plush_color : source_color = vec4(0.94,0.85,0.75,1.);
uniform float dirt_scorch_amount : hint_range(0.,0.85) = 0.;
uniform vec4 fuzz_color : source_color = vec4(1.,0.76,0.43,1.);

void fragment() {
	vec3 soft = texture(nap,UV).rgb;
	vec2 yarn = texture(nap,vec2(-UV.y,UV.x)*2.6).rg;
	float edge = pow(1.0-clamp(dot(NORMAL,VIEW),0.,1.),3.1);
	float tuft = clamp(soft.g*0.6+yarn.r*0.4,0.,1.);
	float smoke = dirt_scorch_amount*(0.77+tuft*0.33);
	ALBEDO = plush_color.rgb*(0.93+tuft*0.14)*(1.0-smoke);
	NORMAL_MAP = vec3(mix(soft.rg,yarn,0.22),1.0);
	NORMAL_MAP_DEPTH = 0.86;
	ROUGHNESS = 0.93;
	SPECULAR = 0.16;
	EMISSION = fuzz_color.rgb*edge*(0.53+tuft)*(1.0-smoke*0.76);
}
