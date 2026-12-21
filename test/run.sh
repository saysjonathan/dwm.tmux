#!/bin/sh
# dwm.tmux test suite. Every case runs on a private tmux server with no user config.
#
#   make test                 run every case
#   sh test/run.sh WORD...    run the cases whose name or description contains a WORD

set -u

R=$(cd "$(dirname "$0")/.." && pwd)
[ -x "$R/bin/dwm.tmux" ] && [ -f "$R/lib/dwm.tmux" ] || { echo "plugin not found under $R"; exit 1; }
S=dwmtest
TMPD=$(mktemp -d "${TMPDIR:-/tmp}/dwmtest.XXXXXX") || exit 1
# A private socket directory keeps the user's own tmux servers out of reach
export TMUX_TMPDIR="$TMPD"
unset TMUX TMUX_PANE
# Earlier plugin versions export these into every pane; a test server would inherit them
unset killlast tmuxdwm_version
trap 'tmux -L "$S" kill-server 2>/dev/null; rm -rf "$TMPD"' EXIT
trap 'exit 130' INT TERM

T() { tmux -L "$S" "$@"; }

# Start a server with one 200x50 session running cat
server() {
  T kill-server 2>/dev/null
  T -f /dev/null new-session -d -s t -x 200 -y 50 cat
  T set -g default-command cat
}

# Load the plugin the way the manual install does
load() {
  T set -g @dwm-tmux-bin "$R/bin/dwm.tmux"
  T source-file "$R/lib/dwm.tmux"
}

fresh() { server; load; }

join() { tr '\n' ' ' | sed 's/ $//'; }

# Pane sizes in index order, e.g. "99x50 100x25 100x24"
sizes() { T list-panes -t "${1:-:}" -F '#{pane_width}x#{pane_height}' | join; }

# Pane ids in index order, * marks the active pane
order() { T list-panes -t "${1:-:}" -F '#{pane_id}#{?pane_active,*,}' | join; }

windows() { T list-windows -F '#{window_index}' | join; }

panes() { T display -p -t "${1:-:}" '#{window_panes}'; }

# "@monocle zoomed", e.g. "1 1" in monocle
mode() { T display -p -t "${1:-:}" '#{?@monocle,1,0} #{window_zoomed_flag}'; }

# Five panes in index order %0 %4 %3 %2 %1, main focused
five() {
  fresh
  T split-window -t :.0; T split-window -t :.0; T split-window -t :.0; T split-window -t :.0
  T select-pane -t :.0
  T layout
}

# check DESCRIPTION EXPECTED ACTUAL
check() {
  [ "$2" = "$3" ] && return 0
  printf '  %s\n    expected: %s\n    actual:   %s\n' "$1" "$2" "$3"
  failed=1
}

# Command bound to a root-table key, empty if unbound
binding() { T list-keys -T root "$1" 2>/dev/null | awk '{ $1 = $2 = $3 = $4 = ""; sub(/^ +/, ""); print }'; }

# Ends the current case as skipped
skip() { echo "$1"; exit 77; }

# yes if the shell condition holds
is() { if "$@"; then echo yes; else echo no; fi; }

# --- Plugin loading ---------------------------------------------------------------------

c_tpm_glob() {
  # TPM executes every *.tmux file at the plugin root on each tmux start
  check "only the entry point matches TPM's *.tmux glob" "$R/dwm.tmux" "$(echo "$R"/*.tmux)"
}

c_tpm_entry() {
  server
  T run-shell "$R/dwm.tmux"
  check "entry point sets the bin path" "$R/bin/dwm.tmux" "$(T show -gv @dwm-tmux-bin)"
  T newpane
  check "aliases work after the entry point" "2" "$(panes)"
}

c_bindings() {
  fresh
  check "M-J moves the pane down the stack" 'run-shell "#{@dwm-tmux-bin} stackdown"' "$(binding M-J)"
  check "M-K moves the pane up the stack" 'run-shell "#{@dwm-tmux-bin} stackup"' "$(binding M-K)"
  check "M-{ previous window" "select-window -t :-" "$(binding 'M-{')"
  check "M-} next window" "select-window -t :+" "$(binding 'M-}')"
  # ESC [ and ESC ] start escape sequences; tmux turns unrecognised ones into these keys
  check "M-[ and M-] unbound" "/" "$(binding 'M-[')/$(binding 'M-]')"
}

