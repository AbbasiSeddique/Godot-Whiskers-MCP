export default function listScenesTool(godot) {
  return {
    name: "list_scenes",
    description:
      "Lists every .tscn scene file found anywhere under res:// in the Godot project. Returns an array of resource paths.",
    inputSchema: {
      type: "object",
      properties: {},
      additionalProperties: false,
    },
    async handler(_args) {
      try {
        const result = await godot.call("list_scenes", {});
        return {
          content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
        };
      } catch (err) {
        return {
          content: [{ type: "text", text: `list_scenes failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
