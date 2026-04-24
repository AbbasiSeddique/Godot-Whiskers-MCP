# Lessons learned — Whiskers MCP build

Specific gotchas discovered while building the first full episode. Read before extending the plugin or adding new tools.

## 1. `EditorInterface` is a global singleton in Godot 4.2+ — access it directly

The old `EditorPlugin.get_editor_interface()` method is deprecated/removed in newer Godot. We initially stashed it in `Engine.set_meta("whiskers_mcp_editor_interface", …)` and read it back; in 4.3+ the meta stored `null` and every call failed with `EditorInterface unavailable`.

**Fix:** call singleton methods directly, never via a stashed reference:

```gdscript
var root: Node = EditorInterface.get_edited_scene_root()
EditorInterface.open_scene_from_path(path)
EditorInterface.get_resource_filesystem().scan()
```

## 2. Do NOT return `EditorInterface` from a typed function

```gdscript
static func _ei() -> EditorInterface:
    return EditorInterface   # ← parse error
```

Godot parses bare `EditorInterface` as the class type (`GDScriptNativeClass`), not the singleton, and fails with:

```
Parse Error: Cannot return value of type "GDScriptNativeClass" because the function return type is "EditorInterface".
```

When a static `.gd` file fails to parse, its `register_all()` never runs, and *every command it registers* silently becomes `Method not found`. Watch the Godot Output panel for `Parse Error` / `Failed to load script` lines whenever a tool mysteriously disappears.

**Fix:** drop the helper entirely and inline `EditorInterface.xxx()` at each call site.

## 3. GDScript has NO `bool(string)` constructor

```gdscript
var loop := bool(params.get("loop", false))   # ← throws if loop arrives as "false"
```

`float("5")` and `int("5")` both accept strings, but `bool("false")` fails:

```
SCRIPT ERROR: Invalid call. Nonexistent 'bool' constructor.
```

The MCP harness sends XML-encoded scalar params as strings, so `loop`, `autoplay`, `current`, etc. arrive as `"true"` / `"false"` — not real booleans.

**Fix:** use a `_to_bool` helper:

```gdscript
static func _to_bool(v) -> bool:
    match typeof(v):
        TYPE_BOOL:   return v
        TYPE_INT:    return int(v) != 0
        TYPE_FLOAT:  return float(v) != 0.0
        TYPE_STRING:
            var s: String = String(v).to_lower()
            return s == "true" or s == "1" or s == "yes"
    return false
```

## 4. Array params may arrive as JSON strings too

Same root cause. `add_nodes`'s `nodes` parameter and `create_animation`'s `tracks` parameter can arrive as a JSON string when the harness serializes them. A typed assignment like:

```gdscript
var nodes_spec: Array = params.get("nodes", [])   # ← runtime error if it's a string
```

errors with `Trying to assign value of type 'String' to a variable of type 'Array'`.

**Fix:** accept either form server-side. Also defend in the MCP tool wrapper:

```gdscript
var raw: Variant = params.get("nodes", [])
if typeof(raw) == TYPE_STRING:
    raw = JSON.parse_string(raw)
if typeof(raw) != TYPE_ARRAY:
    return _err(-32602, "'nodes' must be an array (or JSON-array string)")
var nodes_spec: Array = raw
```

```js
// in the Node.js tool handler
let nodes = args.nodes;
if (typeof nodes === "string") nodes = JSON.parse(nodes);
```

## 5. `owner = scene_root` is mandatory on every added node

A node added via `add_child()` exists in memory but will NOT be written to the `.tscn` unless its `owner` is set to the scene root. `_create_node_recursive` does this for every node including deeply nested children. Skipping this silently drops the node on save.

## 6. Plugin toggle is enough for script reload — but watch for silent parse errors

Toggling the plugin off/on in Project Settings reloads all `@tool` scripts. However, if any script has a parse error, the plugin still loads (the top-level ones do) but the broken module's `register_all` never runs. The visible symptom is the command count dropping below 14 and some tools returning `Method not found`.

**Debugging move:** always check the Output panel for `registered N commands` right after a toggle. If `N < 14`, scroll up for `Parse Error` / `Failed to load script`.

## 7. `Engine.get_singleton("EditorInterface")` works — but only as a fallback

It returns the singleton object even when `EditorInterface.xxx()` direct calls fail. In practice we never needed it; direct method calls always work in Godot 4.3+.

## 8. `Callable(SELF_SCRIPT, "cmd_xxx")` captures a stale script reference across reloads

When the plugin is re-enabled after a code edit, the Callable objects stored in `_handlers` still point to the freshly reloaded script — as long as that script parsed cleanly. If parsing failed, the old Callables may be called into a script that no longer has the expected method. This is usually fine because we rebuild the router on plugin re-enable, but it's a subtle failure mode worth knowing.

## 9. AnimationPlayer paths — the last colon separates the property

```
Rabbit:position                        → Rabbit.position (Vector3)
Rabbit:position:x                      → Rabbit.position.x (float)
Rabbit/Head/EarLeft:rotation           → EarLeft.rotation (Vector3)
Rabbit/Head/EarLeft:rotation:z         → EarLeft.rotation.z (float)
```

`create_animation` passes whatever you give it straight to `track_set_path` as a `NodePath`. Wrong paths don't throw at creation time — they only fail silently at playback.

## 10. `autoplay` on AnimationPlayer makes everything easier

Without `player.autoplay = anim_name`, the animation doesn't start on scene load and Movie Writer exits with a 0-length video. Always pass `autoplay: true` when creating the scene-timeline clip.

## 11. The Godot "exclusive child window" warning is harmless

```
ERROR: Attempting to make child window exclusive, but the parent window already has another exclusive child.
```

This happens when Project Settings is open and the editor spawns another modal (like the plugin-toggle confirm). It is not caused by MCP code and does not affect tool calls.

## 12. Auto-save on every `add_nodes` call is worth the extra milliseconds

The plugin auto-saves the `.tscn` after every add_nodes. During a long Claude Code session this saves everyone from losing work when the editor crashes or the plugin is reloaded mid-build. It also means `get_scene_tree` always reflects the most recent persisted state.
