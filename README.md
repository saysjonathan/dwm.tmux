dwm.tmux
===
[dwm](http://dwm.suckless.org/)-inspired tiling pane and window manager for Tmux.

![](https://raw.githubusercontent.com/saysjonathan/dwm.tmux/master/screenshot.png)

## Support
dwm.tmux is a personal tool, shared as is and maintained as time allows.

- tmux: it aims to work on the two latest tmux releases, currently 3.7 and 3.8, and is tested on 3.8. The minimum is tmux 3.2; releases before 3.8 are not tested. Raising the minimum gets a changelog entry.
- Terminal: the default keys are Meta (Alt) chords with no prefix, so the terminal has to send Meta; on macOS, set Option to act as Meta. The `movepane` keys assume a US keyboard layout.
- tmux configuration: `base-index` and `pane-base-index` can be 0 or 1.
- Releases: `main` is the release channel, and every change on it passes `make test`. Versions are tagged, and [CHANGELOG.md](CHANGELOG.md) lists what changed in each, including every change to a default key, option name or install path. To stay on a version, pin its tag with TPM, for example `set -g @plugin 'saysjonathan/dwm.tmux#0.3.0'`. TPM reads the tag only when it installs the plugin, so remove an existing copy first.
- Issues and pull requests are welcome; replies may take a while. A pull request should make one change and pass `make test`, which runs its own tmux server and leaves your sessions alone.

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
- `movepane[0-9]` `Meta-Shift-[0-9]` Move the current pane to the specified window. The keys are the shifted digits of a US layout (`Meta-)`, `Meta-!`, `Meta-@` … `Meta-(`); on other layouts, rebind them
- `nextpane` `Meta-j` Select the next pane (clockwise); swaps fullscreen pane in monocle mode
- `prevpane` `Meta-k` Select the previous pane (counterclockwise); swaps fullscreen pane in monocle mode
- `stackdown` `Meta-J` Move focused pane down the stack
- `stackup` `Meta-K` Move focused pane up the stack
- `rotateccw` `Meta-<` Rotate panes counterclockwise
- `rotatecw` `Meta->` Rotate panes clockwise
- `tile` `Meta-t` Return to tiled layout, exiting monocle if active
- `monocle` `Meta-Space` Toggle monocle mode (fullscreen current pane)
- `zoom` `Meta-Enter` Move the focused pane to the Main pane, shifting the others down the stack. If the Main pane is focused, promote the top of the stack
- `decmfact` `Meta-h` Decrease the main pane space factor
- `incmfact` `Meta-l` Increase the main pane space factor
- `window[0-9]` `Meta-[0-9]` Select the target window by ID
- `newwindow` `Meta-N` Create a new window starting in the same directory as the current pane. The window gets an empty name, which also turns off `automatic-rename` for it
- `killwindow` `Meta-X` Delete the current active window and renumber the remaining windows to close the gap. Windows closed any other way (a shell exiting, tmux's own `kill-window`) keep their numbers; set tmux's `renumber-windows on` to renumber those too
- `popupcurdir` `Meta-p` Display a floating pane popup in the current pane's directory
- `incpfact` `Meta-.` Increase the size of the focused pane in the stack, relative to the other panes
- `decpfact` `Meta-,` Decrease the size of the focused pane in the stack, relative to the other panes
- `resetpfact` `Meta-=` Reset the pfact of the focused pane

Additional keybindings for tmux's own commands are also included:
- `Meta-{` Previous window
- `Meta-}` Next window
- ``Meta-` `` Last window
- `Meta-b` Toggle the status line

The following command aliases have no default keybinding; with `@dwm-keys` set to `all`, the first two get the key shown:

- `newpaneaside` `Meta-a` Create a new pane at the bottom of the stack, leaving the Main pane in place
- `reorderwindows` `Meta-R` Renumber windows sequentially, closing gaps in window indices
- `layout` Reapply the layout to the current window
- `float` Older name for `monocle`, kept for compatibility

Also defined are options to tweak behavior:

- `@mfact` Window option: size of the main pane as a percentage of the window width, default `50`
- `@killlast` If value is greater than `0`, kill pane even if it is the last pane in a window. The `killlast` environment variable of earlier versions is still read when `@killlast` is unset
- `@monocle` Window option tracking the layout mode; 0 for tile, 1 for monocle. Set automatically but can be read to inspect current state, for example in a status line: `#{?#{@monocle},[M],[]=}`
- `@pfact` Pane option, stack size factor on a scale of 1-9, with a window-global default of `5`. Higher values give the pane more relative height in the stack. It has no visible effect while the stack holds a single pane, or on the Main pane until that pane moves into the stack
- `@popup-width`, `@popup-height` Size of the `popupcurdir` popup, in columns/rows or as a percentage, default `80%`
- `@popup-x`, `@popup-y` Position of the `popupcurdir` popup, default `C` (centred). Accepts the values `display-popup` takes for `-x` and `-y`
- `@dwm-keys` Which keys the plugin binds: unset or `default` for the keys above, `all` to also bind the commands without a default key, `none` for no keys at all (the commands stay available to bind yourself). It is read when the plugin loads, so set it before the TPM line or the `source-file` line. Reloading the configuration adds keys but does not remove keys already bound: after switching to `default` or `none`, restart tmux or unbind them

### Customizations
Keybindings and default values can be set in a configuration file. When using TPM, keybindings must be set after the `run '~/.tmux/plugins/tpm/tpm'` line in `~/.tmux.conf`; options can be set before or after it, except `@dwm-keys`, which has to come before it.

The default keys follow dwm itself. Commands that come from dwm patches get a command alias and no default key; `set -g @dwm-keys all` binds them too.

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

The default bindings are in tmux's root table and take no prefix, so programs running in a pane never receive those keys. Several are also readline and Emacs bindings, among them `Meta-b`, `Meta-.`, `Meta-c`, `Meta-l`, `Meta-t`, `Meta-<`, `Meta->` and `Meta-0`–`Meta-9`. To hand a key back, unbind it after the plugin loads, for example `unbind -n M-b`.

## Details

Similar to dwm, windows are always organized as follows:

```
 ====================================
|                 |        S1        |
|                 |==================
|      M(0)       |        S2        |
|                 |==================
|                 |        S3        |
 ====================================
```

A large Main pane is placed on the left side of the screen while a stack of smaller panes is placed on the right. The Main pane is always the first pane (0, or 1 with `pane-base-index 1`), while the stack of panes is numbered sequentially in ascending order.
