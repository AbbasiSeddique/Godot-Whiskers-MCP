# PROGRESS.md — Build Status

> Claude Code updates this file after completing each phase. Check here first when starting a new session.

## Current phase: **First episode built — ready to render**

---

### Phase 0 — Setup ✅
- [x] Folder structure created
- [x] `mcp-server/` initialized with `npm`
- [x] `@modelcontextprotocol/sdk` and `ws` installed
- [x] Godot 4.4+ project created in `godot-project/`
- [x] Plugin stub prints "[Whiskers MCP] loaded"
- [x] `README.md` written

### Phase 1 — Hello World pipe ✅
- [x] WebSocket server in Godot plugin
- [x] Command router with `ping` command
- [x] Node.js WebSocket client with reconnect logic
- [x] Node.js MCP server exposing `ping` tool
- [x] Registered with Claude Code
- [x] End-to-end test: ping → "pong from Godot"

### Phase 2 — Reading ✅ (code written)
- [x] `get_project_info`
- [x] `get_scene_tree`
- [x] `list_scenes`
- [x] `list_files`
- [x] `read_file`
- [x] `get_editor_errors`

### Phase 3 — Scene writing ✅ (code written; consolidated into powerful `add_nodes`)
- [x] `create_scene`
- [x] `add_nodes` (recursive; handles any node type + mesh + material + environment + camera look_at)
- [x] `save_scene`
- [x] `open_scene`
- [ ] `duplicate_node` (skipped — not needed yet)
- [ ] `delete_node` (skipped — not needed yet)
- [ ] `reparent_node` (skipped — not needed yet)
- Property values supported via `add_nodes.properties`: scalars + Godot strings like "Vector3(1,2,3)" / "Color(1,0,0,1)" / "#ff0000", plus dotted keys like "rotation.y".

### Phase 5 — 3D scenes ✅ (code written; merged into `add_nodes`)
- [x] Mesh instances via `add_nodes` + `{ mesh: { type, properties } }`
- [x] Materials via `{ material: { albedo_color, roughness, metallic, emission, emission_energy, unshaded, transparent } }`
- [x] Environment via `{ environment: { background_mode, sky, ambient_*, fog } }`
- [x] Lighting: `DirectionalLight3D` / `OmniLight3D` / `SpotLight3D` via `add_nodes`
- [x] Camera3D: `{ look_at: 'Vector3(...)', current: true }` shortcuts

### Phase 7 — Animation ✅ (code written; consolidated into `create_animation`)
- [x] `create_animation(player_path, name, length, loop, tracks)` — value + method tracks in one call. Auto-creates default AnimationLibrary.

### Phase 9 — Export ✅ (code written)
- [x] `render_scene_to_mp4` — spawns headless Godot in Movie Writer mode
- [x] `open_renders_folder`

### Skipped (on purpose — add when needed)
- Phase 4 (2D animation-specific), Phase 6 (Skeleton3D — we build from primitives), Phase 8 (audio, particles, physics — not required for first clip)
- Camera shake, speech bubbles, transitions — will add when first scene that needs them is requested

---

## Current tool inventory (14 MCP tools)

Reading: `ping`, `get_project_info`, `get_scene_tree`, `list_scenes`, `list_files`, `read_file`, `get_editor_errors`
Writing: `create_scene`, `open_scene`, `save_scene`, `add_nodes`
Animation: `create_animation`
Export: `render_scene_to_mp4`, `open_renders_folder`

---

## Session log

- 2026-04-21 — Phase 0 scaffolding: folders, mcp-server npm init + deps, plugin stub. Awaiting user to create Godot project + enable plugin.
- 2026-04-21 — Phase 1 verified: ping round-trips successfully.
- 2026-04-21 — Phases 2, 3, 5, 7, 9 code written. Consolidated into 14 tools. Handoff: user must disable/re-enable plugin in Godot AND restart Claude Code so new tools load. Then build first episode (happy rabbit in forest, 5s).
- 2026-04-21 — First episode built: `res://scenes/episode_01_happy_rabbit.tscn`. 5s happy-rabbit-in-forest. Cream rabbit bounces with squash/stretch, sways L/R, wiggles ears, alternately waves arms, tail pulses. Camera slowly pulls in. Sky + sun + fill light + 6 trees + 3 bushes + green ground. `happy` animation is set to autoplay on scene load → ready for MP4 render.
- 2026-04-21 — Hardening during first-episode build: removed the stale `Engine.set_meta("whiskers_mcp_editor_interface", ...)` pattern, now use `EditorInterface` singleton directly. Added string→type coercion in `add_nodes` (parses `nodes` when it arrives as JSON string), `create_animation` (parses `tracks` the same way), and a `_to_bool` helper for `loop`/`autoplay`/`current`/`unshaded`/`transparent`/`recursive` (the XML harness sends bools as strings). Added `autoplay` flag to `create_animation`. MCP server tool wrappers for `add_nodes` and `create_animation` also parse string arrays defensively (so a Claude Code restart picks up the cleaner path).
