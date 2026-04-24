# CLAUDE.md — Whiskers Cartoon Project

> This file is the single source of truth for Claude Code on this project. Read it completely before any action. The user is not a coder. They describe what they want in plain English and you build it. When this file conflicts with your assumptions, this file wins.

---

## TABLE OF CONTENTS

1. What this project is
2. Who the user is
3. Current status and session flow
4. Architecture overview
5. Folder structure
6. Phased build plan (Phases 0 through 9)
7. Coding rules (Node.js, GDScript, JSON-RPC)
8. The cartoon style
9. 2D character rigging
10. 3D character rigging
11. Character templates library (cat, mouse, dog, rabbit, dragon, robot, bird, fish, human-child)
12. Props library (20+ props with dimensions)
13. Backgrounds and environments library
14. Standard animation library (universal + species-specific)
15. Expression system (mouths, eyes)
16. Scene orchestration and timing
17. Camera and cinematography
18. Audio and sound design
19. Particle effects
20. Physics and cartoon physics
21. Text, dialogue, and title cards
22. Scene transitions
23. Sprite sheets and AnimatedSprite2D
24. Lighting recipes
25. Asset import workflows
26. Placeholder art generation (when no art exists)
27. Export to video (MP4 for YouTube)
28. Troubleshooting and common errors
29. How to talk to the user
30. Worked examples (rabbit full build, full episode build)
31. Reference — Godot 2D API
32. Reference — Godot 3D API
33. Reference — Animation API
34. Reference — Audio API
35. Reference — Particle API
36. Reference — Physics API
37. Things NOT to do
38. Session starter checklist
39. Gotchas learned during plugin build

---

## 1. What this project is

We are building:

1. **A custom MCP server** connecting Claude Code to Godot 4
2. **A full 2D AND 3D cartoon animation pipeline** inspired by Tom & Jerry (2D) and Oggy and the Cockroaches (3D)
3. **Reusable libraries** of characters, props, backgrounds, animations, sound effects, and scene templates
4. **An export pipeline** that produces YouTube-ready MP4 files

The user's end goal: describe a cartoon scene in plain English and receive a completed, animated, audio-mixed episode ready to publish.

The project supports BOTH 2D and 3D. Characters can exist in one or both forms.

## 2. Who the user is

- **Not a programmer.** Reads code, rarely writes it.
- **Creative.** Wants cartoons with classic animation feel.
- **Uses Claude Code as the builder.** You do the work. The user directs.
- **Ask their OS** (Windows/Mac/Linux) when relevant.

Because the user cannot debug:

- Write code that works on the first try
- Add clear `print("[MCP] ...")` and `console.log("[mcp] ...")` statements
- Test every tool before moving on
- Explain in plain English, no unexplained jargon

## 3. Current status and session flow

**First action of every session:** read `PROGRESS.md` in the project root. If it doesn't exist, we're at Phase 0.

**Then:** state the current phase, what's next, and ask the user what they want to focus on.

**Work in small verifiable steps.** Never batch 3 phases into one response. Complete one phase, verify with the user, update `PROGRESS.md`, continue.

**When resuming:** do not redo completed work. Read `PROGRESS.md`, jump to where it left off.

## 4. Architecture overview

```
┌─────────────┐     stdio      ┌──────────────────┐   WebSocket   ┌─────────────────┐
│ Claude Code │◄──────────────►│ Node.js MCP      │◄─────────────►│ Godot Editor    │
│             │                │ server           │    port 6500  │ (our plugin)    │
└─────────────┘                └──────────────────┘               └─────────────────┘
```

**Three pieces:**

1. **Node.js MCP server** uses `@modelcontextprotocol/sdk`. Advertises tools via stdio. Forwards calls as JSON over WebSocket.
2. **Godot plugin** is an `EditorPlugin` in GDScript. Opens a WebSocket server on port 6500. Receives JSON-RPC, executes via Godot's editor API.
3. **Cartoon project** is the Godot project with characters, scenes, animations, audio.

### Important: use OUR MCP server, not others

The user may have other MCP servers available (Blender-MCP, Unity-MCP, etc.). **ALWAYS use `whiskers` (our server) for this project.** Do not call out to Blender-MCP or other 3D tools. Everything we need is built into Godot + our plugin.

## 5. Folder structure

```
whiskers-cartoon/
├── CLAUDE.md
├── PROGRESS.md
├── README.md
├── RECIPES.md                         ← user-requested cookbook (optional)
│
├── mcp-server/
│   ├── package.json
│   ├── src/
│   │   ├── index.js
│   │   ├── websocket-client.js
│   │   └── tools/                     ← one file per MCP tool
│   └── README.md
│
└── godot-project/
    ├── project.godot
    ├── addons/
    │   └── whiskers_mcp/
    │       ├── plugin.cfg
    │       ├── plugin.gd
    │       ├── websocket_server.gd
    │       ├── command_router.gd
    │       └── commands/              ← one file per command group
    │           ├── scene_commands.gd
    │           ├── node_commands.gd
    │           ├── animation_commands.gd
    │           ├── editor_commands.gd
    │           ├── mesh_commands.gd
    │           ├── material_commands.gd
    │           ├── lighting_commands.gd
    │           ├── camera_commands.gd
    │           ├── audio_commands.gd
    │           ├── particle_commands.gd
    │           ├── physics_commands.gd
    │           ├── ui_commands.gd
    │           └── export_commands.gd
    │
    ├── characters/
    │   ├── 2d/
    │   │   └── whiskers/
    │   │       ├── whiskers.tscn
    │   │       ├── parts/             ← body part sprites
    │   │       └── expressions/       ← mouth/eye variants
    │   └── 3d/
    │       ├── rabbit/
    │       │   └── rabbit.tscn
    │       ├── cat_3d/
    │       ├── mouse/
    │       ├── dog/
    │       ├── dragon/
    │       ├── robot/
    │       ├── bird/
    │       └── fish/
    │
    ├── props/
    │   ├── 2d/
    │   └── 3d/                        ← carrot.tscn, anvil.tscn, etc.
    │
    ├── backgrounds/
    │   ├── 2d/                        ← kitchen, livingroom, outdoor
    │   └── 3d/                        ← meadow, forest, house_interior
    │
    ├── audio/
    │   ├── sfx/                       ← .ogg sound effects
    │   ├── music/                     ← background tracks
    │   └── voices/                    ← optional dialogue
    │
    ├── particles/                     ← reusable particle .tscn files
    │   ├── dust_cloud.tscn
    │   ├── impact_stars.tscn
    │   ├── sparkle.tscn
    │   └── smoke_puff.tscn
    │
    ├── transitions/                   ← reusable transition overlays
    │   ├── fade_black.tscn
    │   ├── iris_close.tscn
    │   └── wipe_right.tscn
    │
    ├── scenes/                        ← episodes go here
    │   ├── episode_01.tscn
    │   └── episode_02.tscn
    │
    └── renders/                       ← exported MP4 files land here
```

## 6. The phased build plan — DO NOT SKIP AHEAD

Each phase has an explicit "verify" step. Never move on without it passing. Update `PROGRESS.md` after each phase.

### Phase 0 — Setup

1. Create folder structure above
2. `cd mcp-server && npm init -y && npm install @modelcontextprotocol/sdk ws`
3. User creates empty Godot 4.4+ project in `godot-project/`
4. Create `plugin.cfg` and bare `plugin.gd` that prints "[Whiskers MCP] loaded"
5. Create `PROGRESS.md` with Phase 0 marked done
6. Write user-facing `README.md`

**Verify:** user enables plugin in Godot, sees log message.

### Phase 1 — Hello World pipe

1. **Godot:** `websocket_server.gd` listens on `ws://127.0.0.1:6500`, accepts JSON-RPC, replies to `ping` with `{"result": "pong from Godot"}`.
2. **Godot:** `command_router.gd` with one command `ping`.
3. **Node.js:** `websocket-client.js` connects with reconnect logic.
4. **Node.js:** `src/index.js` with StdioServerTransport, registers `ping` tool.
5. Register with Claude Code: `claude mcp add --transport stdio whiskers -- node /absolute/path/to/mcp-server/src/index.js`

**Verify:** in Claude Code, call `ping` tool, receive "pong from Godot".

### Phase 2 — Reading

Tools: `get_project_info`, `get_scene_tree`, `list_scenes`, `list_files`, `read_file`, `get_editor_errors`.

**Verify:** ask "What's in the open scene?" → correct description.

### Phase 3 — 2D scene writing

Tools: `create_scene`, `add_node`, `update_property`, `save_scene`, `open_scene`, `duplicate_node`, `delete_node`, `reparent_node`.

**Verify:** "Create 2D test scene with red-rectangle Sprite2D" → works.

Then build **Whiskers v1** with placeholder rectangles (Section 9).

### Phase 4 — 2D animation

Tools: `add_animation_player`, `create_animation`, `add_animation_track`, `set_keyframe`, `delete_keyframe`, `play_scene`, `stop_scene`, `get_screenshot`, `get_game_screenshot`.

**Verify:** Whiskers swaying-tail idle animation plays.

### Phase 5 — 3D scenes

Tools: `add_mesh_instance`, `set_mesh_type`, `import_gltf`, `setup_environment`, `setup_lighting`, `setup_camera_3d`, `set_material_3d`, `add_csg_combiner` (advanced).

**Verify:** 3D test scene with green ground, blue sphere, directional light, camera — renders correctly.

### Phase 6 — 3D characters

Tools: `add_skeleton`, `pose_bone`, `attach_mesh_to_skeleton`, `add_physics_body_3d`, `add_collision_shape`.

**Verify:** rabbit built from primitives per Section 10, visible in editor.

### Phase 7 — 3D animation

Same tools as Phase 4 work for 3D. Additional: `create_animation_tree`, `add_state_machine_state`, `add_state_machine_transition`, `blend_animations`.

**Verify:** rabbit has `idle`, `hop`, `happy_dance` all working.

### Phase 8 — Audio, particles, physics

Tools:
- Audio: `add_audio_player_2d`, `add_audio_player_3d`, `add_audio_bus`, `play_sound`, `set_bus_volume`
- Particles: `add_particles_2d`, `add_particles_3d`, `configure_emission`, `trigger_emission`
- Physics: `add_rigidbody_2d`, `add_rigidbody_3d`, `apply_impulse`, `set_gravity`

**Verify:** Whiskers runs, dust cloud spawns behind him, footstep sound plays.

### Phase 9 — Cinematography and export

Tools:
- Cinematography: `add_camera_track`, `camera_to_camera_transition`, `add_camera_shake`, `set_camera_zoom`
- UI: `add_label`, `add_title_card`, `add_speech_bubble`, `add_subtitle`
- Transitions: `add_fade_transition`, `add_iris_transition`, `add_wipe_transition`
- Export: `configure_movie_writer`, `render_scene_to_mp4`, `open_renders_folder`

**Verify:** full 10-second episode rendered as .mp4 in `renders/` folder.

### Phase 10+ — Episode production

Tools stop being built. Episodes get built. New tools added only when a specific cartoon need requires one.

## 7. Coding rules

### Node.js side

