shader_type spatial;
#include "res://shaders/triplanar.gdshaderinc"
uniform sampler2D asphalt_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_rough : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 metres;
uniform vec4 asphalt : source_color = vec4(.20,.24,.30,1.);
uniform bool coastal = false;
uniform bool paving = false;
varying vec2 city;
void vertex() { metres = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz; city=metres.xz; }

float line(float d,float w) {
	float aa = clamp(fwidth(d)*.55,.01,.36);
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float noise(vec2 p){
	vec2 i = floor(p);
	vec2 u = fract(p);
	u = u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}

void fragment(){
	vec2 p = abs(city);
	float s = min(p.x,p.y);
	float t = max(p.x,p.y);
	float pixel = length(fwidth(city));
	float coarse = noise(city*.24);
	float grit = noise(city*3.7);
	float grain = mix(hash(floor(city*31.)),.5,smoothstep(.025,.12,pixel));
	float weather = .50*coarse+.30*grit+.20*grain;
	vec3 n = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	Cladding surface;
	float rain = smoothstep(.48,.78,noise(city*.069+coarse*.12));
	if (paving) {
		surface=project_pbr(concrete_color,concrete_normal,concrete_rough,metres/3.75,n);
	} else {
		// Break long periodic joints with a slow offset, never per-pixel UV jitter.
		vec3 p3=metres/5.9;
		p3.xz+=vec2(sin(city.y*.139),cos(city.x*.125))*.115;
		surface=project_pbr(asphalt_color,asphalt_normal,asphalt_rough,p3,n);
	}
	vec3 base = mix(asphalt.rgb,surface.base*(paving?1.52:.63),.79)*(.63+.72*weather);
	float rough = clamp(surface.rough*.58+.34,.46,.94);
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*surface.slope*(paving?.64:.50));
	if (paving) {
		vec2 grid = city/vec2(1.25,.75);
		grid.x += .5*mod(floor(grid.y),2.);
		vec2 tile = abs(fract(grid+.5)-.5);
		base *= .85+.27*hash(floor(grid));
		base *= 1.-.52*line(min(tile.x,tile.y),.021)*(1.-smoothstep(.2,.85,pixel));
	} else if (coastal) {
		float x = abs(city.x+10.);
		float z = abs(city.y);
		float main_road = step(x,22.)*(1.-step(z,13.));
		float cross_road = step(z,12.)*step(22.,x);
		float plain = step(105.,city.x);
		float side_z=min(abs(z-78.),abs(z-146.));
		float across=step(side_z,8.)*step(city.x,106.);
		float street = max(main_road,cross_road)*(1.-across);
		float along = mix(x,z,main_road);
		float lateral = mix(z,x,main_road);
		float stripe = line(abs(lateral-.36),.11)*street;
		float dashed = line(mod(lateral+2.6,5.2)-2.6,.12)*step(2.6,lateral)*step(mod(along,8.6),4.)*street;
		float edge = line(x-21.25,.16)*main_road+line(z-11.6,.12)*cross_road;
		float walk = line(z-16.,2.1)*step(x,21.)*step(mod(x,2.),1.15);
		walk += line(x-25.,2.1)*step(z,12.)*step(mod(z,2.),1.15);
		float stop_line=line(side_z-11.1,.22)*step(x,21.7);
		float road_stop=line(z-19.3,.24)*step(x,21.7);
		float side_walk=line(side_z-9.2,1.38)*step(x,21.7)*step(mod(x,2.),1.13);
		side_walk+=line(x-24.9,1.71)*across*step(mod(z,2.),1.1);
		float main_arrows=0.;
		vec2 arrow=vec2(mod(x,5.2)-2.6,mod(city.y*sign(city.x+10.)+26.,78.)-35.);
		main_arrows=max(line(arrow.x,.24)*step(abs(arrow.y),2.2),
			line(arrow.y+1.3*abs(arrow.x)-2.,.35)*step(abs(arrow.x),1.38));
		walk+=side_walk+stop_line+road_stop+main_arrows*main_road;
		float lane=min(abs(city.x-105.),abs(city.x+122.));
		float secondary=line(lane-8.45,.13)*step(13.,z)*(1.-across);
		secondary+=line(lane,.11)*step(13.,z)*step(mod(z,8.),4.)*(1.-across);
		secondary+=line(side_z,.13)*across*step(22.,x)*step(9.,lane);
		dashed+=(line(side_z-7.79,.15)+line(side_z-3.9,.12)*step(mod(x,7.),3.4))*across*step(22.,x)*step(9.,lane);
		float dock_entry=line(city.x-61.,.13)*step(13.,z)*(1.-across);
		secondary+=dock_entry;
		float bays=step(108.,city.x)*step(city.x,146.)*step(18.,z)*step(z,60.);
		edge+=bays*(line(mod(z,4.5)-2.25,.11)*step(6.,mod(city.x,12.))+line(mod(city.x,12.)-.6,.11));
		float pier = line(mod(city.x-110.,15.)-7.5,.13)*step(116.,city.x)*step(18.,z);
		float apron = line(city.x-188.,.67)*step(mod(city.y+city.x,3.),1.6);
		float pigment = smoothstep(.11,.56,weather)*(.64+.33*grain);
		float damp = rain*.35;
		base *= 1.-damp*.38;
		base = mix(base,base*1.46+.023*weather,plain);
		base = mix(base,vec3(.90,.48,.076),clamp(stripe+secondary+pier+apron,0.,1.)*pigment);
		base = mix(base,vec3(.83,.83,.77),clamp(dashed+edge+walk,0.,1.)*pigment);
		rough=mix(rough,.26,damp);
	} else {
		float avenue = step(s,13.)*step(23.,t)*step(t,140.);
		float center = line(s-.29,.11)*avenue;
		float crossing = line(t-19.,2.7)*step(s,12.)*step(.88,mod(s+.25,2.1));
		float stop = line(t-23.,.29)*step(s,12.);
		float block = step(t,140.)*step(16.,s)*step(11.,max(abs(t-72.),abs(s-72.)));
		// Continuous quarter-circle bend between the opposing traffic lanes.
		// The outer loading bays and drain grates follow the straight curb.
		float ring = step(140.,t)*step(t,190.);
		vec2 bend = vec2(max(0.,s-138.),max(.01,t-138.));
		float radius = length(bend);
		float arc = min(s,138.) + 27.*atan(bend.x,bend.y);
		float axial = abs(radius-27.);
		center += ring*line(axial-.32,.12);
		float lanes = line(abs(s-6.)-2.,.105)*avenue*step(4.,mod(t,10.));
		lanes += ring*line(axial-6.,.12)*step(3.8,mod(arc+1.6,10.));
		float parking = step(22.,s)*step(s,132.)*step(9.,abs(s-77.));
		float curbside = max(line(t-184.,.095),line(t-186.68,2.62)*line(mod(s+5.5,11.)-5.5,.105));
		float edge_ring = max(line(radius-7.2,.105)*step(14.,s)*step(10.,abs(s-72.)),line(radius-45.9,.115));
		lanes = max(lanes,ring*max(curbside*parking,edge_ring));
		// Diagonal no-parking hatching at the four outer corners.
		float cutoff = smoothstep(46.5,49.,radius)*step(139.,s)*ring;
		lanes=max(lanes,cutoff*line(mod(s+t,3.5)-1.75,.21)*.68);
		base*=1.-.25*cutoff;
		float tracks = abs(mod(s,4.)-2.);
		float tire = avenue*(1.-smoothstep(.14,.74,abs(tracks-1.+.32*(coarse-.5))));
		tire += ring*(1.-smoothstep(.19,.92,abs(abs(axial-9.5)-1.38+.35*(coarse-.5))));
		tire *= .22+.65*noise(vec2(s*.7,t*.28))+.28*grit;
		base *= 1.-.30*tire;
		rough -= .14*tire;
		// Offset patch seams and worn edges, projected in street coordinates.
		vec2 road = vec2(s,t);
		vec2 patch = road/vec2(3.9,8.5)+.31+(grit-.5)*.025;
		vec2 margin = abs(fract(patch)-.5);
		float repair = step(.81,hash(floor(patch)))*step(max(margin.x,margin.y),.45);
		base *= 1.-.32*repair;
		rough -= .08*repair;
		float split = s-4.0*floor(s/4.)-2.68+.37*(grit-.5)+1.1*(coarse-.5);
		base *= 1.-.58*line(split,.034)*step(.47,coarse)*avenue;
		// Incoming lanes on the right, with the arrows pointing into the junction.
		float approach = city.x*city.y*(p.x>p.y ? 1. : -1.);
		float ax = abs(mod(s,4.)-2.);
		float az = t-31.;
		float shaft = line(ax,.16)*line(az-.74,1.68);
		float head = line(ax-.49*(az+2.35),.16)*line(az+1.56,.79);
		float arrow = max(shaft,head)*avenue*step(0.,approach);
		float edge = max(arrow,line(s-11.65,.09)*avenue);
		float drain = line(s-11.52,.3)*line(mod(t,26.)-7.,.62)*avenue;
		drain += ring*line(t-189.21,.36)*line(mod(s,23.)-8.,.78);
		base *= 1.-drain*(.55+.36*step(.5,fract((ring>.5?s:t)*7.)));
		float divider = line(t-72.,.14)*block+line(s-72.,.14)*block;
		float side_lane = line(abs(t-72.)-5.,.12)*step(3.,mod(s,8.));
		side_lane += line(abs(s-72.)-5.,.12)*step(3.,mod(t,8.));
		side_lane *= block;
		// Flush cast-iron service covers with annular grooves, keyways and waffle pattern.
		vec2 hatch = vec2(s-8.66,mod(t+6.2,27.)-13.5);
		float d=length(hatch);
		float cover=line(d,.68)*step(t,139.)*step(22.,t);
		vec2 raised = vec2(hatch.x+hatch.y,hatch.x-hatch.y)*8.;
		float tread=step(.72,fract(raised.x))*step(.72,fract(raised.y))*(1.-smoothstep(.03,.15,pixel));
		float metal=.047+.047*tread+.12*line(d-.61,.026)-.034*line(d-.51,.03);
		metal*=1.-.82*line(abs(hatch.x)-.35,.081)*line(hatch.y,.066);
		base=mix(base,vec3(metal)*vec3(1.03,.96,.87),cover);
		METALLIC=.67*cover;
		rough=mix(rough,.39+.17*grain,cover);
		float kerb=1.-smoothstep(.04,.74+grit*.52,abs(s-11.98));
		kerb=max(kerb,ring*(1.-smoothstep(.04,1.52,abs(t-190.))));
		base*=1.-.33*kerb;
		float damp=clamp(rain*(.23+.62*kerb+.17*tire)+.14*repair,0.,.78);
		rough=mix(rough,.22,damp);
		base*=1.-damp*.37;
		float paint = smoothstep(.19,.58,weather)*(.52+.34*grain);
		base = mix(base,vec3(.95,.49,.065),max(center,min(1.,divider))*paint);
		base = mix(base,vec3(.76,.77,.72),max(max(crossing,stop),max(edge,max(lanes,side_lane)))*paint);
	}
	ALBEDO = base;
	ROUGHNESS = clamp(rough,.16,1.);
}
