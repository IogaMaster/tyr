package advanced

import "core:fmt"
import "shared:tyr"

DEPS := []tyr.Dependency {
	tyr.make_github_dep("mpack", "iogamaster/mpack-odin", subdir = "mpack"),
	tyr.make_github_dep("steamworks", "jakubtomsu/odin-steamworks", subdir = "steamworks"),
	tyr.make_github_dep("fmod", "jakubtomsu/odin-fmod", subdir = "fmod"),
	tyr.make_github_dep("jolt", "nadako/odin-joltc", subdir = "jolt"),
}

trawl: tyr.Build_Artifact
config: tyr.Build_Config

main :: proc() {
	tyr.rebuild() // Rebuild build binary on change
	tyr.resolve(DEPS) // Handle the wanted deps

	config = tyr.default_build_config()
	config.name = "trawl"
	config.collections["tsunami"] = "tsunami"
	if tyr.get_flag("release") {
		config.debug = false
		config.optimization_level = .Speed
		config.microarch = .X86_64_V3
		config.disable_assert = true
		config.no_bounds_check = true
		config.lto = .Thin
		config.sanitizers = {.Address}
	} else {
		config.debug = true
	}

	tyr.copy(config, "trawl/res", "res/trawl", {"shaders"}, fail_on_error = false)
	tyr.transform(
		config,
		"trawl/res/shaders",
		"res/trawl/shaders",
		".hlsl",
		compile_shader,
		fail_on_error = false,
	)

	trawl = tyr.build(config)

	if has := tyr.get_flag("clean"); has do tyr.clean()

	if value, has := tyr.get_positional(); has {
		if value == "run" do tyr.run(trawl)
		if value == "watch" do tyr.watch({"trawl", "tsunami"}, proc() {
			trawl = tyr.build(config) // Rebuild on change
			tyr.run(trawl)
		})
	}
}

compile_shader :: proc(src, out_stem: string) -> bool {
	stages := [][2]string{{"vertex", "vertexMain"}, {"fragment", "fragmentMain"}}

	for s in stages {
		stage, entry := s[0], s[1]
		suffix := stage == "vertex" ? ".vert" : ".frag"

		for ext in ([]string{".spv", ".dxil", ".msl", ".json"}) {
			out := fmt.tprintf("%s%s%s", out_stem, suffix, ext)
			if !tyr.exec("shadercross", src, "-s", "hlsl", "-t", stage, "-e", entry, "-o", out) do return false
		}
	}
	return true
}
