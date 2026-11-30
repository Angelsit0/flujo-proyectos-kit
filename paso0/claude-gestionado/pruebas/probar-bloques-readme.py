r"""Ejecuta los bloques LITERALES de PowerShell del README (paso0/claude-gestionado/README.md) con las
sustituciones minimas para correr SIN administrador y SIN la cuenta 'instalador':
- identidad y comprobacion de administrador del bloque de instalacion: se simulan;
- icacls /setowner y /reset (necesitan administrador): Flujo-Proteger pasa a ser una funcion vacia;
- C:\Program Files y C:\Program Files\ClaudeCode: carpetas temporales (el SID de quien prueba se suma
  a los duenos admitidos, porque esas carpetas son suyas);
- el mutex de la recuperacion: un nombre propio por escenario.
Todo lo demas corre tal cual: Git real contra GitHub, el verificador descargado de GitHub y las
comprobaciones de permisos.

La clave REAL del bot solo se usa en el escenario positivo del paso 8c.4, con el verificador del
commit que se pasa como cuarto argumento (el que se va a aprobar). Los escenarios negativos usan una
clave ficticia. Al final se borra todo y se COMPRUEBA que no quede ninguna copia.

    python probar-bloques-readme.py <README.md> <ruta a la clave del bot> <SHA en main sin paso0> <SHA del PR, fuera de main>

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
HUELLA_REAL = hashlib.sha256(open(CLAVE, "rb").read()).hexdigest().upper()
FICTICIA = os.path.join(BASE, "ficticia.pem")
open(FICTICIA, "wb").write(b"-----BEGIN RSA PRIVATE KEY-----\nclave ficticia de prueba\n-----END RSA PRIVATE KEY-----\n")
HUELLA_FICTICIA = hashlib.sha256(open(FICTICIA, "rb").read()).hexdigest().upper()
resultados = []


def correr(nombre, codigo, previo=""):
    f = os.path.join(BASE, nombre.replace(" ", "_") + ".ps1")
    open(f, "w", encoding="utf-8-sig").write(previo + "\n" + codigo)
    r = subprocess.run([PS, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", f], capture_output=True, text=True,
                       encoding="utf-8", errors="replace", timeout=600)
    return r.returncode, (r.stdout + "\n" + r.stderr)


def anotar(nombre, ok, detalle=""):
    resultados.append(ok)
    print(f"{'OK   ' if ok else 'FALLO'} {nombre}", flush=True)
    if not ok and detalle:
        print("      " + " | ".join(l.strip() for l in detalle.strip().splitlines()[-6:])[:600], flush=True)


def sub(texto, viejo, nuevo, n=1):
    assert texto.count(viejo) == n, (viejo[:60], texto.count(viejo))
    return texto.replace(viejo, nuevo)


def duenos_con_probador(b):
    return sub(b, "$duenos = @(", "$duenos = @([Security.Principal.WindowsIdentity]::GetCurrent().User.Value, ")


def sin_icacls(b, firma):
    return re.sub(r"(?m)^function Flujo-Proteger\(.*$", firma + " { }  # PRUEBA: sin icacls", b)


try:
    # ---------- 1. Bloque de instalacion: A1-A4 hasta la llamada a instalar.ps1 -SoloVerificar ----------
    def instalacion(nombre, sha):
        pf = os.path.join(BASE, nombre)
        os.makedirs(pf)
        b = B_INST
        b = sub(b, "$c = 'PEGA_AQUI_EL_SHA_COMPLETO'", f"$c = '{sha}'")
        b = sub(b, "$inst = Get-LocalUser -Name 'instalador' -ErrorAction SilentlyContinue",
                "$inst = [pscustomobject]@{ SID = [pscustomobject]@{ Value = $yo.User.Value } }  # PRUEBA")
        b = re.sub(r"(?m)^if \(-not \(\[Security\.Principal\.WindowsPrincipal\]\$yo\)\.IsInRole.*$", "# PRUEBA: sin comprobar administrador", b)
        b = duenos_con_probador(b)
        b = sin_icacls(b, "function Flujo-Proteger([string]$r, [switch]$Todo)")
        b = b.replace(r"$env:ProgramFiles\Git", "@@GIT@@").replace("$env:ProgramFiles", "$PF").replace("@@GIT@@", r"$env:ProgramFiles\Git")
        b = sub(b, "& {", "& {\n$PF = '" + pf + "'", 1)
        return correr(nombre, b)

    cod, out = instalacion("PF-main", SHA_MAIN)
    anotar("instalacion: A1-A4 corren y verifican la copia (main no trae paso0, asi que despues falla la verificacion previa)",
           ("Copia verificada y protegida en " + SHA_MAIN) in out and "La verificacion previa fallo" in out, out)
    cod, out = instalacion("PF-rama", SHA_RAMA)
    anotar("instalacion: un commit que NO esta en main se rechaza antes del checkout", "no esta en main" in out and cod != 0, out)

    # ---------- 2. Bloque de recuperacion ----------
    def nueva_instalacion(raiz, version, commit="c" * 40, sid="S-1-5-21-1-2-3-1001"):
        os.makedirs(os.path.join(raiz, "guardias"), exist_ok=True)
        datos = {"guardias\\modo.exe": f"exe {version}".encode(), "guardias\\exentos.txt": (sid + "\r\n").encode(),
                 "managed-settings.json": f'{{"v":"{version}"}}'.encode()}
        for rel, c in datos.items():
            open(os.path.join(raiz, rel), "wb").write(c)
        man = {"kit": "flujo-proyectos-kit", "commit": commit, "exento": sid,
               "sha256": {rel: hashlib.sha256(c).hexdigest().upper() for rel, c in datos.items()}}
        open(os.path.join(raiz, "guardias\\instalacion.json"), "w", encoding="ascii").write(json.dumps(man))

    def recu(escenario, preparar, esperar_ok, comprobar):
        r = os.path.join(BASE, "R-" + re.sub(r"\W", "_", escenario)[:24])
        os.makedirs(r)
        d = os.path.join(r, "ClaudeCode"); marca = d + ".instalando"; resp = d + ".respaldo-20261130-101010-abcdef12"
        preparar(d, marca, resp)
        b = B_RECU
        b = sub(b, r"$d = 'C:\Program Files\ClaudeCode'; $marca = 'C:\Program Files\ClaudeCode.instalando'",
                f"$d = '{d}'; $marca = '{marca}'")
        b = duenos_con_probador(b)
        b = sin_icacls(b, "function Flujo-Proteger([string]$r)")
        b = sub(b, r"'^C:\\Program Files\\ClaudeCode\.respaldo-", "'^" + re.escape(d) + r"\.respaldo-")
        b = sub(b, r"'Global\flujo-instalar-claude-gestionado'", "'Global\\flujo-prueba-banco-" + re.sub(r"\W", "", escenario)[:12] + "'")
        cod, out = correr("recu_" + re.sub(r"\W", "_", escenario)[:30], b)
        ok = (cod == 0) == esperar_ok and comprobar(d, marca, resp, out)
        anotar("recuperacion: " + escenario, ok, out)

    C40 = "c" * 40

    def p_caso1(d, marca, resp):
        nueva_instalacion(resp, "vieja"); nueva_instalacion(d, "nueva")
        open(os.path.join(d, "guardias", "modo.exe.nuevo"), "w").write("tmp")
        open(marca, "w").write(f"commit={C40}\r\nrespaldo={resp}\r\n")

    recu("caso 1 respaldo valido", p_caso1, True,
         lambda d, m, r, o: (not os.path.exists(m) and open(os.path.join(d, "guardias", "modo.exe"), "rb").read() == b"exe vieja"
                             and not os.path.exists(os.path.join(d, "guardias", "modo.exe.nuevo"))))

    def p_caso2(d, marca, resp):
        nueva_instalacion(d, "nueva"); open(marca, "w").write(f"commit={C40}\r\nrespaldo=(primera instalacion, sin respaldo)\r\n")

    recu("caso 2 primera instalacion", p_caso2, True, lambda d, m, r, o: not os.path.exists(d) and not os.path.exists(m))

    def p_caso2_otro_commit(d, marca, resp):
        nueva_instalacion(d, "nueva"); open(marca, "w").write(f"commit={'d' * 40}\r\nrespaldo=(primera instalacion, sin respaldo)\r\n")

    recu("caso 2 con commit distinto al instalado NO borra", p_caso2_otro_commit, False,
         lambda d, m, r, o: os.path.exists(d) and os.path.exists(m))

    def p_caso2_sin_commit(d, marca, resp):
        nueva_instalacion(d, "nueva"); open(marca, "w").write("respaldo=(primera instalacion, sin respaldo)\r\n")

    recu("caso 2 sin commit= en la marca NO borra", p_caso2_sin_commit, False,
         lambda d, m, r, o: os.path.exists(d) and os.path.exists(m))

    def p_parecida(d, marca, resp):
        nueva_instalacion(d, "nueva"); open(marca, "w").write(f"commit={C40}\r\nrespaldo=(primera instalacion, otra cosa)\r\n")

    recu("marca con texto parecido NO borra nada", p_parecida, False, lambda d, m, r, o: os.path.exists(d) and os.path.exists(m))

    def p_resp_malo(d, marca, resp):
        p_caso1(d, marca, resp); open(os.path.join(resp, "guardias", "modo.exe"), "w").write("alterado")

    recu("respaldo alterado NO se restaura", p_resp_malo, False, lambda d, m, r, o: os.path.exists(m) and "respaldo no es valido" in o)

    def p_dos(d, marca, resp):
        nueva_instalacion(resp, "vieja"); nueva_instalacion(d, "nueva")
        open(marca, "w").write(f"commit={C40}\r\nrespaldo={resp}\r\nrespaldo={resp}\r\n")

    recu("marca con dos lineas respaldo= se rechaza", p_dos, False, lambda d, m, r, o: os.path.exists(m))

    # ---------- 3. Bloque del dueno: verificador descargado de GitHub en el commit del PR ----------
    b = sub(B_VERIF, "$c = 'PEGA_AQUI_EL_SHA_COMPLETO'", f"$c = '{SHA_RAMA}'")
    b = sub(b, r"$clave = 'C:\Users\Angel Gabriel\.flujo\bot\flujo-bot-angelsit0.2026-11-30.private-key.pem'", f"$clave = '{CLAVE}'")
    cod, out = correr("verificar_dueno", b)
    anotar("dueno: descarga el verificador del commit, termina en OK e imprime la huella",
           cod == 0 and "OK:" in out and HUELLA_REAL in out, out.replace(HUELLA_REAL, "(huella)"))

    # ---------- 5. Bloque de agentes (copia exclusiva, permisos antes de escribir, verificador) ----------
    def agentes(escenario, clave, huella_usada, preparar_perfil, esperar_ok, comprobar):
        perfil = os.path.join(BASE, "perfil-" + re.sub(r"\W", "_", escenario)[:18]); os.makedirs(perfil)
        bandeja = os.path.join(BASE, "bandeja-" + re.sub(r"\W", "_", escenario)[:18]); os.makedirs(bandeja)
        f = os.path.join(bandeja, "bot.pem"); shutil.copy(clave, f)
        preparar_perfil(perfil)
        b = B_AGENTES
        b = sub(b, "$c = 'PEGA_AQUI_EL_SHA_COMPLETO'", f"$c = '{SHA_RAMA}'")
        b = sub(b, "$f = 'PEGA_AQUI_LA_RUTA_DE_LA_BANDEJA'", f"$f = '{f}'")
        b = sub(b, "$huella = 'PEGA_AQUI_LA_HUELLA_ANOTADA'", f"$huella = '{huella_usada}'")
        cod, out = correr("agentes_" + re.sub(r"\W", "_", escenario)[:30], b, f"$env:USERPROFILE = '{perfil}'")
        k = os.path.join(perfil, ".flujo", "bot", "flujo-bot.pem")
        ok = (cod == 0) == esperar_ok and comprobar(k, out)
        anotar("agentes: " + escenario, ok, out.replace(HUELLA_REAL, "(huella)"))

    agentes("perfil limpio, clave real", CLAVE, HUELLA_REAL, lambda p: None, True,
            lambda k, o: os.path.exists(k) and "OK: clave en" in o)
    agentes("huella equivocada (clave ficticia)", FICTICIA, "0" * 64, lambda p: None, False,
            lambda k, o: not os.path.exists(k) and "se borro la copia de agentes" in o)

    def perfil_abierto(p):
        os.makedirs(os.path.join(p, ".flujo"))
        subprocess.run(["icacls", os.path.join(p, ".flujo"), "/grant", "*S-1-5-32-545:(OI)(CI)R"], capture_output=True)

    agentes("carpeta que otros pueden leer (clave ficticia)", FICTICIA, HUELLA_FICTICIA, perfil_abierto, False,
            lambda k, o: not os.path.exists(k) and "Antes de escribir la clave" in o)

    def perfil_con_archivo(p):
        os.makedirs(os.path.join(p, ".flujo", "bot")); open(os.path.join(p, ".flujo", "bot", "flujo-bot.pem"), "w").write("ARCHIVO AJENO")

    agentes("ya existe un flujo-bot.pem ajeno (clave ficticia)", FICTICIA, HUELLA_FICTICIA, perfil_con_archivo, False,
            lambda k, o: open(k).read() == "ARCHIVO AJENO" and "no se toco nada en agentes" in o)
finally:
    # Limpieza comprobada: quitar solo-lectura (Git) y borrar; despues verificar que no quede nada.
    subprocess.run(["attrib", "-r", "-s", "-h", os.path.join(BASE, "*"), "/s", "/d"], capture_output=True)
    subprocess.run(["cmd", "/c", "rmdir", "/s", "/q", BASE], capture_output=True)
    if os.path.exists(BASE):
        print(f"FALLO limpieza: queda {BASE}. Borrala a mano (puede contener copias de la clave).")
        resultados.append(False)
    else:
        print("OK    limpieza: no quedo ninguna copia ni carpeta de prueba")

print(f"{len(resultados)} escenarios, {resultados.count(False)} fallos")
sys.exit(1 if False in resultados else 0)
