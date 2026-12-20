# UART Device Scanner

A pure Bash utility for discovering USB-to-TTL serial devices (`/dev/ttyUSB*`, `/dev/ttyACM*`), scheduling periodic scans via `cron`, logging operations with timestamps, and inspecting connected Linux embedded boards (verified on a **T3 Gemstone O1** running Debian 12 minimal) over UART.

Developed for the **BLM0365 — Linux Tools and Shell Programming** course.

## Features

* **Three Interfaces:** Switch between **CLI**, **TUI** (`whiptail`), and **GUI** (`zenity`) using command-line flags (`-cli`, `-tui`, `-gui`).

* **Serial Port Discovery:** Scans for active `/dev/ttyUSB*` and `/dev/ttyACM*` character devices.

* **Board Telemetry (`-info`):** Opens the serial port via file descriptor `3`, configures baud rate and raw line settings with `stty`, handles interactive login prompts safely at runtime (never storing passwords), verifies a Linux shell (`uname -s`), and collects OS, kernel, hostname, username, RAM, and storage info.

* **Cron Scheduling:** Adds and removes periodic background scans in the user's `crontab`, writing both stdout (`>>`) and stderr (`2>>`) to a timestamped log file.

* **Timestamped Logging:** Records executed actions and error codes to `logs/scanner.log` (overridable via the `LOG_FILE` environment variable).

* **Safe Subshell Cleanup:** Scopes `trap ... EXIT` inside a subshell in `do_info` so `stty` settings are restored and FD `3` is closed automatically on every exit path without terminating the TUI or GUI loop.

## Project Structure

```
uart-device-scanner/
├── README.md
├── logs/                  # Created automatically at runtime
│   └── scanner.log
└── src/
    ├── uart_scanner.sh    # Main entry point, parameter parser, and logger
    ├── cli.sh             # CLI dispatcher, scan, cron add/delete, error logging
    ├── tui.sh             # Whiptail-based terminal menu loop
    ├── gui.sh             # Zenity-based graphical interface
    └── stty.sh            # Serial I/O, login handling, and board info collection


```

## Dependencies

| Package | Purpose | 
| ----- | ----- | 
| `bash` | Shell interpreter (version 4+ recommended) | 
| `coreutils` (`stty`, `ls`, `date`, `mkdir`) | Serial port configuration, device listing, and timestamps | 
| `grep`, `sed`, `tr` | Serial output sanitization and Linux shell matching | 
| `cron` | Scheduled background scans (`crontab`) | 
| `whiptail` | Terminal User Interface (`-tui`) | 
| `zenity` | Graphical User Interface (`-gui`) | 
| `socat` *(optional)* | Virtual serial port testing without physical hardware | 

### Install Dependencies

**Pardus / Debian:**

```bash
sudo apt update
sudo apt install bash coreutils grep sed cron whiptail zenity socat
```

**Arch Linux:**

```bash
sudo pacman -S bash coreutils grep sed cronie whiptail zenity socat
```

## Installation & Permissions

1. Clone the repository and make the entry-point script executable:

   ```bash
   git clone <your-repo-url>
   cd uart-device-scanner
   chmod +x src/uart_scanner.sh
   ```

2. Grant your user access to serial devices (avoid running `-gui` with `sudo`):

   * **Pardus / Debian:**

     ```bash
     sudo usermod -aG dialout "$USER"
     newgrp dialout
     ```

   * **Arch Linux:**

     ```bash
     sudo usermod -aG uucp "$USER"
     newgrp uucp
     ```

   *(Log out and back in for the group change to apply to all future desktop/terminal sessions.)*

3. Ensure the `cron` service is running if you use `-add_cron`:

   ```bash
   # Pardus / Debian
   sudo systemctl enable --now cron

   # Arch Linux
   sudo systemctl enable --now cronie
   ```

## Usage

Run all commands from the repository root (or inside `src/` as `./uart_scanner.sh`).

### Command-Line Flags

| Flag | Description | 
| ----- | ----- | 
| `-cli` | Run in headless/command-line mode | 
| `-tui` | Launch the `whiptail` terminal interface | 
| `-gui` | Launch the `zenity` graphical interface | 
| `-scan` | List detected `/dev/ttyUSB*` and `/dev/ttyACM*` devices | 
| `-info` | Connect to a serial port and print board system information | 
| `-add_cron` | Add a periodic `-cli -scan` job to `crontab` | 
| `-delete_cron` | Remove the `uart_scanner.sh` job from `crontab` | 
| `--port <path>` | Serial device path (e.g., `/dev/ttyUSB0`) | 
| `--baud <rate>` | Baud rate as a positive integer (default: `115200`) | 

### Environment Variables

* `LOG_FILE`: Overrides the default log file path (`logs/scanner.log`).

  ```bash
  LOG_FILE=/tmp/uart.log ./src/uart_scanner.sh -cli -scan
  ```

### Examples

```bash
# List connected USB serial devices
./src/uart_scanner.sh -cli -scan

# Inspect a connected Linux board over UART
./src/uart_scanner.sh -cli -info --port /dev/ttyUSB0 --baud 115200

# Schedule and remove the background scan cron job
./src/uart_scanner.sh -cli -add_cron
./src/uart_scanner.sh -cli -delete_cron

# Launch interactive interfaces
./src/uart_scanner.sh -tui
./src/uart_scanner.sh -gui
```

