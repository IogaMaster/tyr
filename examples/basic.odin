package main

import "shared:tyr"

DEPS := []tyr.Dependency {
	tyr.make_github_dep("mpack", "IogaMaster/mpack-odin", subdir = "mpack"),
	tyr.make_github_dep("steamworks", "jakubtomsu/odin-steamworks", subdir = "steamworks"),
	tyr.make_github_dep("fmod", "jakubtomsu/odin-fmod", subdir = "fmod"),
}

main :: proc() {
	tyr.resolve(DEPS)

	config := tyr.default_build_config()
	config.name = "testbed"
	config.root = "testbed"
	config.linker = .Mold

	main := tyr.build(config)
	tyr.run(main)
}
