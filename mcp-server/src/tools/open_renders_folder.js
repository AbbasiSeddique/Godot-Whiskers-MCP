export default function openRendersFolderTool(godot) {
  return {
    name: "open_renders_folder",
    description: "Opens the project's renders/ folder in the OS file manager.",
    inputSchema: {
      type: "object",
      properties: {},
      additionalProperties: false,
    },
    async handler(_args) {
      try {
        const result = await godot.call("open_renders_folder", {});
        return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
      } catch (err) {
        return {
          content: [{ type: "text", text: `open_renders_folder failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
