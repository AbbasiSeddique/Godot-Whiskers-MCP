import { Server } from "@modelcontextprotocol/sdk/server/index.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import {
  ListToolsRequestSchema,
  CallToolRequestSchema,
} from "@modelcontextprotocol/sdk/types.js";

import { GodotClient } from "./websocket-client.js";
import pingTool from "./tools/ping.js";
import getProjectInfoTool from "./tools/get_project_info.js";
import getSceneTreeTool from "./tools/get_scene_tree.js";
import listScenesTool from "./tools/list_scenes.js";
import listFilesTool from "./tools/list_files.js";
import readFileTool from "./tools/read_file.js";
import getEditorErrorsTool from "./tools/get_editor_errors.js";
import createSceneTool from "./tools/create_scene.js";
import saveSceneTool from "./tools/save_scene.js";
import openSceneTool from "./tools/open_scene.js";
import addNodesTool from "./tools/add_nodes.js";
import createAnimationTool from "./tools/create_animation.js";
import renderSceneToMp4Tool from "./tools/render_scene_to_mp4.js";
import openRendersFolderTool from "./tools/open_renders_folder.js";

const godot = new GodotClient();

const tools = [
  pingTool(godot),
  getProjectInfoTool(godot),
  getSceneTreeTool(godot),
  listScenesTool(godot),
  listFilesTool(godot),
  readFileTool(godot),
  getEditorErrorsTool(godot),
  createSceneTool(godot),
  saveSceneTool(godot),
  openSceneTool(godot),
  addNodesTool(godot),
  createAnimationTool(godot),
  renderSceneToMp4Tool(godot),
  openRendersFolderTool(godot),
];
const toolsByName = new Map(tools.map((t) => [t.name, t]));

const server = new Server(
  { name: "whiskers", version: "0.1.0" },
  { capabilities: { tools: {} } }
);

server.setRequestHandler(ListToolsRequestSchema, async () => {
  return {
    tools: tools.map((t) => ({
      name: t.name,
      description: t.description,
      inputSchema: t.inputSchema,
    })),
  };
});

server.setRequestHandler(CallToolRequestSchema, async (request) => {
  const { name, arguments: args } = request.params;
  const tool = toolsByName.get(name);
  if (!tool) {
    return {
      content: [{ type: "text", text: `Unknown tool: ${name}` }],
      isError: true,
    };
  }
  try {
    return await tool.handler(args ?? {});
  } catch (err) {
    return {
      content: [{ type: "text", text: `Tool '${name}' threw: ${err.message}` }],
      isError: true,
    };
  }
});

const transport = new StdioServerTransport();
await server.connect(transport);
console.error("[mcp] whiskers MCP server ready (stdio)");