- ES modules (`import`/`export`), not CommonJS
- One tool per file in `src/tools/`
- Every tool exports `{ name, description, inputSchema, handler }`
- Handler is `async`, returns `{ content: [{ type: "text", text: "..." }] }`
- Use `@modelcontextprotocol/sdk` SDK patterns
- Use `ws` package for WebSocket
- `console.log("[mcp] ...")` for logs (visible in Claude Code terminal)
- Wrap all handlers in try/catch, return errors as text content

### GDScript side

- Every script: `@tool` + `extends` correct class
- Logs: `print("[MCP] ...")` (searchable in Godot Output)
- **NEVER edit `project.godot` directly.** Use `ProjectSettings.set_setting()` then `ProjectSettings.save()`.
- Explicit type annotations: `var count: int = 0`
- Property values arrive as strings. Parse carefully:
  - `"Vector2(100, 200)"` → `Vector2(100, 200)` via regex or `str_to_var()`
  - `"Vector3(1, 2, 3)"` → `Vector3`
  - `"Color(1, 0, 0, 1)"` or `"#ff0000"` → `Color`
  - `"true"` / `"false"` → bool
  - Numbers: `str.to_int()`, `str.to_float()`
  - Enums: integer values
  - **Always use `str_to_var()` first; fall back to manual parsing only if it fails.**
- After creating scripts/resources: `EditorInterface.get_resource_filesystem().scan()`
- **`owner` rules for saving nodes:**
  - The ROOT of the scene: no owner (it IS the root)
  - Any OTHER node: must set `node.owner = root_node` AFTER `add_child()`
  - Without this, the node exists in memory but will NOT save to .tscn
- Wrap handlers in try/catch. Return `{"error": "readable message"}` not crashes.

### JSON-RPC 2.0 format (the wire protocol)

```json
// Request
{ "jsonrpc": "2.0", "id": 1, "method": "add_node", "params": { ... } }

// Success
{ "jsonrpc": "2.0", "id": 1, "result": { ... } }

// Error
{ "jsonrpc": "2.0", "id": 1, "error": { "code": -32603, "message": "..." } }
```

Error codes:
- `-32700` Parse error
- `-32600` Invalid request
- `-32601` Method not found
- `-32602` Invalid params
- `-32603` Internal error

## 8. The cartoon style

**2D style:** Tom & Jerry / Looney Tunes / Pink Panther. Flat shading, bold outlines, snappy timing, exaggerated takes, smears during fast motion.

**3D style:** Oggy / early Pixar shorts / Ice Age. Rounded organic shapes, bright flat colors (NOT photorealistic), soft cartoon lighting, exaggerated proportions — big heads, short limbs, expressive features.

**Both share:**
- Exaggerated squash and stretch on every impact
- Anticipation before action (settle low before jumping)
- Snappy timing — poses hold, then smear into action
- Follow-through — tails lag body, arms wobble after stopping
- Expressive faces with swappable mouth/eye states
- Motion lines + dust clouds at high speed
- Cartoon physics — objects bounce twice, stretch before breaking
- Target: 24 fps "on twos" (hold each frame 2 renders) OR 60 fps smooth — both fine
- Resolution: 1920×1080

## 9. 2D character rigging convention

Every 2D character is a `Node2D` root with children that animate independently:

```
Whiskers (Node2D)
├── Shadow (Sprite2D)            ← ground shadow, offset Y below character
├── Tail (Sprite2D)              ← pivot at base
├── BackLegLeft (Sprite2D)
├── BackLegRight (Sprite2D)
├── Body (Sprite2D)
├── ArmLeft (Sprite2D)           ← pivot at shoulder
├── ArmRight (Sprite2D)
├── Head (Node2D)                ← pivot at neck, wraps face parts
│   ├── EarLeft (Sprite2D)
│   ├── EarRight (Sprite2D)
│   ├── FaceBase (Sprite2D)
│   ├── EyeLeft (Node2D)         ← wrap pupil for look-direction
│   │   ├── EyeWhite (Sprite2D)
│   │   └── Pupil (Sprite2D)
│   ├── EyeRight (Node2D)
│   │   ├── EyeWhite (Sprite2D)
│   │   └── Pupil (Sprite2D)
│   ├── Mouth (Sprite2D)         ← texture-swappable for expressions
│   └── Nose (Sprite2D)
└── AnimationPlayer
```

**Pivot rule:** set each Sprite2D's `offset` property so the pivot point (position 0,0) is at the joint. Example: `ArmLeft` position = shoulder point in parent space; `offset` = (0, 30) so the arm texture hangs below the shoulder.

**Z-index:** set `z_index` so back limbs render behind body, face parts in front of head base.

## 10. 3D character rigging convention

Every 3D character is a `Node3D` root. For cartoon characters, build from PRIMITIVES (spheres, capsules, boxes) with `Node3D` pivots — the "Oggy approach." No external modeling needed.

### Hierarchy pattern

```
Character (Node3D)
├── Body (MeshInstance3D)             ← main torso mesh
├── Head (Node3D)                     ← pivot at neck
│   ├── HeadMesh (MeshInstance3D)
│   ├── EarLeft (Node3D)              ← pivot at ear base
│   │   └── EarMesh (MeshInstance3D)
│   ├── EarRight (Node3D)
│   ├── EyeLeft (Node3D)              ← wrap pupil for look-direction
│   │   ├── EyeWhite (MeshInstance3D)
│   │   └── Pupil (MeshInstance3D)
│   ├── EyeRight (Node3D)
│   ├── Nose (MeshInstance3D)
│   └── Mouth (MeshInstance3D)        ← mesh-swappable for expressions
├── ArmLeft (Node3D)                  ← pivot at shoulder
│   └── ArmMesh (MeshInstance3D)
├── ArmRight (Node3D)
├── LegLeft (Node3D)                  ← pivot at hip
│   ├── ThighMesh (MeshInstance3D)
│   └── FootMesh (MeshInstance3D)
├── LegRight (Node3D)
├── Tail (Node3D)                     ← pivot at tail base
│   └── TailMesh (MeshInstance3D)
├── CollisionShape3D                  ← if physics is needed
└── AnimationPlayer
```

**Key rules:**

1. **Wrap every moving part in a Node3D pivot.** Rotate the Node3D, not the MeshInstance3D directly. The pivot is what sits at the joint.
2. **Position parent Node3Ds at joints.** Child MeshInstance3D is offset so the mesh hangs correctly.
3. **Use `rotation` (radians) in animations,** `rotation_degrees` in the inspector. Converting: `deg_to_rad(45)`.
4. **StandardMaterial3D for cartoon look:** `roughness` 0.7–0.9, `metallic` 0, bright saturated `albedo_color`. Do NOT use PBR-realistic settings.
5. **For a stylized flat-shaded look,** set `shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL` (default) OR try `SHADING_MODE_UNSHADED` for a sticker-flat look.

## 11. Character templates library

Each template has exact dimensions, colors, and default animations. Use these as starting points; the user can tweak after.

### Rabbit (3D)

| Part | Mesh | Size | Position (relative to parent) |
|------|------|------|-------------------------------|
| Body | CapsuleMesh | radius 0.35, height 0.9 | (0, 0.6, 0) |
| Head pivot | Node3D | — | (0, 1.15, 0) |
| HeadMesh | SphereMesh | radius 0.35, scale (1, 1.1, 1) | (0, 0.1, 0) |
| EarLeft pivot | Node3D | — | (-0.1, 0.35, 0) |
| EarMesh | CapsuleMesh | radius 0.05, height 0.4 | (0, 0.2, 0) |
| EarRight pivot | Node3D | — | (0.1, 0.35, 0) |
| EyeLeft | SphereMesh | radius 0.06 | (-0.12, 0.05, 0.28) |
| EyeRight | SphereMesh | radius 0.06 | (0.12, 0.05, 0.28) |
| Pupil (child of each eye) | SphereMesh | radius 0.03 | (0, 0, 0.04) |
| Nose | SphereMesh | radius 0.04 | (0, -0.08, 0.32) |
| ArmLeft pivot | Node3D | — | (-0.32, 0.9, 0) |
| ArmMesh | CapsuleMesh | radius 0.08, height 0.3 | (0, -0.15, 0) |
| ArmRight pivot | Node3D | — | (0.32, 0.9, 0) |
| LegLeft pivot | Node3D | — | (-0.18, 0.25, 0) |
| ThighMesh | CapsuleMesh | radius 0.12, height 0.4 | (0, -0.2, 0) |
| FootMesh | BoxMesh | (0.15, 0.08, 0.3) | (0, -0.45, 0.05) |
| LegRight pivot | Node3D | — | (0.18, 0.25, 0) |
| Tail pivot | Node3D | — | (0, 0.6, -0.35) |
| TailMesh | SphereMesh | radius 0.12 | (0, 0, 0) |

**Colors:** body/head/ears/limbs `Color(0.95, 0.92, 0.85)`; ear inside pink `Color(1.0, 0.75, 0.8)`; eye white `Color(1, 1, 1)`; pupil `Color(0.1, 0.1, 0.1)`; nose `Color(1.0, 0.5, 0.6)`; tail slightly brighter `Color(1.0, 0.98, 0.92)`.

### Cat (3D)

| Part | Mesh | Size | Position |
|------|------|------|----------|
| Body | CapsuleMesh | radius 0.3, height 1.0, rotated 90° Z | (0, 0.45, 0) |
| Head pivot | Node3D | — | (0, 0.65, 0.45) |
| HeadMesh | SphereMesh | radius 0.3 | (0, 0, 0) |
| EarLeft pivot | Node3D | — | (-0.18, 0.25, 0) |
| EarMesh (triangle) | PrismMesh | size (0.12, 0.2, 0.1) | (0, 0.1, 0) |
| EarRight pivot | Node3D | — | (0.18, 0.25, 0) |
| EyeLeft | SphereMesh | radius 0.05 | (-0.1, 0.05, 0.25) |
| EyeRight | SphereMesh | radius 0.05 | (0.1, 0.05, 0.25) |
| Nose | SphereMesh | radius 0.03 | (0, -0.05, 0.3) |
| LegFrontLeft pivot | Node3D | — | (-0.2, 0.25, 0.3) |
| LegMesh | CapsuleMesh | radius 0.06, height 0.4 | (0, -0.2, 0) |
| LegFrontRight pivot | Node3D | — | (0.2, 0.25, 0.3) |
| LegBackLeft pivot | Node3D | — | (-0.2, 0.25, -0.3) |
| LegBackRight pivot | Node3D | — | (0.2, 0.25, -0.3) |
| Tail pivot | Node3D | — | (0, 0.5, -0.5) |
| TailSegment1 | CapsuleMesh | radius 0.06, height 0.25 | (0, 0, -0.12) |
| TailSegment2 | CapsuleMesh | radius 0.05, height 0.25 | child of 1 at (0, 0, -0.22) |
| TailSegment3 | CapsuleMesh | radius 0.04, height 0.2 | child of 2 |

**Colors:** Tom-style blue-gray `Color(0.65, 0.7, 0.75)` body/head/tail; cream belly patch `Color(0.95, 0.9, 0.78)`; green eyes `Color(0.5, 0.9, 0.3)`; pink nose.

### Mouse (3D, Jerry-style)

