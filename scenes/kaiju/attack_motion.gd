extends RefCounted

# Times are in simulation seconds. Index 3 is the independent right-click sweep.
const CONTACT = [.117,.15,.25,.283]
const PATH := "MascotRig/Skeleton3D:"
const BONES = ["Body","Head","ArmL","ArmR","LegL","LegR","Tail"]

static func install(player: AnimationPlayer):
	# Keep imported clips shared, but give each player private strike tracks.
	var source=player.get_animation_library("")
	var library=AnimationLibrary.new()
	for key in source.get_animation_list():
		if key not in ["Punch1","Punch2","Punch3"]:
			library.add_animation(key,source.get_animation(key))
	for name in ["Punch1","Punch2","Punch3","Sweep"]:
		var clip=Animation.new()
		for bone in BONES:
			for type in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D]:
				var track=clip.add_track(type)
				clip.track_set_path(track,NodePath(PATH+bone))
		library.add_animation(name,clip)
	player.remove_animation_library("")
	player.add_animation_library("",library)

static func play(player: AnimationPlayer,style: int,duration: float,aim: float,grounded: bool):
	var name = ["Punch1","Punch2","Punch3","Sweep"][style]
	var clip=player.get_animation(name)
	for i in clip.get_track_count():
		for j in range(clip.track_get_key_count(i)-1,-1,-1):
			clip.track_remove_key(i,j)
	# Recover past the input window. A queued punch blends from guard
	# before the hands and lead foot return to their idle positions.
	var overlap=.19 if style<2 else .08
	clip.length=duration+overlap
	var strike: float=CONTACT[style]
	var follow=duration-strike
	# Wind up, drive through, follow through, recoil, then settle.
	var knots=[0.,strike*.45,strike,strike+follow*.15,strike+follow*.53,duration-.04,clip.length]
	for j in range(knots.size()-1):
		for step in 5:
			var u=step*.2
			var time=lerpf(knots[j],knots[j+1],u)
			pose(clip,style,aim,time,j,u,grounded)
	pose(clip,style,aim,clip.length,5,1.,grounded)
	player.play(name,.085 if player.assigned_animation in ["Punch1","Punch2","Punch3"] else .035)
	player.advance(0.)

static func pose(clip,style,aim,time,j,u,grounded):
	var load_up=sample([0.,1.,0.,0.,0.,0.,0.],j,u)
	var guard=sample([0.,0.,0.,.04,.85,1.,0.],j,u) if style<2 else 0.
	# Hips rotate ahead of the fist. The arm whips forward late.
	var hip_u=1.-(1.-u)*(1.-u) if j==1 else u
	var arm_u=u*(.52+.48*u) if j==1 else u
	var drive=sample([0.,0.,1.,.93,.22,.035,0.],j,arm_u)
	var push=sample([0.,.06,1.,1.07,.34,.07,0.],j,hip_u)
	var twist=sample([0.,-.76,1.,1.15,.36,.19,0.],j,hip_u)
	var lag=sample([0.,-.23,-.74,.5,1.,-.26,0.],j,u)
	var bounce=sample([0.,0.,0.,.2,1.,-.17,0.],j,u)
	var side= -1. if style==1 else 1.
	var heavy=style>=2
	var hammer=style==2
	var sweep=style==3
	var yaw=side*twist*[.32,.49,.16,.91][style]
	var pitch=(.095*load_up-push*(.19-.25*aim)-.05*guard)*(1.36 if heavy else 1.)
	var roll=side*(.085*load_up-.105*drive+.038*bounce)
	var body=Basis.from_euler(Vector3(pitch,yaw,roll))
	var shift=Vector3(side*(push*2.2-load_up*2.65+guard*.85),
		-(4.4 if heavy else 2.4)*load_up+push*(aim*3.3-(2.85 if hammer else 1.4))+bounce*.65-guard*1.15,
		load_up*(3.2 if heavy else 1.5)-push*(6. if heavy else 4.6)-guard*1.75)
	put(clip,0,time,body,Vector3.UP*7+shift)
	put(clip,1,time,Basis.from_euler(Vector3(-pitch*.65+.075*lag,-yaw*.76,-roll*.8)),Vector3.UP*32)
	for i in 2:
		var s=i*2.-1.
		var active=hammer or s==side
		var swing=0.
		var spread=0.
		var reach=0.
		if active:
			var wind=2.68 if hammer else (-.85 if sweep else -.42)
			swing=wind*load_up+drive*(1.11+1.25*aim)+.26*bounce
			spread=(.31 if hammer else .5)*load_up+(.58 if sweep else .06)*drive
			reach=drive*(4.6 if heavy else 3.)
		else:
			swing=.78*load_up-.57*drive+.32*bounce
			spread=.32*drive+.12*load_up
		swing+=guard*(.6 if active else .38)
		var arm=Basis.from_euler(Vector3(swing,s*(.27*drive if active else 0.),s*spread))
		put(clip,2+i,time,arm,Vector3(s*11,30+drive*aim*2.,-reach))
		# Compensate torso rotation at the hips so the support foot stays down.
		var hip=Vector3(s*9,8,0)
		var lead=s==side
		var plant=sample([0.,.31,1.,1.,.64,.32,0.],j,hip_u)
		var lift=sample([0.,1.,0.,0.,.61,.15,0.],j,hip_u)
		var heel=sample([0.,0.,1.,.86,.12,0.,0.],j,hip_u)
		var foot_shift=Vector3.ZERO
		var tilt=0.
		if grounded:
			if lead:
				foot_shift=Vector3(s*plant*1.65,3.65*lift,-plant*(6.8 if not sweep else 4.))
				tilt=.31*lift
			else:
				# The rear toe supports the push as the heel lifts.
				foot_shift=Vector3(0,1.65*heel,1.1*load_up-1.65*heel)
				tilt=-.29*heel
		var leg=body.inverse()*Basis.from_euler(Vector3(tilt,.28*yaw,0.))
		put(clip,4+i,time,leg,body.inverse()*(hip-shift+foot_shift))
	put(clip,6,time,Basis.from_euler(Vector3(.25*load_up-.23*lag,-yaw*.72+side*lag*.53,.13*lag)),Vector3(0,5,8))

static func sample(keys,j,u):
	# Carry momentum through intermediate poses. Ease only at reversals.
	var a: float=keys[j]
	var b: float=keys[j+1]
	var prev: float=a-keys[maxi(0,j-1)]
	var next: float=keys[mini(keys.size()-1,j+2)]-b
	var d=b-a
	var enter=2.*prev*d/(prev+d) if prev*d>0. else 0.
	var leave=2.*next*d/(next+d) if next*d>0. else 0.
	return a+d*smoothstep(0.,1.,u)+u*(1.-u)*((1.-u)*enter-u*leave)

static func put(clip,index,t,basis,position):
	clip.rotation_track_insert_key(index*2,t,basis.get_rotation_quaternion())
	clip.position_track_insert_key(index*2+1,t,position)

