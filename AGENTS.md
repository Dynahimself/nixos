# NixOS fleet configuration

- `flake.nix` and `flake.lock` define the system outputs and pinned inputs. Inspect outputs with `nix flake show --no-write-lock-file`.
- `hosts/` contains host-specific definitions. Check `modules/`, `system/` and `home/` for shared configuration before changing defaults.
- `dotfiles/hypr/lua/` holds Hyprland rules, bindings and appearance. Use the desktop flag from `theme.lua` to scope monitor-specific changes.
- `nixvim/` contains editor configuration. See `docs/` and `tools/` for additional workflows.
- Check Lua syntax with `luac -p dotfiles/hypr/lua/rules.lua`. When applying live changes, check `hyprctl configerrors` in the target session and reopen the affected app to test initial window rules.
- The desktop NullBlock rule targets DP-3 fullscreen. Waydroid sets its physical display size separately at session startup. Match its persistent width and height to the monitor. Android logical size overrides alone can leave visible edges.
- Do not rebuild desktop or laptop systems without explicit permission. Keep credentials out of version control.