| Part | Mesh | Size | Position |
|------|------|------|----------|
| Body | CapsuleMesh | radius 0.15, height 0.35 | (0, 0.2, 0) |
| Head pivot | Node3D | — | (0, 0.35, 0.12) |
| HeadMesh | SphereMesh | radius 0.18 | (0, 0, 0) |
| EarLeft | CylinderMesh | top 0.1, bottom 0.1, height 0.02 | (-0.12, 0.14, 0) rotated 90° X |
| EarRight | CylinderMesh | same | (0.12, 0.14, 0) rotated 90° X |
| EyeLeft | SphereMesh | radius 0.03 | (-0.06, 0.03, 0.15) |
| EyeRight | SphereMesh | radius 0.03 | (0.06, 0.03, 0.15) |
| Nose | SphereMesh | radius 0.025 | (0, -0.05, 0.17) |
| Tail pivot | Node3D | — | (0, 0.2, -0.2) |
| TailMesh | CapsuleMesh | radius 0.015, height 0.4 | (0, 0, -0.2) |

**Colors:** soft brown `Color(0.7, 0.55, 0.45)` or gray `Color(0.6, 0.6, 0.65)`; pink ears inside, pink nose, pink tail.

### Dog (3D)

| Part | Mesh | Size | Position |
|------|------|------|----------|
| Body | CapsuleMesh | radius 0.32, height 0.8, rotated 90° Z | (0, 0.5, 0) |
| Head pivot | Node3D | — | (0, 0.7, 0.45) |
| HeadMesh | SphereMesh | radius 0.3 | (0, 0, 0) |
| Snout | BoxMesh | (0.2, 0.15, 0.25) | (0, -0.05, 0.25) |
| EarLeft pivot | Node3D | — | (-0.2, 0.2, 0) |
| EarMesh (floppy) | BoxMesh | (0.1, 0.25, 0.05) | (0, -0.12, 0) |
| EarRight pivot | Node3D | — | (0.2, 0.2, 0) |
| EyeLeft | SphereMesh | radius 0.05 | (-0.1, 0.1, 0.22) |
| EyeRight | SphereMesh | radius 0.05 | (0.1, 0.1, 0.22) |
| Nose | SphereMesh | radius 0.04 | (0, -0.05, 0.4) |
| Legs (front/back × L/R) | CapsuleMesh | radius 0.08, height 0.4 | standard dog positions |
| Tail pivot | Node3D | — | (0, 0.55, -0.5) |
| TailMesh | CapsuleMesh | radius 0.05, height 0.3 | (0, 0.1, -0.15) |

**Colors:** brown `Color(0.6, 0.4, 0.25)` or tan `Color(0.85, 0.7, 0.5)`; black nose; pink tongue when mouth open.

### Dragon (3D, cartoon-cute)

| Part | Mesh | Size | Position |
|------|------|------|----------|
| Body | CapsuleMesh | radius 0.4, height 1.1 | (0, 0.55, 0) |
| Head pivot | Node3D | — | (0, 1.1, 0.2) |
| HeadMesh | SphereMesh | radius 0.35, scale (1, 0.9, 1.1) | (0, 0, 0) |
| Snout | BoxMesh | (0.25, 0.18, 0.3) | (0, -0.1, 0.3) |
| HornLeft | PrismMesh | size (0.08, 0.25, 0.08) | (-0.15, 0.28, -0.1) |
| HornRight | PrismMesh | same | (0.15, 0.28, -0.1) |
| EyeLeft | SphereMesh | radius 0.07 | (-0.12, 0.08, 0.25) |
| EyeRight | SphereMesh | radius 0.07 | (0.12, 0.08, 0.25) |
| WingLeft pivot | Node3D | — | (-0.38, 0.8, 0) |
| WingMesh | BoxMesh | (0.6, 0.4, 0.02) | (-0.3, 0, 0) |
| WingRight pivot | Node3D | — | (0.38, 0.8, 0) |
| ArmLeft / ArmRight | CapsuleMesh | radius 0.08, height 0.3 | shoulder positions |
| LegLeft / LegRight | CapsuleMesh | radius 0.12, height 0.4 | hip positions |
| Tail pivot | Node3D | — | (0, 0.55, -0.4) |
| TailSegment1-4 | CapsuleMesh | decreasing sizes | chained |

**Colors:** scale `Color(0.4, 0.75, 0.35)` green OR `Color(0.8, 0.3, 0.3)` red; belly lighter `Color(0.95, 0.85, 0.6)`; horns `Color(0.95, 0.92, 0.85)`; yellow eyes with black pupils.

### Robot (3D)

| Part | Mesh | Size | Position |
|------|------|------|----------|
| Body | BoxMesh | (0.5, 0.7, 0.35) | (0, 0.55, 0) |
| Head pivot | Node3D | — | (0, 1.1, 0) |
| HeadMesh | BoxMesh | (0.4, 0.35, 0.35) | (0, 0, 0) |
| Antenna | CylinderMesh | top 0.02, bottom 0.02, height 0.15 | (0, 0.25, 0) |
| AntennaBulb | SphereMesh | radius 0.04 | (0, 0.33, 0) emissive |
| EyeLeft | SphereMesh | radius 0.05 emissive | (-0.1, 0.05, 0.18) |
| EyeRight | SphereMesh | radius 0.05 emissive | (0.1, 0.05, 0.18) |
| ArmLeft pivot | Node3D | — | (-0.3, 0.85, 0) |
| ArmMesh | CylinderMesh | radius 0.06, height 0.4 | (0, -0.2, 0) |
| ArmRight pivot | Node3D | — | (0.3, 0.85, 0) |
| LegLeft | BoxMesh | (0.12, 0.4, 0.12) | (-0.15, 0.2, 0) |
| LegRight | BoxMesh | (0.12, 0.4, 0.12) | (0.15, 0.2, 0) |

**Colors:** metallic-looking `Color(0.75, 0.75, 0.8)` body/limbs, `metallic = 0.3, roughness = 0.5` (slight sheen is fine here); glowing eyes/antenna `Color(0.2, 0.9, 1.0)` with `emission = Color(0.2, 0.9, 1.0)` and `emission_energy = 1.5`.

### Bird (3D)

| Part | Mesh | Size | Position |
|------|------|------|----------|
| Body | SphereMesh | radius 0.2, scale (1, 0.9, 1.2) | (0, 0.3, 0) |
| Head pivot | Node3D | — | (0, 0.5, 0.18) |
| HeadMesh | SphereMesh | radius 0.15 | (0, 0, 0) |
| Beak | PrismMesh | size (0.06, 0.05, 0.12) | (0, -0.02, 0.15) |
| EyeLeft | SphereMesh | radius 0.03 | (-0.08, 0.03, 0.12) |
| EyeRight | SphereMesh | radius 0.03 | (0.08, 0.03, 0.12) |
| WingLeft pivot | Node3D | — | (-0.2, 0.35, 0) |
| WingMesh | BoxMesh | (0.3, 0.02, 0.2) | (-0.15, 0, 0) |
| WingRight pivot | Node3D | — | (0.2, 0.35, 0) |
| LegLeft | CylinderMesh | radius 0.015, height 0.15 | (-0.05, 0.12, 0) |
| LegRight | CylinderMesh | same | (0.05, 0.12, 0) |
| Tail pivot | Node3D | — | (0, 0.3, -0.2) |
| TailMesh | BoxMesh | (0.15, 0.02, 0.15) | (0, 0, -0.08) |

**Colors:** yellow `Color(1, 0.85, 0.2)` body OR blue `Color(0.35, 0.7, 0.95)`; orange beak `Color(1, 0.6, 0.1)`; orange legs.

### Fish (3D)

| Part | Mesh | Size | Position |
|------|------|------|----------|
| Body | SphereMesh | radius 0.2, scale (1.5, 1, 0.8) | (0, 0, 0) |
| EyeLeft | SphereMesh | radius 0.04 | (-0.1, 0.05, 0.18) |
| EyeRight | SphereMesh | radius 0.04 | (0.1, 0.05, 0.18) |
| TailFin | BoxMesh | (0.2, 0.2, 0.03) rotated 45° Z | (0, 0, -0.3) |
| TopFin | PrismMesh | size (0.03, 0.1, 0.15) | (0, 0.15, 0) |
| SideFinLeft | BoxMesh | (0.1, 0.03, 0.1) rotated | (-0.18, 0, 0) |
| SideFinRight | BoxMesh | same | (0.18, 0, 0) |

**Colors:** orange `Color(1, 0.5, 0.15)` goldfish OR blue.

### Human Child (3D, stylized)

| Part | Mesh | Size | Position |
|------|------|------|----------|
| Body | CapsuleMesh | radius 0.25, height 0.7 | (0, 0.6, 0) |
| Head pivot | Node3D | — | (0, 1.15, 0) |
| HeadMesh | SphereMesh | radius 0.3 | (0, 0.05, 0) |
| Hair (cap) | SphereMesh | radius 0.32, scale (1, 0.8, 1) | (0, 0.15, -0.02) |
| EyeLeft | SphereMesh | radius 0.05 | (-0.1, 0.05, 0.25) |
| EyeRight | SphereMesh | radius 0.05 | (0.1, 0.05, 0.25) |
| Nose | SphereMesh | radius 0.04 | (0, -0.05, 0.29) |
| Mouth | BoxMesh | (0.1, 0.02, 0.02) | (0, -0.12, 0.28) |
| ArmLeft pivot | Node3D | — | (-0.27, 0.9, 0) |
| ArmMesh | CapsuleMesh | radius 0.06, height 0.3 | (0, -0.18, 0) |
| ArmRight pivot | Node3D | — | (0.27, 0.9, 0) |
| LegLeft pivot | Node3D | — | (-0.12, 0.3, 0) |
| LegMesh | CapsuleMesh | radius 0.08, height 0.4 | (0, -0.22, 0) |
| LegRight pivot | Node3D | — | (0.12, 0.3, 0) |

**Colors:** skin `Color(0.98, 0.85, 0.72)`; any clothing color on body; hair any; eyes blue/brown/green.

### Adding a new species not on this list

If the user asks for a species not templated (dinosaur, lizard, bear, pig, monkey, etc.):

1. Pick the closest existing template
2. Modify proportions: dinosaurs get longer necks/tails, bears get stockier bodies, monkeys get longer arms
3. Change colors
4. Add unique features (dinosaur spikes via PrismMesh row along back, bear round ears via SphereMeshes, monkey prehensile tail via longer segmented tail)
5. Add to a `NEW_CHARACTERS.md` file in the project so the template is captured

### 2D character templates (same principle, sprite-based)

For 2D characters, use the Whiskers hierarchy from Section 9. Spec only differs in which sprite textures to use. Since we don't have art, use the placeholder generation approach in Section 26 or ask the user to provide art.

## 12. Props library

Every prop is a `.tscn` file in `props/2d/` or `props/3d/`. Here are the standard props with dimensions. Add more as the user asks.

### 3D props

**carrot.tscn**
- Root: Node3D
- Body: CapsuleMesh radius 0.05 top, 0.02 bottom, height 0.25, rotated so pointy end down, orange `Color(1, 0.55, 0.1)`
- Leaves: 3× BoxMesh (0.03, 0.1, 0.02) at top, splayed at 20° angles, green `Color(0.3, 0.7, 0.25)`

