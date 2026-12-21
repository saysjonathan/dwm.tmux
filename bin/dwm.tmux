#!/bin/sh

# Create a new pane in the current window
newpane() {
  # -b puts the new pane first; no swap, so a marked pane is not involved
  tmux \
    split-window -b -t ":.$base"\; \
    $layout

  applypfacts
}

# Create a new pane in the current directory in the current window
newpanecurdir() {
  tmux \
    split-window -b -t ":.$base" -c "#{pane_current_path}"\; \
    $layout

  applypfacts
}

# Create a new pane at the bottom of the stack
newpaneaside() {
  # Even out the stack first, a low pfact can leave the last pane too short to split
  tmux \
    select-layout main-vertical\; \
    split-window -t ":.$last"

  # Separate call so the layout is restored even if the split fails
  tmux $layout
  applypfacts
}

# Kill the focused pane
killpane() {
  if [ $window_panes -gt 1 ]; then
    tmux kill-pane -t :.\; $layout
    applypfacts
  else
    # Only kill the last pane if $killlast is set
    if [ $killlast -ne 0 ]; then
      killwindow
    fi
  fi
}

# Move focus to the next pane sequentially
nextpane() {
  # -Z keeps the window zoomed if it is
  tmux select-pane -Z -t :.+
}

# Move focus to the previous pane sequentially
prevpane() {
  tmux select-pane -Z -t :.-
}

# Move the focused pane up the stack
stackup() {
  # Guard against moving main or the top of the stack
  if [ "$pane_index" -gt "$top" ]; then
    tmux swap-pane -U\; $layout
    applypfacts
  fi
}

# Move the focused pane down the stack
stackdown() {
  # Guard against moving the last pane or main
  if [ "$pane_index" -lt "$last" ] && [ "$pane_index" -ge "$top" ]; then
    tmux swap-pane -D\; $layout
    applypfacts
  fi
}

# Move the focused pane to a specific window
movepane() {
  window=$1
  set -- $(tmux display -p "#{window_id} #{pane_id} #{window_index}")
  src=$1
  pane=$2

  # Moving to the current window is a no-op
  [ "$3" = "$window" ] && return

  # Pane ids keep a marked pane from being moved instead of the focused one
  if tmux has-session -t ":$window" 2>/dev/null; then
    tmux join-pane -s "$pane" -t ":$window"
  else
    tmux break-pane -s "$pane" -t ":$window"
  fi

  # Retile both windows, each with its own state
  dst=$(tmux display -p -t "$pane" "#{window_id}")
  [ "$dst" = "$src" ] || retile "$src"
  retile "$dst"
}

# Increase the pfact of the focused pane
incpfact() {
  pfact=$(tmux display -p "#{@pfact}")
  fact=$((pfact + 1))
  if [ $fact -le 9 ]; then
    tmux set-option -p @pfact $fact
    applypfacts
  fi
}

# Decrease the pfact of the focused pane
decpfact() {
  pfact=$(tmux display -p "#{@pfact}")
  fact=$((pfact - 1))
  if [ $fact -ge 1 ]; then
    tmux set-option -p @pfact $fact
    applypfacts
  fi
}

# Reset the pfact of the focused pane
resetpfact() {
  tmux set-option -p @pfact 5
  applypfacts
}

# Rotate the panes in the current window counterclockwise
rotateccw() {
  tmux rotate-window -U\; select-pane -t ":.$base"\; $layout
  applypfacts
}

# Rotate the panes in the current window clockwise
rotatecw() {
  tmux rotate-window -D\; select-pane -t ":.$base"\; $layout
  applypfacts
}

# Move the focused pane to main, the others shift down the stack.
# With main focused, promote the top of the stack instead.
zoom() {
  [ "$window_panes" -gt 1 ] || return 0

  # Pane ids keep a marked pane from being moved instead of the focused one
  set -- $(tmux display -p "#{pane_id}") $(tmux list-panes -F "#{pane_id}")
  pane=$1
  main=$2
  [ "$pane" = "$main" ] && pane=$3

  tmux move-pane -b -s "$pane" -t "$main"\; $layout
  applypfacts
}

# Set the layout to tiled
tile() {
  tmux set-option -w -t "$window_id" @monocle 0
  retile "$window_id"
}

# Zoom window $1 if $2 is 1, unzoom it otherwise. resize-pane -Z alone toggles, which lets
# @monocle and the zoom state drift apart after a native zoom or unzoom.
setzoom() {
  if [ "$2" -eq 1 ]; then
    tmux if -F -t "$1" '#{window_zoomed_flag}' '' "resize-pane -Z -t $1"
  else
    tmux if -F -t "$1" '#{window_zoomed_flag}' "resize-pane -Z -t $1" ''
  fi
}

# Toggle monocle mode, fullscreen focused pane
monocle() {
  monocle=$((1 - monocle))
  tmux set-option -w -t "$window_id" @monocle $monocle
  setzoom "$window_id" $monocle
}

