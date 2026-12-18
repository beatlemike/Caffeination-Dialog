#!/bin/zsh --no-rcs

####################################################################################################
#
# Caffeination Dialog
#
####################################################################################################
#
# Description
#
#   Prompts the user with swiftDialog to keep the computer awake for 1 - 120 minutes.
#
####################################################################################################
#
# HISTORY
#
#   Version 1.0.0, 12.17.2026, Mike Fredette (@beatlemike)
#
####################################################################################################

####################################################################################################
#
# Global Variables
#
####################################################################################################

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Jamf Parameters
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

default_minutes="${4:-"15"}"            # Parameter 4: Minutes pre-filled in the dialog (eg: 15)
max_minutes="${5:-"120"}"               # Parameter 5: Most minutes a user can pick (eg: 120)

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# swiftDialog
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# swiftDialog location
dialog_bin="/usr/local/bin/dialog"

# Text field label, also used as the key to read the answer back out of the JSON
field_label="Minutes (1-${max_minutes})"

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# User
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Get the logged in user and their home folder
logged_in_user=$(/usr/bin/stat -f %Su /dev/console)
user_home=$(/usr/bin/dscl . -read "/Users/$logged_in_user" NFSHomeDirectory | /usr/bin/awk '{print $2}')

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Logging
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Use the user's Logs folder if someone's logged in, otherwise the system Logs folder
if [[ -z "$logged_in_user" || "$logged_in_user" == "root" || "$logged_in_user" == "loginwindow" ]]; then
	log_dir="/Library/Logs/ORG"
else
	log_dir="$user_home/Library/Logs/ORG"
fi
log_name="Caffeination Dialog $(/bin/date "+%Y-%m-%d %H.%M.%S").log"
logfile="$log_dir/$log_name"

####################################################################################################
#
# Functions
#
####################################################################################################

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Logging
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Logs a timestamped message to terminal
logMe() {
	local msg="$1"
	local notimestamp="$2"

	if [[ -z "$msg" || -n "$notimestamp" ]]; then
		echo "$msg"
		[[ -n "$logfile" ]] && echo "$msg" >> "$logfile"
		return
	fi

	local ts
	ts=$(date "+%b %e %T")

	echo "$ts $msg"
	[[ -n "$logfile" ]] && echo "$ts $msg" >> "$logfile"
}

# Logs a success message
logSuccess() {
	logMe "✅ $1"
}

# Logs a warning message
logWarn() {
	logMe "⚠️ $1"
}

# Logs an error message
logError() {
	logMe "❌ $1"
}

# Logs the closing banner and exits with the given code
exitScript() {
	logMe ""
	logMe "================================================================" "banner"
	if [[ "$1" -eq 0 ]]; then
		logMe " ✅ Caffeination Dialog Complete" "banner"
	else
		logMe " ❌ Caffeination Dialog Failed ($1)" "banner"
	fi
	logMe "================================================================" "banner"

	exit "$1"
}

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Dialogs
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Asks the user how many minutes to stay awake and outputs swiftDialog's JSON
promptForMinutes() {
	"$dialog_bin" \
		--title "none" \
		--message "Keep computer awake for:" \
		--textfield "${field_label},required,value=${default_minutes}" \
		--button1text "Start" \
		--button2text "Cancel" \
		--icon "SF=desktopcomputer.and.macbook" \
		--ontop \
		--moveable \
		--width 600 \
		--height 180 \
		--json
}

# Tells the user their entry was out of range
showInvalidEntry() {
	"$dialog_bin" \
		--title "none" \
		--message "Minutes must be between 1 and ${max_minutes}" \
		--button1text "OK" \
		--icon "SF=exclamationmark.triangle" \
		--ontop \
		--width 400 \
		--height 150
}

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Caffeinate
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Kills any caffeinate this script started earlier (matched by its -d -t arguments)
stopOldCaffeinate() {
	/usr/bin/pkill -f "caffeinate -d -t"
}

# Starts caffeinate in the background so it keeps brewing after the script exits
startCaffeinate() {
	/usr/bin/nohup /usr/bin/caffeinate -d -t "$1" &>/dev/null &
	caffeinate_pid=$!
	disown
}

####################################################################################################
#
# Do The Thing
#
####################################################################################################

/bin/mkdir -p "$log_dir"
[[ "$log_dir" == "$user_home"* ]] && /usr/sbin/chown -R "$logged_in_user" "$log_dir"
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Begin Log
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "================================================================" "banner"
logMe " Caffeination Dialog" "banner"
logMe "================================================================" "banner"
logMe ""

# Make sure someone is actually logged in to see the dialog
if [[ -z "$logged_in_user" || "$logged_in_user" == "root" || "$logged_in_user" == "loginwindow" ]]; then
	logError "No user logged in"
	exitScript 1
fi

logSuccess "Logged in user: $logged_in_user"
logSuccess "User home: $user_home"

# Make sure swiftDialog is installed
if [[ ! -x "$dialog_bin" ]]; then
	logError "swiftDialog not found at $dialog_bin"
	exitScript 1
fi

logSuccess "swiftDialog found at $dialog_bin"
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Prompt For Minutes
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Prompt For Minutes" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

# Keep asking until we get a valid number or the user cancels
while true; do
	# Show the prompt and grab the button they clicked
	selection=$(promptForMinutes)
	dialog_exit=$?

	# Anything other than Start means they bailed
	if [[ $dialog_exit -ne 0 ]]; then
		logWarn "User cancelled (swiftDialog exit code $dialog_exit)"
		exitScript 0
	fi

	# Pull the minutes out of the JSON
	minutes=$(echo "$selection" | /usr/bin/plutil -extract "$field_label" raw -)

	# Whole numbers in range only, otherwise warn them and try again
	if [[ ! "$minutes" =~ ^[0-9]+$ ]] || [[ $minutes -lt 1 ]] || [[ $minutes -gt $max_minutes ]]; then
		logWarn "Invalid entry: \"$minutes\""
		showInvalidEntry
		continue
	fi

	logSuccess "User picked $minutes minute(s)"
	break
done

logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Caffeinate
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Caffeinate" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

# Convert minutes to seconds for caffeinate
duration=$((minutes * 60))

# Dump out any old pot before brewing a fresh one
if stopOldCaffeinate; then
	logSuccess "Stopped previous caffeinate session"
else
	logMe "No previous caffeinate session running"
fi

# Fire it up
startCaffeinate "$duration"

# Make sure caffeinate is actually running
if /bin/kill -0 "$caffeinate_pid" 2>/dev/null; then
	logSuccess "Caffeinating for $minutes minute(s) (PID $caffeinate_pid)"
else
	logError "caffeinate failed to start"
	exitScript 1
fi

####################################################################################################
#
# Exit
#
####################################################################################################

exitScript 0