# Root-table keys not in the sorted key list in file $1, e.g. "M-a M-n"
added_keys() { T list-keys -T root | awk '{ print $4 }' | sort | comm -13 "$1" - | join; }

c_keys() {
  server; T list-keys -T root | awk '{ print $4 }' | sort >"$TMPD/native"
  load; unset_keys=$(added_keys "$TMPD/native")
  check "unset: M-a and M-R unbound" "/" "$(binding M-a)/$(binding M-R)"
  server; T set -g @dwm-keys default; load
  check "default: same keys as unset" "$unset_keys" "$(added_keys "$TMPD/native")"
  server; T set -g @dwm-keys all; load
  check "all: M-a newpaneaside" 'run-shell "#{@dwm-tmux-bin} newpaneaside"' "$(binding M-a)"
  check "all: M-R reorderwindows" "move-window -r" "$(binding M-R)"
  check "all: default keys too" 'run-shell "#{@dwm-tmux-bin} newpane"' "$(binding M-n)"
  server; T set -g @dwm-keys none; load
  check "none: no keys added" "" "$(added_keys "$TMPD/native")"
  T newpane
  check "none: commands still work" "2" "$(T display -p '#{window_panes}')"
}

c_usage() {
  out=$("$R/bin/dwm.tmux" 2>&1); rc=$?
  check "no command is an error" "yes" "$(is [ $rc -ne 0 ])"
  check "usage names the script" "usage: dwm.tmux command" "$out"
}

c_user_hook() {
  server; T set-hook -g pane-exited 'display-message "user hook"'; load
  case $(T show-hooks -g pane-exited) in *'user hook'*) got=yes;; *) got=no;; esac
  check "user's pane-exited hook survives loading" "yes" "$got"
}

c_environment() {
  fresh
  check "no plugin variables in the global environment" "0" \
    "$(T show-environment -g | grep -c -E '^(killlast|tmuxdwm_version)=')"
  check "version is an option" "yes" "$(is [ -n "$(T show -gv @dwm-tmux-version)" ])"
}

c_options_before_loading() {
  server; T set -wg @mfact 65; T set -g @popup-width 50%; load
  check "@mfact set before loading survives" "65" "$(T show -wgv @mfact)"
  check "@popup-width set before loading survives" "50%" "$(T show -gv @popup-width)"
}

# --- Panes ------------------------------------------------------------------------------

c_newpane() {
  fresh; T newpane; T newpane
  check "new pane is main and focused" "%2* %1 %0" "$(order)"
  check "main at 50%, stack even" "99x50 100x25 100x24" "$(sizes)"
}

c_newpanecurdir() {
  T kill-server 2>/dev/null
  T -f /dev/null new-session -d -s t -x 200 -y 50 -c /usr cat; T set -g default-command cat; load
  T newpanecurdir
  check "new pane is main and focused" "%1* %0" "$(order)"
  check "new pane in the current pane's directory" "/usr" "$(T display -p -t %1 '#{pane_current_path}')"
}

c_newpane_marked() {
  fresh; T newpane; T new-window cat; T newpane; T select-pane -m -t :1.1
  marked=$(order :1); T select-window -t :0
  T newpane
  check "marked pane's window untouched" "$marked" "$(order :1)"
  check "pane added to the current window" "3" "$(panes :0)"
}

c_newpaneaside() {
  fresh; T newpane; T newpane; T newpaneaside
  check "new pane is last and focused" "%2 %1 %0 %3*" "$(order)"
  check "main kept, stack even" "99x50 100x16 100x16 100x16" "$(sizes)"
}

c_newpaneaside_short_last() {
  fresh; T newpane; T newpane; T newpane; T newpane
  T set -p -t :.1 @pfact 9; T set -p -t :.2 @pfact 9; T set -p -t :.3 @pfact 9
  T set -p -t :.4 @pfact 1; T layout
  T newpaneaside
  check "a pane is added below a 1-row last pane" "6" "$(panes)"
}

