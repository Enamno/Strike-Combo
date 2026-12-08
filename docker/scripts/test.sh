#!/bin/sh
# Corre los tests unitarios (game/tests/unit) y las pruebas de humo (game/tests/smoke).
# Sale con código 1 si algún test falla o si aparece cualquier SCRIPT ERROR.

LOG=/tmp/test_output.log
STATUS=0

godot --headless --path /project/game --import > /dev/null 2>&1

: > "$LOG"
timeout 120 godot --headless --path /project/game --script res://tests/test_runner.gd 2>&1 | tee -a "$LOG" || true
for smoke in /project/game/tests/smoke/smoke_*.gd; do
    timeout 120 godot --headless --path /project/game --script "res://tests/smoke/$(basename "$smoke")" 2>&1 | tee -a "$LOG" || true
done

if ! grep -q "Resultado:" "$LOG" || [ "$(grep -c "SMOKE OK" "$LOG")" -ne "$(ls /project/game/tests/smoke/smoke_*.gd | wc -l)" ]; then
    echo "ERROR: alguna prueba no terminó (posible cuelgue o error)."
    STATUS=1
fi
if grep -q "FALLA" "$LOG"; then
    STATUS=1
fi
if grep -q "SCRIPT ERROR" "$LOG"; then
    echo "ERROR: hubo errores de script durante los tests."
    STATUS=1
fi

[ "$STATUS" = "0" ] && echo "TODO OK" || echo "HAY FALLAS"
exit $STATUS
