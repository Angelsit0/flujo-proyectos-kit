# Guardia "modo" (DISENO-KIT §7.4). La ejecuta Claude Code antes de CADA herramienta,
# desde la configuración gestionada, que nada por debajo puede anular.
# Solo deja pasar los modos de permisos con aprobación humana. Si el modo es otro
# (bypassPermissions, auto, dontAsk...) o no se puede leer, niega la herramienta.
# Código de salida 2 = Claude Code bloquea la herramienta y muestra el mensaje.
$permitidos = @('default', 'acceptEdits', 'plan')
$modo = $null
try {
    $entrada = [Console]::In.ReadToEnd() | ConvertFrom-Json
    $modo = [string]$entrada.permission_mode
} catch {
    $modo = $null
}
if ($modo -and ($permitidos -ccontains $modo)) {
    exit 0
}
if (-not $modo) { $modo = '(no se pudo leer)' }
[Console]::Error.WriteLine("Guardia modo: el modo de permisos '$modo' no esta permitido en esta maquina. Solo se aceptan default, acceptEdits y plan. Reinicia la sesion en modo normal.")
exit 2
