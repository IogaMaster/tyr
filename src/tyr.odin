package tyr

import "base:runtime"

@(init, private)
_init :: proc "contextless" () {
	context = runtime.default_context()
	ensure_directory_exists(".tyr/cache/remote")
	ensure_directory_exists(".tyr/deps")
	ensure_directory_exists(".tyr/out")
}

@(fini, private)
_fini :: proc "contextless" () {}
