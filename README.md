# Whiskers MCP

A bridge between **Claude Code** and the **Godot 4 editor**. You describe a cartoon scene in plain English in Claude Code; an MCP server forwards the request over WebSocket to a Godot plugin that builds the scene, writes the animation, and (eventually) renders it to MP4.

The repo is split in two halves, each in its own folder:

- `mcp-server/` — a Node.js MCP server (stdio transport). Claude Code launches it on startup.
- `godot-plugin/whiskers_mcp/` — a Godot `@tool` plugin. It opens a WebSocket server on port 6500 and executes commands against the open scene.

Together they expose 14 tools: reading project state, creating/opening/saving scenes, adding nested nodes (meshes, materials, lights, cameras, environments, animation players), creating animations with value and method tracks, and exporting to MP4 via Godot's Movie Writer.

A full worked example scene is included under `example-scene/` — a 5-second 3D happy-rabbit-in-the-forest clip, built entirely from primitives with a 9-track scene-timeline animation, autoplay enabled.

---

## Setup

### 1. Godot plugin

1. Create or open a Godot 4.3+ project.
2. Copy `godot-plugin/whiskers_mcp/` into your project at `res://addons/whiskers_mcp/`.
3. In Godot: `Project → Project Settings → Plugins`, enable **Whiskers MCP**.
4. You should see in the Output panel:
   ```
   [Whiskers MCP] loaded
   [MCP] WebSocket listening on ws://127.0.0.1:6500
   [MCP] command router registered 14 commands
   ```

### 2. MCP server

```bash
cd mcp-server
npm install
```

### 3. Register with Claude Code

From anywhere, run:

```bash
claude mcp add --transport stdio whiskers -- node /absolute/path/to/mcp-server/src/index.js
```

Restart Claude Code so it picks up the new server.

### 4. Verify end-to-end

In Claude Code ask: "Ping the whiskers MCP." You should get back `pong from Godot`.

---

## The 14 tools

| Category | Tool | What it does |
|---|---|---|
| Core | `ping` | Round-trip health check. |
| Reading | `get_project_info` | Project name, Godot version, open scene path. |
| Reading | `get_scene_tree` | Dump the currently open scene. |
| Reading | `list_scenes` | All `.tscn` files in `res://`. |
| Reading | `list_files` | List files under any `res://` subpath. |
| Reading | `read_file` | Read any file as text. |
| Reading | `get_editor_errors` | Script parse errors summary. |
| Writing | `create_scene` | New `.tscn` with a chosen root node type. |
| Writing | `open_scene` | Open an existing scene in the editor. |
| Writing | `save_scene` | Save the currently open scene. |
| Writing | `add_nodes` | Recursively add a tree of nodes (meshes, materials, lights, cameras, environments, animation players). |
| Animation | `create_animation` | Create a named Animation on an AnimationPlayer, with value + method tracks. Supports `autoplay`. |
| Export | `render_scene_to_mp4` | Spawn headless Godot in Movie Writer mode, export MP4. |
| Export | `open_renders_folder` | Open the output folder in the OS file manager. |

`add_nodes` is the single general-purpose writer. It handles MeshInstance3D with primitive meshes + materials, WorldEnvironment with sky and ambient, Camera3D with `look_at`, DirectionalLight3D, OmniLight3D, SpotLight3D, AnimationPlayer, and any other `ClassDB`-instantiable node. All Godot value literals (`Vector3(…)`, `Color(…)`, `#hex`) are accepted as strings.

---

## Example — build a happy rabbit in a forest

Open `example-scene/episode_01_happy_rabbit.tscn` in Godot, select `SceneTimeline`, press play. You should see a cream rabbit in the middle of a small forest bouncing with squash/stretch, wiggling its ears, alternately waving its arms, and slowly camera-dollying closer for 5 seconds.

To build a similar scene from scratch, tell Claude Code:

> Build a 5-second scene of a happy rabbit in a forest.

Claude Code will use `create_scene`, `add_nodes`, and `create_animation` to assemble it step by step, inline with `CLAUDE.md` conventions.

---

## How it works

```
┌─────────────┐     stdio      ┌──────────────────┐   WebSocket   ┌─────────────────┐
│ Claude Code │◄──────────────►│ Node.js MCP      │◄─────────────►│ Godot Editor    │
│             │                │ server           │   port 6500   │ (plugin)        │
└─────────────┘                └──────────────────┘               └─────────────────┘
```

- Every Claude Code tool call becomes a JSON-RPC 2.0 request over WebSocket.
- The Godot plugin's `command_router.gd` dispatches by method name to a static handler in `commands/*.gd`.
- All handlers are static functions that return `{ "result": … }` or `{ "error": { code, message } }`.
- `add_nodes` auto-saves the scene after each call so work isn't lost if the editor crashes.

---

## Conventions

The full conventions — character template dimensions, prop library, animation library, cinematography, lighting recipes — live in [`CLAUDE.md`](CLAUDE.md). When Claude Code builds a scene it consults that file before any tool call.

Specific gotchas learned while building the first episode live in [`LESSONS.md`](LESSONS.md). Read those before extending the plugin.

---

## Status

- **Phase 0 → Phase 9** complete. First full 3D episode built end-to-end.
- Phase 4 (2D animation specifics), Phase 6 (Skeleton3D), and Phase 8 (audio / particles / physics) are deliberately deferred — primitives + direct keyframe animation cover most Oggy-style cartoon needs.
- MP4 export tool is wired up but has not yet been end-to-end-verified. `ffmpeg` must be on PATH.

---

## License

MIT — do whatever you want.
