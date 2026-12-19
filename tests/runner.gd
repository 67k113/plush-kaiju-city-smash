extends SceneTree

var failed := 0
var checks := 0

func check(condition, title):
	checks += 1
	if not condition:
		failed += 1
		print("FAIL ", title)

func run(cases):
	await process_frame
	for method in cases:
		if await call(method) != true:
			failed += 1
			print("ABORT ", method)
	# Let the mixer retire any final voices before the test tree exits.
	root.get_node("AudioManager").reset()
	await create_timer(0.25,true,false,true).timeout
	if failed == 0 and checks > 0:
		print("PASS ", checks, " checks")
		quit(0)
	else:
		quit(1)
