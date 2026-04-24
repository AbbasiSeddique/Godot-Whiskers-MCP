export default function getSceneTreeTool(godot) {
  return {
    name: "get_scene_tree",
    description:
      "Returns the node tree of the scene currently open in the Godot editor as nested JSON (name, type, position, children). Useful to inspect what's in the open scene.",
    inputSchema: {
      type: "object",
      properties: {},
      additionalProperties: false,
    },
    async handler(_args) {
      try {
        const result = await godot.call("get_scene_tree", {});
        return {
          content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
        };
      } catch (err) {
        return {
          content: [{ type: "text", text: `get_scene_tree failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
