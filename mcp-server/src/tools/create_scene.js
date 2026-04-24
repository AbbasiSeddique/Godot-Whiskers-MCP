export default function createSceneTool(godot) {
  return {
    name: "create_scene",
    description:
      "Creates a new empty .tscn scene file with a root node of the given type, saves it, and opens it in the editor. Example root_type values: 'Node2D', 'Node3D', 'Control'.",
    inputSchema: {
      type: "object",
      properties: {
        path: {
          type: "string",
          description:
            "res:// path for the new scene (must end with .tscn). Parent directories are created.",
        },
        root_type: {
          type: "string",
          description: "Node class for the scene root (e.g. Node3D).",
        },
        root_name: {
          type: "string",
          description: "Name for the root node. Defaults to 'Root'.",
        },
      },
      required: ["path", "root_type"],
      additionalProperties: false,
    },
    async handler(args) {
      try {
        const result = await godot.call("create_scene", {
          path: args.path,
          root_type: args.root_type,
          root_name: args.root_name ?? "Root",
        });
        return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
      } catch (err) {
        return {
          content: [{ type: "text", text: `create_scene failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
