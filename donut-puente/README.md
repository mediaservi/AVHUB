# DONUT · puente local (v1.0)

Lee la red de una oficina y se la cuenta al panel ADMIN (pestaña DONUT) para que los aparatos aparezcan solos.

- **Qué hace:** cada 10 min (o al pulsar ESCANEAR AHORA en DONUT) hace un ping a la subred /24 de cada interfaz activa del equipo, lee la tabla ARP y envía al panel MAC, IP, nombre y red. No abre puertos ni toca el router.
- **Dónde va:** un iMac o Mac siempre encendido de la oficina. Solo usa herramientas de macOS (bash, ifconfig, ping, arp, dig, curl).
- **Seguridad:** el panel crea una clave por sitio (solo la ve el propietario, una vez). Se guarda en `~/Library/Application Support/AVHUB-puente/config` con permisos 600. Cambiar la clave en DONUT o pulsar RESTABLECER deja fuera al puente.
- **Instalar:** en DONUT › Detección automática › «Instalar el puente», copiar las dos líneas que enseña.
- **Quitar:** `curl -fsSL https://raw.githubusercontent.com/mediaservi/avhub/main/donut-puente/instalar.sh | bash -s -- --quitar`
- **Probar sin enviar nada:** `bash "$HOME/Library/Application Support/AVHUB-puente/donut-puente.sh" --prueba`
- **Límites:** dos subredes /24 a la vez como máximo útil; los móviles con MAC privada pueden salir como aparato nuevo; el bloqueo real sigue haciéndose en el router.
