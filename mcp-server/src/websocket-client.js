import WebSocket from "ws";

const DEFAULT_URL = "ws://127.0.0.1:6500";
const RECONNECT_DELAY_MS = 1500;
const REQUEST_TIMEOUT_MS = 15000;

export class GodotClient {
  constructor(url = DEFAULT_URL) {
    this.url = url;
    this.ws = null;
    this.nextId = 1;
    this.pending = new Map(); // id -> { resolve, reject, timer }
    this.reconnectTimer = null;
    this.connecting = false;
    this._connect();
  }

  _connect() {
    if (this.connecting) return;
    this.connecting = true;
    console.error(`[mcp] connecting to Godot at ${this.url}...`);
    try {
      this.ws = new WebSocket(this.url);
    } catch (err) {
      this.connecting = false;
      this._scheduleReconnect();
      return;
    }

    this.ws.on("open", () => {
      this.connecting = false;
      console.error("[mcp] connected to Godot");
    });

    this.ws.on("message", (data) => {
      let msg;
      try {
        msg = JSON.parse(data.toString("utf-8"));
      } catch (err) {
        console.error("[mcp] failed to parse message from Godot:", err.message);
        return;
      }
      const { id } = msg;
      if (id == null || !this.pending.has(id)) {
        console.error("[mcp] received reply with unknown id:", id);
        return;
      }
      const { resolve, reject, timer } = this.pending.get(id);
      clearTimeout(timer);
      this.pending.delete(id);
      if (msg.error) {
        reject(new Error(`Godot error ${msg.error.code}: ${msg.error.message}`));
      } else {
        resolve(msg.result);
      }
    });

    this.ws.on("close", () => {
      this.connecting = false;
      console.error("[mcp] disconnected from Godot");
      this._failAllPending(new Error("WebSocket closed"));
      this._scheduleReconnect();
    });

    this.ws.on("error", (err) => {
      console.error("[mcp] WebSocket error:", err.message);
      // 'close' handler will trigger reconnect
    });
  }

  _scheduleReconnect() {
    if (this.reconnectTimer) return;
    this.reconnectTimer = setTimeout(() => {
      this.reconnectTimer = null;
      this._connect();
    }, RECONNECT_DELAY_MS);
  }

  _failAllPending(err) {
    for (const [, { reject, timer }] of this.pending) {
      clearTimeout(timer);
      reject(err);
    }
    this.pending.clear();
  }

  isOpen() {
    return this.ws && this.ws.readyState === WebSocket.OPEN;
  }

  async call(method, params = {}) {
    if (!this.isOpen()) {
      throw new Error(
        "Not connected to Godot. Is the editor open and the Whiskers MCP plugin enabled?"
      );
    }
    const id = this.nextId++;
    const request = { jsonrpc: "2.0", id, method, params };
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        this.pending.delete(id);
        reject(new Error(`Request '${method}' timed out after ${REQUEST_TIMEOUT_MS}ms`));
      }, REQUEST_TIMEOUT_MS);
      this.pending.set(id, { resolve, reject, timer });
      this.ws.send(JSON.stringify(request));
    });
  }
}
