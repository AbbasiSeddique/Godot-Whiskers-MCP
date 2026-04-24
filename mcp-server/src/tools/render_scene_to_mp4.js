export default function renderSceneToMp4Tool(godot) {
  return {
    name: "render_scene_to_mp4",
    description:
      "Renders a scene to video using Godot's Movie Writer mode. Spawns a background headless Godot process. Output is an .avi file (Godot's native movie-writer format); convert to .mp4 with ffmpeg afterward.",
    inputSchema: {
      type: "object",
      properties: {
        scene_path: {
          type: "string",
          description: "res:// path of the scene to render.",
        },
        output_path: {
          type: "string",
          description:
            "res:// path for the output file (.avi). Parent directories are created. Defaults to res://renders/output.avi.",
        },
        fps: {
          type: "integer",
          description: "Fixed frames per second. Default 60.",
        },
      },
      required: ["scene_path"],
      additionalProperties: false,
    },
    async handler(args) {
      try {
        const params = { scene_path: args.scene_path };
        if (args.output_path) params.output_path = args.output_path;
        if (args.fps) params.fps = args.fps;
        const result = await godot.call("render_scene_to_mp4", params);
        return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
      } catch (err) {
        return {
          content: [{ type: "text", text: `render_scene_to_mp4 failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
