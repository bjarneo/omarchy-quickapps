# Omarchy Quick Apps

A radial, keyboard-driven app launcher for Hyprland, built with Quickshell.

```
              [ TARGET ACQUIRED ]
                   BROWSER
                   -------
                  $ chromium
                READY // ENTER
```

## Quick start

1. Install Quickshell. On Arch: `yay -S quickshell-git`.
2. Place this directory somewhere stable, e.g. `~/.local/share/omarchy-quickapps`.
3. Create your app list:

   ```bash
   mkdir -p ~/.config/omarchy-quickapps
   cp apps.example.json ~/.config/omarchy-quickapps/apps.json
   ```

4. Edit `~/.config/omarchy-quickapps/apps.json` to reflect what you actually have installed.
5. Run it:

   ```bash
   quickshell -p shell.qml
   ```

If you skip step 3, the bundled `apps.example.json` is used as fallback.

## Bind to a key

Add to `~/.config/hypr/hyprland.conf`:

```
bind = SUPER, space, exec, quickshell -p /path/to/OmarchyQuickApps/shell.qml
```

The overlay takes exclusive keyboard focus while open and dismisses on Esc, backdrop click, or after a launch.

## Keys

| Key | Action |
| --- | --- |
| Left / Right / h / l / j / k / Tab | Cycle selection |
| Enter / Space | Launch selected |
| 1-9 | Jump to slot and launch |
| Esc / q | Dismiss |

Hover and click are also supported.

## Config

`apps.json` is a single object with an `apps` array. Each entry:

| Field | Description |
| --- | --- |
| `name` | Display name shown on the tile and in the centre cluster |
| `icon` | Icon-theme name. Falls back to a letter glyph if the theme has no match |
| `exec` | Command run via `setsid -f`. Arguments are allowed |
| `color` | Hex accent for the focus ring and centre cluster |

Example:

```json
{
  "apps": [
    { "name": "TERMINAL", "icon": "ghostty",  "exec": "ghostty",  "color": "#00d4ff" },
    { "name": "BROWSER",  "icon": "chromium", "exec": "chromium", "color": "#ff7eb6" },
    { "name": "EDITOR",   "icon": "nvim",     "exec": "omarchy-launch-or-focus-tui nvim", "color": "#06ffa5" }
  ]
}
```

The launcher spawns your `exec` via `setsid -f` so the child survives Quickshell exiting. Commands with spaces (`omarchy-launch-or-focus-tui nvim`) work as written.

## Files

| File | Role |
| --- | --- |
| `shell.qml` | Entry point. Run with `quickshell -p shell.qml` |
| `Cog.qml` | Hex tile for each app (icon, label, focus glow) |
| `HudRing.qml` | Decorative concentric rings and rotating tick band |
| `apps.example.json` | Fallback config, used when no user config exists |

## Troubleshooting

`Could not load icon "X"`: the icon name doesn't match anything in your icon theme. The letter fallback still renders. Find available names with:

```bash
find /usr/share/icons ~/.local/share/icons -iname '*X*' 2>/dev/null
```

App doesn't open: verify the binary is on `$PATH`:

```bash
which nautilus aether cliamp
```

If it's there but startup is silent, run `setsid -f <command>` from a terminal (without the redirect) to see errors directly.

## Requirements

- Quickshell (with Wayland layer-shell support)
- Hyprland (any compositor exposing `wlr-layer-shell` will work, but the keybind example assumes Hyprland)
- `setsid` from util-linux (present on every modern Linux)
