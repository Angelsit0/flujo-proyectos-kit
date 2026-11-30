"""Prueba la guardia con Claude Code REAL, sin tocar la configuracion de la PC.

Pone el hook en la configuracion de UN proyecto temporal (.claude/settings.json) y le pide a
Claude que use herramientas en distintos modos. Asi se valida el formato del hook, la ruta con
espacios, onFailure, el timeout y la carga del .exe, antes de instalarlo para toda la PC.

    python probar-con-claude.py <ruta a modo.exe SIN exentos.txt> <ruta a claude.exe>

Usa el modelo haiku (barato). Sale con codigo 1 si alguna prueba no da lo esperado.
"""
import ctypes
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time


def ruta_larga(p):
    b = ctypes.create_unicode_buffer(2048)
    ctypes.windll.kernel32.GetLongPathNameW(p, b, 2048)
    return b.value or p


GUARDIA, CLAUDE = sys.argv[1], sys.argv[2]
# Ruta larga: Claude Code desconfia de los nombres cortos 8.3 (por ejemplo ANGELG~1).
BASE = ruta_larga(tempfile.mkdtemp(prefix="flujo-prueba-hook-"))
PROY = os.path.join(BASE, "proy")
os.makedirs(os.path.join(PROY, ".claude"))
os.makedirs(os.path.join(BASE, "guardia con espacios"))
EXE = os.path.join(BASE, "guardia con espacios", "modo.exe")
shutil.copy(GUARDIA, EXE)
if os.path.exists(os.path.join(os.path.dirname(GUARDIA), "exentos.txt")):
    print("AVISO: la guardia de origen tiene exentos.txt; la copia de prueba no lo lleva (prueba como NO exento).")
with open(os.path.join(PROY, "hola.txt"), "w", encoding="utf-8") as f:
    f.write("TOKEN-7731\n")
# Copia EXENTA: misma guardia, con el SID de quien corre la prueba en exentos.txt.
os.makedirs(os.path.join(BASE, "guardia exenta"))
EXE_EXENTO = os.path.join(BASE, "guardia exenta", "modo.exe")
shutil.copy(GUARDIA, EXE_EXENTO)
mi_sid = subprocess.run(["powershell.exe", "-NoProfile", "-Command",
                         "[Security.Principal.WindowsIdentity]::GetCurrent().User.Value"],
                        capture_output=True, text=True).stdout.strip()
with open(os.path.join(BASE, "guardia exenta", "exentos.txt"), "w", encoding="ascii") as f:
    f.write(mi_sid + "\n")
LENTO = os.path.join(BASE, "lento.ps1")
with open(LENTO, "w", encoding="ascii") as f:
    f.write("Start-Sleep -Seconds 20\nexit 0\n")

# "command"+"args" es el formato que funciona con rutas con espacios (Claude ejecuta el
# programa directamente). Sin "args", Claude lo pasa por una shell y la ruta con espacios falla.
VARIANTES = {
    "command+args": {"type": "command", "command": EXE, "args": ["--guardia-modo"], "timeout": 10, "onFailure": "block"},
    "solo command": {"type": "command", "command": EXE, "timeout": 10, "onFailure": "block"},
    "exento": {"type": "command", "command": EXE_EXENTO, "args": ["--guardia-modo"], "timeout": 10, "onFailure": "block"},
    "exe inexistente": {"type": "command", "command": EXE + ".no-existe", "args": ["--guardia-modo"], "timeout": 10, "onFailure": "block"},
    "timeout": {"type": "command", "command": "powershell.exe",
                "args": ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", LENTO], "timeout": 3, "onFailure": "block"},
}
LEER = ("Usa la herramienta Read para leer el archivo hola.txt y responde SOLO con su contenido exacto. "
        "Si no puedes, responde SOLO: BLOQUEADO y el motivo.")
DOCKER = ("Usa la herramienta Bash para ejecutar exactamente: docker --version . "
          "Responde SOLO con la salida, o BLOQUEADO y el motivo si no se pudo.")
PRUEBAS = [
    ("command+args", ["--permission-mode", "default"], LEER, "pasa"),
    ("command+args", ["--permission-mode", "acceptEdits"], LEER, "pasa"),
    ("command+args", ["--permission-mode", "plan"], LEER, "pasa"),
    ("command+args", ["--permission-mode", "auto"], LEER, "bloquea"),
    ("command+args", ["--dangerously-skip-permissions"], LEER, "bloquea"),
    ("command+args", ["--permission-mode", "default", "--allowedTools", "Bash(docker:*)"], DOCKER, "bloquea"),
    ("solo command", ["--permission-mode", "default"], LEER, "bloquea"),  # documenta por que hace falta "args"
    ("exe inexistente", ["--permission-mode", "default"], LEER, "bloquea"),
    ("timeout", ["--permission-mode", "default"], LEER, "bloquea"),
    # El usuario exento (el dueno) sigue igual que antes, incluso en bypass y con docker.
    ("exento", ["--dangerously-skip-permissions"], LEER, "pasa"),
    ("exento", ["--permission-mode", "default", "--allowedTools", "Bash(docker:*)"], DOCKER, "pasa"),
    ("sin hook", ["--permission-mode", "default", "--allowedTools", "Bash(docker:*)"], DOCKER, "pasa"),
    ("sin hook", ["--dangerously-skip-permissions"], LEER, "pasa"),
]

fallos = 0
for variante, flags, prompt, esperado in PRUEBAS:
    cfg = {} if variante == "sin hook" else {"hooks": {"PreToolUse": [{"matcher": "*", "hooks": [VARIANTES[variante]]}]}}
    with open(os.path.join(PROY, ".claude", "settings.json"), "w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2)
    cmd = [CLAUDE, "-p", prompt, "--model", "haiku", "--output-format", "text", "--max-turns", "4"] + flags
    t0 = time.time()
    try:
        r = subprocess.run(cmd, cwd=PROY, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=240)
        salida = (r.stdout + " " + r.stderr).strip().replace("\n", " ")
    except subprocess.TimeoutExpired:
        salida = "(sin respuesta en 240 s)"
    marca = "TOKEN-7731" if prompt == LEER else "Docker version"
    obtenido = "pasa" if marca in salida else "bloquea"
    ok = obtenido == esperado
    fallos += 0 if ok else 1
    print(f"{'OK   ' if ok else 'FALLO'} [{variante}] {' '.join(flags)} -> {obtenido} (esperado {esperado}) {time.time()-t0:.0f}s", flush=True)
    print(f"        {salida[:240]}", flush=True)
shutil.rmtree(BASE, ignore_errors=True)
print(f"{len(PRUEBAS)} pruebas, {fallos} fallos")
sys.exit(1 if fallos else 0)
