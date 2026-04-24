export default function getEditorErrorsTool(godot) {
  return {
    name: "get_editor_errors",
    description:
      "Checks all .gd scripts in the project for load/parse errors and returns any found. Godot doesn't expose the full editor error log over the API, so this is a best-effort script scan.",
    inputSchema: {
      type: "object",
      properties: {},
      additionalProperties: false,
    },
    async handler(_args) {
      try {
        const result = await godot.call("get_editor_errors", {});
        return {
          content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
        };
      } catch (err) {
        return {
          content: [{ type: "text", text: `get_editor_errors failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
