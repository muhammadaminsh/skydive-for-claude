# Hands for Claude

Let Claude see and control your Windows PC with screenshots, clicks, scrolling, and typing, using your Claude account and its plan limits.

## Use Windows-MCP

[Windows-MCP](https://github.com/CursorTouch/Windows-MCP) is a local MCP server for Claude Desktop. Follow its [official installation instructions](https://github.com/CursorTouch/Windows-MCP#-installation), then configure Claude with the tools you want to allow. For example, `Screenshot,Click,Type,Scroll` gives Claude screen and basic input control. Review Windows-MCP's [security notes](https://github.com/CursorTouch/Windows-MCP/blob/main/SECURITY.md): these tools can interact with anything visible on your PC.

![Illustrative mockup of the orange control indicator](images/orange-control-mockup.svg)

## Optional orange control indicator

Windows-MCP 0.9.1 uses a blue indicator and a larger notice by default. This repo includes a patch that makes the indicator orange, reduces the cursor graphic to 48 pixels, shows only `AI is controlling — press Esc or Backspace to cancel`, and lets Esc or Backspace return control to you.

The patch changes only the local Windows-MCP overlay and takeover-key behavior. It does not re-enable SkyDive or change Windows Security settings. It targets the upstream Windows-MCP `v0.9.1` release (commit `56c1a83e436abb7dd5c017d8b013c20dc8a6f3d3`). Applying a later Windows-MCP version may require updating the patch.

From a local Windows-MCP source checkout at that version, apply it with:

```powershell
git checkout v0.9.1
git apply C:\path\to\hands-for-claude\patches\windows-mcp-v0.9.1-orange-overlay.patch
```

Then follow Windows-MCP's installation instructions to install/run that patched checkout. Check the repo's patch against the exact version before applying it to a different release.

## About SkyDive and Windows Security

This is an independent community project and is not made by or officially connected to Anthropic, Claude, or Windows-MCP.

The original SkyDive PowerShell helper can be blocked by antivirus because it captures the screen and sends mouse and keyboard input. Windows Security may report `HackTool:PowerShell/EmpireGetScreenshot.C`. Keep Windows Security enabled and do not add a broad folder exclusion. You can submit the file to Microsoft for review at [Microsoft Security Intelligence](https://www.microsoft.com/wdsi/filesubmission). Windows-MCP is a separate server; using it does not remove or bypass a SkyDive block.
