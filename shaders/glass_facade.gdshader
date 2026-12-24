shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/triplanar.gdshaderinc"
uniform sampler2D glass_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D glass_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D glass_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D steel_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D steel_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D steel_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gravel_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gravel_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gravel_rough : repeat_enable, filter_linear_mipmap_anisotropic;

instance uniform float crack_amount = 0.;
instance uniform vec3 crack_origin = vec3(0.);
instance uniform float dissolve_amount = 0.;
const float BAYER[16] = float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
varying vec3 original;

uniform vec4 tint : source_color = vec4(0.18,0.42,0.62,1.);
uniform vec2 bay = vec2(2.57143,3.51429);
uniform float sill = 12.;
varying vec3 world;
varying vec3 local;
uniform vec2 collapse_clock = vec2(0.);
instance uniform vec4 collision_burst = vec4(0.);
instance uniform vec3 split_pivot = vec3(0.);
void vertex() {
	local = VERTEX;
	original = NORMAL;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(collision_burst.w>0.) {
		// Each submesh shares its blade cuts and a stable group id (UV.y).
		float t=max(0.,collapse_clock.x-collision_burst.w);
		float id=round(UV.y);
		float angle=id*1.5708+dot(split_pivot,vec3(.73,.11,.52));
		vec3 normal=collision_burst.xyz;
		vec3 axis=normalize(vec3(cos(angle),.4,sin(angle)));
		vec3 center=(MODEL_MATRIX*vec4(split_pivot,1.)).xyz;
		vec3 velocity=axis*(5.+mod(id*3.2,5.))+normal*8.;
		float spin=(2.3+id*.64)*min(t,.58);
		vec3 d=world-center;
		vec3 spun=d*cos(spin)+cross(axis,d)*sin(spin)+axis*dot(axis,d)*(1.-cos(spin));
		vec3 pos=center+velocity*min(t,.85)+spun*(1.-.49*smoothstep(.0,.34,t));
		pos.y=max(.08,pos.y-29.*t*t);
		VERTEX=(inverse(MODEL_MATRIX)*vec4(pos,1.)).xyz;
		world=pos;
	}
}
float hash(vec2 p) {
	vec3 h = fract(p.xyx*vec3(.1031,.1030,.0973));
	h += dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
// Stamps are in the building's original coordinates so a wound continues
// across the sector seams and travels with each released slab.
instance uniform vec4 cut0 = vec4(0.);
instance uniform vec4 cut1 = vec4(0.);
instance uniform vec4 cut2 = vec4(0.);
instance uniform vec4 cut3 = vec4(0.);
instance uniform vec4 cut4 = vec4(0.);
instance uniform vec4 cut5 = vec4(0.);
instance uniform vec4 cut6 = vec4(0.);
instance uniform vec4 cut7 = vec4(0.);
instance uniform vec2 tear_plane = vec2(0.);
instance uniform vec3 lot_origin = vec3(0.);
instance uniform float fatigue = 0.;

// Linear interpolation on a triangular lattice gives chipped facets at
// several scales. Use local coordinates for stable, shadow-casting edges.
float chipped(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	vec2 d=step(f.yx,f.xy);
	return hash(i)*(1.-max(f.x,f.y))+hash(i+d)*abs(f.x-f.y)+hash(i+1.)*min(f.x,f.y);
}
float wound(vec4 strike, int material_id) {
	vec3 d=local-strike.xyz;
	float radius=strike.w;
	if(dot(d,d)>radius*radius*4.6) return 1000.;
	// Tilt the fracture slightly with the strike. A corner hit wraps onto
	// the next wall while a face hit leaves the far elevation undamaged.
	vec2 plane=vec2(local.x+.81*local.z,local.y);
	// Keep the angle stable deep inside the cavity as well as on the front.
	vec2 q=vec2(abs(strike.x)>abs(strike.z)?d.z:d.x,d.y);
	float seed=dot(strike.xyz,vec3(.813,.237,.491));
	float lean=.27*sin(seed);
	float angle=atan(q.y,q.x+.0001);
	float profile=1.+.135*sin(3.*angle+seed)+.088*cos(7.*angle-seed)+.043*cos(13.*angle);
	float scale=max(3.,radius);
	float chips=(chipped(plane*2.55/scale)-.5)*.52+
		(chipped(plane*6.7/scale)-.5)*.31+(chipped(plane*18.1/scale)-.5)*.14;
	d.y=d.y*.83+lean*q.x;
	float strength=1.;
	if(material_id==5) strength=.73;
	if(material_id==6) strength=.55;
	if(material_id==3) strength=.87;
	return length(d)-radius*(profile+chips)*strength;
}

float damage(int kind) {
	float dist=1000.;
	if(cut0.w>0.) dist=wound(cut0,kind);
	if(cut1.w>0.) dist=min(dist,wound(cut1,kind));
	if(cut2.w>0.) dist=min(dist,wound(cut2,kind));
	if(cut3.w>0.) dist=min(dist,wound(cut3,kind));
	if(cut4.w>0.) dist=min(dist,wound(cut4,kind));
	if(cut5.w>0.) dist=min(dist,wound(cut5,kind));
	if(cut6.w>0.) dist=min(dist,wound(cut6,kind));
	if(cut7.w>0.) dist=min(dist,wound(cut7,kind));
	if(tear_plane.y!=0.){
		float h=tear_plane.y*(local.y-tear_plane.x);
		if(h<9.){
			vec2 u=local.xz+tear_plane.x;
			float torn=chipped(u*.19)*5.4+chipped(u*.71)*2.4+chipped(u*1.96)*.99;
			if(kind==5 || kind==6) torn*=kind==5?.47:.23;
			dist=min(dist,h-torn);
		}
	}
	return dist;
}

uniform vec4 blocks[20];

// Ray against the other lots. Approximate their facades even outside the screen.
vec3 reflected_city(vec3 ray) {
	vec3 inv = sign(ray)/max(abs(ray),vec3(.0001));
	float nearest = 320.;
	vec4 hit = vec4(0.);
	for (int i=0; i<20; i++) {
		vec4 b = blocks[i];
		if (b.w<=0.) {continue;}
		vec3 center = vec3(b.x,b.w*.5,b.y);
		vec3 half_size = vec3(b.z,b.w*.5,b.z);
		vec3 delta = (center-world)*inv;
		vec3 r = half_size*abs(inv);
		vec3 a = delta-r;
		vec3 z = delta+r;
		float d = max(a.x,max(a.y,a.z));
		if (d>1. && d<nearest && d<min(z.x,min(z.y,z.z))) {
			nearest = d;
			hit = b;
		}
	}
	if (hit.w<1.) {
		return mix(vec3(.012,.023,.041),vec3(.31,.45,.62),smoothstep(-.25,.24,ray.y));
	}
	vec3 p = world+nearest*ray;
	if (p.y>hit.w-.05) {return vec3(.11,.14,.16);}
	bool side = abs(p.x-hit.x)>hit.z-.05;
	vec2 uv = vec2(side?p.z:p.x,p.y)/vec2(2.6,3.5);
	vec2 f = fract(uv);
	float room = hash(floor(uv));
	float frame = max(step(.92,f.x),step(.88,f.y));
	vec3 wall = hit.w>60. ? vec3(.038,.082,.13) : vec3(.15,.082,.055);
	vec3 window = wall*(.36+room*.73)+step(.962,room)*vec3(.44,.26,.12);
	return mix(window,vec3(.29,.31,.32),frame*.62)*(side?.62:1.25);
}

#include "res://shaders/shop_window.gdshaderinc"

void fragment() {
	ivec2 xy = ivec2(mod(FRAGCOORD.xy,4.));
	float since_contact=collision_burst.w>0.?max(0.,collapse_clock.x-collision_burst.w):0.;
	float fading=max(max(dissolve_amount,collapse_clock.y),smoothstep(.45,1.15,since_contact));
	if (fading > (BAYER[xy.x+4*xy.y]+.5)/16.) discard;
	int kind=int(round(UV.x));
	float surface_distance=damage(kind);
	if(surface_distance<0.) discard;
	vec3 face = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 eye = mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 axis = abs(face.x)>0.5 ? vec3(0.,0.,1.) : vec3(1.,0.,0.);
	float span = bay.x>2.5 ? 18. : (bay.x>1.8 ? 12. : 9.);
	float horizontal = (abs(original.x)>.5?local.z:local.x)+span;
	// The lot address is stable for intact sectors, torn slabs and debris.
	// It doubles as the variation seed without consuming another instance slot.
	float lot = hash(lot_origin.xz+vec2(.731,3.17));
	float variant = hash(lot_origin.zx-vec2(.3,.17));
	float frontage = span>14.?mix(12.,18.,lot):(span>11.?mix(9.,14.,lot):mix(9.,13.,lot));
	vec2 module=vec2(span*2./round(frontage),bay.y);
	vec2 grid = vec2(horizontal,local.y-sill)/module;
	vec2 index = floor(grid);
	float room_seed = floor(dot(local+lot_origin,original)+.02)+lot*43.;
	float room = hash(index+room_seed);
	vec2 uv = fract(grid);
	// Recess the back wall and ceiling behind the fixed outer window grid.
	vec2 back = uv - vec2(dot(eye,axis),eye.y)*0.19/max(0.32,dot(eye,face));
	float interior = step(0.04,back.x)*step(back.x,0.96)*step(0.07,back.y)*step(back.y,0.94);
	float ceiling = smoothstep(.66,.74,back.y)*interior;
	vec2 edge = min(uv,1.-uv);
	vec2 seam = smoothstep(vec2(.008),vec2(.022)+fwidth(grid)*0.55,edge);
	float pane = seam.x*seam.y;
	float suite = hash(floor(index/vec2(4.,1.))+room_seed);
	float lit = step(.88,suite*.72+room*.28);
	float blinds = step(.65,suite)*step(1.3-suite,uv.y);
	float row = smoothstep(.48,.5,abs(fract(back.y*3.)-.5));
	// Keep the distant skyline diffuse so the reflection probe captures structure.
	float near_glass = step(1.,sill);
	float shade = .36+suite*.28+interior*.26+room*.08+row*.08;
	vec3 finish=mix(vec3(.53,.84,1.19),vec3(1.32,1.18,.96),variant);
	finish=mix(finish,vec3(.79,1.21,1.02),step(.78,lot)*.65);
	vec3 glass = tint.rgb*shade*mix(1.28,.60,near_glass)*finish;
	glass = mix(glass,vec3(.23,.25,.25),blinds*.39);
	glass *= .7+.3*smoothstep(.08,.19,uv.y);
	ALBEDO = mix(vec3(.092,.127,.155),glass,pane);
	// Small changes in pane angle break up continuous reflections.
	vec2 bend = (uv-.5)*.016 + vec2(room-.5,suite-.5)*.013;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*(axis*bend.x+vec3(0.,bend.y,0.))*near_glass*pane);
	METALLIC = mix(.18,.64,near_glass)*pane;
	SPECULAR = .94;
	ROUGHNESS = mix(.49,mix(.34,.075+room*.045,near_glass),pane);
	vec3 reflected = vec3(0.);
	vec3 coords = local+vec3(11.95*lot,0.,11.63*variant);
	mat3 local_to_view = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	float grime=(1.-smoothstep(.25,4.1,local.y))*(.2+.64*chipped(vec2(horizontal*1.32,local.y*.7)+lot));
	if (near_glass>.5 && abs(UV.x-1.)<.25) {
		vec3 ray = reflect(-eye,mat3(INV_VIEW_MATRIX)*NORMAL);
		reflected = reflected_city(ray)*(.37+.45*(1.-max(0.,dot(eye,face))))*pane;
		Cladding curtain=project_pbr(glass_color,glass_normal,glass_rough,
			(local+vec3(span,-sill,span))/vec3(module.x*16.,module.y*12.,module.x*16.),original);
		NORMAL=normalize(NORMAL+local_to_view*curtain.slope*.098);
		ROUGHNESS+=.11*curtain.rough;
		ALBEDO=mix(ALBEDO,curtain.base*finish,.115);
		// Recessed spandrel, blinds, occasional non-reflective replacement panels.
		float spandrel = 1.-smoothstep(.08,.16,uv.y);
		float infill = step(.95,hash(floor(index*vec2(.43,.24))+lot*53.));
		ALBEDO*=1.-spandrel*.29;
		ALBEDO=mix(ALBEDO,vec3(.133,.162,.169)*finish,infill*.68);
		reflected*=1.-infill*.81;
		ROUGHNESS+=infill*.26;
		float slats=smoothstep(.42,.5,abs(fract(uv.y*18.)-.5))*(1.-smoothstep(.016,.06,fwidth(grid.y)));
		ALBEDO+=blinds*slats*vec3(.14,.121,.097)*pane;
	}
	EMISSION = reflected+vec3(.001,.006,.011)*pane+vec3(1.,.61,.26)*lit*(.14*interior+.53*ceiling)*pane;

	vec2 plane=vec2(horizontal,local.y);
	if (kind!=1){
		ALBEDO=COLOR.rgb;
		ROUGHNESS=.72;
		METALLIC=.02;
		SPECULAR=.45;
		EMISSION=vec3(0.);
		if (kind==2){
			vec2 brick=plane*vec2(1.14,2.55);
			brick.x+=.5*mod(floor(brick.y),2.);
			vec2 f=abs(fract(brick)-.5);
			float seam2=smoothstep(.43,.5,max(f.x,f.y))*(1.-smoothstep(.2,1.,length(fwidth(brick))));
			Cladding masonry=project_pbr(brick_color,brick_normal,brick_rough,coords/3.25,original);
			vec3 clay=mix(vec3(.64,.39,.37),vec3(1.15,.96,.83),lot);
			if(variant<.27) clay=vec3(1.05,.88,.78);
			ALBEDO=mix(masonry.base*clay,COLOR.rgb*(.72+.36*hash(floor(brick))),.27);
			ALBEDO*=1.-.08*seam2;
			NORMAL=normalize(NORMAL+local_to_view*masonry.slope*.82);
			ROUGHNESS=clamp(masonry.rough,.58,.96);
		}else if(kind==3){
			Cladding alloy=project_pbr(steel_color,steel_normal,steel_rough,coords/1.4,original);
			float brass=step(.65,COLOR.r)*step(COLOR.b,.13);
			vec3 accent=mix(vec3(.055,.135,.15),vec3(.69,.38,.115),step(.45,variant));
			if(lot<.26) accent=vec3(.54,.57,.56);
			ALBEDO=mix(COLOR.rgb,accent,brass)*(.93+.38*alloy.base.r);
			NORMAL=normalize(NORMAL+local_to_view*alloy.slope*.13);
			METALLIC=.64; ROUGHNESS=.18+.29*alloy.rough;
		}else if(kind==4){
			float angle=clamp(dot(eye,face),.02,1.);
			vec2 slope=-vec2(dot(eye,axis),eye.y)/max(.16,angle);
			vec3 inside=shop_window(plane,slope,span,variant,angle);
			vec3 outside=reflected_city(reflect(-eye,face));
			float strip=step(abs(local.y-1.49),.041)*step(.07,fract(horizontal*2.4));
			float fresnel=.13+.37*pow(1.-angle,3.);
			ALBEDO=vec3(.016,.033,.039)+vec3(.21,.19,.156)*strip;
			EMISSION=mix(inside,outside,fresnel)*(.93-.53*strip);
			ROUGHNESS=.097+.051*room;
			METALLIC=.38;
			SPECULAR=.87;
		}else if(kind==5 || kind==6){
			Cladding core=project_pbr(concrete_color,concrete_normal,concrete_rough,coords/3.5,original);
			ALBEDO=mix(COLOR.rgb,core.base,.37);
			ROUGHNESS=.67+.28*core.rough;
			NORMAL=normalize(NORMAL+local_to_view*core.slope*.85);
			EMISSION=COLOR.rgb*.29;
		}else if(kind==8){
			ROUGHNESS=.12;
			METALLIC=.53;
			EMISSION=vec3(.018,.04,.065);
		}else if(kind==7){
			EMISSION=COLOR.rgb*.87;
		}else if(kind==0){
			if(original.y>.85 && local.y>(span>14.?134.:(span>11.?45.:23.))){
				Cladding ballast=project_pbr(gravel_color,gravel_normal,gravel_rough,coords/3.1,original);
				ALBEDO=ballast.base*.74;
				NORMAL=normalize(NORMAL+local_to_view*ballast.slope*.86);
				ROUGHNESS=ballast.rough;
			} else {
				Cladding cast_wall=project_pbr(concrete_color,concrete_normal,concrete_rough,coords/3.8,original);
				ALBEDO*=.67+1.43*cast_wall.base.r;
				if(COLOR.g>COLOR.r*1.75) {
					vec3 paint=mix(vec3(.014,.22,.25),vec3(.39,.134,.05),smoothstep(.28,.72,lot));
					ALBEDO=mix(ALBEDO,paint,.69);
				}
				ROUGHNESS=cast_wall.rough;
				NORMAL=normalize(NORMAL+local_to_view*cast_wall.slope*.53);
			}
		}
	}
	ALBEDO*=1.-grime*.56;
	ROUGHNESS=clamp(ROUGHNESS+grime*.19,.055,.99);
	if(crack_amount>.01 && kind<=4){
		vec3 delta=local-crack_origin;
		vec2 p=vec2(abs(original.x)>.5?delta.z:delta.x,delta.y);
		float len=length(delta);
		float r=length(p)+.001;
		float a=atan(p.y,p.x+.0001);
		float fan=a*2.54648+.12*sin(2.45*r+a*6.)+.047*sin(6.57*r+a*5.);
		float ray=abs(fract(fan)-.5)*r*.36;
		float rings=abs(fract(2.6*log(1.+r)+.138*sin(a*13.)+.083*sin(a*19.+r))-.5)*(.65+.11*r);
		float line=min(ray,rings);
		float splinter=(1.-smoothstep(.014,.057+.36*fwidth(line),line))*(1.-smoothstep(1.,13.,len));
		float opacity=crack_amount*(crack_amount<.7?.59:1.)*max(splinter,1.-smoothstep(.0,1.35,len));
		ALBEDO=mix(ALBEDO,vec3(.62,.76,.8),opacity);
		EMISSION+=vec3(.32,.45,.51)*opacity;
		NORMAL=normalize(NORMAL+vec3(sin(fan),cos(fan),sin(r))*opacity*.54);
	}

	if (cut0.w>0. || tear_plane.y!=0.) {
		float edge_damage=1.-smoothstep(.05,2.7,surface_distance);
		vec2 p=vec2(local.x+local.z,local.y);
		float flake=hash(floor(p*vec2(12.,8.)));
		// Carbon deposits remain in the local tear mask after a floor
		// breaks away from its original decal and starts to tumble.
		float soot=1.-smoothstep(.15,1.92+1.78*chipped(p*1.1),surface_distance);
		ALBEDO=mix(ALBEDO,vec3(.038,.027,.023),soot*(.43+.23*flake));
		EMISSION*=1.-soot*.64;
		ROUGHNESS=min(.96,ROUGHNESS+soot*.36);
		float rim=1.-smoothstep(.035,.085+.16*flake,surface_distance);
		if(kind==1 || kind==4) {
			float frost=rim+.42*edge_damage*step(.54,flake);
			ALBEDO=mix(ALBEDO,vec3(.37,.54,.61),frost*.68);
			EMISSION+=vec3(.34,.53,.63)*frost;
			ROUGHNESS+=.32*edge_damage;
		} else {
			ALBEDO*=1.-edge_damage*.48;
			EMISSION+=vec3(.19,.134,.079)*(rim+.26*edge_damage*flake);
		}
	}
	float stress_damage=abs(fatigue);
	if(fatigue<0.) stress_damage=.8+.35*smoothstep(.0,.78,collapse_clock.x+fatigue)+.74*smoothstep(.0,.4,since_contact);
	if(stress_damage>.01 && kind<=4) {
		vec2 p=vec2(local.x+local.z,local.y);
		float stress=chipped(p*vec2(.16,.21))+.22*chipped(p*.85)+.1*chipped(p*2.32);
		float gap=stress-.42*stress_damage;
		if(gap<0.) discard;
		EMISSION+=vec3(.16,.21,.23)*stress_damage*(1.-smoothstep(.016,.053,gap));
		ROUGHNESS+=.17*stress_damage;
	}
}
