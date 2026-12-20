navigate_cli(){
	local rc=0
	log_msg "mode=${INTERFACE_MODE:-cli} job=${JOB:-none} port=${PORT:-none}"

	case "$JOB" in 
		scan) 
			ls /dev/ttyUSB* /dev/ttyACM* 2> /dev/null;;
		info)
			do_info || rc=$? ;;
		add_cron)
			(crontab -l 2> /dev/null ; echo "*/1 * * * * \"$PROJECT_DIR/uart_scanner.sh\" -cli -scan >> \"$LOG_FILE\" 2>> \"$LOG_FILE\"") | crontab - || rc=$? ;;
		delete_cron)
			crontab -l 2> /dev/null | grep -v "uart_scanner.sh" | crontab - || rc=$? ;;
	esac

	if (( rc != 0 )); then
		log_msg "Error: job=${JOB:-none} port=${PORT:-none} failed (exit=$rc)"
	fi
	return "$rc"
}
