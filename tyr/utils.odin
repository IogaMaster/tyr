package tyr

import "core:fmt"
import "core:hash"
import "core:os"
import "core:path/filepath"
import "core:reflect"
import "core:strings"
import "core:time"

git_clone :: proc(url: string, copy_to: string, revision := "", submodules := false) {
	if os.exists(copy_to) {
		return
	}

	if revision == "" {
		exec(
			"git",
			"clone",
			url,
			copy_to,
			"--depth=1",
			"--recurse-submodules" if submodules else "--no-recurse-submodules",
		)
		return
	}

	os.make_directory_all(copy_to)
	exec("git", "init", "-q", dir = copy_to)
	exec("git", "remote", "add", "origin", url, dir = copy_to)
	exec("git", "fetch", "--depth=1", "origin", revision, dir = copy_to)
	exec("git", "checkout", "-q", "FETCH_HEAD", dir = copy_to)

	if submodules {
		exec("git", "submodule", "update", "--init", "--recursive", "--depth=1", dir = copy_to)
	}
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


exec :: proc(cmd: ..string, dir := "", fail_on_error := true) -> bool {
	if len(cmd) == 0 do return false

	if !has_exe(cmd[0]) {
		if fail_on_error {
			abort("Executable not found in PATH: '%s'", cmd[0])
		}
		return false
	}

	p, err := os.process_start(
		{working_dir = dir, command = cmd, stdout = os.stdout, stderr = os.stderr},
	)
	if err != nil {
		if fail_on_error {
			abort(
				"Command failed: %s\n%s",
				strings.join(cmd, " ", context.temp_allocator),
				os.error_string(err),
			)
		}
		return false
	}
	defer _ = os.process_terminate(p)

	state, wait_err := os.process_wait(p)
	if wait_err != nil || !state.success {
		if fail_on_error {
			abort(
				"Command failed: %s (exit %d)",
				strings.join(cmd, " ", context.temp_allocator),
				state.exit_code,
			)
		}
		return false
	}

	return true
}

abort :: proc(format: string, args: ..any) -> ! {
	msg := fmt.tprintf(format, ..args)
	fmt.eprintfln("\x1b[31m%s\x1b[0m", msg)
	os.exit(1)
}

copy :: proc(
	cfg: Build_Config,
	src: string,
	subpath := "",
	exclude: []string = nil,
	fail_on_error := true,
) -> bool {
	if !os.exists(src) {
		if fail_on_error do abort("Copy failed: source does not exist '%s'", src)
		fmt.eprintfln("Copy failed: source does not exist '%s'", src)
		return false
	}

	abs_src, _ := os.get_absolute_path(src, context.temp_allocator)
	dst_root, _ := os.join_path({cfg.out_dir, subpath}, context.temp_allocator)
	walker := os.walker_create(abs_src)
	defer os.walker_destroy(&walker)

	for info in os.walker_walk(&walker) {
		if info.type == .Directory || is_excluded(info.fullpath, exclude) do continue

		rel, rel_err := os.get_relative_path(abs_src, info.fullpath, context.temp_allocator)
		if rel_err != nil || rel == "" {
			if fail_on_error do abort("Failed to get relative path for '%s' from '%s'", info.fullpath, abs_src)
			return false
		}

		dest, _ := os.join_path({dst_root, rel}, context.temp_allocator)
		if !is_newer(info.fullpath, dest) do continue
		dest_dir := filepath.dir(dest)

		if err := os.make_directory_all(dest_dir); err != nil && err != .Exist {
			if fail_on_error do abort("Failed to create directory '%s': %s", dest_dir, os.error_string(err))
			fmt.eprintfln("Failed to create directory '%s': %s", dest_dir, os.error_string(err))
			return false
		}

		if err := os.copy_file(dest, info.fullpath); err != nil {
			if fail_on_error do abort("Failed to copy '%s' -> '%s': %s", info.fullpath, dest, os.error_string(err))
			fmt.eprintfln(
				"Failed to copy '%s' -> '%s': %s",
				info.fullpath,
				dest,
				os.error_string(err),
			)
			return false
		}
	}

	return true
}

transform :: proc(
	cfg: Build_Config,
	src, subpath, in_ext: string,
	fn: proc(src, out_stem: string) -> bool,
	fail_on_error := true,
) -> bool {
	if !os.exists(src) {
		if fail_on_error do abort("Transform failed: source does not exist '%s'", src)
		fmt.eprintfln("Transform failed: source does not exist '%s'", src)
		return false
	}

	abs_src, _ := os.get_absolute_path(src, context.temp_allocator)
	dst_root, _ := os.join_path({cfg.out_dir, subpath}, context.temp_allocator)
	walker := os.walker_create(abs_src)
	defer os.walker_destroy(&walker)

	ok := true
	for info in os.walker_walk(&walker) {
		if info.type == .Directory || filepath.ext(info.name) != in_ext do continue

		rel, rel_err := os.get_relative_path(abs_src, info.fullpath, context.temp_allocator)
		if rel_err != nil || rel == "" {
			if fail_on_error do abort("Failed to get relative path for '%s' from '%s'", info.fullpath, abs_src)
			return false
		}

		out_stem, _ := os.join_path(
			{dst_root, strings.trim_suffix(rel, in_ext)},
			context.temp_allocator,
		)
		stamp, _ := os.join_path(
			{".tyr/cache/stamps", fmt.tprintf("%x.stamp", hash.fnv64a(transmute([]u8)out_stem))},
			context.temp_allocator,
		)
		if !is_newer(info.fullpath, stamp) do continue
		out_dir := filepath.dir(out_stem)

		if err := os.make_directory_all(out_dir); err != nil && err != .Exist {
			if fail_on_error do abort("Failed to create directory '%s': %s", out_dir, os.error_string(err))
			fmt.eprintfln("Failed to create directory '%s': %s", out_dir, os.error_string(err))
			return false
		}

		if !fn(info.fullpath, out_stem) {
			if fail_on_error do abort("Transform failed on '%s'", info.fullpath)
			fmt.eprintfln("Transform failed on '%s'", info.fullpath)
			ok = false
			continue
		}

		_ = os.make_directory_all(".tyr/cache/stamps")
		_ = os.write_entire_file(stamp, nil)
	}

	return ok
}

@(private)
is_excluded :: proc(path: string, exclude: []string) -> bool {
	for ex in exclude do if strings.contains(path, ex) do return true
	return false
}

@(private)
git_head_rev :: proc(repo_dir: string) -> string {
	state, stdout, _, err := os.process_exec(
		{command = {"git", "rev-parse", "HEAD"}, working_dir = repo_dir},
		context.temp_allocator,
	)
	if err != nil || !state.success do return ""
	return strings.trim_space(string(stdout))
}


@(private)
latest_mtime :: proc(paths: []string) -> time.Time {
	newest: time.Time
	for root in paths {
		walker := os.walker_create(root)
		defer os.walker_destroy(&walker)
		for info in os.walker_walk(&walker) {
			if info.type != .Directory && time.diff(newest, info.modification_time) > 0 {
				newest = info.modification_time
			}
		}
	}
	return newest
}

is_newer :: proc(src, dst: string) -> bool {
	s, s_err := os.stat(src, context.temp_allocator)
	if s_err != nil do return true
	d, d_err := os.stat(dst, context.temp_allocator)
	if d_err != nil do return true
	return time.diff(d.modification_time, s.modification_time) > 0
}
