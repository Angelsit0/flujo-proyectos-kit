r"""Ejecuta los bloques LITERALES de PowerShell del README (paso0/claude-gestionado/README.md) con las
sustituciones minimas para correr SIN administrador, SIN la cuenta 'instalador' y SIN la clave real:
- identidad y comprobacion de administrador del bloque de instalacion: se simulan;
- icacls /setowner y /reset (necesitan administrador): Flujo-Proteger pasa a ser una funcion vacia;
- C:\Program Files y C:\Program Files\ClaudeCode: carpetas temporales (el SID de quien prueba se suma
  a los duenos admitidos, porque esas carpetas son suyas);
- el mutex de la recuperacion: un nombre propio por escenario;
- la clave del bot: una clave FICTICIA en todos los escenarios. El verificador SI se descarga de
  GitHub (en el commit indicado), pero en lugar de ejecutarlo contra GitHub corre un sustituto local
  que comprueba que lo descargado es el verificador del kit y calcula la huella del archivo.
Todo lo demas corre tal cual: Git real contra GitHub y las comprobaciones de permisos.
La clave real se verifica aparte, con verificar-bot.py del commit aprobado.
Al final se borra todo y se COMPRUEBA que no quede nada.

    python probar-bloques-readme.py <README.md> <SHA en main sin paso0> <SHA del PR, fuera de main>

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

README, SHA_MAIN, SHA_RAMA = sys.argv[1:4]
with open(README, encoding="utf-8") as fh:
    s = fh.read()
bloques = [re.sub(r"(?m)^   ", "", b) for b in re.findall(r"```powershell\n(.*?)```", s, re.S)]
assert len(bloques) == 5, len(bloques)
B_INST, B_RECU, B_VERIF, B_BANDEJA, B_AGENTES = bloques
PS = os.path.join(os.environ["SystemRoot"], "System32", "WindowsPowerShell", "v1.0", "powershell.exe")
BASE = tempfile.mkdtemp(prefix="banco-")
resultados = []


def escribir(ruta, datos, modo="w", **kw):
    with open(ruta, modo, **kw) as fh:
        fh.write(datos)


def leer(ruta, modo="r"):
    with open(ruta, modo) as fh:
        return fh.read()


FICTICIA = os.path.join(BASE, "ficticia.pem")
escribir(FICTICIA, b"-----BEGIN RSA PRIVATE KEY-----\nclave ficticia de prueba\n-----END RSA PRIVATE KEY-----\n", "wb")
HUELLA_FICTICIA = hashlib.sha256(leer(FICTICIA, "rb")).hexdigest().upper()
# Sustituto del verificador: exige que lo descargado sea verificar-bot.py del kit y "verifica" la clave ficticia.
SUSTITUTO = os.path.join(BASE, "sustituto_verificador.py")
escribir(SUSTITUTO, (
    "import hashlib, os, sys\n"
    "descargado, clave = sys.argv[1], sys.argv[2]\n"
    "with open(descargado, encoding='utf-8') as fh:\n"
    "    texto = fh.read()\n"
    "if 'flujo-bot-angelsit0' not in texto or 'def llamar' not in texto:\n"
    "    print('lo descargado no es verificar-bot.py'); sys.exit(1)\n"
    "with open(clave, 'rb') as fh:\n"
    "    datos = fh.read()\n"
    "print('SHA256 del archivo de la clave: ' + hashlib.sha256(datos).hexdigest().upper())\n"
    "if b'clave ficticia de prueba' not in datos:\n"
    "    print('no es la clave ficticia'); sys.exit(1)\n"
    "if os.environ.get('FALLAR_VERIFICADOR') == '1':\n"
    "    print('(sustituto) rechazo simulado del verificador'); sys.exit(1)\n"
    "print('OK: (sustituto) verificador descargado y clave ficticia reconocida.')\n"))


def correr(nombre, codigo, previo=""):
    f = os.path.join(BASE, nombre.replace(" ", "_") + ".ps1")
    escribir(f, previo + "\n" + codigo, encoding="utf-8-sig")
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


def con_sustituto(b, var_clave):
    return sub(b, f'uv run --no-project --with "pyjwt[crypto]" python -I $v {var_clave}',
               f"python -I '{SUSTITUTO}' $v {var_clave}  # PRUEBA: sustituto del verificador")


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
            escribir(os.path.join(raiz, rel), c, "wb")
        man = {"kit": "flujo-proyectos-kit", "commit": commit, "exento": sid,
               "sha256": {rel: hashlib.sha256(c).hexdigest().upper() for rel, c in datos.items()}}
        escribir(os.path.join(raiz, "guardias\\instalacion.json"), json.dumps(man), encoding="ascii")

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
        escribir(os.path.join(d, "guardias", "modo.exe.nuevo"), "tmp")
        escribir(marca, f"commit={C40}\r\nrespaldo={resp}\r\n")

    recu("caso 1 respaldo valido", p_caso1, True,
         lambda d, m, r, o: (not os.path.exists(m) and leer(os.path.join(d, "guardias", "modo.exe"), "rb") == b"exe vieja"
                             and not os.path.exists(os.path.join(d, "guardias", "modo.exe.nuevo"))))

    def marca_primera(commit_linea):
        def p(d, marca, resp, commit_manifiesto="c" * 40):
            nueva_instalacion(d, "nueva", commit=commit_manifiesto)
            escribir(marca, commit_linea + "respaldo=(primera instalacion, sin respaldo)\r\n")
        return p

    recu("caso 2 primera instalacion", marca_primera(f"commit={C40}\r\n"), True,
         lambda d, m, r, o: not os.path.exists(d) and not os.path.exists(m))
    recu("caso 2 con commit distinto al instalado NO borra", marca_primera(f"commit={'d' * 40}\r\n"), False,
         lambda d, m, r, o: os.path.exists(d) and os.path.exists(m))
    recu("caso 2 sin commit= en la marca NO borra", marca_primera(""), False,
         lambda d, m, r, o: os.path.exists(d) and os.path.exists(m))

    def p_commit_true(d, marca, resp):
        marca_primera(f"commit={C40}\r\n")(d, marca, resp)
        ruta = os.path.join(d, "guardias", "instalacion.json")
        man = json.loads(leer(ruta)); man["commit"] = True
        escribir(ruta, json.dumps(man), encoding="ascii")

    recu("caso 2 con commit=true en el manifiesto NO borra", p_commit_true, False,
         lambda d, m, r, o: os.path.exists(d) and os.path.exists(m))

    def p_parecida(d, marca, resp):
        nueva_instalacion(d, "nueva"); escribir(marca, f"commit={C40}\r\nrespaldo=(primera instalacion, otra cosa)\r\n")

    recu("marca con texto parecido NO borra nada", p_parecida, False, lambda d, m, r, o: os.path.exists(d) and os.path.exists(m))

    def p_resp_malo(d, marca, resp):
        p_caso1(d, marca, resp); escribir(os.path.join(resp, "guardias", "modo.exe"), "alterado")

    recu("respaldo alterado NO se restaura", p_resp_malo, False, lambda d, m, r, o: os.path.exists(m) and "respaldo no es valido" in o)

    def p_resp_hash_true(d, marca, resp):
        p_caso1(d, marca, resp)
        ruta = os.path.join(resp, "guardias", "instalacion.json")
        man = json.loads(leer(ruta)); man["sha256"]["guardias\\modo.exe"] = True
        escribir(ruta, json.dumps(man), encoding="ascii")
        escribir(os.path.join(resp, "guardias", "modo.exe"), "alterado")

    recu("respaldo alterado con hash=true en el manifiesto NO se restaura", p_resp_hash_true, False,
         lambda d, m, r, o: os.path.exists(m) and "respaldo no es valido" in o)

    def p_dos(d, marca, resp):
        nueva_instalacion(resp, "vieja"); nueva_instalacion(d, "nueva")
        escribir(marca, f"commit={C40}\r\nrespaldo={resp}\r\nrespaldo={resp}\r\n")

    recu("marca con dos lineas respaldo= se rechaza", p_dos, False, lambda d, m, r, o: os.path.exists(m))

    # ---------- 3. Bloque del dueno: verificador descargado de GitHub ----------
    b = sub(B_VERIF, "$c = 'PEGA_AQUI_EL_SHA_COMPLETO'", f"$c = '{SHA_RAMA}'")
    b = sub(b, r"$clave = 'C:\Users\Angel Gabriel\.flujo\bot\flujo-bot-angelsit0.2026-11-30.private-key.pem'", f"$clave = '{FICTICIA}'")
    b = con_sustituto(b, "$clave")
    cod, out = correr("verificar_dueno", b)
    anotar("dueno: descarga el verificador de GitHub, termina en OK e imprime la huella",
           cod == 0 and "OK:" in out and HUELLA_FICTICIA in out, out)

    # ---------- 5. Bloque de agentes (archivo exclusivo y abierto, permisos antes de escribir) ----------
    def agentes(escenario, huella_usada, preparar_perfil, esperar_ok, comprobar, previo_extra=""):
        perfil = os.path.join(BASE, "perfil-" + re.sub(r"\W", "_", escenario)[:18]); os.makedirs(perfil)
        bandeja = os.path.join(BASE, "bandeja-" + re.sub(r"\W", "_", escenario)[:18]); os.makedirs(bandeja)
        f = os.path.join(bandeja, "bot.pem"); shutil.copy(FICTICIA, f)
        preparar_perfil(perfil)
        b = B_AGENTES
        b = sub(b, "$c = 'PEGA_AQUI_EL_SHA_COMPLETO'", f"$c = '{SHA_RAMA}'")
        b = sub(b, "$f = 'PEGA_AQUI_LA_RUTA_DE_LA_BANDEJA'", f"$f = '{f}'")
        b = sub(b, "$huella = 'PEGA_AQUI_LA_HUELLA_ANOTADA'", f"$huella = '{huella_usada}'")
        b = con_sustituto(b, "$k")
        cod, out = correr("agentes_" + re.sub(r"\W", "_", escenario)[:30], b, f"$env:USERPROFILE = '{perfil}'\n{previo_extra}")
        k = os.path.join(perfil, ".flujo", "bot", "flujo-bot.pem")
        ok = (cod == 0) == esperar_ok and comprobar(k, out)
        anotar("agentes: " + escenario, ok, out)

    agentes("perfil limpio", HUELLA_FICTICIA, lambda p: None, True,
            lambda k, o: os.path.exists(k) and leer(k, "rb") == leer(FICTICIA, "rb") and "OK: clave en" in o)
    agentes("el verificador rechaza DESPUES de copiar: la copia propia queda vacia y no se borra nada por ruta", HUELLA_FICTICIA, lambda p: None, False,
            lambda k, o: (os.path.exists(k) and os.path.getsize(k) == 0 and "quedo VACIA" in o
                          and "rechazo simulado del verificador" in o and "El verificador no termino en OK" in o),
            "$env:FALLAR_VERIFICADOR = '1'")
    agentes("huella equivocada", "0" * 64, lambda p: None, False,
            lambda k, o: not os.path.exists(k) and "no se toco nada en agentes" in o)

    def perfil_abierto(p):
        os.makedirs(os.path.join(p, ".flujo"))
        subprocess.run(["icacls", os.path.join(p, ".flujo"), "/grant", "*S-1-5-32-545:(OI)(CI)R"], capture_output=True)

    agentes("carpeta que otros pueden leer", HUELLA_FICTICIA, perfil_abierto, False,
            lambda k, o: not os.path.exists(k) and "Antes de escribir la clave" in o)

    def perfil_con_archivo(p):
        os.makedirs(os.path.join(p, ".flujo", "bot")); escribir(os.path.join(p, ".flujo", "bot", "flujo-bot.pem"), "ARCHIVO AJENO")

    agentes("ya existe un flujo-bot.pem ajeno", HUELLA_FICTICIA, perfil_con_archivo, False,
            lambda k, o: leer(k) == "ARCHIVO AJENO" and "no se toco nada en agentes" in o)
finally:
    # Limpieza comprobada: quitar solo-lectura (Git) y borrar; despues verificar que no quede nada.
    subprocess.run(["attrib", "-r", "-s", "-h", os.path.join(BASE, "*"), "/s", "/d"], capture_output=True)
    subprocess.run(["cmd", "/c", "rmdir", "/s", "/q", BASE], capture_output=True)
    if os.path.exists(BASE):
        print(f"FALLO limpieza: queda {BASE}. Borrala a mano.")
        resultados.append(False)
    else:
        print("OK    limpieza: no quedo ninguna carpeta de prueba")

print(f"{len(resultados)} escenarios, {resultados.count(False)} fallos")
sys.exit(1 if False in resultados else 0)
