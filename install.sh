#!/usr/bin/env bash
# Installs OpenFreebuds (Flathub, per user), enables Bluetooth and autostart.
# Safe to run more than once.
set -euo pipefail

APP_ID="pw.mmk.OpenFreebuds"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$HOME/.var/app/$APP_ID/config/openfreebuds"
AUTOSTART_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"

say() { printf '\n==> %s\n' "$*"; }
die() { printf '\nERRO: %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "Rode sem sudo. O script pede a senha se precisar."

say "1/5 Conferindo dependências"
missing=()
for tool in flatpak bluetoothctl rfkill python3; do
  command -v "$tool" >/dev/null || missing+=("$tool")
done
if [ "${#missing[@]}" -gt 0 ]; then
  echo "Faltam: ${missing[*]}. Instalando (vai pedir sua senha)."
  if command -v apt-get >/dev/null; then
    sudo apt-get update
    sudo apt-get install -y flatpak bluez rfkill python3
  elif command -v dnf >/dev/null; then
    sudo dnf install -y flatpak bluez util-linux python3
  elif command -v pacman >/dev/null; then
    sudo pacman -S --needed --noconfirm flatpak bluez bluez-utils util-linux python
  else
    die "Distribuição não reconhecida. Instale manualmente: ${missing[*]}"
  fi
fi

say "2/5 Ligando o Bluetooth"
systemctl is-active --quiet bluetooth || sudo systemctl enable --now bluetooth
rfkill unblock bluetooth || sudo rfkill unblock bluetooth
for _ in $(seq 10); do
  bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && break
  timeout 5 bluetoothctl power on >/dev/null 2>&1 || true
  sleep 1
done
bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' \
  || die "Nenhum adaptador Bluetooth ligado. Conecte o dongle e rode de novo."

say "3/5 Instalando o OpenFreebuds (cerca de 150 MB, mais os componentes do KDE)"
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user -y --noninteractive --or-update flathub "$APP_ID"

say "4/5 Configurando (bandeja, idioma, início automático)"
mkdir -p "$CONFIG_DIR" "$AUTOSTART_DIR"
# Only fills in missing keys, so existing user choices are kept.
python3 - "$CONFIG_DIR/openfreebuds_qt.json" "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" <<'PY'
import json, pathlib, sys

path, lang = pathlib.Path(sys.argv[1]), sys.argv[2]
data = json.loads(path.read_text()) if path.exists() else {}
ui = data.setdefault("ui", {})
ui.setdefault("background", True)
ui.setdefault("first_run_finished", True)
if lang.startswith("pt"):
    # The app looks for "pt-BR" but the system reports "pt_BR", so auto falls back to English.
    ui.setdefault("language", "pt-BR")
data.setdefault("device", {}).setdefault("auto_setup", True)
path.write_text(json.dumps(data, ensure_ascii=False, indent=4))
PY
cat > "$AUTOSTART_DIR/$APP_ID.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=OpenFreebuds
Exec=flatpak run --user $APP_ID
Icon=$APP_ID
Terminal=false
X-GNOME-Autostart-enabled=true
DESKTOP
# Marker the app reads to show its autostart option as enabled.
cp "$AUTOSTART_DIR/$APP_ID.desktop" "$CONFIG_DIR/autostart"

say "5/5 Abrindo o app na bandeja"
if ! flatpak ps --columns=application | grep -qx "$APP_ID"; then
  setsid flatpak run --user "$APP_ID" >/dev/null 2>&1 </dev/null &
fi

say "Pronto. Falta só parear o fone (uma única vez):"
echo "    $HERE/parear.sh"
