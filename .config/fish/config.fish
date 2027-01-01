set -g fish_greeting

if status is-interactive
    starship init fish | source
    fastfetch
end

function __wall_redraw --on-variable wall_changed
    commandline -f repaint
end
