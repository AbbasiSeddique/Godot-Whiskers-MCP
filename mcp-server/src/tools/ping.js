export default function pingTool(godot) {
  return {
    name: "ping",
    description:
      "Pings the Whiskers Godot plugin. Returns 'pong from Godot' if the editor is open and the plugin is enabled. Use this to verify the Claude Code ↔ Godot pipe is working.",
    inputSchema: {
      type: "object",
      properties: {},
      additionalProperties: false,
    },
    async handler(_args) {
      try {
        const result = await godot.call("ping", {});
        return {
          content: [{ type: "text", text: String(result) }],
        };
      } catch (err) {
        return {
          content: [{ type: "text", text: `ping failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
