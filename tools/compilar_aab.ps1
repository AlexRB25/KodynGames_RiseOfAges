# Compila el AAB para subir a Google Play (perfil "Android Play": Gradle).
# Queda en build\android\RiseOfAges.aab, firmado con TU llave de subida.
#
# La llave de subida vive FUERA del repositorio, en %USERPROFILE%\.kodyn\rise-of-ages\:
#   subida.jks        la llave
#   firma.properties  su contraseña (generada al azar)
# Si no existe, se crea la primera vez. RESPALDA esa carpeta (USB, nube privada): sin
# ella no puedes subir versiones nuevas (con Play App Signing se puede pedir a Google
# cambiarla, pero tarda días).
#
# El número de versión de Android sale de la del menú: 1.0.22 -> 1000022 (siempre sube).
#   powershell -ExecutionPolicy Bypass -File tools\compilar_aab.ps1
param(
	[string]$Godot = "C:\Users\AlexR\tools\godot\Godot_v4.7.2-stable_win64_console.exe",
	[string]$Java = "C:\Program Files\Java\jdk-17"
)
$ErrorActionPreference = "Stop"
$proyecto = Split-Path -Parent $PSScriptRoot
Set-Location $proyecto

# --- Plantilla de Android (android\build, no va en git) ----------------------------
if (-not (Test-Path android\build\build.gradle)) {
	$zip = Join-Path $env:APPDATA "Godot\export_templates\4.7.2.stable\android_source.zip"
	if (-not (Test-Path $zip)) { throw "Falta $zip : instala las plantillas de exportación 4.7.2 en Godot" }
	Write-Host "Preparando la plantilla de Android..."
	New-Item -ItemType Directory -Force android\build | Out-Null
	Expand-Archive -Path $zip -DestinationPath android\build -Force
	[IO.File]::WriteAllText("$proyecto\android\.build_version", "4.7.2.stable")
	[IO.File]::WriteAllText("$proyecto\android\.gdignore", "")
	[IO.File]::WriteAllText("$proyecto\android\build\.gdignore", "")
}

# --- Llave de subida ---------------------------------------------------------------
$dir = Join-Path $env:USERPROFILE ".kodyn\rise-of-ages"
$jks = Join-Path $dir "subida.jks"
$props = Join-Path $dir "firma.properties"
$alias = "riseofages"
if (-not (Test-Path $jks)) {
	New-Item -ItemType Directory -Force $dir | Out-Null
	$chars = [char[]]"ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789"
	$pass = -join (1..28 | ForEach-Object { $chars | Get-Random })
	& "$Java\bin\keytool.exe" -genkeypair -v -keystore $jks -alias $alias -keyalg RSA -keysize 4096 `
		-validity 10000 -storepass $pass -keypass $pass `
		-dname "CN=Kodyn Games, O=Kodyn Games, C=MX" | Out-Null
	if (-not (Test-Path $jks)) { throw "No se pudo crear la llave de subida" }
	[IO.File]::WriteAllText($props, "alias=$alias`npassword=$pass`n")
	Write-Host "Llave de subida creada en $dir  <-- RESPALDA esta carpeta"
}
$cfg = @{}
foreach ($line in [IO.File]::ReadAllLines($props)) {
	$kv = $line.Split("=", 2)
	if ($kv.Count -eq 2) { $cfg[$kv[0]] = $kv[1] }
}

# --- Versión -------------------------------------------------------------------------
$m = [regex]::Match([IO.File]::ReadAllText("$proyecto\project.godot"), 'config/version="(\d+)\.(\d+)\.(\d+)"')
$code = [int]$m.Groups[1].Value * 1000000 + [int]$m.Groups[2].Value * 1000 + [int]$m.Groups[3].Value
$presets = "$proyecto\export_presets.cfg"
$texto = [IO.File]::ReadAllText($presets)
# Solo el perfil "Android Play" (el último del archivo).
$i = $texto.IndexOf('name="Android Play"')
$antes = $texto.Substring(0, $i)
$despues = [regex]::Replace($texto.Substring($i), 'version/code=\d+', "version/code=$code")
[IO.File]::WriteAllText($presets, $antes + $despues, (New-Object Text.UTF8Encoding($false)))
Write-Host "Versión $($m.Groups[1].Value).$($m.Groups[2].Value).$($m.Groups[3].Value) (código $code)"

# --- Compilar ------------------------------------------------------------------------
$env:JAVA_HOME = $Java
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $jks
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $cfg["alias"]
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $cfg["password"]
New-Item -ItemType Directory -Force build\android | Out-Null
if (Test-Path build\android\RiseOfAges.aab) { Remove-Item build\android\RiseOfAges.aab }
Write-Host "Compilando el AAB (la primera vez Gradle descarga cosas y tarda más)..."
& $Godot --headless --path . --export-release "Android Play" build/android/RiseOfAges.aab
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = ""
if (-not (Test-Path build\android\RiseOfAges.aab)) { throw "Falló la compilación del AAB" }
$mb = [math]::Round((Get-Item build\android\RiseOfAges.aab).Length / 1MB, 1)
Write-Host "Listo: build\android\RiseOfAges.aab ($mb MB). Súbelo en Play Console."
