package tyr

import "base:runtime"
import "core:encoding/json"
import "core:fmt"
import "core:os"
import "core:path/filepath"


// Individual dependency descriptor
Dependency :: struct {
	name:     string, // REQUIRED `import "deps:<name>"`
	url:      string, // REQUIRED Location of the dep
	revision: string, // OPTIONAL Revision of the git repo, if applicable
	subdir:   string, // OPTIONAL Make the final dep include just the subdir
}

make_github_dep :: proc "contextless" (
	name, repo: string,
	revision := "", // Defaults to HEAD
	subdir := "",
) -> Dependency {
	context = runtime.default_context()
	url := fmt.tprint("https://github.com/", repo, ".git", sep = "")
	return Dependency{name = name, url = url, revision = revision, subdir = subdir}
}

// === Resolve Deps ===

resolve :: proc(deps: []Dependency) {
	deps := deps
	pin_deps(&deps)

	active_names := make(map[string]struct{}, len(deps), context.temp_allocator)
	for dep in deps {
		active_names[dep.name] = {}
	}

	deps_dir := ".tyr/deps"
	if os.exists(deps_dir) {
		if f, open_err := os.open(deps_dir); open_err == nil {
			defer os.close(f)
			if entries, read_err := os.read_dir(f, -1, context.temp_allocator); read_err == nil {
				for entry in entries {
					if entry.name not_in active_names {
						stale_path, _ := filepath.join(
							{deps_dir, entry.name},
							context.temp_allocator,
						)
						_ = os.remove(stale_path)
					}
				}
			}
		}
	}

	for dep in deps {
		cache_dep_path, _ := filepath.join({".tyr/cache/remote/", dep.name})
		if !os.exists(cache_dep_path) {
			fmt.printfln("[tyr] Fetching dep {}...", dep.name)
			git_clone(dep.url, cache_dep_path, dep.revision)
		} else if dep.revision != "" && git_head_rev(cache_dep_path) != dep.revision {
			fmt.printfln(
				"[tyr] Updating dep {} to {}...",
				dep.name,
				dep.revision[:min(7, len(dep.revision))],
			)
			exec("git", "fetch", "--depth=1", "origin", dep.revision, dir = cache_dep_path)
			exec("git", "checkout", "-q", "FETCH_HEAD", dir = cache_dep_path)
		}

		// Symlink to deps
		cache_dep_path_subdir, _ := filepath.join({cache_dep_path, dep.subdir})
		cache_dep_path_subdir_abs, _ := os.get_absolute_path(
			cache_dep_path_subdir,
			context.temp_allocator,
		)
		dep_path, _ := filepath.join({".tyr/deps/", dep.name})
		if !os.exists(dep_path) do _ = os.symlink(cache_dep_path_subdir_abs, dep_path)
	}
}

// === Lockfile ===

pin_deps :: proc(deps: ^[]Dependency) {
	ensure_file_exists("tyr.lock")
	pinned_revisions := make(map[string]string, context.temp_allocator)
	active_names := make(map[string]struct{}, len(deps^), context.temp_allocator)

	data, err := os.read_entire_file("tyr.lock", context.temp_allocator)
	if err == nil && len(data) > 0 {
		err := json.unmarshal(data, &pinned_revisions, allocator = context.temp_allocator)
		assert(err == nil, "Failed to parse existing lockfile")
	}

	changed := false
	for &dep in deps {
		active_names[dep.name] = {}
		if dep.name not_in pinned_revisions {
			rev := dep.revision if dep.revision != "" else git_get_ref(dep.url)
			pinned_revisions[dep.name] = rev
			dep.revision = rev
			changed = true
		} else if dep.revision == "" {
			dep.revision = pinned_revisions[dep.name]
		}
	}

	for name in pinned_revisions {
		if name not_in active_names {
			delete_key(&pinned_revisions, name)
			changed = true
		}
	}

	if !changed {
		return
	}

	lockfile, err2 := json.marshal(
		pinned_revisions,
		{pretty = true, sort_maps_by_key = true},
		context.temp_allocator,
	); assert(err2 == nil, "Failed to create lockfile")

	err3 := os.write_entire_file(
		"tyr.lock",
		lockfile,
	); assert(err3 == nil, "Failed to create lockfile")
	fmt.printfln("[tyr] Wrote lockfile...")
}
