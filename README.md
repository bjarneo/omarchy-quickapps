# Omarchy Quick Apps

A collection of radial, keyboard-driven app launchers for Hyprland, built with Quickshell.

![All themes](screenshots/montage.png)

[Watch the preview (preview.mp4)](preview.mp4) -- or see the original [post on X](https://x.com/iamdothash/status/2053882286131585069).

## Themes

| Preview | Folder | Style |
| --- | --- | --- |
| <img src="screenshots/ironman.png" width="240"> | `ironman/` | Tony Stark HUD: cogs orbiting a glowing core, rotating tick band |
| <img src="screenshots/tron.png" width="240"> | `tron/` | Black grid + neon cyan, sharp corners, perspective floor |
| <img src="screenshots/terminal.png" width="240"> | `terminal/` | Green-phosphor CRT, ASCII box, blinking cursor, vertical list |
| <img src="screenshots/zen.png" width="240"> | `zen/` | Kanagawa Lotus paper, ink circles, vermillion seal |
| <img src="screenshots/vaporwave.png" width="240"> | `vaporwave/` | Sunset gradient, retro sun, neon halo selector |
| <img src="screenshots/cyberpunk.png" width="240"> | `cyberpunk/` | Yellow + magenta hazard stripes, skewed tiles, glitch sweep |
| <img src="screenshots/stargate.png" width="240"> | `stargate/` | 39-segment stone ring with glyphs, chevron locks, event horizon |
| <img src="screenshots/hexgrid.png" width="240"> | `hexgrid/` | Neutral honeycomb, per-app accent, no chrome |
| <img src="screenshots/medieval.png" width="240"> | `medieval/` | Parchment + blackletter + red wax seal, illuminated dropcap |
| <img src="screenshots/coffee.png" width="240"> | `coffee/` | Cream paper, coffee stains, latte-art mug, hand-lettered serif |

## Quick start

1. Install Quickshell. On Arch: `yay -S quickshell-git`.
2. Place this directory somewhere stable, e.g. `~/.local/share/omarchy-quickapps`.
3. Create your app list:

   ```bash
   mkdir -p ~/.config/omarchy-quickapps
   cp ironman/apps.example.json ~/.config/omarchy-quickapps/apps.json
   ```

4. Edit `~/.config/omarchy-quickapps/apps.json` to reflect what you actually have installed.
5. Run it:

   ```bash
   quickshell -p ironman/shell.qml
   ```

If you skip step 3, the bundled `apps.example.json` is used as fallback.

## Bind to a key

Add to `~/.config/hypr/hyprland.conf`:

```
bind = SUPER, space, exec, quickshell -p /path/to/OmarchyQuickApps/ironman/shell.qml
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
| `ironman/shell.qml` | Entry point. Run with `quickshell -p ironman/shell.qml` |
| `ironman/Cog.qml` | Hex tile for each app (icon, label, focus glow) |
| `ironman/HudRing.qml` | Decorative concentric rings and rotating tick band |
| `ironman/apps.example.json` | Fallback config, used when no user config exists |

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
