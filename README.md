# Agent Status for Omarchy

An Omarchy 4.5+ bar widget that shows which AI CLI agents are working and which are waiting for permission. Waiting agents display a count badge.

![Agent Status in the real Omarchy tab and bar](docs/images/live-tab-ui-crop.png)

This preview was captured from the running Omarchy desktop, including the real tab strip and bar. [View the full live UI capture](docs/images/live-tab-ui.png).

The widget runs inside the existing `omarchy-shell` process. It does not start Quickshell, contact a network service, or read credentials. The only data file it reads is `~/.local/state/agent-status/index.json`.

## Requirements

- Omarchy 4.5 or newer
- Quickshell supplied by Omarchy
- `jq` (used by the hook helper)
- One or more AI CLI hook systems configured to call `agent-status`

The plugin has no runtime network dependency and no privileged operations.

## Install from a checkout

Clone this repository, install the hook helper, then copy the plugin into the Omarchy plugin directory:

```bash
git clone https://github.com/Prof-bilal/agent-status-omarchy-plugin.git
cd agent-status-omarchy-plugin
install -Dm755 bin/agent-status "$HOME/.local/bin/agent-status"
install -d "$HOME/.config/omarchy/plugins/abullah.agent-status"
cp -a BarWidget.qml manifest.json assets README.md LICENSE \
  "$HOME/.config/omarchy/plugins/abullah.agent-status/"
omarchy plugin validate "$HOME/.config/omarchy/plugins/abullah.agent-status"
omarchy plugin enable abullah.agent-status right
omarchy-shell shell rescanPlugins
```

For a local development checkout, copy the files again after changes. Do not create a symlink; marketplace validation rejects symlinks.

## Configure agent hooks

Each hook calls:

```bash
agent-status <agent> working
agent-status <agent> waiting
agent-status <agent> done
```

Use a stable agent name matching one of the bundled logos (`claude`, `codex`, `copilot`, `cursor`, `devin`, `gemini`, `grok`, `kimi`, `opencode`, `qwen`, `vibe`, `freebuff`, `command-code`, or `commandcode`). Other installed agents such as Pi, OMP, KiloCode, Muse, Hermes, DeepSeek, Ollama, OpenRouter, Z.ai, and local agents are also accepted; if they do not have a dedicated logo, the widget safely renders their first letter.

Configure the hook events provided by each CLI. For example, call `agent-status codex waiting` before requesting permission and `agent-status codex working` after permission is granted. The helper validates input, writes atomically, and rebuilds the index with `jq`.

Command Code supports lifecycle hooks and can use `command-code` as the agent name. Freebuff is supported by the widget and helper, but its current CLI does not expose the same lifecycle-hook contract; wrap a launch or local integration with `agent-status freebuff working` and `agent-status freebuff done` when you need live status for it.

## How it works

1. An AI CLI hook invokes `agent-status`.
2. The helper writes one state record and atomically updates `index.json`.
3. `BarWidget.qml` reloads the file when it changes.
4. Active records younger than 45 minutes are displayed; stale or malformed records are ignored.
5. The widget adapts to horizontal and vertical bars and chooses the correct logo variant for light or dark surfaces.

![Vertical bar check](docs/images/vertical-bar.png)

![Transparent bar check](docs/images/transparent-bar.png)

## Validate and troubleshoot

```bash
PLUGIN_DIR="$HOME/.config/omarchy/plugins/abullah.agent-status"
omarchy plugin validate "$PLUGIN_DIR"
omarchy-shell shell rescanPlugins
omarchy-shell shell ping
omarchy plugin list --json | jq '.[] | select(.id == "abullah.agent-status")'
```

If the widget is empty, verify the state file and helper:

```bash
agent-status codex waiting
jq . "$HOME/.local/state/agent-status/index.json"
agent-status codex done
```

The plugin only uses Omarchy's documented `BarWidget` surface and qualified `qs.Commons` imports. `qmllint` is optional; use the version packaged by your distribution when available.

## Remove

```bash
omarchy plugin disable abullah.agent-status
rm -rf "$HOME/.config/omarchy/plugins/abullah.agent-status"
rm -f "$HOME/.local/bin/agent-status"
```

Remove the corresponding AI CLI hook entries separately.

## Marketplace notes

- Plugin ID: `abullah.agent-status`
- Manifest schema: `1`
- Default section: `right`
- License: MIT
- No symlinks, remote execution, privileged commands, or `/tmp` PID files