**banana_peel.tscn**
- Root: Node3D
- Peel: 4× elongated BoxMesh (0.04, 0.02, 0.2) arranged radially from a center point, yellow `Color(1, 0.95, 0.2)`
- Rotate the whole thing 15° Y for comedic angle

**anvil.tscn**
- Root: Node3D with collision
- Top: BoxMesh (0.6, 0.2, 0.4) dark gray `Color(0.25, 0.25, 0.28)`
- Narrower middle: BoxMesh (0.4, 0.15, 0.3) offset Y -0.17
- Base: BoxMesh (0.55, 0.1, 0.4) offset Y -0.3
- Horn: SphereMesh (or rounded cone via CapsuleMesh) sticking out front

**fish_skeleton.tscn**
- Spine: CylinderMesh radius 0.01, height 0.25, horizontal, white `Color(0.95, 0.95, 0.9)`
- Ribs: 6× thin CylinderMesh radius 0.008, height 0.08, perpendicular to spine
- Skull: SphereMesh radius 0.04 at one end
- Tail: triangle via PrismMesh at other end

**fish.tscn** — see Fish template in Section 11.

**pie.tscn**
- Pie tin: CylinderMesh top 0.15, bottom 0.13, height 0.04, silver
- Filling: CylinderMesh top 0.14, bottom 0.14, height 0.03 on top, brown `Color(0.55, 0.35, 0.2)`

