r"""Ejecuta los bloques LITERALES de PowerShell del README (paso0/claude-gestionado/README.md) con las
sustituciones minimas para correr SIN administrador y SIN la cuenta 'instalador':
- identidad y comprobacion de administrador del bloque de instalacion: se simulan;
- icacls /setowner (necesita administrador): Flujo-Proteger pasa a ser una funcion vacia;
- C:\Program Files y C:\Program Files\ClaudeCode: carpetas temporales (el SID de quien prueba se suma
  a la lista cerrada, porque esas carpetas son suyas).
Todo lo demas corre tal cual: Git real contra GitHub, el verificador descargado de GitHub, la copia
de la clave del bot y las comprobaciones de permisos.

    python probar-bloques-readme.py <README.md> <ruta a la clave del bot> <SHA en main sin paso0> <SHA fuera de main con paso0>

El bloque del paso 8c.3 (bandeja) necesita administrador y la cuenta 'agentes': se prueba al instalar.
"""
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

README, CLAVE, SHA_MAIN, SHA_RAMA = sys.argv[1:5]
s = open(README, encoding="utf-8").read()
bloques = [re.sub(r"(?m)^   ", "", b) for b in re.findall(r"```powershell\n(.*?)```", s, re.S)]
assert len(bloques) == 5, len(bloques)
B_INST, B_RECU, B_VERIF, B_BANDEJA, B_AGENTES = bloques
PS = os.path.join(os.environ["SystemRoot"], "System32", "WindowsPowerShell", "v1.0", "powershell.exe")
BASE = tempfile.mkdtemp(prefix="banco-")
resultados = []


