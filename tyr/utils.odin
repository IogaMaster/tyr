package tyr

import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:reflect"
import "core:strings"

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

enum_string :: proc(e: any) -> string {
	str := reflect.enum_string(e)
	str = strings.to_lower(str)
	return str
}


has_exe :: proc(name: string) -> bool {
	ta := context.temp_allocator
	exe := strings.concatenate({name, ".exe"}, ta) when ODIN_OS == .Windows else name
	if os.is_file(exe) do return true

	dirs, _ := os.split_path_list(os.get_env("PATH", ta), ta)
	for dir in dirs {
		if path, _ := os.join_path({dir, exe}, ta); os.is_file(path) do return true
	}
	return false
}

abort :: proc(format: string, args: ..any) -> ! {
	msg := fmt.tprintf(format, ..args)
	fmt.eprintfln("\x1b[31m%s\x1b[0m", msg)
	os.exit(1)
}
