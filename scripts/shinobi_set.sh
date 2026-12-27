#!/usr/bin/env bash
# Put your own pictures into the desktop.
set -euo pipefail
pics="$HOME/Pictures"

usage() {
    cat <<'USE'
usage: shinobi_set.sh avatar    <image>   side/top bar picture
       shinobi_set.sh music     <image>   music card picture
       shinobi_set.sh wallpaper <image>   wallpaper and panel header
       shinobi_set.sh terminal  <image>   picture next to fastfetch
       shinobi_set.sh theme <name> <wallpaper> [accent-hex] [side|top]
USE
    exit 1
}

# copy an image, converting it to the format of the target name
put() {
    local src=$1 dst=$2 type
    [ -f "$src" ] || { echo "Image not found: $src"; exit 1; }
    mkdir -p "$(dirname "$dst")"
    type=$(file -b --mime-type "$src")
    case "$dst:$type" in
        *.jpg:image/jpeg|*.png:image/png) cp "$src" "$dst" ;;
        *) command -v magick >/dev/null || { echo "Install imagemagick to use $type files."; exit 1; }
           magick "${src}[0]" "$dst" ;;
    esac
}

[ $# -ge 2 ] || usage
case $1 in
    avatar) put "$2" "$pics/avatar.jpg"
            [ -f "$pics/music.jpg" ] || put "$2" "$pics/music.jpg" ;;
    music)  put "$2" "$pics/music.jpg" ;;
    wallpaper)
        put "$2" "$pics/shinobi.jpg"
        sw="$HOME/.config/quickshell/shinobi/scripts/colors/switchwall.sh"
        [ ! -x "$sw" ] || "$sw" --image "$pics/shinobi.jpg" --mode dark ;;
    terminal)
        put "$2" "$pics/terminal.png"
        echo "Add this line to the end of your ~/.zshrc or ~/.bashrc:"
        echo '  fastfetch --logo-type sixel --logo "$HOME/Pictures/terminal.png" --logo-width 30'
        exit 0 ;;
    theme)
        [ $# -ge 3 ] || usage
        name=${2//[^A-Za-z0-9_-]/-}
        accent=${4:-ff9a3c}; accent=${accent#\#}; bar=${5:-side}
        [[ "$accent" =~ ^[0-9a-fA-F]{6}$ ]] || { echo "Accent must look like ff4d5e"; exit 1; }
        [[ "$bar" == side || "$bar" == top ]] || usage
        t="$pics/themes/$name"
        put "$3" "$t/wallpaper.jpg"
        for f in avatar music; do
            [ ! -f "$pics/$f.jpg" ] || cp "$pics/$f.jpg" "$t/$f.jpg"
        done
        printf '{ "bar": "%s", "accent": "%s" }\n' "$bar" "$accent" > "$t/theme.json"
        echo "Theme '$name' created. Press Ctrl+Alt+W to apply it."
        exit 0 ;;
    *) usage ;;
esac
echo "Done. Restart the widgets or log in again to see it."
