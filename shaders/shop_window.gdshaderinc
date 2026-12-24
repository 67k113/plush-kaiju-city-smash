// Interior in shop coordinates. A level floor, mirrored lamp rails, rear
// shelving and a closer display counter move at different parallax rates.
vec3 shop_window(vec2 panel, vec2 slope, float width, float address, float angle) {
	bool office=width>14. || panel.y>5.65;
	float base=panel.y>5.65?6.4:.23;
	float y=panel.y-base;
	float top=base>5.?3.12:4.73;
	float back_depth=6.1+2.25*address;
	float hit=slope.y>.0001?(top-y)/slope.y:-y/min(-.0001,slope.y);
	float depth=clamp(hit,.01,back_depth);
	float x=panel.x-width+depth*slope.x;
	vec2 p=vec2(x,y+depth*slope.y);
	vec3 amber=vec3(1.,.648,.334);
	vec3 light=mix(amber,vec3(.87,.925,1.),office?.72:.04);
	vec3 room=vec3(.044,.038,.033);
	if (depth<back_depth-.01) {
		vec2 tile=vec2(x,depth);
		if (slope.y>0.) {
			vec2 grid=tile*vec2(.65,.38);
			vec2 border=abs(fract(grid)-.5);
			float inset=smoothstep(.39,.48,border.x);
			float glow=(1.-smoothstep(.01,.038,border.x))*(1.-smoothstep(.33,.37,border.y));
			float halo=exp(-border.x*18.)*(1.-smoothstep(.3,.48,border.y));
			room=light*(.082-.042*inset+.32*halo+1.72*glow);
		} else {
			vec2 joint=abs(fract(tile*1.26)-.5);
			room=light*(.075+.035*hash(floor(tile*1.26))-.035*smoothstep(.462,.49,max(joint.x,joint.y)));
			room+=light*.17*exp(-7.*abs(fract(tile.x*.65)-.5));
		}
	} else if (office) {
		float slots=fract(p.x*.28);
		float wood=.43+.55*hash(vec2(floor(p.x*10.),address));
		room=mix(vec3(.089,.13,.17),amber*wood*.32,step(.68,slots));
		room+=light*smoothstep(.95,1.,slots)*.64;
		room*=.66+.32*smoothstep(.06,.6,y);
	} else if (width<11.) {
		// Low produce racks, a dark fascia and a row of enamel price badges.
		vec2 crates=vec2(p.x*.75,p.y*1.57);
		float type=hash(floor(crates)+address);
		vec3 fruit=mix(vec3(.39,.041,.017),vec3(.605,.232,.038),step(.28,type));
		fruit=mix(fruit,vec3(.145,.265,.027),step(.61,type));
		vec2 cell=fract(crates*vec2(7.,3.)+vec2(.37*floor(crates.y*3.),0.))-.5;
		float d=length(cell);
		float apple=1.-smoothstep(.335,.471,d);
		vec3 goods=fruit*(.39+.82*smoothstep(.0,.54,.47-d)+.36*step(.09,cell.y));
		float rack=max(step(.94,fract(crates.x)),step(.789,fract(crates.y)));
		room=mix(vec3(.026,.027,.019),goods,apple);
		room=mix(room,amber*(.074+.052*type),rack);
		float price=step(.824,fract(crates.y))*step(fract(crates.y),.937)*step(abs(fract(crates.x)-.5),.077);
		room+=vec3(.474,.386,.213)*price;
		if(p.y>2.5) {
			float panel_x=abs(fract(p.x*.47)-.5);
			room=amber*(.065+.038*hash(vec2(floor(p.x*19.),address)));
			if (panel_x<.354 && p.y<3.8 && p.y>2.77) {
				room=vec3(.016,.031,.025)+amber*.27*step(.87,fract(p.y*6.))*step(panel_x,.24);
			}
		}
	} else {
		vec2 goods=p*vec2(6.9,1.92);
		float book=hash(floor(goods)+address);
		float slat=step(.923,fract(goods.y));
		float bin=step(.21,fract(goods.x))*step(fract(goods.y),.28+.49*book);
		vec3 label=mix(vec3(.53,.124,.048),vec3(.19,.33,.24),step(.56,book));
		label=mix(label,vec3(.91,.71,.48),step(.87,book));
		room+=label*bin*.53+slat*vec3(.087,.052,.031);
		room+=light*.28*exp(-12.*fract(goods.y));
		room*=1.-.85*step(.947,fract(p.x*.63));
		if(p.y<.6) room*=.29;
		if (p.y>top-.9) room=amber*(.13+.057*sin(p.x*18.));
	}
	// Uprights screen the side returns, handrails stand in front of the room.
	float pillar=step(.95,fract((panel.x+slope.x*4.6+address)*.151));
	room=mix(room,light*.038,pillar);
	vec2 mid=vec2(panel.x-width,y)+slope*2.3;
	if (mid.y<1.14 && mid.y>0. && abs(mid.x)>2.1 && base<1.) {
		float strips=.03*hash(vec2(floor(mid.x*12.),address));
		room=light*(.071+strips+.47*step(1.063,mid.y));
	}
	if (!office) {
		float drop=abs(fract(mid.x*.477+address)-.5);
		float hood=(1.-smoothstep(.043,.053,abs(mid.y-3.16)))*(1.-smoothstep(.128,.166,drop));
		float bulb=1.-smoothstep(.032,.069,length(vec2(drop,(mid.y-3.088)*.55)));
		room=mix(room,vec3(.007,.014,.017),max(step(drop,.006)*step(3.18,mid.y),hood));
		room+=light*(1.77*bulb+.18*exp(-10.*length(vec2(drop,mid.y-3.08))));
		if (abs(mid.x)>2.1 && mid.y>1.14 && mid.y<1.63) {
			float h=hash(vec2(floor(mid.x*3.7),address));
			vec2 front=vec2(abs(fract(mid.x*3.7)-.5),mid.y-1.14);
			float product=step(front.x,.32)*step(front.y,.16+.32*h);
			room=mix(room,mix(vec3(.076,.19,.164),vec3(.63,.301,.09),h),product);
			room+=product*.4*step(.08,front.y)*step(front.y,.127);
		}
	}
	return room*(.52+.32*angle)*smoothstep(.0,.18,y+.02);
}