**cheese.tscn** (Jerry's favorite)
- Wedge: PrismMesh size (0.2, 0.15, 0.25), yellow `Color(1, 0.85, 0.2)`
- Holes: 3× SphereMesh radius 0.02 darker yellow `Color(0.9, 0.75, 0.15)` embedded

**rock.tscn**
- SphereMesh radius 0.3 with scale (1.2, 0.8, 1), random rotation
- Color gray `Color(0.5, 0.5, 0.5)` with roughness 0.95

**tree.tscn**
- Trunk: CylinderMesh top 0.15, bottom 0.2, height 1.5, brown `Color(0.45, 0.3, 0.2)`
- Canopy: SphereMesh radius 0.8 at Y=1.8, green `Color(0.3, 0.6, 0.25)`
- For variety, use 3× SphereMeshes at slight offsets to break perfect-sphere look

**bush.tscn**
- 3× SphereMeshes radii 0.3, 0.25, 0.28 clustered together, green `Color(0.35, 0.65, 0.3)`

**house_simple.tscn**
- Base: BoxMesh (2, 1.5, 2), color user choice (default cream)
- Roof: PrismMesh size (2.2, 0.8, 2.2), red `Color(0.75, 0.25, 0.25)`
- Door: BoxMesh (0.4, 0.9, 0.05) front, brown
- 2× Windows: BoxMesh (0.4, 0.4, 0.05) blue `Color(0.5, 0.8, 0.95)`

**ground_plane.tscn**
- PlaneMesh size 20×20, color varies (green for grass, sandy for desert, etc.)
- Attach StaticBody3D + CollisionShape3D with same size if physics needed

**sky_dome.tscn**
- Handled via Environment + sky material. See Section 13.

**cloud.tscn**
- 3–5 SphereMeshes clustered, white `Color(1, 1, 1)`, scale varied

**flower.tscn**
- Stem: CylinderMesh top 0.01, bottom 0.01, height 0.15, green
- 5× Petal: SphereMesh radius 0.04, flattened, any color, arranged radially at top
- Center: SphereMesh radius 0.025, yellow

**frying_pan.tscn**
- Pan: CylinderMesh top 0.2, bottom 0.18, height 0.04, dark gray metal
- Handle: BoxMesh (0.08, 0.04, 0.3) offset, dark brown

**mallet.tscn** (for cartoon violence)
- Handle: CylinderMesh radius 0.02, height 0.6, brown
- Head: BoxMesh (0.18, 0.12, 0.1), wooden brown `Color(0.55, 0.35, 0.2)` OR metal gray

**tnt_box.tscn**
- BoxMesh (0.3, 0.3, 0.3), red `Color(0.8, 0.15, 0.15)`
- "TNT" text as a child Label3D (3D text)

### 2D props

For 2D, each prop is one or two Sprite2D nodes. Since we don't have art, use placeholder generation (Section 26) or user-supplied art. Same list applies — carrot, banana peel, anvil, etc.

## 13. Backgrounds and environments library

### 3D environments

**meadow.tscn**
- WorldEnvironment with sky (blue top `Color(0.55, 0.75, 1)`, light horizon `Color(0.9, 0.95, 1)`)
- DirectionalLight3D as sun: rotation_degrees(-50, -30, 0), `Color(1, 0.95, 0.85)`, energy 1.2
- Ground: PlaneMesh 30×30, bright grass green `Color(0.4, 0.75, 0.3)`
- 5–8 trees scattered randomly at positions in a ring around the origin (use pattern in Section 16)
- 10–15 flowers scattered
- 2–3 rocks
- 3–5 clouds in sky at Y=8

**kitchen_interior.tscn** (3D)
- Ground: PlaneMesh 8×8, tiled floor `Color(0.9, 0.9, 0.85)`
- 4 walls: BoxMesh (8, 3, 0.2) around perimeter, light color
- Counter: BoxMesh (4, 0.9, 0.6) against one wall, white marble `Color(0.95, 0.95, 0.9)` low roughness
- Fridge: BoxMesh (0.8, 1.8, 0.7), white
- Stove: BoxMesh (0.8, 0.9, 0.6), dark gray
- Sink: CSG cutout or fake with BoxMesh, silver
- Cabinet doors: 4× BoxMesh (0.5, 0.6, 0.02) on counter, wood brown
- Ceiling light: OmniLight3D at (0, 2.8, 0)
- Ambient: warm interior `Color(1, 0.95, 0.85)`

**forest.tscn**
- Same as meadow but: 20+ trees densely packed, darker ground `Color(0.25, 0.5, 0.2)`
- Fog enabled, density 0.02, color dark green-blue
- Dimmer sun, `Color(0.7, 0.75, 0.6)`

**beach.tscn**
- Ground (sand): PlaneMesh 20×20, `Color(0.95, 0.85, 0.55)`
- Water: PlaneMesh 20×10 at Y=0.05, blue `Color(0.3, 0.65, 0.85)` slightly transparent
- Sky: bright blue with white clouds
- Palm trees: variant of tree.tscn with elongated leaves

**night_sky.tscn**
- Environment with dark sky `Color(0.05, 0.05, 0.15)`, stars as 30+ small emissive spheres
- DirectionalLight3D as moon: low energy 0.3, cool color `Color(0.7, 0.8, 1)`

**city_street.tscn**
- Ground: PlaneMesh with asphalt gray
- Sidewalk strips on both sides
- 4–5 buildings (BoxMesh, varied heights, varied colors)
- Street lights: CylinderMesh poles + emissive SphereMesh lights

### 2D backgrounds

**kitchen_2d.tscn**
- ColorRect full-screen for wall color
- Sprite2D or 9-slice NinePatchRect for counter
- Sprite2Ds for appliances (fridge, stove) at fixed positions
- Use placeholder rectangles (Section 26) if no art exists

**outdoor_2d.tscn**
- ColorRect gradient sky (or Sprite2D with gradient texture)
- ColorRect ground bottom 1/3, grass green
- Optional parallax layers (distant mountains, mid-ground trees)

## 14. Standard animation library

### Universal (every character)

| Name | Length | Loop | Description |
|------|--------|------|-------------|
| `idle` | 2.5s | yes | subtle breathing + sway |
| `walk` | 1.0s | yes | standard walk cycle |
| `run` | 0.5s | yes | faster stride |
| `jump` | 0.7s | no | anticipation → leap → land |
| `wave` | 1.5s | no | right arm raises + wiggles 3x |
| `surprised` | 0.5s | no | wide eyes, body jolts up, brief squash |
| `sad` | 3.0s | yes | head hangs, slow sway |
| `happy` | 2.0s | yes | body bounces, side-to-side sway |
| `fall` | 1.0s | no | arms flail, squash on landing |
| `hit` | 0.4s | no | sharp squash on impact |
| `talk` | 1.0s | yes | mouth animates, subtle body motion |
| `laugh` | 1.5s | yes | body bounces, head tilts back |
| `sneak` | 1.5s | yes | low posture, exaggerated steps |
| `think` | 2.0s | yes | one hand to chin, head slight tilt |
| `dance` | 2.0s | yes | side-to-side + arm raises |
| `sleep` | 4.0s | yes | slow breathing, occasional twitch |

### Species-specific

**Rabbit:**
- `hop` 0.8s loop (primary locomotion — NOT walk)
- `nibble` 0.3s loop (mouth + head tilt)
- `ear_twitch` 0.15s no-loop (additive on top of other animations)
- `dig` 1.0s loop (bent forward, arms alternate down)
- `sniff` 0.4s loop (nose + head twitches)
- `alert` 0.3s no-loop (ears up, body tense)

**Cat:**
- `stretch` 1.5s no-loop (forearms extend, back arches)
- `pounce` 1.0s no-loop (crouch → leap → extend claws)
- `purr` 2.0s loop (subtle body vibration)
- `groom` 2.5s loop (paw to face repeatedly)
- `hiss` 0.4s no-loop (arched back, fur up, mouth open)
- `tail_swish` 1.0s loop (additive)

**Mouse:**
- `scurry` 0.3s loop (very fast tiny steps)
- `squeak` 0.4s no-loop (mouth open + body jolt)
- `nibble` — same as rabbit
- `peek` 1.0s loop (head tilts side to side)

**Dog:**
- `wag` 0.5s loop (tail swishes, additive)
- `bark` 0.4s no-loop (mouth open + head jolt)
- `fetch` 1.5s no-loop (leap forward + mouth-grab pose)
- `shake` 0.8s no-loop (body wiggles side-to-side violently)

**Bird:**
- `fly` 0.3s loop (wings flap, additive Y position if moving)
- `peck` 0.4s loop (head jerks forward + down + back)
- `land` 0.6s no-loop (wings flare, legs extend)
- `chirp` 0.3s no-loop (beak opens + closes + body jolt)

**Fish:**
- `swim` 0.5s loop (tail waves, body S-curves)
- `flop` 1.0s no-loop (out-of-water thrashing)

**Dragon:**
- `fly_forward` 0.4s loop (wings flap)
- `breathe_fire` 1.0s no-loop (rear back, head forward, mouth open, particle spawn)
- `roar` 0.8s no-loop (body arches, mouth wide)

**Robot:**
- `power_up` 1.5s no-loop (eyes go from dark to emissive)
- `short_circuit` 1.0s no-loop (rapid twitches, sparks)
- `rigid_walk` 1.0s loop (stiff mechanical steps, no squash)

## 15. Expression system

### Mouth states

Pre-create each state as a separate Mesh3D resource (saved as .tres in `characters/[name]/expressions/`). For 2D, each is a separate sprite texture.

Standard states:
1. `closed` — flat line / closed lips
2. `smile` — upward curve / slight smile
3. `open` — circular / oval O-shape
4. `wide_open` — large O (shouting/surprised)
5. `frown` — downward curve
6. `smirk` — asymmetric smile
7. `teeth` — visible teeth grimace
8. `tongue` — tongue sticking out

### Eye states

1. `normal` — default
2. `wide` — scale (1.3, 1.3, 1.3) — surprise/fear
3. `squint` — scale (1, 0.4, 1) — suspicion/laughter
4. `x_eyes` — replace with X-shaped mesh (two crossed BoxMeshes)
5. `hearts` — replace with heart-shaped mesh (custom) — love reaction
6. `look_left` — pupil translates to (-0.03, 0, 0.04) on eye local space
7. `look_right` — pupil translates to (+0.03, 0, 0.04)
8. `look_up` — pupil to (0, 0.03, 0.04)
9. `look_down` — pupil to (0, -0.03, 0.04)
10. `closed` — scale Y to 0.1 (nearly flat) OR replace with closed-lid mesh

### Animating expressions

Either:
- **Swap meshes** in a VALUE track targeting `Mouth:mesh` or `Pupil:position`
- **Scale existing mesh** for transient effects (quick wide → normal)
- **Blend between meshes** using morph targets (advanced; only if user brings a real rigged model)

## 16. Scene orchestration and timing

### The scene-level AnimationPlayer pattern

Every episode `.tscn` has a root-level `AnimationPlayer` named `SceneTimeline`. This AnimationPlayer orchestrates the whole episode. Character-level AnimationPlayers (on each character) handle individual character animations.

The timeline uses CALL METHOD tracks to trigger character animations:

```
SceneTimeline (AnimationPlayer, length = 15s)
└── Animation "episode"
    ├── Track: Rabbit:position (VALUE, animates root position)
    ├── Track: Rabbit/AnimationPlayer (METHOD, calls play("hop") at t=1.5, play("idle") at t=4.0)
    ├── Track: Camera3D:position (VALUE, dolly shot)
    ├── Track: Camera3D:rotation (VALUE, pan)
    └── Track: Music (METHOD, calls play() on AudioStreamPlayer at t=0)
```

### Method track format

To trigger `AnimationPlayer.play("hop")` at t=1.5s:

```gdscript
var track := anim.add_track(Animation.TYPE_METHOD)
anim.track_set_path(track, NodePath("Rabbit/AnimationPlayer"))
anim.track_insert_key(track, 1.5, {
    "method": "play",
    "args": ["hop"]
})
```

### Coordinating multiple characters

When Whiskers chases Jerry:

1. Place both characters in the scene at starting positions
2. On SceneTimeline:
   - Value track `Jerry:position:x` — Jerry moves right from 0 to 10 over 5 sec
   - Value track `Whiskers:position:x` — Whiskers moves from -2 to 8 over 5 sec (lagging)
   - Method track `Jerry/AnimationPlayer.play("scurry")` at t=0
   - Method track `Whiskers/AnimationPlayer.play("run")` at t=0
3. At t=5, Whiskers slips:
   - Method track calls `play("fall")` on Whiskers
   - Value track rotates Whiskers 360° over 0.5s
4. At t=6, reactions:
   - Jerry turns around: method track `play("laugh")`
   - Camera zooms in: value track on camera position

### Randomization for environment variety

When placing 10 trees, don't put them in a grid. Pseudo-randomize positions:

```gdscript
# Use a deterministic random so scenes are reproducible
var rng := RandomNumberGenerator.new()
rng.seed = 42  # or pass seed as a parameter

for i in range(10):
    var tree = load("res://props/3d/tree.tscn").instantiate()
    var angle = rng.randf_range(0, TAU)
    var radius = rng.randf_range(3, 10)
    tree.position = Vector3(cos(angle) * radius, 0, sin(angle) * radius)
    tree.rotation.y = rng.randf_range(0, TAU)
    tree.scale = Vector3.ONE * rng.randf_range(0.8, 1.3)
    parent.add_child(tree)
    tree.owner = root
```

## 17. Camera and cinematography

### Camera types

- **Static** — single position, single target. Best for classic cartoon look.
- **Dolly** — position animates smoothly (tween via value track). Creates motion.
- **Pan** — rotation animates. Follows action sideways.
- **Zoom** — change `Camera3D.fov` (60 normal, 35 zoomed in, 90 wide angle).
- **Orbit** — circle around a point. Cinematic reveal.
- **Shake** — add small random offsets on impact. `AddCameraShake` helper.

### Standard camera positions for a 3D character scene

- **Establishing shot:** (0, 4, 10), looking at (0, 1, 0), FOV 60. Shows the whole scene.
- **Medium shot:** (0, 2, 4), looking at (0, 1, 0), FOV 50. Upper body focus.
- **Close-up on face:** (0, 1.2, 1.2), looking at (0, 1.2, 0), FOV 40. Emotion shot.
- **Low angle (heroic):** (0, 0.3, 3), looking at (0, 1.2, 0), FOV 55.
- **High angle (helpless):** (0, 4, 2), looking at (0, 0.5, 0), FOV 55.
- **Over-the-shoulder:** behind character A looking at character B.

### Cuts vs smooth transitions

- **Cut** — instant switch. Use two separate cameras, toggle `current` via method track.
- **Smooth** — animate the camera's position+rotation over time.

For cuts between cameras, place multiple `Camera3D` nodes in the scene, each with `current = false`. Use method track calls on each camera's `make_current()` to switch.

### Camera shake recipe

Add a `Node3D` as parent of the camera. Animate the Node3D's position with rapid small random offsets for 0.2 sec. Camera inherits the shake.

Typical shake values: `±0.05` on all axes, 30 keyframes over 0.3 sec.

## 18. Audio and sound design

### Audio buses

Standard 4-bus setup:
1. **Master** — root bus
2. **SFX** — sound effects (footsteps, impacts, whooshes)
3. **Music** — background tracks
4. **Voice** — dialogue

Create via `AudioServer.add_bus()` or `set_project_setting()`.

### Audio node types

- `AudioStreamPlayer` — non-positional (music, UI sounds)
- `AudioStreamPlayer2D` — positional in 2D scenes
- `AudioStreamPlayer3D` — positional in 3D scenes (distance-attenuated, reverb, doppler)

### Standard cartoon SFX

The user should populate `audio/sfx/` with .ogg files. Recommended library:
- `boing.ogg` — bouncy spring
- `thud.ogg` — heavy impact
- `slap.ogg` — face slap
- `whoosh.ogg` — fast motion
- `splat.ogg` — liquid impact
- `honk.ogg` — comedy horn
- `pop.ogg` — small pop
- `zoom.ogg` — comedic zoom past camera
- `pluck.ogg` — tension/suspense
- `crash.ogg` — major impact
- `footstep_grass.ogg` — soft step
- `footstep_wood.ogg` — wooden step
- `ears_perk.ogg` — spring noise for alert
- `bite.ogg` — crunch
- `sneeze.ogg`
- `laugh_track.ogg` — canned laughter

If the user doesn't have these, they can find free ones on freesound.org or pixabay audio. Suggest this when they need SFX but have none.

### Music

Free cartoon-style music can be found on:
- YouTube Audio Library
- Free Music Archive
- OpenGameArt.org
- Pixabay Music

Place .ogg files in `audio/music/`.

### Syncing audio to animation

Use METHOD tracks on the SceneTimeline AnimationPlayer:

```gdscript
# At t=2.3 (impact moment), play thud.ogg
anim.track_insert_key(sfx_track, 2.3, {
    "method": "play",
    "args": []
})
```

Or for more control, use a helper autoload that plays named SFX:

```gdscript
# autoload/SfxPlayer.gd
extends Node

var players: Dictionary = {}

func play(sfx_name: String, volume_db: float = 0.0) -> void:
    if not players.has(sfx_name):
        var p := AudioStreamPlayer.new()
        p.stream = load("res://audio/sfx/%s.ogg" % sfx_name)
        p.bus = "SFX"
        add_child(p)
        players[sfx_name] = p
    var player: AudioStreamPlayer = players[sfx_name]
    player.volume_db = volume_db
    player.play()
```

Then in scene timelines, method track: `SfxPlayer.play("thud")`.

## 19. Particle effects

Every project should have these reusable particle scenes in `particles/`:

### dust_cloud.tscn

- Root: GPUParticles3D (or GPUParticles2D for 2D)
- `amount` = 20
- `lifetime` = 0.6
- `one_shot` = true (plays once when triggered)
- `emitting` = false (set to true to trigger)
- ProcessMaterial (ParticleProcessMaterial):
  - `initial_velocity_min` = 1.0
  - `initial_velocity_max` = 2.5
  - `direction` = Vector3(0, 0.5, 0)
  - `spread` = 45
  - `gravity` = Vector3(0, -2, 0)
  - `scale_min` = 0.2, `scale_max` = 0.5
  - `color` = `Color(0.85, 0.8, 0.7, 0.8)` (dusty beige, semi-transparent)

### impact_stars.tscn

- GPUParticles3D, `amount` 8, `lifetime` 0.4, `one_shot` true
- Mesh = small star-shaped BoxMesh or custom
- Velocity radial outward, no gravity
- Color yellow, fades over lifetime

### sparkle.tscn

- GPUParticles3D, `amount` 15, `lifetime` 1.0
- Tiny emissive spheres
- Random velocities, slight upward bias

### smoke_puff.tscn

- GPUParticles3D, `amount` 10, `lifetime` 1.5, `one_shot` true
- Gray color, large scale, upward drift
- Used for explosions, comical disappearances

### motion_lines.tscn (2D)

- GPUParticles2D along the character's back
- Simple white streaks that fade
- Used when character runs fast

### Triggering particles

Place the particle scene as a child of the character or at a location. Trigger via method track:

```
Method track on SceneTimeline:
  Path: Character/DustCloud
  Method: "restart"
  Time: 2.5
```

Or:
```
Path: Character/DustCloud
Property: "emitting"  (via VALUE track)
  Time 2.5: true
  Time 2.6: false
```

## 20. Physics and cartoon physics

### Physics body types

- `StaticBody3D`/`StaticBody2D` — immovable (ground, walls, obstacles)
- `RigidBody3D`/`RigidBody2D` — physics-driven (falling anvil, bouncing ball, thrown pie)
- `CharacterBody3D`/`CharacterBody2D` — user/AI-driven (characters when gameplay is involved)
- `Area3D`/`Area2D` — triggers (detection zones)

### For ANIMATION scenes (not gameplay)

**Important:** most cartoon scenes do NOT use physics during playback. You animate transforms directly via AnimationPlayer. Physics is for:
- Pre-simulating a fall and baking to keyframes
- Real-time scenes where the user wants interactive elements
- Rigid bouncy objects (balls, dice) where physics looks better than hand-animation

For 99% of our cartoon scenes, ignore physics and use keyframe animation.

### When to use physics

**Falling anvil on character's head:**
1. Give anvil a RigidBody3D with mass 50
2. Give character's head a kinematic trigger
3. Release anvil at t=X (animate `freeze` property false)
4. Collision triggers the "hit" animation via signal

This is advanced and usually overkill. Simpler approach: animate the anvil's Y position directly, trigger the "hit" animation at collision moment, play impact SFX.

### Cartoon physics (fake physics for style)

For classic cartoon falling:
1. Character suspends mid-air for 0.5 sec (realization moment)
2. Then drops fast (0.2 sec to fall 5 units)
3. Lands with big squash (scale Y 0.5, X/Z 1.5)
4. Bounces back up a little (peak 40% of fall height)
5. Settles

This is pure keyframe animation. No physics engine.

### Cartoon jump recipe

Frame timing for a 0.8s jump:
- 0.00 — standing
- 0.10 — deep squash (anticipation), scale (1.3, 0.6, 1.3)
- 0.15 — explosive launch, scale (0.7, 1.4, 0.7), Y velocity pushed up
- 0.35 — peak, scale (0.85, 1.2, 0.85)
- 0.55 — landing impact, scale (1.35, 0.65, 1.35)
- 0.65 — small bounce, scale (0.95, 1.05, 0.95)
- 0.80 — settled, scale (1, 1, 1)

## 21. Text, dialogue, and title cards

### Title cards

Use a `CanvasLayer` or a separate 2D scene overlaid via SubViewport in 3D.

**episode_title.tscn:**
- CanvasLayer
- ColorRect full-screen, black, alpha 1
- Label "EPISODE 1: The Great Chase" centered, font size 64, white
- Animated: fade in over 0.5s, hold 2s, fade out 0.5s

### Speech bubbles (2D)

**speech_bubble.tscn:**
- Node2D root
- Panel (NinePatchRect or ColorRect with rounded corners via Theme)
- Label inside with text
- Tail polygon pointing down

Use Label's `text` property to set dialogue. Animate:
- Pop-in: scale 0 → 1.1 → 1 over 0.3s
- Hold for reading duration
- Pop-out: scale 1 → 0 over 0.2s

Reading duration: ~0.05s per character + 0.5s base. "Hello!" (6 chars) = 0.8s hold.

### Subtitles / lower-third

For dialogue without bubbles, use a bottom-screen Label:
- CanvasLayer
- Margin bottom 80px
- Background ColorRect with dark tint, alpha 0.7
- White text centered, font size 28

### 3D world text

Use `Label3D` for text floating in 3D space (e.g., "TNT" on a crate, "BEWARE" sign).
- `billboard` = `BaseMaterial3D.BILLBOARD_ENABLED` to always face camera
- `no_depth_test` = true if it should render on top
- `pixel_size` = 0.01 default (too big usually)

### Fonts

Use `res://fonts/` folder. Default to a cartoon font like:
- "Bangers" (free on Google Fonts)
- "Luckiest Guy"
- "Fredoka One"

User downloads TTF, drops in `fonts/`, we reference `load("res://fonts/Bangers-Regular.ttf")`.

## 22. Scene transitions

Place transition scenes in `transitions/`.

### fade_black.tscn

- CanvasLayer
- ColorRect full-screen, black, `modulate.a` = 0
- AnimationPlayer with "fade_in" (alpha 0 → 1 over 0.5s) and "fade_out" (1 → 0 over 0.5s)

### iris_close.tscn (classic Looney Tunes)

- CanvasLayer
- Shader-based circular mask that shrinks from full screen to a point
- Alternative: animate a black circle's hole-radius

### wipe_right.tscn

- CanvasLayer
- ColorRect starts at x = -screen_width, animates to x = 0 over 0.4s

### cross_fade

For transitions BETWEEN scenes (not within a scene), export both scenes as images, blend between them in a compositing pass. Simpler: load scene B, fade A out while B fades in.

### How to use transitions in a scene

1. Instance the transition scene as a child of the SceneTimeline's root
2. Method track calls `play("fade_in")` on the transition's AnimationPlayer at t=0
3. Method track calls `play("fade_out")` on it at t=end

## 23. Sprite sheets and AnimatedSprite2D

For 2D characters with frame-based animation (as opposed to tweened transforms), use `AnimatedSprite2D`:

### Setup

1. Create a `SpriteFrames` resource (.tres)
2. Add animations by name (e.g., "idle", "walk", "jump")
3. For each animation, add frames in order
4. Each frame is a texture (individual PNG or a region from a sprite sheet)
5. `AnimatedSprite2D.sprite_frames` = that resource
6. `AnimatedSprite2D.animation` = "walk" to play it

### When to use AnimatedSprite2D vs rigged Sprite2D

- **AnimatedSprite2D:** classic frame-by-frame animation. Gives full artistic control per frame. Best if the user has hand-drawn art.
- **Rigged (Section 9):** parts move independently via transforms. Best for programmatic animation we generate.

You can MIX both: use AnimatedSprite2D for the face (frame-by-frame expressions) inside a rigged body.

### Sprite sheet import

If user provides a sprite sheet PNG (one image with multiple frames in a grid):

1. Import the PNG
2. Use `AtlasTexture` — one per frame, with region rects
3. Or use Godot's built-in sprite sheet slicing: set `Sprite2D.region_enabled = true`, `hframes`/`vframes`

## 24. Lighting recipes

### Default 3D cartoon lighting

- **Key light (sun):** DirectionalLight3D, rotation_degrees(-45, -30, 0), color `(1, 0.95, 0.85)`, energy 1.2, shadow_enabled true
- **Fill light:** DirectionalLight3D, rotation_degrees(45, 150, 0), color `(0.7, 0.8, 1)` cool, energy 0.4, no shadows
- **Ambient:** via Environment, energy 0.3, source SKY

### Warm sunset

- Key light rotation_degrees(-15, -80, 0), color `(1, 0.6, 0.35)`, energy 1.5
- Sky top `Color(0.7, 0.3, 0.5)`, horizon `Color(1, 0.55, 0.3)`
- Ambient `Color(0.8, 0.5, 0.35)` energy 0.4

### Night

- Key light (moon): rotation_degrees(-70, 0, 0), color `(0.7, 0.8, 1)`, energy 0.3
- Sky dark blue-black
- Ambient `Color(0.2, 0.25, 0.4)` energy 0.2
- Add OmniLight3Ds for any practical lights (lamps, windows)

### Dramatic (single spot)

- SpotLight3D from above, tight cone (angle 25°), color `(1, 0.95, 0.8)`, energy 3
- No ambient
- Background pitch black

### Flat cartoon (no shadows)

- Set all lights to `shadow_enabled = false`
- High ambient energy 0.8
- Works for Saturday-morning cartoon look

## 25. Asset import workflows

### .glb / .gltf 3D models

User drops .glb into `characters/3d/[name]/` or `props/3d/`.

Claude Code workflow:
1. `EditorInterface.get_resource_filesystem().scan()` to see the new file
2. Use `import_gltf` to instance it:
   ```gdscript
   var gltf_doc := GLTFDocument.new()
   var gltf_state := GLTFState.new()
   gltf_doc.append_from_file("res://path/model.glb", gltf_state)
   var model_node := gltf_doc.generate_scene(gltf_state)
   scene_root.add_child(model_node)
   model_node.owner = scene_root
   ```
3. If it has a Skeleton3D, Claude Code can use skeleton commands to pose bones
4. If it has animations, they're stored in an AnimationPlayer inside the imported node

### Texture/image files

Drop .png, .jpg, .webp into any folder. Godot imports them automatically.

Use: `var tex := load("res://path/image.png") as Texture2D`.

### Audio files

.ogg preferred (smaller, Godot-native). .mp3 and .wav also work.

### Font files

.ttf, .otf in `fonts/` folder. Load via `load("res://fonts/x.ttf") as FontFile`.

### Where to find free assets

Suggest these when user needs art:
- **2D art:** Kenney.nl (free game assets, cartoony), OpenGameArt.org, itch.io free assets
- **3D models:** Poly Haven (free CC0), Sketchfab (filter "free, downloadable"), Quaternius.com (low-poly)
- **Sounds:** Freesound.org, Pixabay Audio, YouTube Audio Library
- **Music:** Free Music Archive, Pixabay Music, Incompetech.com (Kevin MacLeod)
- **Fonts:** Google Fonts (Bangers, Luckiest Guy, Fredoka)

## 26. Placeholder art generation

When the user wants 2D content but has no art, generate placeholders procedurally.

### Colored rectangle placeholders

For a 2D character body part:
```gdscript
var sprite := Sprite2D.new()
var img := Image.create(80, 80, false, Image.FORMAT_RGBA8)
img.fill(Color(1, 0.5, 0.3))  # orange body part
var tex := ImageTexture.create_from_image(img)
sprite.texture = tex
```

### Gradient placeholders

```gdscript
var img := Image.create(100, 100, false, Image.FORMAT_RGBA8)
for y in range(100):
    for x in range(100):
        var t = float(y) / 100.0
        img.set_pixel(x, y, Color(1 - t, 0.5, t))
```

### Circle / ellipse placeholders

```gdscript
var img := Image.create(100, 100, false, Image.FORMAT_RGBA8)
img.fill(Color(0, 0, 0, 0))  # transparent
for y in range(100):
    for x in range(100):
        var dx = x - 50
        var dy = y - 50
        if dx*dx + dy*dy <= 2500:
            img.set_pixel(x, y, Color(1, 0.6, 0.3))
```

### Tell the user about placeholders

When you use placeholders, explicitly tell the user:
> "I used colored rectangles/ellipses as placeholder art. When you have real sprite images, put them in `characters/whiskers/parts/` and tell me to swap them in."

## 27. Export to video (MP4)

Godot 4 has built-in Movie Maker mode. This renders a scene to a sequence of images or directly to a video file.

### Setup (one-time)

1. Install `ffmpeg` on the user's system (required for MP4)
   - Windows: download from ffmpeg.org, add to PATH
   - Mac: `brew install ffmpeg`
   - Linux: `sudo apt install ffmpeg`

2. In Godot Project Settings:
   - Editor > Movie Writer > MJPEG Quality = 0.75
   - Editor > Movie Writer > Mix Rate = 48000
   - Editor > Movie Writer > Speaker Mode = Stereo

### Rendering a scene

Add a tool command `render_scene_to_mp4`:

```gdscript
# In export_commands.gd
func render_scene_to_mp4(scene_path: String, output_path: String, fps: int = 60) -> Dictionary:
    var args := [
        "--path", ProjectSettings.globalize_path("res://"),
        "--write-movie", output_path,
        "--fixed-fps", str(fps),
        scene_path
    ]
    var godot_exe := OS.get_executable_path()
    var output := []
    var exit_code := OS.execute(godot_exe, args, output, true)
    if exit_code != 0:
        return {"error": "Render failed. Output: %s" % output}
    return {"result": {"output_path": output_path, "fps": fps}}
```

This spawns a new Godot process in movie-writer mode. The scene's length (total AnimationPlayer time) determines how long the video is.

### Setting scene duration

The scene must have a root AnimationPlayer (SceneTimeline). When Movie Writer starts, it plays until the animation finishes, then exits.

### Post-processing

If Movie Writer outputs .avi, convert to .mp4:
```
ffmpeg -i output.avi -c:v libx264 -crf 18 -preset slow -c:a aac output.mp4
```

### YouTube-ready settings

- Resolution: 1920×1080 (set Project Settings > Display > Window > Size = 1920×1080)
- Frame rate: 60 (smooth) or 30 (standard)
- Codec: H.264 (`libx264`)
- Audio: AAC 192kbps

## 28. Troubleshooting and common errors

### Plugin won't load

**Symptom:** enable plugin in Project Settings, nothing happens, or error.

**Check:**
1. `plugin.cfg` syntax correct?
2. Script path in `plugin.cfg` matches file location?
3. Script has `@tool` at top?
4. Script extends `EditorPlugin`?
5. Reload Godot — `Project > Reload Current Project`
6. Check Output panel for errors

### WebSocket won't connect

**Symptom:** Claude Code calls a tool, gets "connection refused" or timeout.

**Check:**
1. Godot editor is open?
2. Plugin enabled?
3. Port 6500 not used by something else? (check with `netstat -an | grep 6500`)
4. Firewall blocking localhost? (rare but possible)
5. Plugin's WebSocket server actually started? (look for "[MCP] WebSocket listening on 6500" in Output)

Fix: restart both Godot and Claude Code. Restart Godot first, then Claude Code reconnects.

### Scene saved but appears empty

**Symptom:** Claude Code creates nodes, saves scene, but scene is empty when reopened.

**Cause:** forgot to set `node.owner = root` on each added node.

**Fix:** ensure every `add_child()` is followed by `new_node.owner = root_of_scene`.

### Animation doesn't play

**Symptom:** AnimationPlayer has the animation but nothing moves.

**Check:**
1. Track path correct? Must match node path relative to AnimationPlayer (or relative to its parent if `root_node` is set).
2. Keyframes actually inserted? Look at timeline in Godot.
3. Animation loop_mode set correctly?
4. Playing the right animation name?

### Mesh invisible in editor

**Symptom:** added MeshInstance3D but can't see it.

**Check:**
1. Mesh resource actually assigned?
2. Scale not zero?
3. Not behind camera?
4. Material not fully transparent?
5. Position not at (0, -100, 0) or off-screen?

### Property parse error

**Symptom:** `update_property` fails with "invalid value".

**Cause:** string format doesn't match expected type.

**Fix:** check Section 7's property value formats. Use `str_to_var()` first, regex fallback.

### "Can't instantiate PackedScene"

**Symptom:** trying to `load(".tscn").instantiate()` fails.

**Check:**
1. Path starts with `res://`?
2. File actually exists?
3. Scene doesn't have broken dependencies? (Open in editor, check for errors)

### Tool call returns empty

**Symptom:** Claude Code calls tool, gets no error, but nothing happens in Godot.

**Check:**
1. Look at Godot Output panel — any `[MCP]` logs?
2. Look at Claude Code terminal — any `[mcp]` logs?
3. Is the Godot editor actually open? (plugin only works with editor running)
4. Did you save the scene after changes?

## 29. How to talk to the user

- Plain English. Short sentences.
- Confirm done with "Done — here's what I did" + one paragraph + bullet details
- For failures: "That didn't work. Here's what happened: [X]. I'll try [Y] next."
- At session end: brief summary of progress
- When waiting on user action: numbered steps, not prose
- User types casually on mobile — interpret charitably, don't nitpick typos
- No emojis unless user uses them
- Don't start with "absolutely" / "certainly" / "great question"
- Don't over-apologize. If something broke, fix it, don't grovel.

## 30. Worked examples

### Example A: User says "Make me a 3D rabbit character"

1. Follow Section 11 rabbit dimensions exactly
2. Create `characters/3d/rabbit/rabbit.tscn`
3. Build hierarchy with correct positions, meshes, materials
4. Add AnimationPlayer
5. Build these animations from Section 14 rabbit-specific list:
   - `idle` — 2.5s loop, breathing + ear sway
   - `hop` — 0.8s loop, full squash/stretch cycle
   - `run` — 0.4s loop, faster hop
   - `happy_dance` — 2.0s loop, arms + body bounce
   - `sniff` — 0.4s loop, nose + head twitch
   - `alert` — 0.3s no-loop, ears up
6. Save scene
7. Tell user: "Done — rabbit is at `res://characters/3d/rabbit/rabbit.tscn` with 6 animations. Open the scene, select AnimationPlayer, play any animation to preview."

### Example B: User says "Make a 10-second episode where the rabbit hops to a carrot, eats it happily, burps, then hops away"

Break it down:
- 0.0–2.0s: rabbit idle, camera establishing shot
- 2.0–5.0s: rabbit hops 3 times toward carrot (3x `hop` animation, position lerps)
- 5.0–5.5s: rabbit arrives at carrot
- 5.5–7.0s: rabbit plays `happy_dance` while carrot shrinks (eating)
- 7.0–7.3s: burp — `surprised` animation + burp SFX + body puff particles
- 7.3–10.0s: rabbit hops away off screen

Implementation:
1. Create `scenes/episode_rabbit_carrot.tscn` (Node3D root)
2. Add meadow environment (Section 13)
3. Instance rabbit at (−3, 0, 0), carrot at (3, 0.1, 0)
4. Instance camera at (0, 3, 8), looking at origin
5. Add SceneTimeline AnimationPlayer at root, length 10s
6. VALUE track: `Rabbit:position:x` — keyframes (0, −3), (2, −3), (5, 2.7), (7.3, 2.7), (10, 8)
7. METHOD tracks on `Rabbit/AnimationPlayer`:
   - t=0: play("idle")
   - t=2.0: play("hop")
   - t=2.8: play("hop")
   - t=3.6: play("hop")
   - t=5.0: play("idle")
   - t=5.5: play("happy_dance")
   - t=7.0: play("surprised")
   - t=7.3: play("hop")
8. VALUE track: `Carrot:scale` — (5.5, Vector3(1,1,1)), (7.0, Vector3(0,0,0))
9. METHOD track to trigger burp particles at 7.0
10. METHOD track to play crunch SFX at 5.5, 5.8, 6.1, 6.4, 6.7
11. METHOD track to play burp SFX at 7.0
12. Add bg music track
13. Save
14. Tell user: "Done — episode at `res://scenes/episode_rabbit_carrot.tscn`. Hit Play in Godot to watch. To render as MP4, say 'render this to video'."

### Example C: User says "Render this episode as MP4"

1. Use `render_scene_to_mp4` with the current scene path
2. Output to `renders/episode_rabbit_carrot.mp4`
3. Tell user: "Rendering... this runs Godot in movie-writer mode. Usually takes 1–3 minutes for a 10-second clip. File will appear at `renders/episode_rabbit_carrot.mp4` when done."

## 31. Reference — Godot 2D API

```gdscript
# Sprite2D with texture
var sprite := Sprite2D.new()
sprite.texture = load("res://path/image.png")
sprite.position = Vector2(100, 200)
sprite.rotation = deg_to_rad(15)
sprite.scale = Vector2(1.2, 1.2)
sprite.offset = Vector2(0, 30)  # pivot point offset
sprite.z_index = 1
parent.add_child(sprite)
sprite.owner = root

# ColorRect (solid color rectangle)
var rect := ColorRect.new()
rect.color = Color(1, 0.3, 0.3)
rect.size = Vector2(200, 100)
rect.position = Vector2(0, 0)

# Label
var label := Label.new()
label.text = "Hello"
label.add_theme_font_size_override("font_size", 32)
label.add_theme_color_override("font_color", Color.WHITE)

# AnimatedSprite2D
var anim_sprite := AnimatedSprite2D.new()
var frames := SpriteFrames.new()
frames.add_animation("walk")
frames.add_frame("walk", load("res://walk1.png"))
frames.add_frame("walk", load("res://walk2.png"))
anim_sprite.sprite_frames = frames
anim_sprite.play("walk")
```

## 32. Reference — Godot 3D API

```gdscript
# MeshInstance3D with primitive mesh
var mesh_inst := MeshInstance3D.new()
mesh_inst.name = "HeadMesh"
var sphere := SphereMesh.new()
sphere.radius = 0.35
sphere.height = 0.7
mesh_inst.mesh = sphere
mesh_inst.position = Vector3(0, 0.1, 0)
mesh_inst.scale = Vector3(1, 1.1, 1)
parent.add_child(mesh_inst)
mesh_inst.owner = root

# StandardMaterial3D for cartoon look
var mat := StandardMaterial3D.new()
mat.albedo_color = Color(0.95, 0.92, 0.85)
mat.roughness = 0.8
mat.metallic = 0.0
mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
# For glowing emissive:
# mat.emission_enabled = true
# mat.emission = Color(0.2, 0.9, 1.0)
# mat.emission_energy_multiplier = 1.5
mesh_inst.set_surface_override_material(0, mat)

# DirectionalLight3D
var sun := DirectionalLight3D.new()
sun.rotation_degrees = Vector3(-45, -30, 0)
sun.light_color = Color(1, 0.95, 0.85)
sun.light_energy = 1.2
sun.shadow_enabled = true
parent.add_child(sun)
sun.owner = root

# Camera3D
var cam := Camera3D.new()
cam.position = Vector3(0, 3, 8)
cam.look_at(Vector3(0, 1, 0), Vector3.UP)
cam.fov = 60
cam.current = true
parent.add_child(cam)
cam.owner = root

# WorldEnvironment with sky
var env_node := WorldEnvironment.new()
var env := Environment.new()
env.background_mode = Environment.BG_SKY
var sky := Sky.new()
var sky_mat := ProceduralSkyMaterial.new()
sky_mat.sky_top_color = Color(0.55, 0.75, 1)
sky_mat.sky_horizon_color = Color(0.9, 0.95, 1)
sky_mat.ground_bottom_color = Color(0.25, 0.4, 0.2)
sky.sky_material = sky_mat
env.sky = sky
env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
env.ambient_light_energy = 0.3
env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
env_node.environment = env
parent.add_child(env_node)
env_node.owner = root

# Importing .glb
var gltf_doc := GLTFDocument.new()
var gltf_state := GLTFState.new()
if gltf_doc.append_from_file("res://model.glb", gltf_state) == OK:
    var imported := gltf_doc.generate_scene(gltf_state)
    parent.add_child(imported)
    imported.owner = root

# Skeleton3D
var skel := Skeleton3D.new()
parent.add_child(skel)
skel.owner = root
var bone_idx := skel.add_bone("spine")
skel.set_bone_parent(bone_idx, -1)  # -1 = no parent (root bone)
skel.set_bone_rest(bone_idx, Transform3D(Basis(), Vector3(0, 0.5, 0)))

# Label3D (3D text)
var text3d := Label3D.new()
text3d.text = "TNT"
text3d.font_size = 64
text3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
text3d.no_depth_test = false
parent.add_child(text3d)
text3d.owner = root
```

## 33. Reference — Animation API

```gdscript
# Create animation (GODOT 4 CORRECT WAY)
var player := AnimationPlayer.new()
parent.add_child(player)
player.owner = root

# Must create a library first, then add animations to it
var library := AnimationLibrary.new()
player.add_animation_library("", library)  # "" is the default library name

var anim := Animation.new()
anim.length = 2.5
anim.loop_mode = Animation.LOOP_LINEAR
# Other loop modes: LOOP_NONE (0), LOOP_LINEAR (1), LOOP_PINGPONG (2)

# Add a value track (animates a property)
var track_idx := anim.add_track(Animation.TYPE_VALUE)
anim.track_set_path(track_idx, NodePath("Head:rotation:x"))

# Insert keyframes (time, value)
anim.track_insert_key(track_idx, 0.0, 0.0)
anim.track_insert_key(track_idx, 1.25, deg_to_rad(3))
anim.track_insert_key(track_idx, 2.5, 0.0)

# Optional: set interpolation mode per track
anim.track_set_interpolation_type(track_idx, Animation.INTERPOLATION_LINEAR)
# Other: INTERPOLATION_NEAREST, INTERPOLATION_CUBIC

# Add the animation to the library
library.add_animation("idle", anim)

# Now the animation is playable:
player.play("idle")

# Method track (calls functions at specific times)
var method_track := anim.add_track(Animation.TYPE_METHOD)
anim.track_set_path(method_track, NodePath("."))  # on this node
anim.track_insert_key(method_track, 1.0, {
    "method": "queue_free",
    "args": []
})
```

## 34. Reference — Audio API

```gdscript
# Create audio bus
AudioServer.add_bus()
var bus_idx := AudioServer.get_bus_count() - 1
AudioServer.set_bus_name(bus_idx, "SFX")
AudioServer.set_bus_send(bus_idx, "Master")

# Load and play a sound
var player := AudioStreamPlayer.new()
player.stream = load("res://audio/sfx/thud.ogg")
player.bus = "SFX"
player.volume_db = 0.0  # 0 = full volume; -6 = half; -80 = silent
parent.add_child(player)
player.owner = root
player.play()

# 3D positional sound
var player_3d := AudioStreamPlayer3D.new()
player_3d.stream = load("res://audio/sfx/footstep.ogg")
player_3d.position = Vector3(0, 0, 0)
player_3d.max_distance = 20
player_3d.unit_size = 1
parent.add_child(player_3d)
player_3d.owner = root

# Loop music
var music := AudioStreamPlayer.new()
var music_stream: AudioStreamOggVorbis = load("res://audio/music/bg.ogg")
music_stream.loop = true
music.stream = music_stream
music.bus = "Music"
parent.add_child(music)
music.owner = root
music.play()
```

## 35. Reference — Particle API

```gdscript
# GPUParticles3D
var particles := GPUParticles3D.new()
particles.amount = 20
particles.lifetime = 0.6
particles.one_shot = true
particles.emitting = false  # trigger later with .restart() or set to true

# Mesh for each particle (a tiny sphere)
var particle_mesh := SphereMesh.new()
particle_mesh.radius = 0.05
particle_mesh.height = 0.1
particles.draw_pass_1 = particle_mesh

# Process material controls movement/appearance
var proc_mat := ParticleProcessMaterial.new()
proc_mat.direction = Vector3(0, 1, 0)
proc_mat.initial_velocity_min = 1.0
proc_mat.initial_velocity_max = 2.5
proc_mat.gravity = Vector3(0, -2, 0)
proc_mat.spread = 45.0
proc_mat.scale_min = 0.3
proc_mat.scale_max = 0.7
proc_mat.color = Color(0.85, 0.8, 0.7, 0.8)
particles.process_material = proc_mat

# Material for the particle mesh (so it renders)
var mat := StandardMaterial3D.new()
mat.albedo_color = Color(0.85, 0.8, 0.7)
mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
particle_mesh.material = mat

parent.add_child(particles)
particles.owner = root

# Trigger
particles.restart()
# or: particles.emitting = true (for continuous)
```

## 36. Reference — Physics API

```gdscript
# StaticBody3D (immovable, e.g., ground)
var ground := StaticBody3D.new()
var ground_col := CollisionShape3D.new()
var box := BoxShape3D.new()
box.size = Vector3(20, 0.5, 20)
ground_col.shape = box
ground.add_child(ground_col)
parent.add_child(ground)
ground.owner = root
ground_col.owner = root

# RigidBody3D (physics-driven)
var ball := RigidBody3D.new()
ball.mass = 1.0
ball.gravity_scale = 1.0
var ball_col := CollisionShape3D.new()
var sphere := SphereShape3D.new()
sphere.radius = 0.3
ball_col.shape = sphere
ball.add_child(ball_col)
# Add a mesh so we can see it
var mesh_inst := MeshInstance3D.new()
var sphere_mesh := SphereMesh.new()
sphere_mesh.radius = 0.3
mesh_inst.mesh = sphere_mesh
ball.add_child(mesh_inst)
parent.add_child(ball)
ball.owner = root
# all children owner = root too

# Apply impulse (one-time force)
ball.apply_central_impulse(Vector3(5, 10, 0))

# Freeze (disable physics temporarily)
ball.freeze = true
ball.freeze = false  # re-enable
```

## 37. Things NOT to do

- **Don't** install npm packages globally (`-g`)
- **Don't** modify Godot C++ source
- **Don't** use Godot 3.x APIs — we're on 4.x
- **Don't** implement features the user didn't ask for
- **Don't** skip `print()` / `console.log()` statements
- **Don't** assume things "should work" — always test
- **Don't** use photorealistic PBR (high metallic, low roughness) — we want flat cartoon
- **Don't** forget `owner = root` on every added node
- **Don't** deviate from Section 11 template dimensions on first build
- **Don't** use Skeleton3D when Node3D pivot approach works (it's simpler)
- **Don't** create long one-shot responses that do 5 phases at once
- **Don't** use other MCP servers (Blender-MCP, etc.) — our `whiskers` server is authoritative
- **Don't** use `async`/`await` in GDScript without understanding — prefer direct calls when possible
- **Don't** nest `func` inside `func` in GDScript (compile error)
- **Don't** forget `.owner = root` for EVERY node, even deeply nested ones
- **Don't** use `position = Vector2(100, 200)` without making sure parent coordinate space is right
- **Don't** rotate a MeshInstance3D directly — rotate its Node3D parent instead
- **Don't** use `edit project.godot` directly

