package tyr

import "core:fmt"
import "core:os"
import "core:strings"

Build_Artifact :: struct {
	name: string,
	path: string,
}

build :: proc(config: Build_Config, sync_ols := true, show_commands := false) -> Build_Artifact {
	options := make([dynamic]string, context.temp_allocator)
	append(&options, "odin", "build", config.root if config.root != "" else config.name)
	append(&options, strings.concatenate({"-out:", config.out_dir, config.name}))
	append(&options, "-collection:deps=.tyr/deps")

	if sync_ols {
		_sync_ols(config.collections)
	}

	if config.debug do append(&options, "-debug")

	if config.build_mode != .Default {
		build_mode := enum_string(config.build_mode)
		append(&options, strings.concatenate({"-build-mode:", build_mode}))
	}

	if config.optimization_level != .Default {
		opt_level := enum_string(config.optimization_level)
		append(&options, strings.concatenate({"-o:", opt_level}))
	}

	if config.microarch != .Default {
		microarch := enum_string(config.microarch)
		hyphen_prefixes := []string {
			"x86_64",
			"athlon_",
			"core_avx",
			"corei7_",
			"k6_",
			"k8_",
			"opteron_",
			"winchip_",
			"c3_",
		}
		for prefix in hyphen_prefixes {
			if strings.has_prefix(microarch, prefix) {
				microarch, _ = strings.replace_all(microarch, "_", "-")
				break
			}
		}
		append(&options, strings.concatenate({"-microarch:", microarch}))
	}

	if config.lto != .None {
		lto := enum_string(config.lto)
		append(&options, strings.concatenate({"-lto:", lto}))
	}

	if config.linker != .Default {
		link := enum_string(config.linker)
		if !has_exe(link) do abort("[tyr] [ERROR] Selected linker '{}', but it was not found in PATH!", link)
		append(&options, strings.concatenate({"-linker:", link}))
	}

	if config.target != .Native {
		target := enum_string(config.target)
		append(&options, strings.concatenate({"-target:", target}))
	}

	if config.subtarget != .Default {
		target := enum_string(config.subtarget)
		append(&options, strings.concatenate({"-subtarget:", target}))
	}

	if card(config.sanitizers) != 0 {
		if .Address in config.sanitizers do append(&options, "-sanitize:address")
		if .Memory in config.sanitizers do append(&options, "-sanitize:memory")
		if .Thread in config.sanitizers do append(&options, "-sanitize:thread")
	}

	switch config.default_allocator {
	case .Default: // NOOP
	case .Nil:
		append(&options, "-default-to-nil-allocator")
	case .Panic:
		append(&options, "-default-to-panic-allocator")
	}

	if config.vet do append(&options, "-vet")
	if card(config.vet_flags) != 0 {
		if .Unused in config.vet_flags do append(&options, "-vet-unused")
		if .Unused_Variables in config.vet_flags do append(&options, "-vet-unused-variables")
		if .Unused_Imports in config.vet_flags do append(&options, "-vet-unused-imports")
		if .Unused_Procedures in config.vet_flags do append(&options, "-vet-unused-procedures")
		if .Shadowing in config.vet_flags do append(&options, "-vet-shadowing")
		if .Using_Stmt in config.vet_flags do append(&options, "-vet-using-stmt")
		if .Using_Param in config.vet_flags do append(&options, "-vet-using-param")
		if .Style in config.vet_flags do append(&options, "-vet-style")
		if .Semicolon in config.vet_flags do append(&options, "-vet-semicolon")
		if .Cast in config.vet_flags do append(&options, "-vet-cast")
		if .Tabs in config.vet_flags do append(&options, "-vet-tabs")
		if .Packages in config.vet_flags do append(&options, "-vet-packages")
	}

	if config.strict_style do append(&options, "-strict-style")
	if config.warnings_as_errors do append(&options, "-warnings-as-errors")
	if config.no_bounds_check do append(&options, "-no-bounds-check")
	if config.no_type_assert do append(&options, "-no-type-assert")
	if config.disable_assert do append(&options, "-disable-assert")
	if config.no_crt do append(&options, "-no-crt")
	if config.no_entry_point do append(&options, "-no-entry-point")

	for k, v in config.defines {
		append(&options, strings.concatenate({"-define:", k, "=", v}))
	}

	for k, v in config.collections {
		append(&options, strings.concatenate({"-collection:", k, "=", v}))
	}

	if show_commands do fmt.println(strings.join(options[:], " ", context.temp_allocator))

	desc := os.Process_Desc {
		command = options[:],
	}
	state, stdout, stderr, err := os.process_exec(desc, context.temp_allocator)

	if err != nil {
		abort("[tyr] [ERROR] Failed to execute odin: %v", err)
	}
	if len(stdout) > 0 do fmt.print(string(stdout))
	if len(stderr) > 0 do fmt.eprint(string(stderr))
	if state.exit_code != 0 {
		abort("[tyr] [ERROR] Build failed with exit code %d", state.exit_code)
	}

	return Build_Artifact {
		name = config.name,
		path = strings.concatenate({config.out_dir, config.name}),
	}
}


