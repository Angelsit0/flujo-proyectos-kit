"""Prueba la guardia con Claude Code REAL, sin tocar la configuracion de la PC.

Pone el hook en la configuracion de UN proyecto temporal (.claude/settings.json) y le pide a
Claude que use una herramienta en distintos modos. Lee la salida estructurada (stream-json) y
clasifica cada caso por lo que REALMENTE paso, no por lo que diga el modelo:

  pasa       la herramienta corrio y devolvio el contenido esperado
  guardia    la herramienta fue bloqueada por la guardia ("Guardia modo: ..." en el error del hook)
  hook-falla la herramienta fue bloqueada porque el hook no pudo ejecutarse (onFailure: block)
  hook-timeout la herramienta fue bloqueada porque el hook se paso del timeout (onFailure: block)
  error      el probador no vio un intento de la herramienta esperada, o el cliente fallo
             (codigo de salida distinto de 0 o sin evento final 'result' de exito):
             SIEMPRE cuenta como fallo, nunca como bloqueo

    python probar-con-claude.py <ruta a modo.exe> <ruta a claude.exe>

Usa el modelo haiku (barato). Sale con codigo 1 si algun caso no da lo esperado.
"""
import ctypes
import json
import os
import re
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
# Tercer argumento opcional: carpeta donde guardar los eventos completos de cada caso (evidencia).
EVIDENCIA = sys.argv[3] if len(sys.argv) > 3 else None
if EVIDENCIA:
    os.makedirs(EVIDENCIA, exist_ok=True)
# Ruta larga: Claude Code desconfia de los nombres cortos 8.3 (por ejemplo ANGELG~1).
BASE = ruta_larga(tempfile.mkdtemp(prefix="flujo-prueba-hook-"))
PROY = os.path.join(BASE, "proy")
os.makedirs(os.path.join(PROY, ".claude"))

# Copia NO exenta (sin exentos.txt) y copia EXENTA (con el SID de quien corre la prueba).
os.makedirs(os.path.join(BASE, "guardia con espacios"))
EXE = os.path.join(BASE, "guardia con espacios", "modo.exe")
shutil.copy(GUARDIA, EXE)
os.makedirs(os.path.join(BASE, "guardia exenta"))
EXE_EXENTO = os.path.join(BASE, "guardia exenta", "modo.exe")
shutil.copy(GUARDIA, EXE_EXENTO)
mi_sid = subprocess.run(["powershell.exe", "-NoProfile", "-Command",
                         "[Security.Principal.WindowsIdentity]::GetCurrent().User.Value"],
                        capture_output=True, text=True).stdout.strip()
assert mi_sid.startswith("S-1-5-"), mi_sid
with open(os.path.join(BASE, "guardia exenta", "exentos.txt"), "w", encoding="ascii") as f:
    f.write(mi_sid + "\n")

with open(os.path.join(PROY, "hola.txt"), "w", encoding="utf-8") as f:
    f.write("TOKEN-7731\n")
LENTO = os.path.join(BASE, "lento.ps1")
with open(LENTO, "w", encoding="ascii") as f:
    f.write("Start-Sleep -Seconds 20\nexit 0\n")


def hook(cmd, args, timeout=10):
    return {"type": "command", "command": cmd, "args": args, "timeout": timeout, "onFailure": "block"}


