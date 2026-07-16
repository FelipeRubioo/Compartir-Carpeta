# Scannerador

Herramienta para dar de alta rápido el escaneo a carpeta de red: crea y comparte la carpeta `scanner`, copia la ruta de red al portapapeles, crea un acceso directo en el Escritorio y abre la UI de la impresora en el navegador.

## Archivos del proyecto

- `Scannerador.bat` — el que ejecutas (flujo único).
- `LEEME.md` — este documento.

## Cómo se usa

Clic derecho en `Scannerador.bat` → **Ejecutar como administrador** (el propio script pide elevación si no la tiene). Hace todo de corrido:

1. **Crea y comparte la carpeta `scanner`.**
   - Usa `D:\` si esa unidad existe; si no, la carpeta del usuario en `C:` (`%USERPROFILE%`).
   - Si `scanner` ya existe, prueba `scanner_1`, `scanner_2`, … hasta hallar un nombre libre (también revisa que el recurso compartido no esté en uso).
   - Comparte la carpeta dando a **Everyone/Todos** control total, de modo que el asistente lo muestre como **"Lectura y escritura"**. El grupo se resuelve por su SID `S-1-1-0`, así funciona en Windows en español o inglés.
   - Aplica permisos NTFS de **Control total** a Everyone.
   - **No crea cuentas ni cambia políticas de Windows**: solo crea y comparte la carpeta.
2. **Copia la ruta de red (UNC) al portapapeles** — `\\NOMBRE-PC\scanner` — lista para pegar con `Ctrl+V`.
3. **Crea un acceso directo en el Escritorio** que apunta a la carpeta del scanner.
4. **Abre la impresora en el navegador**: pide la IP y la abre **usando solo la IP** (sin prefijo `http`/`https`), tal como si la tecleara el usuario. Si dejas la IP en blanco, omite este paso.

## Credenciales para que la impresora escriba

El script **no crea ninguna cuenta**; solo comparte la carpeta a Everyone. Para que la impresora pueda escribir por SMB, en la libreta de la impresora usa una **cuenta de Windows válida ya existente** en este equipo (usuario y contraseña reales). Si prefieres una cuenta dedicada o acceso sin contraseña, créala/configúrala aparte según tus políticas.

## Valores para la libreta de la impresora

Una vez abierta la UI de la impresora, registra el destino SMB a mano con estos valores (la ruta ya está en tu portapapeles):

- **Ruta completa (UNC):** `\\NOMBRE-PC\scanner`
- **Nombre de host:** `\\NOMBRE-PC` (algunos modelos piden solo `NOMBRE-PC` o la IP del PC)
- **Carpeta / ruta:** `scanner`
- **Usuario / contraseña SMB:** una cuenta de Windows válida de este equipo

Si el PC cambia de nombre o de IP, vuelve a correr el script para regenerar la ruta.

## Requisitos y límites

- Windows con PowerShell (el `.bat` usa `powershell` 5.1, incluido en Windows 10/11).
- Ejecutar como **administrador** (para compartir carpeta y crear la cuenta).
- La **UI remota** de la impresora debe estar habilitada y accesible por red.

## Prueba rápida

Después de configurar un destino, escanea desde la impresora y confirma que el archivo llega a la carpeta compartida. Si falla el acceso, casi siempre es la política de contraseña en blanco o los permisos SMB/NTFS.
