extends RefCounted

const LANES = [-150,-70,0,70,150]
var graph := AStar3D.new()
var spawns := []
var perimeter := []

func _init():
	for i in 25:
		var pos = Vector3(LANES[i%5],0,LANES[i/5])
		graph.add_point(i,pos)
		if i>=5:
			graph.connect_points(i-5,i)
		if i%5:
			graph.connect_points(i-1,i)
		if maxf(abs(pos.x),abs(pos.z))==150:
			perimeter.append(pos)
			if pos.length()<190 and pos.length()>151:
				spawns.append(pos)

func turn_at(origin,target):
	var path = graph.get_point_path(graph.get_closest_point(origin),graph.get_closest_point(target))
	if path.size()<2:
		return target
	if origin.distance_to(path[0])<9 or (path[1]-path[0]).dot(origin-path[0])>0:
		return path[1]
	return path[0]

func launch_site(origin,target):
	var best = origin
	var cost = INF
	for p in perimeter:
		var d = p.distance_to(target)
		if d>=90 and d<=160 and origin.distance_to(p)<cost:
			cost = origin.distance_to(p)
			best = p
	return best