c_killpane() {
  fresh; T killpane
  check "last pane kept with killlast 0" "1" "$(panes)"
  T setenv -g killlast 1; T new-window cat; T killpane
  check "window killed with killlast 1" "0" "$(windows)"
}

c_killlast_option() {
  fresh; T set -g @killlast 1; T new-window cat; T killpane
  check "window killed with @killlast 1" "0" "$(windows)"
  fresh; T setenv -g killlast 1; T set -g @killlast 0; T killpane
  check "@killlast 0 wins over the environment variable" "1" "$(panes)"
}

c_stack() {
  fresh; T newpane; T newpane; T newpane
  T select-pane -t :.1; T stackdown
  check "stackdown moves the pane down" "%3 %1 %2* %0" "$(order)"
  T stackup
  check "stackup moves it back" "%3 %2* %1 %0" "$(order)"
  T select-pane -t :.0; T stackdown
  check "main is not moved" "%3* %2 %1 %0" "$(order)"
}

c_pfact() {
  fresh; T newpane; T newpane; T newpane; T newpane
  T set -p -t :.1 @pfact 9; T layout
  h1=$(T display -p -t :.1 '#{pane_height}'); h2=$(T display -p -t :.2 '#{pane_height}')
  check "pane with pfact 9 is taller than one with 5" "yes" "$(is [ "$h1" -gt "$h2" ])"
}

c_monocle_native_zoom() {
  fresh; T newpane; T newpane; T newpane
  T resize-pane -Z; T monocle
  check "prefix z then monocle" "1 1" "$(mode)"
  T monocle
  check "one more monocle" "0 0" "$(mode)"
}

c_monocle_mfact() {
  fresh; T newpane; T newpane; T newpane
  T monocle; T incmfact
  check "monocle then incmfact" "1 1" "$(mode)"
  T decmfact; T decmfact
  check "then decmfact twice" "1 1" "$(mode)"
  T monocle
  check "one more monocle" "0 0" "$(mode)"
  check "@mfact changes kept" "89x50" "$(T display -p -t :.0 '#{pane_width}x#{pane_height}')"
}

c_monocle_kill_pane() {
  fresh; T newpane; T newpane; T newpane
  T monocle; T kill-pane; T monocle
  check "native kill-pane then monocle" "0 0" "$(mode)"
  T monocle
  check "one more monocle" "1 1" "$(mode)"
}

c_monocle_nextpane() {
  fresh; T newpane; T newpane; T monocle
  T nextpane
  check "nextpane keeps zoom" "1 1" "$(mode)"
  check "nextpane moves focus" "%2 %1* %0" "$(order)"
  T prevpane
  check "prevpane keeps zoom" "1 1" "$(mode)"
  check "prevpane moves focus" "%2* %1 %0" "$(order)"
  T monocle; T nextpane
  check "nextpane when tiled stays tiled" "0 0" "$(mode)"
}

c_tile_after_monocle() {
  fresh; T newpane; T newpane; T newpane; T newpane
  T set -p -t :.1 @pfact 9; T layout; want=$(sizes)
  T monocle; T tile
  check "monocle then tile gives the layout heights" "$want" "$(sizes)"
}

c_killlast_unset() {
  fresh; T newpane; T set-environment -gu killlast; T layout
  check "main pane width with killlast unset" "99" "$(T display -p -t :.0 '#{pane_width}')"
}

c_hook_window() {
  fresh; T newpane; T newpane; T newpane; T new-window cat; T newpane; T newpane
  T resize-pane -t :1.0 -x 30
  T set-hook -g 'pane-exited[200]' 'wait-for -S hookdone'
  # Releases the wait below if the hook never fires; killing it also stops its sleep
  (trap 'kill $! 2>/dev/null; exit' TERM; sleep 5 & wait $!; T wait-for -S hookdone 2>/dev/null) &
  guard=$!
  T send-keys -t :0.0 C-d; T wait-for hookdone
  kill "$guard" 2>/dev/null
  check "pane exited" "3" "$(panes :0)"
  check "window that lost the pane is retiled" "99" "$(T display -p -t :0.0 '#{pane_width}')"
  check "current window is left alone" "30" "$(T display -p -t :1.0 '#{pane_width}')"
}

