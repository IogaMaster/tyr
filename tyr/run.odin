package tyr

import "base:intrinsics"
import "core:fmt"
import "core:os"
import "core:path/filepath"

active_process: os.Process
active_pid: int
killing_process: bool

run :: proc(artifact: Build_Artifact, args: ..string) {
	if artifact.path == "" || !os.is_file(artifact.path) {
		abort(
			"[tyr] [ERROR] Cannot run '%s': artifact not found at '%s'",
			artifact.name,
			artifact.path,
		)
	}

	ta := context.temp_allocator
	abs_artifact, abs_err := os.get_absolute_path(artifact.path, ta)
	if abs_err != nil {
		abort("[tyr] [ERROR] Failed to resolve path '%s': %v", artifact.path, abs_err)
	}

	cmd := make([dynamic]string, ta)
	append(&cmd, abs_artifact)
	append(&cmd, ..args)

	artifact_dir := filepath.dir(abs_artifact)

	desc := os.Process_Desc {
		command     = cmd[:],
		working_dir = artifact_dir,
		stdin       = os.stdin,
		stdout      = os.stdout,
		stderr      = os.stderr,
	}

	fmt.printfln("[tyr] Running {}...", artifact.name)
	p, start_err := os.process_start(desc)
	if start_err != nil {
		abort("[tyr] [ERROR] Failed to start '%s': %v", abs_artifact, start_err)
	}

	active_process = p
	intrinsics.atomic_store(&active_pid, p.pid)

	state, wait_err := os.process_wait(p)

	intrinsics.atomic_store(&active_pid, 0)
	active_process = {}

	if intrinsics.atomic_exchange(&killing_process, false) {
		return
	}

	if wait_err != nil {
		abort("[tyr] [ERROR] Error waiting for '%s': %v", abs_artifact, wait_err)
	}

	if state.exit_code != 0 {
		os.exit(state.exit_code)
	}
}
