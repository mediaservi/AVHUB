#!/bin/bash
# AVHUB · DONUT · puente local (v1.0). Mira la red donde está este equipo y se lo cuenta al panel ADMIN.
# Solo usa herramientas que trae macOS (ifconfig, ping, arp, dig, curl). No abre puertos ni guarda nada fuera de su carpeta.
DIR="$HOME/Library/Application Support/AVHUB-puente"
CFG="$DIR/config"
EVERY=600     # lectura completa cada 10 min
POLL=30       # cada 30 s pregunta si en el panel se ha pulsado ESCANEAR AHORA

cfg() { sed -n "s/^$1=//p" "$CFG" 2>/dev/null | head -1; }
limpia() { tr -cd 'A-Za-z0-9._-' | cut -c1-40; }

# stdin: salida de «arp -an»; $1 = prefijos de subred permitidos separados por espacio (192.168.1)
# stdout: una línea por aparato: mac ip
parse_arp() {
  awk -v bases="$1" '
    BEGIN { n = split(bases, B, " ") }
    /incomplete/ { next }
    {
      ip = $2; gsub(/[()]/, "", ip); mac = $4
      if (split(mac, o, ":") != 6 || mac !~ /^[0-9a-fA-F:]+$/) next
      ok = 0; for (i = 1; i <= n; i++) if (index(ip, B[i] ".") == 1) ok = 1
      if (!ok) next
      m = split(mac, o, ":"); out = ""
      for (j = 1; j <= m; j++) { x = tolower(o[j]); if (length(x) == 1) x = "0" x; out = out (j > 1 ? ":" : "") x }
      if (out == "ff:ff:ff:ff:ff:ff" || out ~ /^01:00:5e/) next
      print out, ip
    }'
}

# subredes /24 de las interfaces activas con IP (salta 169.254.x.x)
subredes() {
  local ifc ip
  for ifc in $(ifconfig -l); do
    case "$ifc" in en*) ;; *) continue ;; esac
    ip=$(ifconfig "$ifc" 2>/dev/null | awk '/status: active/{a=1} /inet /{p=$2} END{if(a) print p}')
    case "$ip" in ""|169.254.*) continue ;; esac
    echo "${ip%.*}"
  done | sort -u
}

escanea() {
  local bases b i
  bases=$(subredes)
  [ -n "$bases" ] || return 1
  for b in $bases; do
    for i in $(seq 1 254); do
      ping -c 1 -t 1 "$b.$i" >/dev/null 2>&1 &
      [ $((i % 50)) -eq 0 ] && wait
    done
    wait
  done
  local lista json="" sep="" mac ip nom
  lista=$(arp -an | parse_arp "$(echo $bases)")
  while read -r mac ip; do
    [ -n "$mac" ] || continue
    nom=$(dig +short +time=1 +tries=1 -x "$ip" "@${ip%.*}.1" 2>/dev/null | head -1 | sed 's/\.$//; s/\..*$//' | limpia)
    json="$json$sep{\"mac\":\"$mac\",\"ip\":\"$ip\",\"nom\":\"$nom\",\"red\":\"${ip%.*}.x\"}"
    sep=","
  done <<< "$lista"
  printf '%s' "$json"
}

api() { printf '%s' "$1" | curl -sSL --proto '=https' --proto-redir '=https' --max-time 30 -H 'Content-Type: text/plain;charset=utf-8' --data-binary @- "$URL" 2>/dev/null; }

if [ "$1" = "--prueba" ]; then   # para comprobar sin enviar nada
  escanea; echo; exit 0
fi

URL=$(cfg URL); SITIO=$(cfg SITIO); TOKEN=$(cfg TOKEN)
[[ $URL =~ ^https://script\.google\.com/macros/s/[A-Za-z0-9_-]+/exec$ ]] && [[ $SITIO =~ ^[A-Za-z0-9_-]{1,40}$ ]] && [[ $TOKEN =~ ^[A-Za-z0-9]{20,80}$ ]] || { echo "Configuración no válida en $CFG"; exit 1; }
last=0
while true; do
  now=$(date +%s)
  resp=$(api "{\"t\":\"donut\",\"s\":\"$SITIO\",\"k\":\"$TOKEN\",\"ping\":1}")
  case "$resp" in
    *'"error":"token"'*) echo "$(date) clave no válida: reinstala el puente desde DONUT"; sleep 600; continue ;;
  esac
  pedir=0; case "$resp" in *'"pedir":true'*) pedir=1 ;; esac
  if [ "$pedir" = 1 ] || [ $((now - last)) -ge $EVERY ]; then
    lista=$(escanea)
    if [ -n "$lista" ]; then
      api "{\"t\":\"donut\",\"s\":\"$SITIO\",\"k\":\"$TOKEN\",\"aparatos\":[$lista]}" >/dev/null
      last=$now
    fi
  fi
  sleep $POLL
done
