extends "res://tests/runner.gd"

func _initialize():
	run(["config"])

func config():
	check(root.get_node("DemoConfig").GOAL == 100_000_000,"target")
	return true