# tmux's own sizes for the current panes: main-vertical at the window's main-pane-width,
# tiled panes only
native_sizes() {
  T select-layout main-vertical
  T list-panes -F '#{?pane_floating_flag,,#{pane_width}x#{pane_height}}' | grep . | join
}

c_pfact_equal() {
  fresh; T newpane; T newpane; T newpane; T newpane; got=$(sizes)
  check "equal pfacts give tmux's own heights" "$(native_sizes)" "$got"
  fresh; T set -g pane-border-status top; T newpane; T newpane; T newpane; T newpane; got=$(sizes)
  check "same with pane-border-status top" "$(native_sizes)" "$got"
}

# Tiled stack panes more than one line away from their exact share, as index:height, or "none"
off_share() {
  T list-panes -F '#{?pane_floating_flag,1,0} #{pane_index} #{pane_height} #{@pfact}' |
    grep '^0 ' | cut -d' ' -f2- | {
    read -r _; total=0 sum=0 rows=
    while read -r i h f; do total=$((total + h)); sum=$((sum + f)); rows="$rows $i:$h:$f"; done
    off=
    for r in $rows; do
      i=${r%%:*}; r=${r#*:}; h=${r%%:*}; f=${r#*:}
      d=$((h * sum - total * f)); [ $d -lt 0 ] && d=$((-d))
      [ $d -ge "$sum" ] && off="$off $i:$h"
    done
    echo "${off:- none}" | sed 's/^ //'
  }
}

c_pfact_proportion() {
  fresh; T newpane; T newpane; T newpane; T newpane
  T set -p -t :.1 @pfact 9; T layout
  check "pfacts 9 5 5 5: every pane within one line" "none" "$(off_share)"
  T set -p -t :.3 @pfact 2; T layout
  check "pfacts 9 5 2 5: every pane within one line" "none" "$(off_share)"
}

c_pfact_floating() {
  T list-commands new-pane >/dev/null 2>&1 || skip "floating panes need tmux 3.7"
  fresh; T newpane; T newpane; T new-pane cat
  float=$(T display -p '#{pane_id}'); fmt='#{pane_width}x#{pane_height}@#{pane_left},#{pane_top}'
  before=$(T display -p -t "$float" "$fmt")
  T newpane; T set -p -t :.1 @pfact 9; T layout
  check "floating pane untouched" "$before" "$(T display -p -t "$float" "$fmt")"
  check "tiled stack within one line of exact" "none" "$(off_share)"
  T set -p -t :.1 @pfact 5; T layout
  got=$(T list-panes -F '#{?pane_floating_flag,,#{pane_width}x#{pane_height}}' | grep . | join)
  check "tiled panes get tmux's own heights" "$(native_sizes)" "$got"
}

c_native_layout() {
  fresh; T newpane; T newpane; T set -w @mfact 60; T layout; want=$(sizes)
  T select-layout main-vertical
  check "tmux's own main-vertical keeps the plugin's layout" "$want" "$(sizes)"
  T incmfact; want=$(sizes)
  T select-layout main-vertical
  check "same after incmfact" "$want" "$(sizes)"
}

c_resetpfact() {
  fresh; T set -wg @pfact 4; T newpane; T newpane; T newpane
  T select-pane -t :.1; T incpfact; T incpfact; T resetpfact; got=$(sizes)
  check "pane option removed" "" "$(T show -pqv -t :.1 @pfact)"
  check "pane follows the changed default" "4" "$(T display -p -t :.1 '#{@pfact}')"
  check "heights back to tmux's own" "$(native_sizes)" "$got"
}

c_pfact_back_to_equal() {
  fresh; T newpane; T newpane; T newpane
  T select-pane -t :.1; T incpfact; T decpfact; got=$(sizes)
  check "decpfact back to equal pfacts gives tmux's own heights" "$(native_sizes)" "$got"
  T monocle; T incpfact
  check "monocle kept after incpfact" "1 1" "$(mode)"
  check "focus kept" "1" "$(T display -p '#{pane_index}')"
  T tile
  check "pfact applied on leaving monocle" "none" "$(off_share)"
  T select-pane -t :.1; T decpfact; got=$(sizes)
  check "back to equal again" "$(native_sizes)" "$got"
}

c_monocle() {
  fresh; T newpane; T newpane
  T monocle; check "monocle zooms" "1 1" "$(mode)"
  T monocle; check "monocle again unzooms" "0 0" "$(mode)"
  T monocle; T tile; check "tile leaves monocle" "0 0" "$(mode)"
}

# Plugin commands on a fresh server with the given pane-base-index; prints the results.
# Panes are addressed by id so the sequence is the same whatever the index base.
base_sequence() {
  T kill-server 2>/dev/null
  T -f /dev/null start-server \; set -wg pane-base-index "$1" \; \
    new-session -d -s t -x 200 -y 50 cat
  T set -g default-command cat; load
  T newpane; T newpanecurdir; T newpaneaside; T newpane
  echo "new: $(order) $(sizes)"
  T set -p -t %1 @pfact 9; T layout
  echo "pfact: $(sizes)"
  T select-pane -t %2; T stackdown; T stackup; T stackup
  echo "stack: $(order)"
  T select-pane -t %0; T stackup
  echo "stackup at top: $(order)"
  T incmfact; T decmfact; T decmfact
  echo "mfact: $(sizes)"
  T rotatecw; T rotateccw; T rotateccw
  echo "rotate: $(order) $(sizes)"
  T zoom
  echo "zoom: $(order)"
  T monocle; T newpane; T tile
  echo "monocle, newpane, tile: $(mode) $(order) $(sizes)"
  T killpane
  echo "killpane: $(order) $(sizes)"
  T movepane1
  echo "movepane: $(windows) / $(sizes :0) / $(order :1)"
}

c_pane_base_index() {
  want=$(base_sequence 0); got=$(base_sequence 1)
  check "same results under pane-base-index 0 and 1" "$want" "$got"
}

# --- zoom -------------------------------------------------------------------------------

c_zoom_stack() {
  five; T select-pane -t :.3; T zoom
  check "focused pane to main, others shift down" "%2* %0 %4 %3 %1" "$(order)"
}

c_zoom_main() {
  five; T zoom
  check "main focused promotes the top of the stack" "%4* %0 %3 %2 %1" "$(order)"
}

c_zoom_marked() {
  five; T select-pane -m -t :.4; T select-pane -t :.2; T zoom
  check "focused pane moved, not the marked one" "%3* %0 %4 %2 %1" "$(order)"
}

c_zoom_single() {
  fresh; T zoom
  check "single pane unchanged" "%0*" "$(order)"
}

# --- movepane ---------------------------------------------------------------------------

c_movepane_source() {
  fresh; T newpane; T newpane; T newpane; T new-window cat; T newpane; T select-window -t :0
  T movepane1
  check "source window retiled" "99x50 100x25 100x24" "$(sizes :0)"
}

c_movepane_mfact() {
  fresh; T newpane; T newpane; T new-window cat; T newpane; T set -w @mfact 30; T layout
  T select-window -t :0; T incmfact; T incmfact; T incmfact; T incmfact
  T movepane1
  check "destination tiled with its own @mfact" "59x50 140x25 140x24" "$(sizes :1)"
  check "source tiled with its own @mfact" "139x50 60x50" "$(sizes :0)"
}

c_movepane_monocle() {
  fresh; T newpane; T newpane; T new-window cat; T newpane; T select-window -t :0; T monocle
  T movepane1
  check "source stays in monocle" "1 1" "$(mode :0)"
  check "destination stays tiled" "0 0" "$(mode :1)"
}

c_movepane_marked() {
  fresh; T newpane; T new-window cat; T newpane; T new-window cat
  T select-pane -m -t :1.1; T select-window -t :0
  marked=$(order :1); focused=$(T display -p '#{pane_id}')
  T movepane2
  check "marked pane's window untouched" "$marked" "$(order :1)"
  check "focused pane moved to window 2" "2" "$(T display -p -t "$focused" '#{window_index}')"
}

c_movepane_new_window() {
  fresh; T newpane; T newpane; focused=$(T display -p '#{pane_id}')
  T movepane6
  check "window 6 created" "0 6" "$(windows)"
  check "window 6 holds only the moved pane" "$focused*" "$(order :6)"
  check "source retiled" "99x50 100x50" "$(sizes :0)"
}

c_movepane_current_window() {
  fresh; T newpane; T movepane0
  check "no-op" "0 / %1* %0" "$(windows) / $(order)"
}

# --- Windows ----------------------------------------------------------------------------

c_window_select() {
  fresh; T new-window cat; T window0
  check "window0 selects window 0" "0" "$(T display -p '#{window_index}')"
  # Through run-shell a failure is a script error, shown in view-mode when bound to a key
  case $(T window5 2>&1) in *returned*) got=script;; *) got=tmux;; esac
  check "missing window fails in tmux, not in the script" "tmux" "$got"
  check "current window unchanged" "0" "$(T display -p '#{window_index}')"
}

