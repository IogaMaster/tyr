package tyr

import "core:fmt"
import "core:time"


watch :: proc(paths: []string, fn: proc(), interval := 250 * time.Millisecond) {
	last: time.Time
	for {
		now := latest_mtime(paths)
		if time.diff(last, now) > 0 {
			if last._nsec != 0 do fmt.println("\n[tyr] Change detected...")
			last = now
			free_all(context.temp_allocator)
			fn()
		}
		time.sleep(interval)
	}
}
