#!/bin/sh
# run_rpa.sh — Chrome/socat por SSH, node en contenedor

SSH="ssh -i /home/node/.ssh/id_ed25519 -o StrictHostKeyChecking=no operador@172.19.0.1"

cleanup() {
  echo "[RPA] Matando Chrome y socat en host..." >&2
  $SSH "killall google-chrome socat 2>/dev/null; rm -f /home/operador/chrome-data-test/SingletonLock" || true
}

trap cleanup EXIT

# ── 1. Arrancar Chrome + socat en el host vía SSH ───────────────
echo "[RPA] Arrancando Chrome y socat en host..." >&2
$SSH "killall google-chrome socat 2>/dev/null; rm -f /home/operador/chrome-data-test/SingletonLock; sleep 1; DISPLAY=:0 nohup google-chrome --remote-debugging-port=9333 --user-data-dir=/home/operador/chrome-data-test --remote-debugging-address=127.0.0.1 > /tmp/chrome.log 2>&1 & nohup socat TCP-LISTEN:9222,bind=172.19.0.1,fork,reuseaddr TCP:127.0.0.1:9333 > /tmp/socat.log 2>&1 &"

# ── 2. Health check desde el contenedor ─────────────────────────
echo "[RPA] Esperando Chrome..." >&2
i=0
while [ $i -lt 20 ]; do
  if node -e "require('http').get('http://172.19.0.1:9222/json/version', r => process.exit(r.statusCode === 200 ? 0 : 1)).on('error', () => process.exit(1))" 2>/dev/null; then
    echo "[RPA] Chrome listo (intento $i)" >&2
    break
  fi
  sleep 0.5
  i=$((i + 1))
  if [ $i -eq 20 ]; then
    echo "[RPA] ERROR: Chrome no arrancó" >&2
    exit 1
  fi
done

# ── 3. Ejecutar JS dentro del contenedor (como antes) ───────────
echo "[RPA] Ejecutando JS..." >&2
cd /home/operador/proyectos/robot_create_account
node create_account_with_login.js "$1"
JS_EXIT=$?

exit $JS_EXIT