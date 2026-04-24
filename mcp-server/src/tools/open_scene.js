export default function openSceneTool(godot) {
  return {
    name: "open_scene",
    description: "Opens an existing .tscn scene in the Godot editor.",
    inputSchema: {
      type: "object",
      properties: {
        path: {
          type: "string",
          description: "res:// path of the scene to open.",
        },
      },
      required: ["path"],
      additionalProperties: false,
    },
    async handler(args) {
      try {
        const result = await godot.call("open_scene", { path: args.path });
        return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
      } catch (err) {
        return {
          content: [{ type: "text", text: `open_scene failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
