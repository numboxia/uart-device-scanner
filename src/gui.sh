#!/usr/bin/bash

navigate_gui() {
    local output dev
    local -a ports=()

    if ! command -v zenity >/dev/null 2>&1; then
        echo "Error: zenity is not installed (usually the 'zenity' package on Arch and Pardus)." >&2
        return 1
    fi

    while true; do
        JOB=$(zenity --list \
            --title="UART Scanner" \
            --text="Select an action:" \
            --width=420 --height=260 \
            --column="Tag" --column="Action" \
            --hide-column=1 --print-column=1 \
            "scan"        "List serial ports" \
            "info"        "Inspect a port" \
            "add_cron"    "Schedule scan" \
            "delete_cron" "Remove scheduled scan") || break

        [[ -z "$JOB" ]] && continue

        case "$JOB" in
            info)
                ports=()
                for dev in /dev/ttyUSB* /dev/ttyACM*; do
                    [[ -c "$dev" ]] && ports+=("$dev")
                done

                if (( ${#ports[@]} > 0 )); then
                    PORT=$(zenity --list \
                        --title="Select Port" \
                        --text="Choose a serial device:" \
                        --width=400 --height=250 \
                        --column="Port" \
                        "${ports[@]}") || continue
                else
                    PORT=$(zenity --entry \
                        --title="Select Port" \
                        --text="No ports detected. Enter port path:" \
                        --entry-text="${PORT:-/dev/ttyUSB0}") || continue
                fi

                if [[ -z "$PORT" ]]; then
                    zenity --error --title="Invalid Port" \
                        --text="Port path cannot be empty."
                    continue
                fi

                BAUD_RATE=$(zenity --entry \
                    --title="Baud Rate" \
                    --text="Enter baud rate for $PORT:" \
                    --entry-text="${BAUD_RATE:-115200}") || continue

                if [[ ! "$BAUD_RATE" =~ ^[1-9][0-9]*$ ]]; then
                    zenity --error --title="Invalid Baud Rate" \
                        --text="Enter a positive integer (e.g. 115200)."
                    continue
                fi
				;;

            add_cron|delete_cron)
                zenity --question \
                    --title="Confirm" \
                    --text="Run '$JOB'?" || continue;;
        esac

        output="$(navigate_cli 2>&1 || true)"
        printf '%s\n' "${output:-Done (no output).}" | \
            zenity --text-info \
                --title="Result: $JOB" \
                --width=560 --height=360 || true
    done
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null && pwd)"
    source "$SCRIPT_DIR/parameter_checker.sh"
    navigate_gui
fi
