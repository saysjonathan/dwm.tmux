# tmux config:
# this file contains aliases, hooks, and bindings for dwm.tmux
# sourced by the TPM entry point or by the user via source-file

# The TPM entry point sets @dwm-tmux-bin before sourcing this file; a manual install
# finds dwm.tmux on PATH
%if "#{==:#{@dwm-tmux-bin},}"
set-option -g @dwm-tmux-bin dwm.tmux
%endif

set-option -g @dwm-tmux-version 0.3.0

# Defaults; -o keeps a value the user set before loading the plugin.
# @killlast has no default: unset, the killlast environment variable is still read.
set-option -wgoq @mfact 50   # Main pane area factor
set-option -wgoq @monocle 0
set-option -wgoq @pfact 5 # default pane factor, scale 1-9
set-option -goq @popup-width 80%
set-option -goq @popup-height 80%
set-option -goq @popup-x C
set-option -goq @popup-y C

# The plugin's aliases use indexes 100-143, clear of tmux's own at the start of the array
set -g command-alias[100] newpane='run-shell "#{@dwm-tmux-bin} newpane"'
set -g command-alias[101] newpanecurdir='run-shell "#{@dwm-tmux-bin} newpanecurdir"'
set -g command-alias[102] killpane='run-shell "#{@dwm-tmux-bin} killpane"'
set -g command-alias[103] nextpane='select-pane -Z -t :.+'
set -g command-alias[104] prevpane='select-pane -Z -t :.-'
set -g command-alias[105] rotateccw='run-shell "#{@dwm-tmux-bin} rotateccw"'
set -g command-alias[106] rotatecw='run-shell "#{@dwm-tmux-bin} rotatecw"'
set -g command-alias[107] zoom='run-shell "#{@dwm-tmux-bin} zoom"'
set -g command-alias[108] tile='run-shell "#{@dwm-tmux-bin} tile"'
set -g command-alias[109] float='run-shell "#{@dwm-tmux-bin} float"'
set -g command-alias[110] incmfact='run-shell "#{@dwm-tmux-bin} incmfact"'
set -g command-alias[111] decmfact='run-shell "#{@dwm-tmux-bin} decmfact"'
set -g command-alias[112] window0='select-window -t :0'
set -g command-alias[113] window1='select-window -t :1'
set -g command-alias[114] window2='select-window -t :2'
set -g command-alias[115] window3='select-window -t :3'
set -g command-alias[116] window4='select-window -t :4'
set -g command-alias[117] window5='select-window -t :5'
set -g command-alias[118] window6='select-window -t :6'
set -g command-alias[119] window7='select-window -t :7'
set -g command-alias[120] window8='select-window -t :8'
set -g command-alias[121] window9='select-window -t :9'
set -g command-alias[122] newwindow='new-window -c "#{pane_current_path}" -n ""'
set -g command-alias[123] killwindow='run-shell "#{@dwm-tmux-bin} killwindow"'
set -g command-alias[124] popupcurdir='run-shell "#{@dwm-tmux-bin} popup"'
set -g command-alias[125] movepane0='run-shell "#{@dwm-tmux-bin} movepane 0"'
set -g command-alias[126] movepane1='run-shell "#{@dwm-tmux-bin} movepane 1"'
set -g command-alias[127] movepane2='run-shell "#{@dwm-tmux-bin} movepane 2"'
set -g command-alias[128] movepane3='run-shell "#{@dwm-tmux-bin} movepane 3"'
set -g command-alias[129] movepane4='run-shell "#{@dwm-tmux-bin} movepane 4"'
set -g command-alias[130] movepane5='run-shell "#{@dwm-tmux-bin} movepane 5"'
set -g command-alias[131] movepane6='run-shell "#{@dwm-tmux-bin} movepane 6"'
set -g command-alias[132] movepane7='run-shell "#{@dwm-tmux-bin} movepane 7"'
set -g command-alias[133] movepane8='run-shell "#{@dwm-tmux-bin} movepane 8"'
set -g command-alias[134] movepane9='run-shell "#{@dwm-tmux-bin} movepane 9"'
set -g command-alias[135] monocle='run-shell "#{@dwm-tmux-bin} monocle"'
set -g command-alias[136] layout='run-shell "#{@dwm-tmux-bin} layout"'
set -g command-alias[137] stackup='run-shell "#{@dwm-tmux-bin} stackup"'
set -g command-alias[138] stackdown='run-shell "#{@dwm-tmux-bin} stackdown"'
set -g command-alias[139] incpfact='run-shell "#{@dwm-tmux-bin} incpfact"'
set -g command-alias[140] decpfact='run-shell "#{@dwm-tmux-bin} decpfact"'
set -g command-alias[141] resetpfact='run-shell "#{@dwm-tmux-bin} resetpfact"'
set -g command-alias[142] newpaneaside='run-shell "#{@dwm-tmux-bin} newpaneaside"'
set -g command-alias[143] reorderwindows='move-window -r'

# A fixed index of its own leaves the user's pane-exited hooks alone
set-hook -g pane-exited[100] 'run-shell "#{@dwm-tmux-bin} layout #{hook_window}"'

# @dwm-keys, read when the plugin loads: unset or "default" binds the keys below, "all" also
# binds the commands that have no default key, "none" binds nothing
%if "#{!=:#{@dwm-keys},none}"
bind -n M-n newpane
bind -n M-w newpanecurdir
bind -n M-c killpane
bind -n M-j nextpane
bind -n M-k prevpane
bind -n M-J stackdown
bind -n M-K stackup
bind -n M-< rotateccw
bind -n M-> rotatecw
bind -n M-Enter zoom
bind -n M-t tile
bind -n M-Space monocle
bind -n M-h decmfact
bind -n M-l incmfact
bind -n M-0 window0
bind -n M-1 window1
bind -n M-2 window2
bind -n M-3 window3
bind -n M-4 window4
bind -n M-5 window5
bind -n M-6 window6
bind -n M-7 window7
bind -n M-8 window8
bind -n M-9 window9
bind -n M-N newwindow
bind -n M-X killwindow
bind -n M-p popupcurdir
bind -n M-\) movepane0
bind -n M-! movepane1
bind -n M-@ movepane2
bind -n M-# movepane3
bind -n M-$ movepane4
bind -n M-% movepane5
bind -n M-^ movepane6
bind -n M-& movepane7
bind -n M-* movepane8
bind -n M-( movepane9
bind -n M-` last-window
bind -n M-. incpfact
bind -n M-, decpfact
bind -n M-= resetpfact
bind -n M-b set-option -g status
# Not M-[ and M-]: ESC [ and ESC ] start escape sequences, and tmux turns ones it does not
# recognise into those keys
bind -n 'M-{' select-window -t :-
bind -n 'M-}' select-window -t :+
%endif

# Commands derived from dwm patches have no default key; "all" binds them
%if "#{==:#{@dwm-keys},all}"
bind -n M-a newpaneaside
bind -n M-R reorderwindows
%endif