c_newwindow() {
  T kill-server 2>/dev/null
  T -f /dev/null new-session -d -s t -x 200 -y 50 -c /usr cat; T set -g default-command cat; load
  T newwindow
  check "new window, current" "1" "$(T display -p '#{window_index}')"
  check "empty name, pane's directory" "[] /usr" "$(T display -p '[#{window_name}] #{pane_current_path}')"
}

c_killwindow() {
  fresh; T new-window cat; T new-window -t :7 cat; T select-window -t :1; T killwindow
  check "0 1 7 minus 1" "0 1" "$(windows)"
  fresh; T new-window -t :3 cat; T new-window -t :5 cat; T select-window -t :0; T killwindow
  check "0 3 5 minus 0" "0 1" "$(windows)"
  T kill-server
  T -f /dev/null start-server \; set -g base-index 1 \; new-session -d -s t -x 200 -y 50 cat
  T set -g default-command cat; load
  T new-window cat; T new-window cat; T select-window -t :1; T killwindow
  check "1 2 3 minus 1 with base-index 1" "1 2" "$(windows)"
}

c_killwindow_last() {
  fresh; T new-window -t :5 cat; T new-session -d -s u cat
  # Without a client, the most recently created session is the current one
  check "precondition: u is current" "u" "$(T display -p '#{session_name}')"
  T killwindow
  check "session u gone" "t" "$(T list-sessions -F '#{session_name}')"
  check "session t not renumbered" "0 5" "$(T list-windows -t t -F '#{window_index}' | join)"
}

