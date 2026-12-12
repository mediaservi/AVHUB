#!/bin/bash
# AVHUB · DONUT · instalador del puente local. Uso (lo da el panel):  instalar.sh '<URL del panel>' '<sitio>'   |   instalar.sh --quitar
main() {
  local DIR="$HOME/Library/Application Support/AVHUB-puente"
  local PLIST="$HOME/Library/LaunchAgents/com.mediaservi.donut-puente.plist"
  local ETQ="com.mediaservi.donut-puente"
  parar() { launchctl bootout "gui/$(id -u)/$ETQ" >/dev/null 2>&1 || launchctl unload "$PLIST" >/dev/null 2>&1 || true; }

  if [ "$1" = "--quitar" ]; then
    parar; rm -f "$PLIST"; rm -rf "$DIR"
    echo "Puente quitado de este equipo. Para que la clave deje de valer, pulsa RESTABLECER en DONUT."; return 0
  fi
  local URL="$1" SITIO="$2" TOKEN
  [[ $URL =~ ^https://script\.google\.com/macros/s/[A-Za-z0-9_-]+/exec$ ]] || { echo "La dirección del panel no es válida."; return 1; }
  [[ $SITIO =~ ^[A-Za-z0-9_-]{1,40}$ ]] || { echo "El sitio no es válido."; return 1; }

  printf 'Pega la clave que te da el panel (no se ve al pegar): '
  read -rs TOKEN </dev/tty; echo
  [[ $TOKEN =~ ^[A-Za-z0-9]{20,80}$ ]] || { echo "La clave no es válida."; return 1; }

  mkdir -p "$DIR" && chmod 700 "$DIR"
  curl -fsS --proto '=https' --proto-redir '=https' "https://raw.githubusercontent.com/mediaservi/avhub/main/donut-puente/donut-puente.sh" -o "$DIR/donut-puente.sh.tmp" || { rm -f "$DIR/donut-puente.sh.tmp"; echo "No se pudo descargar el puente."; return 1; }
  mv "$DIR/donut-puente.sh.tmp" "$DIR/donut-puente.sh" && chmod 755 "$DIR/donut-puente.sh"
  ( umask 077; printf 'URL=%s\nSITIO=%s\nTOKEN=%s\n' "$URL" "$SITIO" "$TOKEN" > "$DIR/config" ); chmod 600 "$DIR/config"

  mkdir -p "$HOME/Library/LaunchAgents"
  cat > "$PLIST" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$ETQ</string>
<key>ProgramArguments</key><array><string>/bin/bash</string><string>$DIR/donut-puente.sh</string></array>
<key>RunAtLoad</key><true/><key>KeepAlive</key><true/>
<key>StandardOutPath</key><string>$DIR/puente.log</string><key>StandardErrorPath</key><string>$DIR/puente.log</string>
</dict></plist>
PL
  parar
  launchctl bootstrap "gui/$(id -u)" "$PLIST" >/dev/null 2>&1 || launchctl load -w "$PLIST"
  sleep 6
  local R
  R=$(printf '%s' "{\"t\":\"donut\",\"s\":\"$SITIO\",\"k\":\"$TOKEN\",\"ping\":1}" | curl -sSL --proto '=https' --proto-redir '=https' --max-time 25 -H 'Content-Type: text/plain;charset=utf-8' --data-binary @- "$URL" 2>/dev/null)
  case "$R" in
    *'"ok":true'*) echo "✔ Puente instalado y conectado al panel. Vuelve a DONUT y pulsa ESCANEAR AHORA." ;;
    *) echo "✖ El puente está instalado pero el panel no lo acepta ($R). Crea una clave nueva en DONUT y repite."; return 1 ;;
  esac
}
main "$@"
