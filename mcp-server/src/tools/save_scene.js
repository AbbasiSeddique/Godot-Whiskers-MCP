export default function saveSceneTool(godot) {
  return {
    name: "save_scene",
    description:
      "Saves the scene currently open in the Godot editor. Optionally saves to a different path.",
    inputSchema: {
      type: "object",
      properties: {
        path: {
          type: "string",
          description: "Optional res:// path to save to. Defaults to current scene path.",
        },
      },
      additionalProperties: false,
    },
    async handler(args) {
      try {
        const result = await godot.call("save_scene", args.path ? { path: args.path } : {});
        return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
      } catch (err) {
        return {
          content: [{ type: "text", text: `save_scene failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
