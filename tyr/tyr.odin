package tyr

import "base:runtime"
import "core:fmt"
import "core:os"
import "core:strings"
import "core:time"

@(init, private)
_init :: proc "contextless" () {
	context = runtime.default_context()
	ensure_directory_exists(".tyr/cache/remote")
	ensure_directory_exists(".tyr/deps")
	ensure_directory_exists(".tyr/out")
}

@(fini, private)
_fini :: proc "contextless" () {}

rebuild :: proc(src := #caller_location) {
	src := src.file_path
	ta := context.temp_allocator
	exe := os.args[0]

	exe_stat, e1 := os.stat(exe, ta)
	src_stat, e2 := os.stat(src, ta)
	if e1 != nil || e2 != nil || time.diff(exe_stat.modification_time, src_stat.modification_time) <= 0 do return

	fmt.println("[tyr] Rebuilding build script...")
	old := strings.concatenate({exe, ".old"}, ta)
	os.remove(old)
	os.rename(exe, old)

	cmd := []string{"odin", "build", src, "-file", strings.concatenate({"-out:", exe}, ta)}
	if state, _, stderr, err := os.process_exec({command = cmd}, ta);
	   err != nil || state.exit_code != 0 {
		os.rename(old, exe)
		abort("[tyr] Rebuild failed:\n%s", string(stderr))
	}

	p, _ := os.process_start(
		{command = os.args, stdin = os.stdin, stdout = os.stdout, stderr = os.stderr},
	)
	state, _ := os.process_wait(p)
	os.exit(state.exit_code)
}

clean :: proc(paths: ..string) {
	targets := len(paths) > 0 ? paths : []string{".tyr/out", ".tyr/cache/state"}
	for p in targets {
		if os.exists(p) {
			_ = os.remove_all(p)
		}
	}
}
