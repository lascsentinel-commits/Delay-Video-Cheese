#!/bin/bash
# fix_sync.sh - Corrige desincronización progresiva audio/video
# Problema: El video termina antes que el audio (los PTS del video están mal)
# Solución: Recalcular los PTS para que el video dure exactamente como el audio
#
# Uso: ./fix_sync.sh video_entrada.mp4 video_salida.mp4

set -e

if [ $# -ne 2 ]; then
    echo "Uso: $0 <video_entrada> <video_salida>"
    echo "Ej: $0 my_video-10.mkv clip10_corregido.mp4"
    exit 1
fi

INPUT="$1"
OUTPUT="$2"

if [ ! -f "$INPUT" ]; then
    echo "Error: No existe el archivo '$INPUT'"
    exit 1
fi

echo "=== Fix Sync ==="
echo "Entrada: $INPUT"
echo "Salida: $OUTPUT"

# Obtener duración del audio (formato contenedor)
AUDIO_DUR=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$INPUT")
echo "Duración del audio: ${AUDIO_DUR}s"

# Contar frames de video
FRAMES=$(ffprobe -v error -count_frames -select_streams v:0 \
    -show_entries stream=nb_read_frames -of default=noprint_wrappers=1:nokey=1 "$INPUT")
echo "Frames de video: $FRAMES"

# Calcular duración ideal por frame
FRAME_DUR=$(python3 -c "print($AUDIO_DUR / $FRAMES)")
echo "Duración por frame corregida: ${FRAME_DUR}s"

echo "--- Procesando ---"
ffmpeg -i "$INPUT" \
    -filter_complex "[0:v]setpts=N*${FRAME_DUR}/TB[v]" \
    -map "[v]" -map 0:a -c:a aac -b:a 128k \
    "$OUTPUT" -y

echo "--- Hecho ---"
DUR_OUT=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$OUTPUT")
echo "Duración final del video: ${DUR_OUT}s"
