"""Verifica que una clave .pem es la del bot y que el bot solo esta instalado donde debe.

Se corre desde el usuario 'agentes' despues del traspaso de la clave (README, "Preparar agentes"):

    uv run --no-project --with "pyjwt[crypto]" python -I verificar-bot.py <ruta a la .pem>

Firma un JWT con la clave, pregunta a GitHub "quien soy" como App, y comprueba:
- que la App es flujo-bot-angelsit0 (App ID 5993500);
- que la App, su instalacion y el token emitido tienen SOLO contents, pull_requests y workflows en
  escritura, y metadata en lectura;
- que no esta suscrita a eventos y que su webhook no tiene URL configurada;
- que esta instalada UNA vez, en la cuenta Angelsit0, solo en los dos repos del kit.
Pide un token de instalacion de prueba para listar los repos y lo revoca enseguida.
Imprime el SHA-256 del archivo de la clave (para compararlo en el traspaso), nunca la clave ni los
tokens. Sale con codigo 1 si algo no coincide.
"""
import hashlib
import json
import sys
import time
import urllib.error
import urllib.request

import jwt

APP_ID = "5993500"
SLUG = "flujo-bot-angelsit0"
PERMISOS = {"contents": "write", "metadata": "read", "pull_requests": "write", "workflows": "write"}
REPOS = ["Angelsit0/flujo-proyectos-kit", "Angelsit0/flujo-prueba"]
API = "https://api.github.com"


def llamar(metodo, ruta, token):
    req = urllib.request.Request(API + ruta, method=metodo, headers={
        "Authorization": f"Bearer {token}", "Accept": "application/vnd.github+json",
        "X-GitHub-Api-Version": "2022-11-28", "User-Agent": "flujo-verificar-bot"})
    with urllib.request.urlopen(req) as r:
        cuerpo = r.read()
        return json.loads(cuerpo) if cuerpo else None


with open(sys.argv[1], "rb") as f:
    clave = f.read()
ahora = int(time.time())
jwt_app = jwt.encode({"iat": ahora - 60, "exp": ahora + 540, "iss": APP_ID}, clave, algorithm="RS256")

print("SHA256 del archivo de la clave: " + hashlib.sha256(clave).hexdigest().upper())
problemas = []
app = llamar("GET", "/app", jwt_app)
if app["slug"] != SLUG or str(app["id"]) != APP_ID:
    problemas.append(f"la clave es de la App {app['slug']} ({app['id']}), no de {SLUG} ({APP_ID})")
if app["permissions"] != PERMISOS:
    problemas.append(f"permisos de la App inesperados: {app['permissions']}")
if app["events"]:
    problemas.append(f"la App esta suscrita a eventos: {app['events']}")
# Webhook: GitHub responde 404 en GET /app/hook/config cuando la App no tiene configuracion de
# webhook (asi quedo esta App, creada con "Active" desmarcado; observado el 2026-11-30). Un 200 con
# URL vacia tambien es aceptable. Cualquier otra respuesta es un problema.
try:
    config = llamar("GET", "/app/hook/config", jwt_app)
    if not isinstance(config, dict) or "url" not in config:
        estado_hook = "indeterminado (respuesta 200 sin el campo url)"
        problemas.append("no se pudo determinar el webhook: la respuesta no trae el campo url")
    elif config["url"] == "":
        estado_hook = "configurado con URL vacia (200)"
    elif isinstance(config["url"], str):
        estado_hook = f"configurado CON URL {config['url']}"
        problemas.append(f"el webhook tiene URL configurada: {config['url']}")
    else:
        # false, 0, [] u otro valor que no sea texto: no se da por vacio.
        estado_hook = f"indeterminado (url no es texto: {config['url']!r})"
        problemas.append(f"no se pudo determinar el webhook: url = {config['url']!r}")
except urllib.error.HTTPError as e:
    if e.code == 404:
        estado_hook = "sin configuracion de webhook (GitHub responde 404)"
    else:
        estado_hook = f"indeterminado (HTTP {e.code})"
        problemas.append(f"no se pudo determinar el webhook: HTTP {e.code}")
inst = llamar("GET", "/app/installations", jwt_app)
if len(inst) != 1 or inst[0]["account"]["login"] != "Angelsit0" or inst[0]["repository_selection"] != "selected":
    problemas.append("instalaciones inesperadas: " + ", ".join(
        f"{i['account']['login']} ({i['repository_selection']})" for i in inst))
else:
    if inst[0]["permissions"] != PERMISOS:
        problemas.append(f"permisos de la instalacion inesperados: {inst[0]['permissions']}")
    emitido = llamar("POST", f"/app/installations/{inst[0]['id']}/access_tokens", jwt_app)
    tok = emitido["token"]
    try:
        if emitido.get("permissions") != PERMISOS:
            problemas.append(f"permisos del token emitido inesperados: {emitido.get('permissions')}")
        repos = sorted(r["full_name"] for r in llamar("GET", "/installation/repositories", tok)["repositories"])
    finally:
        llamar("DELETE", "/installation/token", tok)
    if repos != sorted(REPOS):
        problemas.append(f"repos inesperados: {repos}")
    print(f"Repos de la instalacion: {repos} (token de prueba revocado)")

print(f"App: {app['slug']} ({app['id']}) | permisos: {app['permissions']} | "
      f"eventos suscritos: {app['events'] or 'ninguno'} | webhook: {estado_hook}")
if problemas:
    print("PROBLEMAS:\n- " + "\n- ".join(problemas))
    sys.exit(1)
print("OK: la clave es la del bot y el bot solo tiene lo que debe.")
