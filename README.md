# SkyDive for Claude

Let Claude see and control your Windows PC using screenshots, clicks, scrolling, and typing.

## Install

1. Install [Claude Desktop](https://claude.com/download), [Node.js](https://nodejs.org/), and PowerShell (included with Windows).
2. Put this folder somewhere that will stay on your PC.
3. Open Claude Desktop's MCP configuration file: `%APPDATA%\Claude\claude_desktop_config.json`.
4. Add this server entry. Replace both example paths with the full paths on your PC:

```json
{
  "mcpServers": {
    "skydive-for-claude": {
      "command": "FULL_PATH_TO_node.exe",
      "args": ["FULL_PATH_TO_THIS_FOLDER\pc-bridge.mjs"]
    }
  }
}
```

To find Node's full path, run `where.exe node` in PowerShell. For the second path, use the full path to `pc-bridge.mjs` in this folder. If the config already has `mcpServers`, add only the `skydive-for-claude` section inside it.

5. Save the file and fully quit and reopen Claude Desktop.
6. In a new chat, check that the SkyDive tools are available.

## What it can do

Claude can view your main screen, click, scroll, press keys, and type. Keep Claude Desktop open and your PC awake while using it.

The bridge runs on your PC and does not need an Anthropic API key or a cloud tunnel. Claude uses your normal account and plan limits. Claude can interact with anything visible on screen, so watch what it does. Do not use it on sensitive screens. Close Claude Desktop or remove this server from its config to stop it.

This is an independent community project. It is not made by or officially connected to Anthropic or Skydive.

## Troubleshooting

- Check that the Node and `pc-bridge.mjs` paths in the config are correct.
- Keep `pc-bridge.mjs` and `pc-control.ps1` together in this folder.
- Check Claude Desktop's MCP logs if the tools do not appear.
