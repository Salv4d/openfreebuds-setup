#!/usr/bin/env bash
# Finds a HUAWEI/HONOR headset in pairing mode, then pairs, trusts and connects it.
# Usage: ./parear.sh [part of the headset name]
set -euo pipefail

PATTERN="${1:-HUAWEI|HONOR|FreeBuds|FreeClip|FreeLace}"
SCAN_SECONDS="${SCAN_SECONDS:-60}"
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT

die() { printf 'ERRO: %s\n' "$*" >&2; exit 1; }
has() { bluetoothctl info "$1" 2>/dev/null | grep -q "$2: yes"; }
wait_for() { # wait_for <mac> <property> <seconds>
  for _ in $(seq "$3"); do has "$1" "$2" && return 0; sleep 1; done
  return 1
}

rfkill unblock bluetooth 2>/dev/null || true
timeout 5 bluetoothctl power on >/dev/null 2>&1 || true
sleep 1
bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' || die "Bluetooth desligado ou dongle ausente."

echo "Coloque o fone em modo de pareamento:"
echo "  fones na caixa, tampa aberta, segure o botão da caixa até a luz piscar em branco."
echo "Procurando por até $SCAN_SECONDS segundos..."

# One session stays open: BlueZ discards unpaired devices soon after the scan ends.
coproc BT { exec bluetoothctl --agent NoInputNoOutput >"$LOG" 2>&1; }
bt_in="${BT[1]}"
send() { printf '%s\n' "$*" >&"$bt_in"; }
sleep 1
send "default-agent"
send "scan on"

mac=""
for _ in $(seq "$SCAN_SECONDS"); do
  mac="$(bluetoothctl devices | sed 's/^Device //' \
    | awk -v p="$PATTERN" 'BEGIN { p = tolower(p) } { n = $0; sub(/^[^ ]+ /, "", n); if (tolower(n) ~ p) { print $1; exit } }')"
  [ -n "$mac" ] && break
  sleep 1
done
send "scan off"
[ -n "$mac" ] || { send "quit"; die "Fone não encontrado. Confira o modo de pareamento e rode de novo."; }

name="$(bluetoothctl info "$mac" | sed -n 's/^\tName: //p')"
echo "Encontrado: ${name:-$mac}"
has "$mac" Paired || send "pair $mac"
wait_for "$mac" Paired 30 || { tail -n 5 "$LOG" >&2; send "quit"; die "O pareamento falhou."; }
# Trusted devices may reconnect on their own when the case is opened.
send "trust $mac"
wait_for "$mac" Trusted 5 || { send "quit"; die "Não foi possível marcar o fone como confiável."; }
has "$mac" Connected || send "connect $mac"
wait_for "$mac" Connected 20 || { send "quit"; die "Pareado, mas não conectou. Abra a caixa e rode de novo."; }
send "quit"
echo "Conectado. O OpenFreebuds detecta o fone em até 10 segundos."
