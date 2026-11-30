set -eu

video=$1
fallback=$2
shift 2

if [ -r "$video" ] && [ -s "$video" ]; then
    # A falha no decoder não deve iniciar um ciclo de crashes e core dumps.
    if "$@" --auto-stop ALL "$video"; then
        exit 0
    fi
    printf 'Wallpaper: falha no vídeo; usando o wallpaper estático sem hwdec.\n' >&2
else
    printf 'Wallpaper: vídeo indisponível; usando o wallpaper estático.\n' >&2
fi

# mpvpaper recebe opções do libmpv por -o; o último -o substitui o anterior.
exec "$@" -o 'no-config no-audio terminal=no loop-file=inf image-display-duration=inf hwdec=no' --auto-stop ALL "$fallback"
