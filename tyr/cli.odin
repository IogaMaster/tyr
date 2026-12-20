package tyr

import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"

get_option :: proc(name: string) -> (value: any, has: bool) {
	prefix := fmt.tprintf("--%s=", name)
	exact := fmt.tprintf("--%s", name)

	for arg, i in os.args[1:] {
		if arg == "--" do break
		if strings.has_prefix(arg, prefix) {
			return parse_value(strings.trim_prefix(arg, prefix)), true
		}
		if arg == exact && i + 2 < len(os.args) && !strings.has_prefix(os.args[i + 2], "-") {
			return parse_value(os.args[i + 2]), true
		}
	}
	return nil, false
}

get_flag :: proc(name: string) -> bool {
	exact := fmt.tprintf("--%s", name)
	for arg in os.args[1:] {
		if arg == "--" do break
		if arg == exact do return true
	}
	return false
}

get_switch :: proc(name: string) -> bool {
	exact := fmt.tprintf("-%s", name)
	for arg in os.args[1:] {
		if arg == "--" do break
		if arg == exact do return true
	}
	return false
}

get_positional :: proc(index := 0) -> (value: string, has: bool) {
	count := 0
	for arg, i in os.args[1:] {
		if arg == "--" do break
		if strings.has_prefix(arg, "-") do continue
		if i > 0 && strings.has_prefix(os.args[i], "--") && !strings.contains(os.args[i], "=") do continue

		if count == index do return arg, true
		count += 1
	}
	return "", false
}

get_passthrough :: proc() -> []string {
	for arg, i in os.args[1:] {
		if arg == "--" do return os.args[i + 2:]
	}
	return nil
}

@(private)
parse_value :: proc(raw: string) -> any {
	if raw == "true" do return new_clone(true, context.temp_allocator)^
	if raw == "false" do return new_clone(false, context.temp_allocator)^
	if n, ok := strconv.parse_int(raw); ok do return new_clone(n, context.temp_allocator)^
	return new_clone(raw, context.temp_allocator)^
}
