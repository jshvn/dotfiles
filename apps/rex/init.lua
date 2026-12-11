-- apps/rex/init.lua -- Rex's Lua configuration; linked to ~/.config/rex/init.lua
-- by apps/rex/default.nix when the app is on. The Rex server reads it.
--
-- What goes where:
--   here          key bindings (rex.bind), key modes, custom actions (rex.action)
--                 and settings (rex.set), such as resume rules
--   default.nix   anything in Rex's Settings window (theme, sidebar, fonts), as
--                 keys in its defaults domain
--   aliases.zsh   the shell hook that names a session after its git repository;
--                 Rex calls no event handler (rex.on) from this file
--
-- Only what differs from Rex's defaults is set here. Keep it to this one file: a
-- file it requires needs a dotfiles.links entry of its own.
--
-- To change something:
--   1. Find the action or setting. `rex keymap` lists the bindings this file
--      makes. `rex -C <client> actions` lists the app's actions and their
--      arguments (`rex client ls` names the client). Binding a key replaces
--      Rex's default for it, so check the default shortcuts first. A shortcut
--      set in the app itself (Change Shortcut...) wins over this file.
--   2. Edit this file. The link points into the checkout: no switch is needed.
--   3. `rex config check` validates it. `rex config reload` applies it; Rex does
--      not watch the file.
--
-- Docs, as Markdown: https://www.superlogical.com/rex/docs/llms.txt
--   default shortcuts   .../rex/docs/reference/mac-actions.md
--   Lua API             .../rex/docs/reference/lua.md
--   resume rules        .../rex/docs/customize/resume-rules.md

-- Resize panes from the keyboard; Rex ships no shortcut for it. Ctrl+Cmd+arrows
-- sits beside the defaults Alt+Cmd+arrows (focus) and Alt+Shift+Cmd+arrows (move).
rex.bind("ctrl+cmd+left", "pane.resize", { direction = "left" })
rex.bind("ctrl+cmd+right", "pane.resize", { direction = "right" })
rex.bind("ctrl+cmd+up", "pane.resize", { direction = "up" })
rex.bind("ctrl+cmd+down", "pane.resize", { direction = "down" })
rex.bind("ctrl+cmd+=", "pane.balance")
