# Hands for Claude

Let Claude see and control your Windows PC using screenshots, clicks, scrolling, and typing in free plan of cloude.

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

### Windows Security blocks `pc-control.ps1`

Some antivirus software may block this PowerShell helper because it captures the screen and sends mouse and keyboard input. The tools can appear in Claude even when the helper is blocked, so a screenshot or control call may still fail. Windows Security may report `HackTool:PowerShell/EmpireGetScreenshot.C`.

Keep Windows Security enabled. Do not add a broad folder exclusion. You can submit the file to Microsoft for review as a possible false positive at [Microsoft Security Intelligence](https://www.microsoft.com/wdsi/filesubmission). SkyDive will remain blocked until your antivirus allows the helper.

If you need PC control now, use [Windows-MCP](https://github.com/CursorTouch/Windows-MCP), an independent local MCP server. Its `--tools` option can limit Claude to the four controls used here. Install UV from its [official instructions](https://github.com/CursorTouch/Windows-MCP#-installation), then run `where.exe uvx` to find the full path to `uvx.exe`. In Claude Desktop's MCP config, replace the SkyDive server entry with this one, changing the example path to your own:

```json
{
  "mcpServers": {
    "windows-mcp": {
      "command": "C:\\Users\\YOUR_NAME\\.local\\bin\\uvx.exe",
      "args": [
        "windows-mcp",
        "serve",
        "--tools",
        "Screenshot,Click,Type,Scroll"
      ],
      "env": {
        "ANONYMIZED_TELEMETRY": "false"
      }
    }
  }
}
```

Fully quit and reopen Claude Desktop, then start a new chat. Claude should list Screenshot, Click, Type, and Scroll (plus Windows-MCP's read-only `ControlStatus`). This workaround runs Windows-MCP instead of SkyDive; it does not remove the antivirus block on `pc-control.ps1`. Review Windows-MCP's [security notes](https://github.com/CursorTouch/Windows-MCP/blob/main/SECURITY.md) before using it. Both servers can control anything visible on your PC.
