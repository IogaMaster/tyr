package tyr

import "core:os"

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

	p, start_err := os.process_start(desc)
	if start_err != nil {
		abort("[tyr] [ERROR] Failed to start '%s': %v", artifact.path, start_err)
	}

	state, wait_err := os.process_wait(p)
	if wait_err != nil {
		abort("[tyr] [ERROR] Error waiting for '%s': %v", artifact.path, wait_err)
	}

	if state.exit_code != 0 {
		os.exit(state.exit_code)
	}
}
