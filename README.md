dwm.tmux
===
[dwm](http://dwm.suckless.org/)-inspired tiling pane and window manager for Tmux.

![](https://raw.githubusercontent.com/saysjonathan/dwm.tmux/master/screenshot.png)

Similar to dwm, panes are managed in tiled and monocle layouts. In tiled layout, panes are managed in a Main and stacking area. The Main area on the left contains one pane, and the stacking area on the right contains all other panes:

```
 ====================================
|                 |        S1        |
|                 |==================
|      M(0)       |        S2        |
|                 |==================
|                 |        S3        |
 ====================================
```

The Main pane is always the first pane (0, or 1 with `pane-base-index 1`), while the stack of panes is numbered sequentially in ascending order. New panes are placed in the Main area, pushing the rest down the stack. In monocle layout, the focused pane is maximised to fill the window.

Unlike tmux's `main-vertical` layout, the layout is reapplied after every dwm.tmux command and whenever a pane exits.

All keybindings use Meta (Alt, or Option on macOS) without the tmux prefix. Your terminal must send Meta for them to work. On macOS, set Option to act as Meta in your terminal's settings.

## Support
dwm.tmux is a personal project. It should work on the last couple of tmux releases (currently 3.7 and 3.8), but is only tested on 3.8. tmux >= 3.2 is required. `base-index` and `pane-base-index` can be 0 or 1.

`main` is the release channel. Versions are tagged and changes are listed in [CHANGELOG.md](CHANGELOG.md), including any change to keybindings, options or the required tmux version. To pin a version with TPM, add the tag to the plugin name:

```sh
set -g @plugin 'saysjonathan/dwm.tmux#0.3.0'
```

TPM only reads the tag on install, so remove `~/.tmux/plugins/dwm.tmux` first.

Issues and pull requests are welcome. Pull requests should make one change and pass `make test`.

## Installation
### Via TPM (recommended)
Add to `~/.tmux.conf`:

```sh
set -g @plugin 'saysjonathan/dwm.tmux'
```

Reload and run `prefix-I` to fetch.

### Manual install (legacy)
To install, use the provided `Makefile`:

```sh
git clone https://github.com/saysjonathan/dwm.tmux.git
cd dwm.tmux
make
```

By default `dwm.tmux` uses `/usr/local` as its prefix. To change the prefix:

```sh
make PREFIX=$HOME
```

Ensure that `$PREFIX/bin` is in your `PATH`.

To use, source the `dwm.tmux` tmux config:

```sh
echo 'source-file /usr/local/lib/dwm.tmux' >> $HOME/.tmux.conf
```

## Usage
`dwm.tmux` defines the following command aliases, each with a default keybinding:

- `newpane` `Meta-n` Create a new pane and place it in the Main pane
- `newpanecurdir` `Meta-w` Create a new pane starting in the same directory and place it in the Main pane
- `killpane` `Meta-c` Close the current pane. If the pane is in the Main pane, close the pane and promote the first pane in the stack to the Main pane
- `movepane[0-9]` `Meta-Shift-[0-9]` Move the current pane to the specified window (shifted digits on a US keyboard)
- `nextpane` `Meta-j` Select the next pane (clockwise); swaps fullscreen pane in monocle mode
- `prevpane` `Meta-k` Select the previous pane (counterclockwise); swaps fullscreen pane in monocle mode
- `stackdown` `Meta-J` Move focused pane down the stack
- `stackup` `Meta-K` Move focused pane up the stack
- `rotateccw` `Meta-<` Rotate panes counterclockwise
- `rotatecw` `Meta->` Rotate panes clockwise
- `tile` `Meta-t` Return to tiled layout, exiting monocle if active
- `monocle` `Meta-Space` Toggle monocle mode (fullscreen current pane)
- `zoom` `Meta-Enter` Move the focused pane to the Main pane, pushing the rest down the stack. If the Main pane is focused, promote the first pane in the stack
- `decmfact` `Meta-h` Decrease the main pane space factor
- `incmfact` `Meta-l` Increase the main pane space factor
- `window[0-9]` `Meta-[0-9]` Select the target window by ID
- `newwindow` `Meta-N` Create a new window with no name, starting in the same directory as the current pane (disables `automatic-rename`)
- `killwindow` `Meta-X` Delete the current active window and renumber the remaining windows. Set `renumber-windows on` to also renumber windows closed outside of dwm.tmux
- `popupcurdir` `Meta-p` Display a floating pane popup in the current pane's directory
- `incpfact` `Meta-.` Increase the size of the focused pane in the stack, relative to the other panes
- `decpfact` `Meta-,` Decrease the size of the focused pane in the stack, relative to the other panes
- `resetpfact` `Meta-=` Reset the pfact of the focused pane

Additional keybindings are also included:
- `Meta-{` Previous window
- `Meta-}` Next window
- ``Meta-` `` Last window
- `Meta-b` Toggle the status line

The following command aliases have no default keybinding. Setting `@dwm-keys` to `all` binds the first two:

- `newpaneaside` `Meta-a` Create a new pane at the bottom of the stack
- `reorderwindows` `Meta-R` Renumber windows sequentially
- `layout` Reapply the layout to the current window
- `float` Alias for `monocle`, kept for backwards compatibility

Also defined are options to tweak behavior:

- `@mfact` Main pane space factor, the size of the Main pane as a percentage of the window width. Default `50`, set per window
- `@killlast` If value is greater than `0`, kill pane even if it is the last pane in a window. Falls back to the `killlast` environment variable from earlier versions
- `@monocle` Tracks active layout mode; 0 for tile, 1 for monocle. Set automatically but can be read to inspect current state. Use `#{?#{@monocle},[M],[]=}` to show dwm's layout symbol in the status line
- `@pfact` Per-pane stack size factor, scale 1-9, default 5. Higher values give the pane more relative height in the stack. Has no effect on the Main pane or a stack of one
- `@popup-width`, `@popup-height` Size of the `popupcurdir` popup in columns/rows or a percentage, default `80%`
- `@popup-x`, `@popup-y` Position of the `popupcurdir` popup, default `C` (centred). Takes the same values as `display-popup -x` and `-y`
- `@dwm-keys` Keybindings to set: `default`, `all` (also bind `newpaneaside` and `reorderwindows`) or `none`. Must be set before dwm.tmux is loaded. Removing keybindings needs a tmux restart

### Customizations
Keybindings and default values can be set in a configuration file. When using TPM, keybindings must be set after the `run '~/.tmux/plugins/tpm/tpm'` line in `~/.tmux.conf`. Options can go before or after it, except `@dwm-keys`, which must go before.

The default keybindings follow dwm. Commands from dwm patches have no default keybinding unless `@dwm-keys` is set to `all`.

Examples:

```
set-option -g @killlast 1 # kill pane even if it's the last
set-option -wg @mfact 60
set-option -wg @pfact 4
set-option -g @popup-width 90%
set-option -g @dwm-keys all # before the TPM line
bind -n M-q killpane
bind -n M-w newpanecurdir
```

Keybindings are set in the root table, so they take precedence over programs running in a pane. Some overlap with readline and Emacs (`Meta-b`, `Meta-.`, `Meta-c`, `Meta-l`, `Meta-t`, `Meta-<`, `Meta->`, `Meta-0`–`Meta-9`). To free one up, unbind it after dwm.tmux is loaded:

```
unbind -n M-b
```
