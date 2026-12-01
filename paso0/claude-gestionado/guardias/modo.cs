// Guardia "modo" (DISENO-KIT §7.4). Claude Code la ejecuta antes de CADA herramienta,
// desde la configuración gestionada de la PC, que solo un administrador puede cambiar.
//
// - Usuarios exentos (los SID de guardias\exentos.txt, normalmente tu usuario personal):
//   pasa siempre. Así tus otros proyectos siguen igual.
// - Cualquier otro usuario de Windows (el de Orca y los agentes, o uno nuevo):
//   1. solo se aceptan los modos de permisos default, acceptEdits y plan;
//   2. en Bash y PowerShell se niegan gh pr merge, gh pr review, gh auth, docker, podman y wsl.
// La identidad sale del token del proceso, no de variables de entorno: no se puede falsificar.
// Si algo falla (no se puede leer la entrada o la identidad), niega. Sin lista de exentos
// legible, nadie está exento.
// Código de salida 2 = Claude Code bloquea la herramienta y muestra el mensaje.
//
// ALCANCE (importante): la regla 1 (modos) es la barrera de esta guardia. La regla 2 es un
// filtro AUXILIAR sobre el texto del comando: no ve lo que hace un script, un alias, una
// variable ni otro intérprete. La barrera real contra aprobar o fusionar es que el usuario
// de los agentes NO tiene ninguna credencial de GitHub que pueda hacerlo (solo la del bot,
// que los rulesets ya bloquean).
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Principal;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

static class Modo
{
    static readonly string[] Permitidos = { "default", "acceptEdits", "plan" };
    static readonly Regex Prohibidos = new Regex(
        // Antes del nombre: inicio, espacio, separadores de shell, comillas o el final de una
        // ruta (\ o /), para cubrir también C:\...\docker.exe y /usr/bin/docker.
        @"(^|[\s;&|(`'""\\/=])(gh(\.exe)?[`'""]?\s+(pr\s+(merge|review)|auth)|(docker|podman|wsl)(\.exe)?)(\s|$|[;&|)`'""])",
        RegexOptions.IgnoreCase);

    static int Negar(string motivo)
    {
        Console.Error.WriteLine("Guardia modo: " + motivo);
        return 2;
    }

    static int Main()
    {
        string sid;
        try { sid = WindowsIdentity.GetCurrent().User.Value; }
        catch { return Negar("no se pudo leer la identidad del usuario."); }

        try
        {
            string lista = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "exentos.txt");
            foreach (string linea in File.ReadAllLines(lista))
                if (linea.Trim() == sid) return 0;
        }
        catch { /* sin lista legible: nadie está exento */ }

        Dictionary<string, object> e;
        try { e = new JavaScriptSerializer().Deserialize<Dictionary<string, object>>(Console.In.ReadToEnd()); }
        catch { return Negar("no se pudo leer la entrada del hook."); }
        if (e == null) return Negar("la entrada del hook esta vacia.");

        object m;
        string modo = e.TryGetValue("permission_mode", out m) ? m as string : null;
        if (modo == null || Array.IndexOf(Permitidos, modo) < 0)
            return Negar("el modo de permisos '" + (modo ?? "(no se pudo leer)") +
                         "' no esta permitido para este usuario. Solo default, acceptEdits y plan.");

        object t, i, c;
        string herramienta = e.TryGetValue("tool_name", out t) ? t as string : null;
        if (string.IsNullOrEmpty(herramienta)) return Negar("no se pudo leer el nombre de la herramienta.");
        if (herramienta == "Bash" || herramienta == "PowerShell")
        {
            var entrada = e.TryGetValue("tool_input", out i) ? i as Dictionary<string, object> : null;
            string cmd = entrada != null && entrada.TryGetValue("command", out c) ? c as string : null;
            if (cmd == null) return Negar("no se pudo leer el comando.");
            if (Prohibidos.IsMatch(cmd))
                return Negar("este usuario no puede correr gh pr merge, gh pr review, gh auth, docker, podman ni wsl. " +
                             "Aprobar y fusionar es solo del dueno; el ejecutor se usa con flujo probar o flujo verificar.");
        }
        return 0;
    }
}
