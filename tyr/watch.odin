package tyr

import "base:intrinsics"
import "core:fmt"
import "core:os"
import "core:thread"
import "core:time"

@(private)
in_watch: bool
@(private)
watch_fail_on_error: bool

watch :: proc(
	paths: []string,
	fn: proc(),
	interval := 250 * time.Millisecond,
	fail_on_error := false,
) {
	in_watch = true
	watch_fail_on_error = fail_on_error
	defer {
		in_watch = false
		watch_fail_on_error = false
	}

	last: time.Time
	current_thread: ^thread.Thread

	for {
		now := latest_mtime(paths)
		if time.diff(last, now) > 0 {
			if last._nsec != 0 do fmt.println("\n[tyr] Change detected...")

			if intrinsics.atomic_load(&active_pid) != 0 {
				intrinsics.atomic_store(&killing_process, true)
				_ = os.process_kill(active_process)
			}

			if current_thread != nil {
				thread.join(current_thread)
				thread.destroy(current_thread)
				current_thread = nil
			}

			last = now
			free_all(context.temp_allocator)
			current_thread = thread.create_and_start(fn)
		}

		time.sleep(interval)
	}
}
