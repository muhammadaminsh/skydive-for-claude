// Minimal local MCP bridge for Claude Desktop Free on Windows.
// Exposes only screenshot, mouse click, scroll, key press, and text entry.
// No shell, file, browser-history, or network tools are provided.
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const psScript = path.join(path.dirname(fileURLToPath(import.meta.url)), 'pc-control.ps1');
const input = process.stdin;
let buffer = Buffer.alloc(0);

function send(message) {
  process.stdout.write(`${JSON.stringify(message)}\n`);
}

function toolList() {
  return [
    { name: 'screen_snapshot', description: 'Capture the current primary display. Returns an image for visual inspection.', inputSchema: { type: 'object', properties: {}, additionalProperties: false } },
    { name: 'mouse_click', description: 'Click once at the given screen coordinates.', inputSchema: { type: 'object', properties: { x: { type: 'integer', minimum: 0 }, y: { type: 'integer', minimum: 0 }, button: { type: 'string', enum: ['left', 'right'] } }, required: ['x', 'y'], additionalProperties: false } },
    { name: 'mouse_scroll', description: 'Scroll the active window vertically. Positive amount scrolls up; negative scrolls down.', inputSchema: { type: 'object', properties: { amount: { type: 'integer', minimum: -1200, maximum: 1200 } }, required: ['amount'], additionalProperties: false } },
    { name: 'press_key', description: 'Press one supported key or key combination (for example ENTER, TAB, CTRL+L, ALT+F4).', inputSchema: { type: 'object', properties: { key: { type: 'string', maxLength: 24 } }, required: ['key'], additionalProperties: false } },
    { name: 'type_text', description: 'Type literal text into the currently focused field. Newlines are allowed.', inputSchema: { type: 'object', properties: { text: { type: 'string', maxLength: 2000 } }, required: ['text'], additionalProperties: false } },
  ];
}

function runPowerShell(op, payload = '') {
  return new Promise((resolve, reject) => {
    const ps = spawn('powershell.exe', ['-NoLogo', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', psScript, op, payload], { windowsHide: true, stdio: ['ignore', 'pipe', 'pipe'] });
    let stdout = '', stderr = '';
    ps.stdout.setEncoding('utf8'); ps.stderr.setEncoding('utf8');
    ps.stdout.on('data', s => stdout += s); ps.stderr.on('data', s => stderr += s);
    ps.on('error', reject);
    ps.on('close', code => code === 0 ? resolve(stdout.trim()) : reject(new Error(stderr.trim() || `PowerShell exited ${code}`)));
  });
}

async function callTool(name, args = {}) {
  switch (name) {
    case 'screen_snapshot': {
      const image = await runPowerShell('snapshot');
      return { content: [{ type: 'image', data: image, mimeType: 'image/jpeg' }] };
    }
    case 'mouse_click': {
      const x = Number(args.x), y = Number(args.y), button = args.button ?? 'left';
      if (!Number.isInteger(x) || !Number.isInteger(y) || x < 0 || y < 0 || !['left', 'right'].includes(button)) throw new Error('Invalid click coordinates or button.');
      await runPowerShell('click', `${x},${y},${button}`);
      return { content: [{ type: 'text', text: `Clicked ${button} at (${x}, ${y}).` }] };
    }
    case 'mouse_scroll': {
      const amount = Number(args.amount);
      if (!Number.isInteger(amount) || amount < -1200 || amount > 1200) throw new Error('Scroll amount must be an integer from -1200 to 1200.');
      await runPowerShell('scroll', String(amount));
      return { content: [{ type: 'text', text: `Scrolled ${amount}.` }] };
    }
    case 'press_key': {
      const key = String(args.key ?? '').toUpperCase();
      if (!/^(CTRL\+|ALT\+|SHIFT\+|WIN\+)*(ENTER|TAB|ESC|ESCAPE|SPACE|BACKSPACE|DELETE|HOME|END|PAGEUP|PAGEDOWN|UP|DOWN|LEFT|RIGHT|F[1-12]|A|B|C|D|E|F|G|H|I|J|K|L|M|N|O|P|Q|R|S|T|U|V|W|X|Y|Z|0|1|2|3|4|5|6|7|8|9)$/.test(key)) throw new Error('Unsupported key. Use a simple key or modifiers such as CTRL+L.');
      await runPowerShell('key', Buffer.from(key, 'utf8').toString('base64'));
      return { content: [{ type: 'text', text: `Pressed ${key}.` }] };
    }
    case 'type_text': {
      const value = String(args.text ?? '');
      if (value.length > 2000) throw new Error('Text is limited to 2,000 characters per call.');
      await runPowerShell('type', Buffer.from(value, 'utf8').toString('base64'));
      return { content: [{ type: 'text', text: `Typed ${value.length} characters.` }] };
    }
    default: throw new Error(`Unknown tool: ${name}`);
  }
}

async function handle(message) {
  const { id, method, params = {} } = message;
  if (method === 'notifications/initialized' || method?.startsWith('notifications/')) return;
  if (method === 'initialize') {
    return send({ jsonrpc: '2.0', id, result: { protocolVersion: params.protocolVersion ?? '2024-11-05', capabilities: { tools: {} }, serverInfo: { name: 'windows-pc-control', version: '1.0.0' } } });
  }
  if (method === 'ping') return send({ jsonrpc: '2.0', id, result: {} });
  if (method === 'tools/list') return send({ jsonrpc: '2.0', id, result: { tools: toolList() } });
  if (method === 'tools/call') {
    try { return send({ jsonrpc: '2.0', id, result: await callTool(params.name, params.arguments ?? {}) }); }
    catch (e) { return send({ jsonrpc: '2.0', id, result: { isError: true, content: [{ type: 'text', text: String(e?.message ?? e) }] } }); }
  }
  if (id !== undefined) send({ jsonrpc: '2.0', id, error: { code: -32601, message: `Method not found: ${method}` } });
}

input.on('data', chunk => {
  buffer = Buffer.concat([buffer, chunk]);
  while (true) {
    const newline = buffer.indexOf('\n');
    if (newline < 0) break;
    const line = buffer.subarray(0, newline).toString('utf8').trim();
    buffer = buffer.subarray(newline + 1);
    if (!line) continue;
    try { void handle(JSON.parse(line)); } catch (e) { process.stderr.write(`Invalid MCP message: ${e.message}\n`); }
  }
});