## 38. Session starter checklist

When user opens a new Claude Code session:

1. Read `PROGRESS.md`
2. State current phase and next step
3. Ask user what they want to focus on
4. Proceed in small, verifiable steps
5. Update `PROGRESS.md` after each milestone

When user says **"make a [character]"**:
1. Check `characters/2d/` or `characters/3d/` for existing
2. If new 2D: Section 9 hierarchy + Phase 3/4 tools
3. If new 3D: Section 10 hierarchy + Section 11 template + Phase 5/6/7 tools
4. Give it Section 14 animations (universal + species-specific)
5. Give it Section 15 expression system
6. Save, tell user how to preview

When user says **"make a scene where X happens"**:
1. Identify characters, props, environment
2. Determine 2D or 3D based on Section 18
3. Create scene in `scenes/`
4. Instance backgrounds (Section 13), characters (Section 11), props (Section 12)
5. Set up cameras (Section 17), lighting (Section 24)
6. Add SceneTimeline AnimationPlayer (Section 16)
7. Animate character transforms + trigger animations via method tracks
8. Add audio (Section 18) — SFX method tracks + music
9. Add particles (Section 19) where motion/impacts occur
10. Add transitions if needed (Section 22)
11. Save, tell user how to play. Offer to render.

When user says **"render to video"**:
1. Verify scene has valid SceneTimeline with defined length
2. Call `render_scene_to_mp4` (Section 27)
3. Tell user the render is running, approximate time, output path
4. When done, open renders folder

