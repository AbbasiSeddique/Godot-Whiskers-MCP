export default function createAnimationTool(godot) {
  return {
    name: "create_animation",
    description: [
      "Creates (or replaces) an Animation on an existing AnimationPlayer node, with value and method tracks.",
      "",
      "- player_path: scene-relative path of the AnimationPlayer node.",
      "- name: animation name. Use 'idle', 'hop', 'happy', or a scene timeline name like 'timeline'.",
      "- length: duration in seconds.",
      "- loop: true for looping animations.",
      "- tracks: array of track specs:",
      "    VALUE track:  { type: 'value', path: 'Head:rotation:y', interpolation: 'linear'|'nearest'|'cubic', keys: [{ time, value }, ...] }",
      "    METHOD track: { type: 'method', path: 'Rabbit/AnimationPlayer', keys: [{ time, method: 'play', args: ['hop'] }, ...] }",
      "",
      "Values can be JSON scalars OR Godot-style strings: 'Vector3(0,1,0)', 'Color(1,0,0,1)'. Method args are parsed the same way.",
      "Auto-saves the scene.",
    ].join("\n"),
    inputSchema: {
      type: "object",
      properties: {
        player_path: { type: "string" },
        name: { type: "string" },
        length: { type: "number" },
        loop: { type: "boolean" },
        autoplay: {
          type: "boolean",
          description: "If true, sets this animation as the player's autoplay clip so it runs on scene load (and during MP4 export).",
        },
        tracks: {
          type: "array",
          items: { type: "object" },
        },
      },
      required: ["player_path", "name", "length", "tracks"],
      additionalProperties: false,
    },
    async handler(args) {
      try {
        let tracks = args.tracks;
        if (typeof tracks === "string") {
          tracks = JSON.parse(tracks);
        }
        const result = await godot.call("create_animation", {
          player_path: args.player_path,
          name: args.name,
          length: args.length,
          loop: args.loop ?? false,
          autoplay: args.autoplay ?? false,
          tracks,
        });
        return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
      } catch (err) {
        return {
          content: [{ type: "text", text: `create_animation failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