default_build_config :: proc() -> Build_Config {
	return Build_Config {
		out_dir = ".tyr/out/",
		build_mode = .Default,
		optimization_level = .Default,
		microarch = .Default,
		lto = .None,
		linker = .Default,
		target = .Native,
		subtarget = .Default,
		sanitizers = {},
		default_allocator = .Default,
		vet = false,
		vet_flags = {},
		strict_style = false,
		warnings_as_errors = false,
		debug = false,
		no_bounds_check = false,
		no_type_assert = false,
		disable_assert = false,
		no_crt = false,
		no_entry_point = false,
		defines = {},
		collections = {},
	}
}


Build_Config :: struct {
	name:               string,
	root:               string,
	out_dir:            string,
	build_mode:         Build_Mode,
	optimization_level: Optimization_Level,
	microarch:          Microarch,
	lto:                LTO_Mode,
	linker:             Linker,
	target:             Target,
	subtarget:          Subtarget,
	sanitizers:         Sanitizer_Set,
	default_allocator:  Default_Allocator,
	vet:                bool,
	vet_flags:          Vet_Set,
	strict_style:       bool,
	warnings_as_errors: bool,
	debug:              bool,
	no_bounds_check:    bool,
	no_type_assert:     bool,
	disable_assert:     bool,
	no_crt:             bool,
	no_entry_point:     bool,
	defines:            map[string]string,
	collections:        map[string]string,
	extra_flags:        []string,
}

Optimization_Level :: enum {
	Default, // omits -o (compiler defaults to minimal)
	None,
	Minimal,
	Size,
	Speed,
	Aggressive,
}

Build_Mode :: enum {
	Default,
	Exe,
	Test,
	Dll,
	Lib,
	Obj,
	Assembly,
	LLVM_IR,
}

LTO_Mode :: enum {
	None,
	Thin,
	Thin_Files,
}

Linker :: enum {
	Default,
	LLD,
	Mold,
	Radlink,
}

Sanitizer :: enum {
	Address,
	Memory,
	Thread,
}

Sanitizer_Set :: bit_set[Sanitizer]

Default_Allocator :: enum {
	Default,
	Nil,
	Panic,
}

Microarch :: enum {
	Default,
	Native,
	X86_64,
	X86_64_V2,
	X86_64_V3,
	X86_64_V4,
	Sandybridge,
	Ivybridge,
	Haswell,
	Broadwell,
	Skylake,
	Cascadelake,
	Icelake_Client,
	Tigerlake,
	Alderlake,
	Raptorlake,
	Znver1,
	Znver2,
	Znver3,
	Znver4,
	Znver5,
	Generic_ARM,
	Apple_M1,
	Apple_M2,
	Apple_M3,
	Apple_M4,
	Cortex_A53,
	Cortex_A72,
	Cortex_A76,
	Neoverse_N1,
	Neoverse_V1,
}

Subtarget :: enum {
	Default,
	iPhone,
	iPhone_Simulator,
	Android,
	Playdate,
}

Target :: enum {
	Native,
	Windows_AMD64,
	Windows_I386,
	Windows_ARM64,
	Linux_AMD64,
	Linux_I386,
	Linux_ARM64,
	Linux_ARM32,
	Linux_RISCV64,
	Darwin_AMD64,
	Darwin_ARM64,
	FreeBSD_AMD64,
	FreeBSD_ARM64,
	OpenBSD_AMD64,
	NetBSD_AMD64,
	Haiku_AMD64,
	JS_Wasm32,
	JS_Wasm64p32,
	WASI_Wasm32,
	WASI_Wasm64p32,
	Freestanding_AMD64_SysV,
	Freestanding_AMD64_Win64,
	Freestanding_ARM64,
	Freestanding_ARM32,
	Freestanding_RISCV64,
	Freestanding_Wasm32,
}

Vet_Flag :: enum {
	Unused,
	Unused_Variables,
	Unused_Imports,
	Unused_Procedures,
	Shadowing,
	Using_Stmt,
	Using_Param,
	Style,
	Semicolon,
	Cast,
	Tabs,
	Packages,
}

Vet_Set :: bit_set[Vet_Flag]
