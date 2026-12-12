#!/bin/bash
# Bank of OS - a simple banking system
# Accounts are kept in memory, so they are lost when the program exits

# Three lookup tables. The key is the account number.
declare -A names pins balances

# ---------- Helper functions ----------

# Does this account number exist?
exists() {
    [ -n "$1" ] && [ -n "${names[$1]}" ]
}

# Ask for an amount and store it in $amount
# Pattern: first digit 1-9, then up to 8 more digits
read_amount() {
    read -p "Amount: " amount || exit
    if ! [[ $amount =~ ^[1-9][0-9]{0,8}$ ]]; then
        echo "Invalid amount."
        return 1
    fi
}

# Is there enough money for $amount?
enough_balance() {
    if [ "$amount" -gt "${balances[$acc]}" ]; then
        echo "Insufficient balance."
        return 1
    fi
}

# ---------- Banking functions ----------

register() {
    read -p "Name: " name || exit
    if [ -z "$name" ]; then
        echo "Name cannot be empty."
        return
    fi

    read -s -p "Choose a 4-digit PIN: " pin || exit
    echo
    if ! [[ $pin == [0-9][0-9][0-9][0-9] ]]; then
        echo "Invalid PIN. It must be 4 digits."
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
    echo "Account created. Your account number is $number"
}

login() {
    read -p "Account number: " acc || exit
    read -s -p "PIN: " pin || exit
    echo
    if exists "$acc" && [ "$pin" = "${pins[$acc]}" ]; then
        account_menu
    else
        echo "Wrong account number or PIN."
    fi
}

deposit() {
    read_amount || return
    balances[$acc]=$(( balances[$acc] + amount ))
    echo "Deposited $amount"
}

withdraw() {
    read_amount || return
    enough_balance || return
    balances[$acc]=$(( balances[$acc] - amount ))
    echo "Withdrew $amount"
}

transfer() {
    read -p "Send to account number: " to || exit
    if ! exists "$to"; then
        echo "Account not found."
        return
    fi
    if [ "$to" = "$acc" ]; then
        echo "You cannot transfer to your own account."
        return
    fi

    read_amount || return
    enough_balance || return
    balances[$acc]=$(( balances[$acc] - amount ))
    balances[$to]=$(( balances[$to] + amount ))
    echo "Transferred $amount to ${names[$to]}"
}

# ---------- Menus ----------

account_menu() {
    echo
    echo "Welcome, ${names[$acc]}"
    while true; do
        echo
        echo "Account: $acc    Balance: ${balances[$acc]}"
        echo "1) Deposit"
        echo "2) Withdraw"
        echo "3) Transfer"
        echo "4) Logout"
        read -p "Choose: " choice || exit
        case $choice in
            1) deposit ;;
            2) withdraw ;;
            3) transfer ;;
            4) return ;;
            *) echo "Invalid choice." ;;
        esac
    done
}

while true; do
    echo
    echo "===== Bank of OS ====="
    echo "1) Register"
    echo "2) Login"
    echo "3) Exit"
    read -p "Choose: " choice || exit
    case $choice in
        1) register ;;
        2) login ;;
        3) echo "Goodbye."; exit 0 ;;
        *) echo "Invalid choice." ;;
    esac
done
