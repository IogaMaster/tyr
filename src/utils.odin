package tyr

import "core:fmt"
import "core:os"
import "core:path/filepath"

git_clone :: proc(url: string, copy_to: string, submodules := false) {
	if os.exists(copy_to) {
		return
	}

	desc := os.Process_Desc {
		command = {
			"git",
			"clone",
			url,
			copy_to,
			"--depth=1",
			"--recurse-submodules" if submodules else "--no-recurse-submodules",
		},
	}
	state, _, stderr, err := os.process_exec(desc, context.temp_allocator)
	fmt.assertf(err == nil, "Failed to spawn git: %v", err)
	fmt.assertf(state.success, "Failed to clone (exit %d):\n%s", state.exit_code, string(stderr))
}

git_get_ref :: proc(url: string, branch := "HEAD") -> string {
	state, stdout, stderr, err := os.process_exec(
		{command = {"git", "ls-remote", url, branch}},
		context.temp_allocator,
	)
	fmt.assertf(
		err == nil && state.success && len(stdout) >= 40,
		"git ls-remote failed: %s",
		string(stderr),
	)
	return string(stdout[:40])
}

ensure_file_exists :: proc(path: string) {
	if !os.exists(path) {
		os.make_directory_all(filepath.dir(path))
		err := os.write_entire_file(path, nil); assert(err == nil, "Failed to create file")
	}
}

ensure_directory_exists :: proc(path: string) {
	if !os.exists(path) {
		err := os.make_directory_all(path)
		if err != nil {
			fmt.eprintln("Failed to create folder:", err)
		}
	}
}
