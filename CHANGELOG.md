# Changelog

Changes to default keys, option names and install paths are listed under "Changed".

## 0.3.0

### Changed
- `M-J` moves the focused pane down the stack and `M-K` up, matching `M-j`/`M-k`. They were the other way round.
- `zoom` (`M-Enter`) moves the focused pane to the Main pane and shifts the others down the stack, like dwm; with the Main pane focused, it promotes the top of the stack. It used to swap two panes.
- The `popup` alias is now `popupcurdir` (`M-p` is unchanged), so tmux's own `popup` alias for `display-popup` works again, in user bindings as well.
- `killlast` is now the `@killlast` option. The `killlast` environment variable is still read when `@killlast` is unset.
- The version is the `@dwm-tmux-version` option instead of the `tmuxdwm_version` environment variable, and neither variable is exported into panes any more.
- The Main pane is sized through the window's `main-pane-width` option, so tmux's own `main-vertical` layout (`prefix M-4`) keeps the plugin's width. At the same `@mfact` the Main pane is one column narrower than before (99 of 200 columns at 50%).
- `killwindow`, and `killpane` on a window's last pane with `@killlast` set, renumber the remaining windows to close the gap.
- `resetpfact` unsets the pane's `@pfact`, so the pane follows the default again instead of being set to 5.
- `window0`–`window9`, `nextpane`, `prevpane` and `newwindow` run tmux commands directly instead of the script. Selecting a window that does not exist shows tmux's message instead of an error in the pane.
- The plugin's `pane-exited` hook uses index 100, so a user's own `pane-exited` hook is kept.
- Options set before the plugin loads, such as `@mfact`, are kept instead of being reset to the defaults.
- `dwm.tmux` without a command prints its usage and exits 1.

### Added
- TPM support.
- `M-{` and `M-}` select the previous and next window. On `main` these were briefly `M-[` and `M-]`, which stray terminal escape sequences could trigger; those keys are no longer bound.
- `newpaneaside`: a new pane at the bottom of the stack, leaving the Main pane in place. No default key.
- `reorderwindows`: renumber windows to close gaps. No default key.
- `@popup-width`, `@popup-height`, `@popup-x` and `@popup-y` options for the `popupcurdir` popup.
- `@dwm-keys` option: `all` also binds `newpaneaside` (`M-a`) and `reorderwindows` (`M-R`); `none` binds no keys.
- `pane-base-index 1` support.
- `make test`, and `DESTDIR` for `make install` and `make uninstall`.

### Fixed
- When a pane exits, the window that lost it is retiled, not the current window.
- `movepane` retiles both windows, each with its own `@mfact`, monocle state and pfacts, including when the target window does not exist yet.
- Monocle and the window's zoom no longer drift apart after tmux's own zoom key (`prefix z`), `incmfact`/`decmfact` or a killed pane: the zoom is set from `@monocle` instead of toggled. Monocle also stays on when `newpane` adds a pane.
- `tile` after monocle applies pfacts.
- A marked pane no longer redirects `newpane`, `zoom` or `movepane`.
- The layout no longer breaks when `killlast` is unset.
- Stack heights are within one line of each pane's pfact share; equal pfacts give tmux's own heights, including after `incpfact`/`decpfact` return to equal; floating panes (tmux 3.7+) are left alone.
- `popupcurdir` no longer reports an error when the popup closes.
