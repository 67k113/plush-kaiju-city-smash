class_name ActionBuffer extends RefCounted

const ORDER = ["gadget_rope","gadget_use","jump","attack_heavy","attack_primary"]
var pending := {}

func advance(delta):
	for action in pending.keys():
		pending[action] -= delta
		if pending[action] <= 0:
			pending.erase(action)

func push(action):
	pending[action] = DemoConfig.BUFFER

func consume():
	for action in ORDER:
		if pending.has(action):
			clear()
			return action
	return ""

func clear():
	pending.clear()
