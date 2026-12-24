extends RefCounted

# Offline frames may encode slower than they play. Use the capture timebase
# for the displayed clock and unscaled hit-stop only, never in play_round.
static func attach(tree: SceneTree, game: Node, rate: float):
	var frame_zero:=Engine.get_process_frames()
	var elapsed:=func():return roundi((Engine.get_process_frames()-frame_zero)*1e6/rate)
	var feedback=tree.root.get_node("HitFeedback")
	feedback.clock=elapsed
	feedback.last=elapsed.call()
	game.time_ms=func():return 1000+roundi(elapsed.call()*.001)
	game.reset_clock()
