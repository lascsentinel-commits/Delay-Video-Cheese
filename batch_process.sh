#!/bin/bash
# batch_process.sh - Corrige sync y concatena múltiples videos
# Útil cuando grabaste con Cheese/guvcview y el audio se desincroniza
#
# Uso: ./batch_process.sh -o video_final.mp4 video1.mkv video2.mkv ...

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Procesar argumentos
OUTPUT=""
INPUTS=()

while [ $# -gt 0 ]; do
    case "$1" in
        -o|--output)
            OUTPUT="$2"
            shift 2
            ;;
        -h|--help)
            echo "Uso: $0 -o salida.mp4 video1.mkv video2.mkv ..."
            exit 0
            ;;
        *)
            INPUTS+=("$1")
            shift
            ;;
    esac
done

if [ -z "$OUTPUT" ] || [ ${#INPUTS[@]} -eq 0 ]; then
    echo "Error: Debes especificar -o salida.mp4 y al menos un video"
    echo "Uso: $0 -o salida.mp4 video1.mkv video2.mkv ..."
    exit 1
fi

echo "=== Batch Process: Fix Sync + Concat ==="
echo "Salida final: $OUTPUT"
echo "Videos: ${INPUTS[*]}"
echo ""

# Crear carpeta temporal para los clips corregidos
TEMP_DIR=$(mktemp -d)
CORREGIDOS=()

# Paso 1: Corregir sync de cada video
echo "=== Paso 1: Corregir sync de cada video ==="
IDX=0
for f in "${INPUTS[@]}"; do
    IDX=$((IDX + 1))
    BASENAME=$(basename "$f")
    NAME="${BASENAME%.*}"
    TEMP_OUT="$TEMP_DIR/${NAME}_corregido.mp4"
    CORREGIDOS+=("$TEMP_OUT")
    
    echo "[$IDX/${#INPUTS[@]}] Procesando: $BASENAME"
    
    AUDIO_DUR=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$f")
    FRAMES=$(ffprobe -v error -count_frames -select_streams v:0 \
        -show_entries stream=nb_read_frames -of default=noprint_wrappers=1:nokey=1 "$f")
    FRAME_DUR=$(python3 -c "print($AUDIO_DUR / $FRAMES)")
    
    ffmpeg -i "$f" \
        -filter_complex "[0:v]setpts=N*${FRAME_DUR}/TB[v]" \
        -map "[v]" -map 0:a -c:a aac -b:a 128k \
        "$TEMP_OUT" -y -loglevel error
    
    echo "  ✓ Hecho (${AUDIO_DUR}s)"
done

# Paso 2: Concatenar todos los clips corregidos
echo ""
echo "=== Paso 2: Concatenar videos corregidos ==="

LISTA=$(mktemp)
for f in "${CORREGIDOS[@]}"; do
    echo "file '$f'" >> "$LISTA"
done

ffmpeg -f concat -safe 0 -i "$LISTA" \
    -c copy -movflags +faststart \
    "$OUTPUT" -y -loglevel error

rm -f "$LISTA"

# Limpiar temporales
echo "=== Limpiando archivos temporales ==="
rm -rf "$TEMP_DIR"

echo ""
echo "=== Proceso completado ==="
DUR=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$OUTPUT")
echo "Archivo creado: $OUTPUT"
echo "Duración total: ${DUR}s ($(python3 -c "print(f'${DUR/60:.1f}')") min)"
echo "Tamaño: $(du -h "$OUTPUT" | cut -f1)"