c_killpane_killlast_compacts() {
  fresh; T set -g @killlast 1; T new-window cat; T new-window cat; T select-window -t :1
  T killpane
  check "window renumbered after killing its last pane" "0 1" "$(windows)"
}

c_reorderwindows() {
  fresh; T new-window -t :3 cat; T new-window -t :5 cat; T reorderwindows
  check "indices compacted" "0 1 2" "$(windows)"
}

c_popup_options() {
  # A tmux wrapper on the server's PATH logs the display-popup command line. There is no
  # attached client, so the popup itself fails; the command line is what is checked.
  real=$(command -v tmux)
  mkdir -p "$TMPD/shim"
  cat >"$TMPD/shim/tmux" <<EOF
#!/bin/sh
case "\$*" in *display-popup*) printf '%s\n' "\$*" >"$TMPD/popup.log";; esac
exec "$real" "\$@"
EOF
  chmod +x "$TMPD/shim/tmux"
  T kill-server 2>/dev/null
  PATH="$TMPD/shim:$PATH" tmux -L "$S" -f /dev/null new-session -d -s t -x 200 -y 50 cat
  load
  base='display-popup -E -d #{pane_current_path}'
  T popupcurdir
  check "defaults passed" "$base -w 80% -h 80% -x C -y C" "$(cat "$TMPD/popup.log")"
  T set -g @popup-x 0; T popupcurdir
  check "a value of 0 is passed" "$base -w 80% -h 80% -x 0 -y C" "$(cat "$TMPD/popup.log")"
  T set -gu @popup-width; T set -gu @popup-height; T set -gu @popup-x; T set -gu @popup-y
  T popupcurdir
  check "unset options are not passed" "$base" "$(cat "$TMPD/popup.log")"
}