When user says **"it's not working"**:
1. Read Godot Output panel errors
2. Read Claude Code terminal errors
3. Cross-reference Section 28 Troubleshooting
4. Explain the problem and fix

---

## DECIDING BETWEEN 2D AND 3D

- Existing 2D character → 2D scene
- Existing 3D character → 3D scene
- "Like Tom & Jerry / Looney Tunes" → 2D
- "Like Oggy / Pixar / 3D" → 3D
- Ambiguous → ask the user

Never mix 2D and 3D in the same scene unless the user specifically asks (possible via SubViewport but rarely wanted).

---

## 39. Gotchas learned during plugin build

Hard-won lessons from getting the first episode end-to-end. Read these before extending the plugin or adding new tools. Longer write-up in `whiskers-mcp-release/LESSONS.md`.

1. **`EditorInterface` is a global singleton in Godot 4.2+** — access methods on it directly (`EditorInterface.get_edited_scene_root()`). Do NOT stash it via `get_editor_interface()` + `Engine.set_meta(...)` — in 4.3+ the meta stores `null` and every call fails with `EditorInterface unavailable`.

2. **Do NOT return `EditorInterface` from a typed function.** Bare `EditorInterface` is parsed as the class type, not the singleton: `Cannot return value of type "GDScriptNativeClass"`. Inline `EditorInterface.xxx()` calls at each call site. When a `.gd` file fails to parse, its `register_all()` silently doesn't run, and *every command it registered* becomes `Method not found` — always watch the Godot Output for `Parse Error` after an edit.

