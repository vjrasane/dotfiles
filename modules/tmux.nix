{ pkgs, ... }:
{
  home.packages = with pkgs; [
    wl-clipboard
    sesh
  ];

  programs.tmux = {
    enable = true;
    shell = "${pkgs.zsh}/bin/zsh";
    prefix = "C-a";
    mouse = true;
    keyMode = "vi";
    baseIndex = 1;
    terminal = "tmux-256color";
    escapeTime = 0;

    plugins = with pkgs.tmuxPlugins; [
      sensible
      vim-tmux-navigator
      yank
      fingers
      fzf-tmux-url
      {
        plugin = catppuccin;
        extraConfig = ''
          set -g @catppuccin_flavor 'mocha'
          set -g @catppuccin_window_status_style 'rounded'
          set -g @catppuccin_window_text " #{?#{automatic-rename},#(echo #{pane_current_path} | sed 's|^$HOME/|~/|' | rev | cut -d/ -f1-2 | rev),#W}"
          set -g @catppuccin_window_current_text " #{?#{automatic-rename},#(echo #{pane_current_path} | sed 's|^$HOME/|~/|' | rev | cut -d/ -f1-2 | rev),#W}"

          set -g status-left ""
          set -g status-right "#{E:@catppuccin_status_session}"
          set -ag status-right "#{E:@catppuccin_status_user}"
          set -ag status-right "#{E:@catppuccin_status_host}"
        '';
      }
      {
        plugin = resurrect;
        extraConfig = ''
          set -g @resurrect-strategy-nvim 'session'
        '';
      }
      {
        plugin = continuum;
        extraConfig = ''
          set -g @continuum-restore 'on'
        '';
      }
    ];

    extraConfig = ''
      unbind r
      bind r source-file ~/.config/tmux/tmux.conf

      bind-key a switch-client -l
      bind-key l last-window
      bind-key n next-window
      bind-key p previous-window

      bind-key -r -T prefix Up    resize-pane -U 5
      bind-key -r -T prefix Down  resize-pane -D 5
      bind-key -r -T prefix Left  resize-pane -L 5
      bind-key -r -T prefix Right resize-pane -R 5

      bind-key -r Up resize-pane -U 20
      bind-key -r Down resize-pane -D 20
      bind-key -r Left resize-pane -L 20
      bind-key -r Right resize-pane -R 20

      bind-key x kill-pane

      bind-key v split-window -h -c "#{pane_current_path}"
      bind-key s split-window -v -c "#{pane_current_path}"
      bind-key S choose-session
      bind-key w new-window -c "#{pane_current_path}"
      bind-key W choose-tree -Zw

      bind-key o display-popup -E -w 70% -h 70% "sel=$(sesh list --icons --format '{session}|{path}|{name}' | fzf --ansi --no-sort --reverse --prompt 'sesh ' --delimiter='[|]' --with-nth=3 --preview 'sesh preview {1}' --preview-window 'right:55%'); [ -n \"\$sel\" ] || exit 0; s=$(printf '%s' \"\$sel\" | cut -d'|' -f1); p=$(printf '%s' \"\$sel\" | cut -d'|' -f2); tmux has-session -t \"=\$s\" 2>/dev/null || tmux new-session -d -s \"\$s\" -c \"\$p\"; tmux switch-client -t \"=\$s\""

      bind-key m choose-window -F "#{window_index}: #{window_name}" "join-pane -h -t %%"
      bind-key M choose-window -F "#{window_index}: #{window_name}" "join-pane -v -t %%"

      set-option -g status-position top
      set-option -sa terminal-overrides ",xterm*:Tc"
      set -ag terminal-overrides ",xterm-256color:RGB"

      set -g renumber-windows on

      # Name a new session after its directory when tmux leaves it numeric
      set-hook -g session-created 'run-shell -b "case \"#{session_name}\" in *[!0-9]*) ;; *) tmux rename-session -t \"=#{session_name}\" \"#{b:pane_current_path}\" ;; esac"'

      set -g set-clipboard on
      set -g copy-command 'wl-copy -t text/plain'
      set -g detach-on-destroy off
      set -g pane-active-border-style 'fg=magenta,bg=default'
      set -g pane-border-style 'fg=brightblack,bg=default'
      set -g pane-border-indicators both
      set -g pane-border-status top
      set -g pane-border-format "#{?#{==:#{pane_title},#{host}}, #(echo #{pane_current_path} | sed 's|^$HOME/|~/|' | rev | cut -d/ -f1-2 | rev) , #{pane_title} }"
      set -g window-style 'fg=colour245,bg=#000000'
      set -g window-active-style 'fg=default,bg=default'

      # Copy mode
      bind-key Escape copy-mode
      bind-key -T copy-mode-vi Escape send-keys -X cancel
      unbind -T copy-mode-vi MouseDragEnd1Pane

      # Vim-like selection in copy mode
      bind-key -T copy-mode-vi v send-keys -X begin-selection
      bind-key -T copy-mode-vi V send-keys -X select-line
      bind-key -T copy-mode-vi C-v send-keys -X rectangle-toggle
      bind-key -T copy-mode-vi y send-keys -X copy-pipe-and-cancel

      # Paste from system clipboard
      bind-key P run-shell "wl-paste | tmux load-buffer - && tmux paste-buffer"

      # Re-assert prefix after plugin initialization
      set -g prefix C-a

      set -g extended-keys on
      set -g extended-keys-format csi-u
    '';
  };
}
