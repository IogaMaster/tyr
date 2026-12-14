package tyr

import "base:intrinsics"
import "core:fmt"
import "core:os"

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
	cmd := make([dynamic]string, ta)
	append(&cmd, artifact.path)
	append(&cmd, ..args)

	desc := os.Process_Desc {
		command = cmd[:],
		stdin   = os.stdin,
		stdout  = os.stdout,
		stderr  = os.stderr,
	}

	fmt.printfln("[tyr] Running {}...", artifact.name)
	p, start_err := os.process_start(desc)
	if start_err != nil {
		abort("[tyr] [ERROR] Failed to start '%s': %v", artifact.path, start_err)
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
		abort("[tyr] [ERROR] Error waiting for '%s': %v", artifact.path, wait_err)
	}

	if state.exit_code != 0 {
		os.exit(state.exit_code)
	}
}
