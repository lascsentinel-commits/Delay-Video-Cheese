#!/bin/bash
# concat_videos.sh - Concatena múltiples videos MP4 (mismos codecs)
#
# Uso: ./concat_videos.sh salida.mp4 video1.mp4 video2.mp4 [video3.mp4 ...]

set -e

if [ $# -lt 3 ]; then
    echo "Uso: $0 <salida.mp4> <video1.mp4> <video2.mp4> [video3.mp4 ...]"
    echo "Ej: $0 final.mp4 clip1.mp4 clip2.mp4 clip3.mp4"
    exit 1
fi

OUTPUT="$1"
shift

echo "=== Concat Videos ==="
echo "Salida: $OUTPUT"
echo "Videos a concatenar: $#"

# Crear archivo de lista temporal
LISTA=$(mktemp)
for f in "$@"; do
    if [ ! -f "$f" ]; then
        echo "Error: No existe '$f'"
        rm -f "$LISTA"
        exit 1
    fi
    echo "file '$f'" >> "$LISTA"
done

echo "--- Concatenando ---"
ffmpeg -f concat -safe 0 -i "$LISTA" \
    -c copy -movflags +faststart \
    "$OUTPUT" -y

rm -f "$LISTA"

echo "--- Hecho ---"
DUR=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$OUTPUT")
echo "Duración total: ${DUR}s ($(python3 -c "print(f'{${DUR}/60:.1f}')") min)"
