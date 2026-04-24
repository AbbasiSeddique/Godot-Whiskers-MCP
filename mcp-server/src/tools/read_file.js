export default function readFileTool(godot) {
  return {
    name: "read_file",
    description:
      "Reads a text file from the Godot project (res:// paths only). Returns file content, size, and whether it was truncated (files > 200 KB are truncated for safety).",
    inputSchema: {
      type: "object",
      properties: {
        path: {
          type: "string",
          description: "Resource path starting with res:// (e.g. res://scenes/episode_01.tscn).",
        },
      },
      required: ["path"],
      additionalProperties: false,
    },
    async handler(args) {
      try {
        const result = await godot.call("read_file", { path: args.path });
        return {
          content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
        };
      } catch (err) {
        return {
          content: [{ type: "text", text: `read_file failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
