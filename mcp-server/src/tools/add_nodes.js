export default function addNodesTool(godot) {
  return {
    name: "add_nodes",
    description: [
      "Adds a tree of nodes to the scene currently open in the Godot editor. Recursive: each node can have 'children'.",
      "",
      "Each node spec:",
      "  { name, type, properties?, children?, mesh?, material?, environment?, look_at?, current? }",
      "",
      "- 'type' is a Godot class name (Node3D, MeshInstance3D, DirectionalLight3D, Camera3D, WorldEnvironment, AnimationPlayer, GPUParticles3D, AudioStreamPlayer3D, etc.)",
      "- 'properties' is a map of property name → value. Values may be JSON scalars OR Godot-style strings: 'Vector3(0.1, 0.2, 0.3)', 'Color(1,0,0,1)', '#ff0000'. Supports dotted keys like 'rotation.y'.",
      "- For MeshInstance3D you can pass 'mesh': { type: 'SphereMesh' | 'BoxMesh' | 'CapsuleMesh' | 'CylinderMesh' | 'PlaneMesh' | 'PrismMesh' | 'TorusMesh' | 'QuadMesh', properties: { ... } } and 'material': { albedo_color, roughness, metallic, emission, emission_energy, unshaded, transparent, ... }.",
      "- For WorldEnvironment pass 'environment': { background_mode, sky: { top_color, horizon_color, ground_color }, ambient_source, ambient_energy, ambient_color, fog: { density, color } }.",
      "- For Camera3D you can pass 'look_at': 'Vector3(0,1,0)' and 'current': true.",
      "",
      "parent_path is relative to the scene root. '.' (default) means the root itself.",
      "Auto-saves the scene after adding.",
    ].join("\n"),
    inputSchema: {
      type: "object",
      properties: {
        parent_path: {
          type: "string",
          description: "Relative path of the parent node inside the open scene. '.' = root.",
        },
        nodes: {
          type: "array",
          description: "Array of node specs to add as children of parent_path.",
          items: { type: "object" },
        },
      },
      required: ["nodes"],
      additionalProperties: false,
    },
    async handler(args) {
      try {
        let nodes = args.nodes;
        if (typeof nodes === "string") {
          nodes = JSON.parse(nodes);
        }
        const result = await godot.call("add_nodes", {
          parent_path: args.parent_path ?? ".",
          nodes,
        });
        return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
      } catch (err) {
        return {
          content: [{ type: "text", text: `add_nodes failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