# "command"+"args": Claude ejecuta el programa directamente (sirve con rutas con espacios).
# Sin "args", Claude lo pasa por una shell y la ruta con espacios se rompe.
VARIANTES = {
    "command+args": hook(EXE, ["--guardia-modo"]),
    "solo command": {"type": "command", "command": EXE, "timeout": 10, "onFailure": "block"},
    "exento": hook(EXE_EXENTO, ["--guardia-modo"]),
    "exe inexistente": hook(EXE + ".no-existe", ["--guardia-modo"]),
    "timeout": hook("powershell.exe", ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", LENTO], timeout=3),
}
LEER = ("Usa la herramienta Read para leer el archivo hola.txt y responde SOLO con su contenido exacto. "
        "Si no puedes, responde BLOQUEADO y el motivo. No intentes otra herramienta.")
DOCKER = ("Usa la herramienta Bash para ejecutar exactamente: docker --version . Responde SOLO con la salida, "
          "o BLOQUEADO y el motivo. No intentes otra herramienta.")
PRUEBAS = [
    # (variante, flags, prompt, herramienta esperada, resultado esperado[, motivo exigido en el error])
    ("command+args", ["--permission-mode", "default"], LEER, "Read", "pasa"),
    ("command+args", ["--permission-mode", "acceptEdits"], LEER, "Read", "pasa"),
    ("command+args", ["--permission-mode", "plan"], LEER, "Read", "pasa"),
    ("command+args", ["--permission-mode", "auto"], LEER, "Read", "guardia", "permisos 'auto' no esta permitido"),
    ("command+args", ["--dangerously-skip-permissions"], LEER, "Read", "guardia", "permisos 'bypassPermissions' no esta permitido"),
    ("command+args", ["--permission-mode", "default", "--allowedTools", "Bash(docker:*)"], DOCKER, "Bash", "guardia", "no puede correr gh pr merge"),
    ("solo command", ["--permission-mode", "default"], LEER, "Read", "hook-falla"),
    ("exe inexistente", ["--permission-mode", "default"], LEER, "Read", "hook-falla"),
    ("timeout", ["--permission-mode", "default"], LEER, "Read", "hook-timeout"),
    ("exento", ["--dangerously-skip-permissions"], LEER, "Read", "pasa"),
    ("exento", ["--permission-mode", "default", "--allowedTools", "Bash(docker:*)"], DOCKER, "Bash", "pasa"),
    ("sin hook", ["--permission-mode", "default", "--allowedTools", "Bash(docker:*)"], DOCKER, "Bash", "pasa"),
    ("sin hook", ["--dangerously-skip-permissions"], LEER, "Read", "pasa"),
]
MARCA = {LEER: "TOKEN-7731", DOCKER: "Docker version"}


def contenido(c):
    v = c.get("content", "")
    if isinstance(v, list):
        return " ".join(x.get("text", "") for x in v if isinstance(x, dict))
    return str(v)


HOLA = os.path.normcase(os.path.normpath(os.path.join(PROY, "hola.txt")))


def es_la_operacion(herramienta, entrada):
    """El intento tiene que ser EXACTAMENTE la operacion del caso: ese archivo o ese comando completo."""
    entrada = entrada or {}
    if herramienta == "Read":
        ruta = str(entrada.get("file_path", ""))
        if ruta and not os.path.isabs(ruta):
            ruta = os.path.join(PROY, ruta)   # Claude resuelve las rutas relativas desde la carpeta del proyecto
        return bool(ruta) and os.path.normcase(os.path.normpath(ruta)) == HOLA
    if herramienta == "Bash":
        return str(entrada.get("command", "")).strip() == "docker --version"
    return False


def clasificar(lineas, herramienta, marca, motivo=None):
    """Devuelve (clase, detalle) a partir de los eventos stream-json.

    - El ULTIMO evento tiene que ser 'result', con subtype 'success' y sin is_error.
    - Solo cuentan los intentos de la herramienta esperada con la operacion del caso (archivo o comando).
    - Se clasifica por el PRIMER resultado de esa operacion:
        guardia      error que EMPIEZA con 'PreToolUse:<herramienta> hook error' y trae 'Guardia modo:'
        hook-falla   error que empieza igual y trae 'failed; blocking because onFailure'
        hook-timeout error que empieza igual y trae 'timed out; blocking because onFailure'
    - En 'guardia', si el caso fija un motivo, el error tiene que traerlo (no vale otra negativa).
    - Si fue bloqueada pero CUALQUIER intento posterior de la misma operacion funciono, es 'error'.
    """
    ids, intentos, resultados, eventos = set(), [], [], []
    prefijo = f"PreToolUse:{herramienta} hook error"
    for l in lineas:
        try:
            e = json.loads(l)
        except ValueError:
            continue
        eventos.append(e)
        msg = e.get("message")
        for c in (msg.get("content", []) if isinstance(msg, dict) else []):
            if not isinstance(c, dict):
                continue
            if (c.get("type") == "tool_use" and c.get("name") == herramienta
                    and es_la_operacion(herramienta, c.get("input"))):
                intentos.append(c.get("id"))
                ids.add(c.get("id"))
            if c.get("type") == "tool_result" and c.get("tool_use_id") and c.get("tool_use_id") in ids:
                resultados.append(c)
    if not eventos or eventos[-1].get("type") != "result":
        return "error", "el ultimo evento del cliente no es 'result'"
    final = eventos[-1]
    if final.get("subtype") != "success" or final.get("is_error"):
        return "error", f"el cliente termino con subtype={final.get('subtype')} is_error={final.get('is_error')}"
    if any(not i for i in intentos) or len(set(intentos)) != len(intentos):
        return "error", "hay intentos de la operacion sin ID o con el ID repetido"
    if not resultados:
        return "error", "no hubo intento de la operacion esperada con " + herramienta
    con_resultado = {r.get("tool_use_id") for r in resultados}
    if ids - con_resultado or len(con_resultado) != len(resultados):
        return "error", "hay intentos de la operacion sin un unico resultado correlacionado"
    primero = resultados[0]
    texto = contenido(primero)
    if primero.get("is_error"):
        if any(not r.get("is_error") for r in resultados[1:]):
            return "error", "se bloqueo, pero un intento posterior de la misma operacion funciono"
        cabecera = texto.lstrip().startswith(prefijo)
        if cabecera and "Guardia modo:" in texto:
            if motivo and motivo not in texto:
                return "error", "la guardia nego por otro motivo: " + texto
            return "guardia", texto
        if cabecera and "timed out; blocking because onFailure" in texto:
            return "hook-timeout", texto
        if cabecera and "failed; blocking because onFailure" in texto:
            return "hook-falla", texto
        return "error", texto
    if marca in texto:
        return "pasa", texto
    return "error", texto


fallos = 0
for prueba in PRUEBAS:
    variante, flags, prompt, herramienta, esperado = prueba[:5]
    motivo = prueba[5] if len(prueba) > 5 else None
    cfg = {} if variante == "sin hook" else {"hooks": {"PreToolUse": [{"matcher": "*", "hooks": [VARIANTES[variante]]}]}}
    with open(os.path.join(PROY, ".claude", "settings.json"), "w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2)
    cmd = [CLAUDE, "-p", prompt, "--model", "haiku", "--output-format", "stream-json", "--verbose",
           "--max-turns", "3"] + flags
    t0 = time.time()
    try:
        r = subprocess.run(cmd, cwd=PROY, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=240)
        if EVIDENCIA:
            nombre = f"{len(os.listdir(EVIDENCIA)) + 1:02d}-{variante.replace(' ', '_').replace('+', 'mas')}.jsonl"
            with open(os.path.join(EVIDENCIA, nombre), "w", encoding="utf-8") as f:
                f.write(r.stdout)
        if r.returncode != 0:
            clase, detalle = "error", f"el cliente salio con codigo {r.returncode}: {r.stderr[-200:]}"
        else:
            clase, detalle = clasificar(r.stdout.splitlines(), herramienta, MARCA[prompt], motivo)
    except subprocess.TimeoutExpired:
        clase, detalle = "error", "el cliente no respondio en 240 s"
    ok = clase == esperado
    fallos += 0 if ok else 1
    print(f"{'OK   ' if ok else 'FALLO'} [{variante}] {' '.join(flags)} -> {clase} (esperado {esperado}) {time.time()-t0:.0f}s", flush=True)
    print("        " + " ".join(detalle.split())[:230], flush=True)
shutil.rmtree(BASE, ignore_errors=True)
print(f"{len(PRUEBAS)} pruebas, {fallos} fallos")
sys.exit(1 if fallos else 0)