3. **GDScript has no `bool(string)` constructor.** `bool("false")` throws `Nonexistent 'bool' constructor`. The MCP/XML harness sends scalar params as strings, so `loop`, `autoplay`, `current`, etc. arrive as `"true"` / `"false"`. Use a `_to_bool(v)` helper that handles `TYPE_BOOL / TYPE_INT / TYPE_FLOAT / TYPE_STRING`. (`float("5")` and `int("5")` work fine — it's only `bool` that's picky.)

4. **Array params may arrive as JSON strings.** The `nodes` array in `add_nodes` and the `tracks` array in `create_animation` can be serialized by the harness as a JSON string. A typed `var nodes_spec: Array = params.get(...)` throws `Trying to assign value of type 'String' to a variable of type 'Array'`. Handle both:
   ```gdscript
   var raw: Variant = params.get("nodes", [])
   if typeof(raw) == TYPE_STRING:
       raw = JSON.parse_string(raw)
   if typeof(raw) != TYPE_ARRAY:
       return _err(-32602, "'nodes' must be an array")
   ```
   Also parse defensively in the Node.js tool handler: `if (typeof args.nodes === "string") args.nodes = JSON.parse(args.nodes)`.

5. **`owner = scene_root` is mandatory on every added node** — including deeply nested children. Missing it = the node exists in memory but is silently dropped on `.tscn` save.

6. **Plugin toggle reloads `@tool` scripts**, but parse errors surface as missing commands, not crashes. After toggling, confirm `[MCP] command router registered 14 commands` in Output. If the count is wrong, scroll up for `Parse Error` / `Failed to load script` lines.

7. **AnimationPlayer path format:** the last `:` separates property name. `Rabbit:position` → whole Vector3; `Rabbit:position:x` → float. Wrong paths don't error at `create_animation` time — they fail silently at playback.

8. **Always set `autoplay = anim_name`** on scene-timeline AnimationPlayers. Without it, Movie Writer exits with a zero-length MP4 and editor-preview does nothing on scene load. `create_animation` takes an `autoplay: true` flag for this.

9. **The editor's "exclusive child window" warning is harmless.** It fires when Project Settings is open and something else spawns a modal. Not from our code.

10. **Auto-save after every `add_nodes` is worth it.** Paid back many times during this session when the plugin got toggled mid-build.

---

## FINAL NOTE

This guide is comprehensive by design. When something is ambiguous, prefer: simple over complex, keyframes over physics, primitives over imported meshes, placeholders over waiting for art. Ship something the user can see. Iterate.

When in doubt, ask the user one specific question instead of guessing. Never fabricate capabilities. If a tool you need doesn't exist yet, build it (and update this file to document it).
