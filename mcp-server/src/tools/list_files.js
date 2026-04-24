export default function listFilesTool(godot) {
  return {
    name: "list_files",
    description:
      "Lists files (and subdirectories) under a res:// path in the Godot project. Optional 'recursive' walks subdirectories. Optional 'extension' (e.g. '.gd', '.tscn') filters results.",
    inputSchema: {
      type: "object",
      properties: {
        path: {
          type: "string",
          description:
            "Resource path starting with res://. Defaults to res:// (project root).",
        },
        recursive: {
          type: "boolean",
          description: "Walk subdirectories. Default false.",
        },
        extension: {
          type: "string",
          description:
            "Only include files ending with this extension (e.g. '.tscn'). Optional.",
        },
      },
      additionalProperties: false,
    },
    async handler(args) {
      try {
        const params = {};
        if (args.path != null) params.path = args.path;
        if (args.recursive != null) params.recursive = args.recursive;
        if (args.extension != null) params.extension = args.extension;
        const result = await godot.call("list_files", params);
        return {
          content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
        };
      } catch (err) {
        return {
          content: [{ type: "text", text: `list_files failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
