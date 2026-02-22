#!/usr/bin/env bash
set -e

# --- Portable date helpers ---
date_to_epoch() {
    case "$(uname -s)" in
        Linux*)  date -d "$1" +%s ;;
        Darwin*) date -j -f "%Y-%m-%d %H:%M" "$1" +%s ;;
        *) echo "OS no soportado" >&2; exit 1 ;;
    esac
}

epoch_to_date() {
    case "$(uname -s)" in
        Linux*)  date -d "@$1" +"$2" ;;
        Darwin*) date -r "$1" +"$2" ;;
    esac
}

# --- Parse duration like 2d4h30m ---
parse_duration() {
    local input="$1"
    local total=0
    local num unit mult

    while [[ $input =~ ^([0-9]+)([mhdw])(.*)$ ]]; do
        num=${BASH_REMATCH[1]}
        unit=${BASH_REMATCH[2]}
        input=${BASH_REMATCH[3]}

        case $unit in
            m) mult=60 ;;
            h) mult=3600 ;;
            d) mult=86400 ;;
            w) mult=604800 ;;
        esac

        total=$(( total + num * mult ))
    done

    [[ -n $input ]] && { echo "Duración inválida"; exit 2; }
    echo "$total"
}

# --- Pretty duration output ---
human_duration() {
    local s=$1
    local d=$((s/86400)); s=$((s%86400))
    local h=$((s/3600));  s=$((s%3600))
    local m=$((s/60));    s=$((s%60))

    [[ $d -gt 0 ]] && printf "%dd " "$d"
    [[ $h -gt 0 ]] && printf "%dh " "$h"
    [[ $m -gt 0 ]] && printf "%dm " "$m"
    [[ $s -gt 0 ]] && printf "%ds" "$s"
}

# --- Main ---
if (( $# != 3 )); then
  echo "Use: $0 Start-date Hour  Duration"
  echo "Use: $0 YYYY-MM-DD HH:MM 1h30m|2d4h|45m"
  exit 1
fi

FECHA=$1
INICIO=$2
DUR=$3

# portable regex (bash 3 compatible)
[[ $FECHA =~ ^[0-9][0-9][0-9][0-9]-[01][0-9]-[0-3][0-9]$ ]] || { echo "Fecha inválida"; exit 2; }
[[ $INICIO =~ ^([01][0-9]|2[0-3]):[0-5][0-9]$ ]] || { echo "Hora inválida"; exit 2; }
[[ $DUR =~ ^([0-9]+[mhdw])+$ ]] || { echo "Duración inválida"; exit 2; }

START_EPOCH=$(date_to_epoch "$FECHA $INICIO")
DELTA=$(parse_duration "$DUR")
END_EPOCH=$(( START_EPOCH + DELTA ))

START_FMT=$(epoch_to_date "$START_EPOCH" "%Y-%m-%d %H:%M:%S")
END_FMT=$(epoch_to_date "$END_EPOCH" "%Y-%m-%d %H:%M:%S")

echo "Start   : $START_FMT ($START_EPOCH)"
echo "Duration: $DUR ($(human_duration "$DELTA") = ${DELTA}s)"
echo "End     : $END_FMT ($END_EPOCH)"
