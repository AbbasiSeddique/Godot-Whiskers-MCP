export default function getProjectInfoTool(godot) {
  return {
    name: "get_project_info",
    description:
      "Returns info about the open Godot project: name, Godot version, platform, project path, and the path of the scene currently open in the editor (empty string if none).",
    inputSchema: {
      type: "object",
      properties: {},
      additionalProperties: false,
    },
    async handler(_args) {
      try {
        const result = await godot.call("get_project_info", {});
        return {
          content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
        };
      } catch (err) {
        return {
          content: [{ type: "text", text: `get_project_info failed: ${err.message}` }],
          isError: true,
        };
      }
    },
  };
}
