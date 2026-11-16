# Shells inside a detached multiplexer (herdr, tmux, zellij) can outlive the
# Hyprland session that started it. New panes then inherit the dead instance's
# signature and hyprctl fails with "Couldn't connect to .../.socket.sock".
# If ours points at a dead socket, switch to the live instance.
if set -q HYPRLAND_INSTANCE_SIGNATURE
    and set -q XDG_RUNTIME_DIR
    and not test -S $XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket.sock
    and command -q hyprctl
    and command -q jq
    set -l live (hyprctl instances -j 2>/dev/null | jq -r 'if length > 0 then (max_by(.time) | "\(.instance) \(.wl_socket)") else empty end' 2>/dev/null)
    if test -n "$live"
        set -l parts (string split ' ' -- $live)
        set -gx HYPRLAND_INSTANCE_SIGNATURE $parts[1]
        test -n "$parts[2]"; and set -gx WAYLAND_DISPLAY $parts[2]
    end
end
