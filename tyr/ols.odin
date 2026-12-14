#+feature dynamic-literals
package tyr

import "core:encoding/json"
import "core:os"
import "core:slice"

@(private)
_sync_ols :: proc(collections: map[string]string) {
	ta := context.temp_allocator
	root: json.Object
	if data, err := os.read_entire_file("ols.json", ta); err == nil {
		if p, perr := json.parse(data, allocator = ta); perr == nil do root, _ = p.(json.Object)
	}
	if root == nil do root = make(json.Object, ta)

	merged := make(map[string]string, ta)
	if arr, ok := root["collections"].(json.Array); ok {
		for item in arr do if o, ok := item.(json.Object); ok {
			merged[o["name"].(string) or_else ""] = o["path"].(string) or_else ""
		}
	}
	delete_key(&merged, "")
	merged["deps"] = ".tyr/deps"
	for k, v in collections do merged[k] = v

	keys := make([dynamic]string, 0, len(merged), ta)
	for k in merged do append(&keys, k)
	slice.sort(keys[:])

	cols := make(json.Array, 0, len(keys), ta)
	for k in keys {
		append(&cols, json.Object{"name" = k, "path" = merged[k]})
	}
	root["collections"] = cols

	if out, err := json.marshal(root, {pretty = true, sort_maps_by_key = true}, ta); err == nil do _ = os.write_entire_file("ols.json", out)
}
