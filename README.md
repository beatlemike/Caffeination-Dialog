<img src="Caffeinate%20Icon.png" alt="Caffeinate" width="128">

# Caffeination Dialog
![platform][platform-Jamf-shield] ![language][language-zshell-shield] ![ui][ui-swiftDialog-shield]

**macOS** script for use in **Jamf** that prompts the user with swiftDialog to keep their Mac computer awake for 1 - 120 minutes.

---

## Overview

| Script | swiftDialog Prompt | Input Validation | Replaces Old Session | Keeps Display Awake | Changes System Settings |
|--------|--------------------|------------------|----------------------|---------------------|-------------------------|
| [Caffeination Dialog](Caffeination%20Dialog.zsh) | ✅ | ✅ | ✅ | ✅ | ❌ |

---

## Table of Contents

- [What It Does](#what-it-does)
- [Where It Looks](#where-it-looks)
- [How It Works](#how-it-works)
- [Usage](#usage)
- [Notes for Developers](#notes-for-developers)

---

## What It Does

- Asks the user how many minutes to keep the Mac computer awake
- Re-prompts until the user enters a whole number in range, or cancels
- Stops any previous session started by this script
- Runs `caffeinate` in the background so it keeps going after the script exits

---

## Where It Looks

**swiftDialog:**
```
/usr/local/bin/dialog
```

**System-level paths:**
- `/usr/bin/caffeinate`
- `/usr/bin/pkill`
- `/usr/bin/plutil`

**Log file:**
```
~/Library/Logs/ORG/Caffeination Dialog <date>.log
```

---

## How It Works

1. **Pre-flight checks**
   - Exits with an error if no user is logged in or swiftDialog isn't installed

2. **Prompt for minutes**
   - Shows a swiftDialog text field pre-filled with the default minutes
   - Exits cleanly if the user clicks Cancel or closes the dialog

3. **Validate the entry**
   - Reads the answer from swiftDialog's JSON output with `plutil`
   - Shows a warning dialog and asks again if the entry isn't a whole number between 1 and the max

4. **Caffeinate**
   - Kills any `caffeinate -d -t` session from a previous run
   - Starts `caffeinate -d -t <seconds>` in the background with `nohup` and `disown`
   - Confirms the new process is running and logs its PID

---

## Usage

Intended to be deployed as a Jamf policy:

- Must be run as root (Jamf handles this)
- Self Service (Software Center), since the user picks the duration
- Requires a logged-in user and swiftDialog

**Parameters:**

| Parameter | Variable | Description | Default |
|-----------|----------|-------------|---------|
| Parameter 4 | `default_minutes` | Minutes pre-filled in the dialog | `15` |
| Parameter 5 | `max_minutes` | Most minutes a user can pick | `120` |

---

## Notes for Developers

- The text field label (`field_label`) is also the key used to pull the answer out of the JSON, so change it in one place only
- `stopOldCaffeinate` matches on `caffeinate -d -t`, so it also kills any manual `caffeinate` run with those same arguments
- `caffeinate -d` keeps the display awake, which also stops the computer from idle sleeping
- `promptForMinutes` is captured with `$( )`, so don't log from inside it or the log lines end up in the JSON

[platform-Jamf-shield]: https://img.shields.io/badge/platform-Jamf-blue
[language-zshell-shield]: https://img.shields.io/badge/language-zshell-green
[ui-swiftDialog-shield]: https://img.shields.io/badge/ui-swiftDialog-yellow