## Testing Without Hardware (`socat`)

If you do not have a physical UART board connected, you can create a pair of virtual serial devices with `socat` and attach a mock Linux shell to one side:

1. **Create a virtual serial port pair** in Terminal 1:

   ```bash
   socat -d -d pty,raw,echo=0 pty,raw,echo=0
   ```

   `socat` will print two PTY paths, for example:
   ```text
   N PTY is /dev/pts/3
   N PTY is /dev/pts/4
   ```

2. **Attach a simulated Linux board** to the second PTY (`/dev/pts/4`) in Terminal 2:

   ```bash
   bash -c 'while IFS= read -r -d $'\''\r'\'' cmd; do
     case "$cmd" in
       "") printf "mock-board:~# " ;;
       "uname -s") printf "Linux\r\nmock-board:~# " ;;
       grep*) printf "PRETTY_NAME=\"Debian GNU/Linux 12 (mock)\"\r\nLinux 6.12.0 aarch64\r\nmock-board\r\nroot\r\nMem: 3.7Gi total, 150Mi used\r\n/dev/mmcblk0p2 29G 1.0G 28G 4%% /\r\nmock-board:~# " ;;
       *) printf "mock-board:~# " ;;
     esac
   done' < /dev/pts/4 > /dev/pts/4
   ```

3. **Run the scanner against the first PTY** (`/dev/pts/3`) in Terminal 3:

   ```bash
   ./src/uart_scanner.sh -cli -info --port /dev/pts/3 --baud 115200
   ```

*(Replace `/dev/pts/3` and `/dev/pts/4` with the actual paths printed by `socat` on your system. Press `Ctrl+C` in Terminal 1 and Terminal 2 to clean up when finished.)*

## Hardware Setup (T3 Gemstone O1)

Tested with a USB-to-TTL serial converter connected to the board's UART header at `115200` baud (8N1):

| USB-to-TTL Adapter | T3 Gemstone O1 | 
| ----- | ----- | 
| `GND` | `GND` | 
| `RX` | `TX` | 
| `TX` | `RX` | 

*(Do not connect `VCC`/`5V` unless you intend to power the board from the adapter.)*

## Mandatory Features Table (Section 4)

| \# | Requirement | Implementation in This Project | File & Approximate Lines | 
| ----- | ----- | ----- | ----- | 
| 1 | **Three modes (GUI, TUI, CLI)** | Selected via `-gui`, `-tui`, `-cli` flags and dispatched in a `case` block | `src/uart_scanner.sh` (lines 28–30, 58–63) | 
| 2 | **Cron scheduling** | `add_cron` and `delete_cron` manage `crontab` entries for `-cli -scan` | `src/cli.sh` (lines 10–13) | 
| 3 | **Logging (`>>` and `2>>`)** | Timestamped `log_msg` appends with `>>`; cron entry redirects stdout (`>>`) and stderr (`2>>`) to `$LOG_FILE` | `src/uart_scanner.sh` (lines 10–13), `src/cli.sh` (lines 3, 11, 17) | 
| 4 | **Functions (min. 3)** | 6 functions: `log_msg`, `parameter_check`, `navigate_cli`, `navigate_tui`, `navigate_gui`, `read_port`, `do_info` | All files in `src/` | 
| 5 | **Conditionals and loops** | `if`, `case`, `while`, and `for` loops used across argument parsing, serial reading, and menus | `src/uart_scanner.sh` (lines 20–53), `src/stty.sh` (lines 8–10), `src/gui.sh` (lines 12–73) | 
| 6 | **Bash array** | `local -a ports=()` stores detected serial devices for the Zenity port selector | `src/gui.sh` (lines 5, 27–38) | 
| 7 | **3-command pipe chain** | `crontab -l \| grep -v "uart_scanner.sh" \| crontab -` | `src/cli.sh` (line 13) | 
| 8 | **Regular expression** | `grep -q '^Linux$'` verifies a Linux shell; `sed` strips ANSI escape sequences; `=~` validates baud rate and prompts | `src/stty.sh` (lines 48, 59, 66, 76), `src/gui.sh` (line 55), `src/uart_scanner.sh` (line 42) | 
| 9 | **Config file or env variable** | Reads `LOG_FILE` from the environment with a default fallback path (`${LOG_FILE:-...}`) | `src/uart_scanner.sh` (line 8) | 
| 10 | **Error & dependency checks** | Checks exit codes, `zenity` availability, device validity, read/write permissions (`dialout`), baud rate format, and shell detection | `src/gui.sh` (lines 7–10, 44–59), `src/stty.sh` (lines 19–45), `src/uart_scanner.sh` (lines 20–53) | 

## Screenshots

### 1. CLI Mode (`-cli -info`)
![CLI Mode](media/cli.png)

### 2. TUI Mode (`-tui`)
![TUI Mode](media/tui.png)

### 3. GUI Mode (`-gui`)
![GUI Mode](media/gui.png)

## Demo Video

* **YouTube Demo Video:** [Watch Demo Video](https://www.youtube.com/watch?v=hmC6XhzdtaA&list=PL6Z9xCl1EwUobzmUYJ6BOfkKbPx_ypdMk&index=5)

## License

This project is provided under the terms of the `LICENSE` file in this repository.