c_popup_builtin() {
  fresh; T bind -n F12 popup -E -w 80% lazygit
  case $(T list-keys -T root F12) in *display-popup*) got=yes;; *) got=no;; esac
  check "user binding to popup is stored as display-popup" "yes" "$got"
}

# --- Runner -----------------------------------------------------------------------------

n=0 passed=0 failures=0 skipped=0

# run FUNCTION DESCRIPTION
run() {
  if [ -n "$filter" ]; then
    match=0
    for w in $filter; do
      case "$1 $2" in *"$w"*) match=1;; esac
    done
    [ $match -eq 1 ] || return 0
  fi
  n=$((n + 1))
  (failed=0; "$1"; exit $failed) >"$TMPD/out" 2>&1
  case $? in
    0) passed=$((passed + 1)); echo "ok $n - $2";;
    77) skipped=$((skipped + 1)); echo "ok $n - $2 # SKIP $(cat "$TMPD/out")";;
    *) failures=$((failures + 1)); echo "not ok $n - $2"; cat "$TMPD/out";;
  esac
}

filter="$*"
command -v tmux >/dev/null || { echo "tmux not found"; exit 1; }
echo "# $(tmux -V), $(uname -s)"

run c_tpm_glob "TPM: only the entry point is a *.tmux file"
run c_tpm_entry "TPM: entry point loads the plugin"
run c_bindings "default key bindings"
run c_keys "@dwm-keys: default, all, none"
run c_usage "usage without a command"
run c_user_hook "user pane-exited hook survives loading"
run c_environment "no environment variables"
run c_options_before_loading "options set before loading survive"
run c_newpane "newpane"
run c_newpanecurdir "newpanecurdir"
run c_newpane_marked "newpane with a marked pane"
run c_newpaneaside "newpaneaside"
run c_newpaneaside_short_last "newpaneaside below a short last pane"
run c_killpane "killpane and killlast"
run c_killlast_option "@killlast"
run c_stack "stackup and stackdown"
run c_pfact "pfact weights the stack"
run c_pfact_equal "equal pfacts give tmux's own heights"
run c_pfact_proportion "pfacts within one line of exact"
run c_pfact_floating "pfacts leave floating panes alone"
run c_native_layout "layout matches tmux's own main-vertical"
run c_resetpfact "resetpfact returns to the default"
run c_pfact_back_to_equal "pfact back to equal re-evens the stack"
run c_monocle "monocle and tile"
run c_monocle_native_zoom "monocle after native zoom"
run c_monocle_mfact "monocle survives incmfact and decmfact"
run c_monocle_kill_pane "monocle after native kill-pane"
run c_monocle_nextpane "nextpane and prevpane in monocle"
run c_tile_after_monocle "tile after monocle applies pfacts"
run c_killlast_unset "layout with killlast unset"
run c_hook_window "pane-exited hook retiles the window that lost the pane"
run c_pane_base_index "pane-base-index 1"
run c_zoom_stack "zoom from the stack"
run c_zoom_main "zoom with main focused"
run c_zoom_marked "zoom with a marked pane"
run c_zoom_single "zoom with one pane"
run c_movepane_source "movepane retiles the source"
run c_movepane_mfact "movepane uses each window's @mfact"
run c_movepane_monocle "movepane keeps monocle state"
run c_movepane_marked "movepane with a marked pane"
run c_movepane_new_window "movepane to a missing window"
run c_movepane_current_window "movepane to the current window"
run c_window_select "window N"
run c_newwindow "newwindow"
run c_killwindow "killwindow compacts window indices"
run c_killwindow_last "killwindow on the session's last window"
run c_killpane_killlast_compacts "killpane with @killlast compacts window indices"
run c_reorderwindows "reorderwindows"
run c_popup_options "popup options"
run c_popup_builtin "tmux's own popup is not shadowed"

echo "# $passed passed, $failures failed, $skipped skipped"
[ $failures -eq 0 ]