# Apply pfacts to panes in stack, in the given window or the current one
applypfacts() {
  # With an explicit window the caller handles monocle
  [ $# -eq 0 ] && [ "$monocle" -eq 1 ] && return
  t=${1:-:}

  stack="" total=0 sum=0 equal=1 prev="" seen_main=0
  while read -r float index height ppfact; do
    # Floating panes (tmux 3.7+) are not part of the layout
    [ "$float" = 1 ] && continue
    # Panes are listed in index order, main first
    if [ $seen_main -eq 0 ]; then seen_main=1; continue; fi
    total=$((total + height))
    sum=$((sum + ppfact))
    [ -n "$prev" ] && [ "$ppfact" != "$prev" ] && equal=0
    prev=$ppfact
    stack="$stack $index:$ppfact"
  done <<EOF
$(tmux list-panes -t "$t" -F "#{?pane_floating_flag,1,0} #{pane_index} #{pane_height} #{@pfact}")
EOF

  # Equal pfacts keep the heights select-layout gave
  [ $equal -eq 1 ] && return

  # Heights from cumulative edges, so rounding never adds up past the stack;
  # the last pane takes what is left
  cmd="" acc=0 edge=0
  for pane in $stack; do
    acc=$((acc + ${pane##*:}))
    [ $acc -eq $sum ] && break
    top_edge=$edge
    edge=$((total * acc / sum))
    [ -n "$cmd" ] && cmd="$cmd; "
    cmd="${cmd}resize-pane -t $t.${pane%%:*} -y $((edge - top_edge))"
  done

  tmux $cmd
}

# Tile a window by id using its own mfact and monocle state
retile() {
  set -- "$1" $(tmux display -p -t "$1" \
    "#{window_id} #{?@mfact,#{@mfact},50} #{?@monocle,1,0} #{pane-base-index}")
  # display falls back to the current window when the target is gone
  [ "$1" = "$2" ] || return 0

  tmux select-layout -t "$1" main-vertical\; resize-pane -t "$1.$5" -x "$3%"
  applypfacts "$1"
  setzoom "$1" "$4"
}

# Reapply the layout of the given window, or of the current one
layout() {
  retile "${1:-$window_id}"
}

# Increment the size of the main pane
incmfact() {
  fact=$((mfact + 5))
  if [ $fact -le 95 ]; then
    tmux \
      set-option -w @mfact $fact\; \
      resize-pane -t ":.$base" -x ${fact}%
    # resize-pane unzooms the window
    [ "$monocle" -eq 0 ] || setzoom "$window_id" 1
  fi
}

# Decrement the size of the main pane
decmfact() {
  fact=$((mfact - 5))
  if [ $fact -ge 5 ]; then
    tmux \
      set-option -w @mfact $fact\; \
      resize-pane -t ":.$base" -x ${fact}%
    # resize-pane unzooms the window
    [ "$monocle" -eq 0 ] || setzoom "$window_id" 1
  fi
}

# Select target window by index
window() {
  window=$1
  tmux selectw -t $window
}

# Create a new window
newwindow() {
  tmux new-window -c "#{pane_current_path}" -n ""
}

# Delete the current window and close the gap in window indices
killwindow() {
  if [ "$session_windows" -gt 1 ]; then
    tmux kill-window\; move-window -r
  else
    # The session ends with its last window; move-window -r would act on another session
    tmux kill-window
  fi
}

# Display a floating pane popup in the current directory
popup() {
  # Pass only the size and position options that are set; != keeps a value of 0
  tmux display-popup -E -d "#{pane_current_path}" $(tmux display -p \
    "#{?#{!=:#{@popup-width},},-w #{@popup-width},} \
#{?#{!=:#{@popup-height},},-h #{@popup-height},} \
#{?#{!=:#{@popup-x},},-x #{@popup-x},} \
#{?#{!=:#{@popup-y},},-y #{@popup-y},}")
  return 0
}


# Exit if no command is provided
if [ $# -lt 1 ]; then
  echo "dwm.tmux.sh [command]"
  exit
fi

command=$1;shift

# Cache args for passing into functions later
args=$@

# Set positional arguments from tmux env var checks
# Defaults are in the format: an empty field would shift the ones after it
# @killlast falls back to the killlast environment variable of earlier versions
set -- $(tmux display -p "#{window_panes} #{pane_index} \
#{?#{!=:#{@killlast},},#{@killlast},#{?killlast,#{killlast},0}} \
#{?@mfact,#{@mfact},50} #{?@monocle,1,0} #{window_id} #{pane-base-index} #{session_windows}")
window_panes=$1
pane_index=$2
killlast=${3:-0}
mfact=${4:-50}
monocle=${5:-0}
window_id=$6
session_windows=$8

# Pane indices start at pane-base-index: main, top of the stack, last pane
base=$7
top=$((base + 1))
last=$((base + window_panes - 1))

# Specify the correct layout depending on the mode
if [ "$monocle" -eq 1 ]; then
  layout="select-layout main-vertical; resize-pane -t :.$base -x ${mfact}%; resize-pane -Z"
else
  layout="select-layout main-vertical; resize-pane -t :.$base -x ${mfact}%"
fi

case $command in
  newpane) newpane;;
  newpanecurdir) newpanecurdir;;
  newpaneaside) newpaneaside;;
  killpane) killpane;;
  nextpane) nextpane;;
  prevpane) prevpane;;
  rotateccw) rotateccw;;
  rotatecw) rotatecw;;
  zoom) zoom;;
  tile) tile;;
  float) monocle;; # retain for backwards compatibility
  monocle) monocle;;
  layout) layout $args;;
  incmfact) incmfact;;
  decmfact) decmfact;;
  window) window $args;;
  newwindow) newwindow;;
  killwindow) killwindow;;
  popup) popup;;
  movepane) movepane $args;;
  stackup) stackup;;
  stackdown) stackdown;;
  incpfact) incpfact;;
  decpfact) decpfact;;
  resetpfact) resetpfact;;
  applypfacts) applypfacts;;
  *) echo "unknown command"; exit 1;;
esac
