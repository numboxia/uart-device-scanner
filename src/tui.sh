navigate_tui() {
    local output

    while true; do
        JOB=$(whiptail --title "UART Scanner" \
            --menu "Select an action:" 15 50 4 \
            "scan"        "List serial ports" \
            "info"        "Inspect a port" \
            "add_cron"    "Schedule scan" \
            "delete_cron" "Remove scheduled scan" \
            3>&1 1>&2 2>&3) || break

        case "$JOB" in
            info)
                PORT=$(whiptail --inputbox "Port:" 8 45 "/dev/ttyUSB0" \
                    3>&1 1>&2 2>&3) || continue
                BAUD_RATE=$(whiptail --inputbox "Baud rate:" 8 45 "115200" \
                    3>&1 1>&2 2>&3) || continue
                ;;
            add_cron|delete_cron)
                whiptail --yesno "Run '$JOB'?" 8 40 || continue
                ;;
        esac

        output="$(navigate_cli 2>&1)"
        whiptail --title "Result: $JOB" --scrolltext \
            --msgbox "${output:-Done (no output).}" 15 60
    done
}
