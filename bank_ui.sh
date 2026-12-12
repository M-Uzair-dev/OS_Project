#!/bin/bash
# Bank of OS - with a text window interface (whiptail)
# Accounts are kept in memory, so they are lost when the program exits

if ! command -v whiptail > /dev/null; then
    echo "whiptail is missing. Install it with: sudo apt install whiptail"
    exit 1
fi

TITLE="Bank of OS"

# Three lookup tables. The key is the account number.
declare -A names pins balances

# Black and white theme (part=text,background). Selected items are inverted.
export NEWT_COLORS='
root=white,black
window=white,black
border=white,black
shadow=black,black
title=white,black
textbox=white,black
entry=black,white
listbox=white,black
actlistbox=white,black
actsellistbox=black,white
button=black,white
actbutton=black,white
compactbutton=white,black
'

# ---------- Window functions ----------
# whiptail draws the window on stdout and returns the answer on stderr.
# 3>&1 1>&2 2>&3 swaps the two, so that $( ) can capture the answer.
# Pressing Cancel or Esc makes whiptail return a non-zero status.

# Show a message:  msg <text>
msg() {
    whiptail --title "$TITLE" --msgbox "$1" 9 50
}

# Ask for text:  ask <question>
ask() {
    whiptail --title "$TITLE" --inputbox "$1" 9 50 3>&1 1>&2 2>&3
}

# Ask for a PIN, shown as ****:  ask_pin <question>
ask_pin() {
    whiptail --title "$TITLE" --passwordbox "$1" 9 50 3>&1 1>&2 2>&3
}

# Show a menu:  menu <text> <tag> <item> <tag> <item> ...
menu() {
    local text=$1
    shift
    whiptail --title "$TITLE" --menu "$text" 13 50 4 "$@" 3>&1 1>&2 2>&3
}

# ---------- Helper functions ----------

# Does this account number exist?
exists() {
    [ -n "$1" ] && [ -n "${names[$1]}" ]
}

# Ask for an amount and store it in $amount
# Pattern: first digit 1-9, then up to 8 more digits
read_amount() {
    amount=$(ask "Amount:") || return 1
    if ! [[ $amount =~ ^[1-9][0-9]{0,8}$ ]]; then
        msg "Invalid amount."
        return 1
    fi
}

# Is there enough money for $amount?
enough_balance() {
    if [ "$amount" -gt "${balances[$acc]}" ]; then
        msg "Insufficient balance."
        return 1
    fi
}

# ---------- Banking functions ----------

register() {
    name=$(ask "Name:") || return
    if [ -z "$name" ]; then
        msg "Name cannot be empty."
        return
    fi

    pin=$(ask_pin "Choose a 4-digit PIN:") || return
    if ! [[ $pin == [0-9][0-9][0-9][0-9] ]]; then
        msg "Invalid PIN. It must be 4 digits."
        return
    fi

    # Keep generating until the number is not already taken
    number=$(shuf -i 100000-999999 -n 1)
    while exists "$number"; do
        number=$(shuf -i 100000-999999 -n 1)
    done

    names[$number]=$name
    pins[$number]=$pin
    balances[$number]=0
    msg "Account created.\nYour account number is $number"
}

login() {
    acc=$(ask "Account number:") || return
    pin=$(ask_pin "PIN:") || return
    if exists "$acc" && [ "$pin" = "${pins[$acc]}" ]; then
        account_menu
    else
        msg "Wrong account number or PIN."
    fi
}

deposit() {
    read_amount || return
    balances[$acc]=$(( balances[$acc] + amount ))
    msg "Deposited $amount"
}

withdraw() {
    read_amount || return
    enough_balance || return
    balances[$acc]=$(( balances[$acc] - amount ))
    msg "Withdrew $amount"
}

transfer() {
    to=$(ask "Send to account number:") || return
    if ! exists "$to"; then
        msg "Account not found."
        return
    fi
    if [ "$to" = "$acc" ]; then
        msg "You cannot transfer to your own account."
        return
    fi

    read_amount || return
    enough_balance || return
    balances[$acc]=$(( balances[$acc] - amount ))
    balances[$to]=$(( balances[$to] + amount ))
    msg "Transferred $amount to ${names[$to]}"
}

# ---------- Menus ----------

account_menu() {
    while true; do
        text="Welcome, ${names[$acc]}\nAccount: $acc    Balance: ${balances[$acc]}"
        choice=$(menu "$text" 1 Deposit 2 Withdraw 3 Transfer 4 Logout) || return
        case $choice in
            1) deposit ;;
            2) withdraw ;;
            3) transfer ;;
            4) return ;;
        esac
    done
}

while true; do
    choice=$(menu "Choose an option:" 1 Register 2 Login 3 Exit) || break
    case $choice in
        1) register ;;
        2) login ;;
        3) break ;;
    esac
done
clear
echo "Goodbye."