def correr(nombre, codigo, previo=""):
    f = os.path.join(BASE, nombre.replace(" ", "_") + ".ps1")
    open(f, "w", encoding="utf-8-sig").write(previo + "\n" + codigo)
    r = subprocess.run([PS, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", f], capture_output=True, text=True,
                       encoding="cp850", errors="replace", timeout=600)
    return r.returncode, (r.stdout + "\n" + r.stderr)


def anotar(nombre, ok, detalle=""):
    resultados.append(ok)
    print(f"{'OK   ' if ok else 'FALLO'} {nombre}")
    if not ok or detalle:
        print("      " + " | ".join(l.strip() for l in detalle.strip().splitlines()[-6:])[:600])


def sub(texto, viejo, nuevo, n=1):
    assert texto.count(viejo) == n, (viejo[:60], texto.count(viejo))
    return texto.replace(viejo, nuevo)


# ---------- 1. Bloque de instalacion: A1-A4 hasta la llamada a instalar.ps1 -SoloVerificar ----------
pf = os.path.join(BASE, "PF")
os.makedirs(pf)
b = B_INST
b = sub(b, "$c = 'PEGA_AQUI_EL_SHA_COMPLETO'", f"$c = '{SHA_MAIN}'")
b = sub(b, "$inst = Get-LocalUser -Name 'instalador' -ErrorAction SilentlyContinue",
        "$inst = [pscustomobject]@{ SID = [pscustomobject]@{ Value = $yo.User.Value } }  # PRUEBA")
b = re.sub(r"(?m)^if \(-not \(\[Security\.Principal\.WindowsPrincipal\]\$yo\)\.IsInRole.*$", "# PRUEBA: sin comprobar administrador", b)
b = sub(b, "$ok = @(", "$ok = @([Security.Principal.WindowsIdentity]::GetCurrent().User.Value, ")
b = re.sub(r"(?m)^function Flujo-Proteger\(.*$", "function Flujo-Proteger([string]$r, [switch]$Todo) { }  # PRUEBA: sin icacls", b)
b = b.replace(r"$env:ProgramFiles\Git", "@@GIT@@").replace("$env:ProgramFiles", "$PF").replace("@@GIT@@", r"$env:ProgramFiles\Git")
b = sub(b, "& {", "& {\n$PF = '" + pf + "'", 1)
cod, out = correr("instalacion", b)
llego = "Copia verificada y protegida en " + SHA_MAIN in out
anotar("instalacion: A1-A4 corren y verifican la copia (main no trae paso0, asi que despues falla la verificacion previa)",
       llego and "La verificacion previa fallo" in out, out if not llego else "")

pf2 = os.path.join(BASE, "PF2"); os.makedirs(pf2)
b2 = b.replace(f"$c = '{SHA_MAIN}'", f"$c = '{SHA_RAMA}'").replace(pf, pf2)
cod, out = correr("instalacion_rama", b2)
anotar("instalacion: un commit que NO esta en main se rechaza antes del checkout", "no esta en main" in out and cod != 0, out)

# ---------- 2. Bloque de recuperacion ----------
def instalacion(raiz, version, sid="S-1-5-21-1-2-3-1001"):
    os.makedirs(os.path.join(raiz, "guardias"), exist_ok=True)
    datos = {"guardias\\modo.exe": f"exe {version}".encode(), "guardias\\exentos.txt": (sid + "\r\n").encode(),
             "managed-settings.json": f'{{"v":"{version}"}}'.encode()}
    for rel, c in datos.items():
        open(os.path.join(raiz, rel), "wb").write(c)
    man = {"kit": "flujo-proyectos-kit", "commit": "c" * 40, "exento": sid,
           "sha256": {rel: hashlib.sha256(c).hexdigest().upper() for rel, c in datos.items()}}
    open(os.path.join(raiz, "guardias\\instalacion.json"), "w", encoding="ascii").write(json.dumps(man))


def recu(escenario, preparar, esperar_ok, comprobar):
    r = os.path.join(BASE, "R-" + escenario.replace(" ", "_")[:20])
    os.makedirs(r)
    d = os.path.join(r, "ClaudeCode"); marca = d + ".instalando"; resp = d + ".respaldo-20261130-101010-abcdef12"
    preparar(d, marca, resp)
    b = B_RECU
    b = sub(b, "$d = 'C:\\Program Files\\ClaudeCode'; $marca = 'C:\\Program Files\\ClaudeCode.instalando'",
            f"$d = '{d}'; $marca = '{marca}'")
    b = sub(b, "$ok = @(", "$ok = @([Security.Principal.WindowsIdentity]::GetCurrent().User.Value, ")
    b = re.sub(r"(?m)^function Flujo-Proteger\(.*$", "function Flujo-Proteger([string]$r) { }  # PRUEBA: sin icacls", b)
    b = sub(b, "'^C:\\\\Program Files\\\\ClaudeCode\\.respaldo-", "'^" + re.escape(d) + "\\.respaldo-")
    b = b.replace("'Global\\flujo-instalar-claude-gestionado'", "'Global\\flujo-prueba-banco-" + escenario.replace(" ", "")[:10] + "'")
    cod, out = correr("recu_" + escenario, b)
    ok = (cod == 0) == esperar_ok and comprobar(d, marca, resp, out)
    anotar("recuperacion: " + escenario, ok, out if not ok else "")


def p_caso1(d, marca, resp):
    instalacion(resp, "vieja"); instalacion(d, "nueva")
    open(os.path.join(d, "guardias", "modo.exe.nuevo"), "w").write("tmp")
    open(marca, "w").write(f"commit={'c'*40}\r\nrespaldo={resp}\r\n")


def c_caso1(d, marca, resp, out):
    return (not os.path.exists(marca) and open(os.path.join(d, "guardias", "modo.exe"), "rb").read() == b"exe vieja"
            and not os.path.exists(os.path.join(d, "guardias", "modo.exe.nuevo")))


recu("caso 1 respaldo valido", p_caso1, True, c_caso1)


def p_caso2(d, marca, resp):
    instalacion(d, "nueva"); open(marca, "w").write("commit=x\r\nrespaldo=(primera instalacion, sin respaldo)\r\n")


recu("caso 2 primera instalacion", p_caso2, True, lambda d, m, r, o: not os.path.exists(d) and not os.path.exists(m))


def p_mal(d, marca, resp):
    instalacion(d, "nueva"); open(marca, "w").write("respaldo=(primera instalacion, otra cosa)\r\n")


recu("marca con texto parecido NO borra nada", p_mal, False, lambda d, m, r, o: os.path.exists(d) and os.path.exists(m))


def p_resp_malo(d, marca, resp):
    p_caso1(d, marca, resp); open(os.path.join(resp, "guardias", "modo.exe"), "w").write("alterado")


recu("respaldo alterado NO se restaura", p_resp_malo, False,
     lambda d, m, r, o: os.path.exists(m) and "respaldo no es valido" in o)


def p_dos(d, marca, resp):
    instalacion(resp, "vieja"); instalacion(d, "nueva")
    open(marca, "w").write(f"respaldo={resp}\r\nrespaldo={resp}\r\n")


recu("marca con dos lineas respaldo= se rechaza", p_dos, False, lambda d, m, r, o: os.path.exists(m))

# ---------- 3. Bloque del dueno: verificador descargado de GitHub en un commit ----------
b = sub(B_VERIF, "$c = 'PEGA_AQUI_EL_SHA_COMPLETO'", f"$c = '{SHA_RAMA}'")
b = sub(b, "$clave = 'C:\\Users\\Angel Gabriel\\.flujo\\bot\\flujo-bot-angelsit0.2026-11-30.private-key.pem'", f"$clave = '{CLAVE}'")
cod, out = correr("verificar_dueno", b)
huella = hashlib.sha256(open(CLAVE, "rb").read()).hexdigest().upper()
anotar("dueno: descarga el verificador del commit, termina en OK e imprime la huella", cod == 0 and "OK:" in out and huella in out, out)

# ---------- 5. Bloque de agentes (copia, permisos, verificador) ----------
def agentes(escenario, preparar_perfil, huella_usada, esperar_ok, comprobar):
    perfil = os.path.join(BASE, "perfil-" + escenario.replace(" ", "_")[:15]); os.makedirs(perfil)
    bandeja = os.path.join(BASE, "bandeja-" + escenario.replace(" ", "_")[:15]); os.makedirs(bandeja)
    f = os.path.join(bandeja, "bot.pem"); shutil.copy(CLAVE, f)
    preparar_perfil(perfil)
    b = B_AGENTES
    b = sub(b, "$c = 'PEGA_AQUI_EL_SHA_COMPLETO'", f"$c = '{SHA_RAMA}'")
    b = sub(b, "$f = 'PEGA_AQUI_LA_RUTA_DE_LA_BANDEJA'", f"$f = '{f}'")
    b = sub(b, "$huella = 'PEGA_AQUI_LA_HUELLA_ANOTADA'", f"$huella = '{huella_usada}'")
    previo = f"$env:USERPROFILE = '{perfil}'"
    cod, out = correr("agentes_" + escenario, b, previo)
    k = os.path.join(perfil, ".flujo", "bot", "flujo-bot.pem")
    ok = (cod == 0) == esperar_ok and comprobar(k, out)
    anotar("agentes: " + escenario, ok, out if not ok else "")


agentes("perfil limpio", lambda p: None, huella, True, lambda k, o: os.path.exists(k) and "OK: clave en" in o)
agentes("huella equivocada", lambda p: None, "0" * 64, False, lambda k, o: not os.path.exists(k) and "Traspaso fallido" in o)


def perfil_abierto(p):
    os.makedirs(os.path.join(p, ".flujo"))
    subprocess.run(["icacls", os.path.join(p, ".flujo"), "/grant", "*S-1-5-32-545:(OI)(CI)R"], capture_output=True)


agentes("carpeta que otros pueden leer", perfil_abierto, huella, False,
        lambda k, o: not os.path.exists(k) and "Antes de escribir la clave" in o)

subprocess.run(['cmd', '/c', 'rmdir', '/s', '/q', BASE], capture_output=True)
print(f"{len(resultados)} escenarios, {resultados.count(False)} fallos")
sys.exit(1 if False in resultados else 0)
