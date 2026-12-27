#!/usr/bin/env bash
# Opens your apps on chosen workspaces at login. Edit the config file to choose them.
set -e
bin="$HOME/.local/bin"
conf="$HOME/.config/shinobi/startup.conf"
mkdir -p "$bin" "$(dirname "$conf")" "$HOME/.config/hypr/custom"

[ -f "$conf" ] || cat > "$conf" <<'CONF'
# workspace | window class (regex) | command
1 | ^brave-browser$   | brave --restore-last-session
2 | web\.whatsapp     | brave --app=https://web.whatsapp.com
3 | obsidian|^electron$ | obsidian
3 | ^foot$            | foot
# 4 | ^google-chrome  | google-chrome-stable --profile-directory="Profile 1"
CONF

cat > "$bin/shinobi-startup" <<'RUN'
#!/usr/bin/env bash
conf="$HOME/.config/shinobi/startup.conf"

# place <window class regex> <workspace> <command>
place() {
    local re=$1 ws=$2 cmd=$3 found="" a
    bash -c "$cmd" >/dev/null 2>&1 &
    for _ in $(seq 120); do
        found=$(hyprctl clients -j | jq -r --arg re "$re" '.[] | select(.class | test($re; "i")) | .address')
        [ -n "$found" ] && break
        sleep 0.5
    done
    sleep 2   # restored sessions can open more than one window
    found=$(hyprctl clients -j | jq -r --arg re "$re" '.[] | select(.class | test($re; "i")) | .address')
    for a in $found; do
        hyprctl dispatch "hl.dsp.window.move({ workspace = \"$ws\", follow = false, window = \"address:$a\" })"
    done
}

trim() { local s=$1; s=${s#"${s%%[![:space:]]*}"}; printf '%s' "${s%"${s##*[![:space:]]}"}"; }

# fields are split on " | " (with spaces), so a regex may contain a plain |
while IFS= read -r line; do
    line=$(trim "$line")
    [[ -z "$line" || "$line" == \#* || "$line" != *" | "*" | "* ]] && continue
    ws=$(trim "${line%% | *}"); rest=${line#* | }
    re=$(trim "${rest%% | *}"); cmd=$(trim "${rest#* | }")
    [[ "$ws" =~ ^[0-9]+$ ]] && place "$re" "$ws" "$cmd" </dev/null
done < "$conf"
hyprctl dispatch 'hl.dsp.focus({ workspace = "1" })'
RUN
chmod +x "$bin/shinobi-startup"

f="$HOME/.config/hypr/custom/execs.lua"
touch "$f"
grep -q 'shinobi-startup' "$f" || cat >> "$f" <<'LUA'

hl.on("hyprland.start", function() hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/shinobi-startup") end)
LUA
echo "Done. Edit $conf to choose your apps."
