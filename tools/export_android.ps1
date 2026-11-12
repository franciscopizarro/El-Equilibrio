$ErrorActionPreference = "Stop" # Detiene el proceso cuando una descarga o instalación falla.
$projectPath = (Resolve-Path (Join-Path $PSScriptRoot ".." )).Path # Resuelve el proyecto desde la ubicación de esta herramienta.
$documentsPath = [Environment]::GetFolderPath("MyDocuments") # Encuentra la carpeta Documentos de este usuario.
$godotCandidates = @(
    $env:GODOT_EXECUTABLE,
    (Join-Path $documentsPath "Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"),
    "C:\Program Files (x86)\Godot\Godot.exe"
) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
$godotPath = $godotCandidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $godotPath) { $godotCommand = Get-Command "godot.exe" -ErrorAction SilentlyContinue; if ($godotCommand) { $godotPath = $godotCommand.Source } }
$sdkRoot = Join-Path $env:LOCALAPPDATA "Android\Sdk" # Guarda el Android SDK en la ruta estándar del usuario.
$jdkPath = Join-Path $env:LOCALAPPDATA "Programs\ElEquilibrioBuildTools\jdk17" # Instala JDK 17 en una carpeta aislada del proyecto.
$keystorePath = Join-Path $env:APPDATA "Godot\keystores\debug.keystore" # Ubica la clave de firma de depuración de Godot.
$templatePath = Join-Path $env:APPDATA "Godot\export_templates\4.7.2.stable" # Ubica las plantillas compatibles con Godot 4.7.2.
$apkPath = Join-Path ([Environment]::GetFolderPath("Desktop")) "ElEquilibrio.apk" # Define la APK solicitada en el Escritorio.
$tempRoot = Join-Path $env:TEMP "el_equilibrio_android_setup" # Prepara una carpeta temporal para los paquetes descargados.
$jdkArchive = Join-Path $tempRoot "temurin17.zip" # Define el archivo temporal del JDK.
$androidArchive = Join-Path $tempRoot "android_cmdline.zip" # Define el archivo temporal de las herramientas Android.
$templatesArchive = Join-Path $tempRoot "godot_templates.tpz" # Define el archivo temporal de las plantillas Godot.
$androidToolsUrl = "https://dl.google.com/android/repository/commandlinetools-win-15859902_latest.zip" # Usa la descarga oficial de herramientas Android.
$templatesUrl = "https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz" # Usa las plantillas oficiales de la misma versión de Godot.
$expectedAndroidHash = "90ae805d20434428bffcb699c290860f19bb5f66a67e6b330067e3de801fb04a" # Conserva el SHA-256 publicado por Android Developers.
if (-not (Test-Path -LiteralPath $projectPath -PathType Container)) { throw "No se encontró el proyecto Godot: $projectPath" } # Comprueba la ruta del proyecto antes de exportar.
if (-not (Test-Path -LiteralPath $godotPath -PathType Leaf)) { throw "No se encontró Godot en: $godotPath" } # Comprueba la ruta del editor antes de exportar.
if (-not (Test-Path -LiteralPath ([Environment]::GetFolderPath("Desktop")) -PathType Container)) { throw "No se encontró la carpeta Escritorio del usuario." } # Verifica el destino solicitado.
if ((Test-Path -LiteralPath $jdkPath) -or (Test-Path -LiteralPath (Join-Path $sdkRoot "cmdline-tools\latest"))) { throw "Ya existe una instalación parcial de herramientas; se detiene para no sobrescribirla." } # Evita reemplazar herramientas existentes.
New-Item -ItemType Directory -Force -Path $tempRoot | Out-Null # Crea el área temporal de trabajo.
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $jdkPath) | Out-Null # Crea la carpeta padre del JDK.
Write-Host "Descargando JDK 17 oficial de Eclipse Adoptium..." # Informa el primer paso de preparación.
Invoke-WebRequest -Uri "https://api.adoptium.net/v3/binary/latest/17/ga/windows/x64/jdk/hotspot/normal/eclipse" -OutFile $jdkArchive # Descarga el paquete oficial de JDK 17.
$jdkStage = Join-Path $tempRoot "jdk_stage" # Define el destino de extracción temporal del JDK.
Expand-Archive -Path $jdkArchive -DestinationPath $jdkStage -Force # Extrae el JDK sin tocar instalaciones anteriores.
$jdkExtracted = Get-ChildItem -LiteralPath $jdkStage -Directory | Select-Object -First 1 # Encuentra la carpeta raíz incluida en el paquete.
if ($null -eq $jdkExtracted) { throw "El archivo del JDK no contiene una carpeta de instalación." } # Valida la estructura del archivo descargado.
Move-Item -LiteralPath $jdkExtracted.FullName -Destination $jdkPath # Instala el JDK en la carpeta aislada.
$env:JAVA_HOME = $jdkPath # Configura Java para las herramientas Android de esta sesión.
$env:Path = (Join-Path $jdkPath "bin") + ";" + $env:Path # Añade Java al PATH de esta sesión.
Write-Host "Descargando herramientas oficiales de Android..." # Informa el paso de preparación del SDK.
Invoke-WebRequest -Uri $androidToolsUrl -OutFile $androidArchive # Descarga las herramientas de línea de comandos de Google.
$actualAndroidHash = (Get-FileHash -LiteralPath $androidArchive -Algorithm SHA256).Hash.ToLowerInvariant() # Calcula el hash para comprobar la descarga.
if ($actualAndroidHash -ne $expectedAndroidHash) { throw "La comprobación SHA-256 de las herramientas Android no coincide." } # Rechaza el paquete si no coincide con el hash oficial.
$androidStage = Join-Path $tempRoot "android_stage" # Define la carpeta temporal para extraer las herramientas.
Expand-Archive -Path $androidArchive -DestinationPath $androidStage -Force # Extrae las herramientas Android.
$sdkToolsStage = Join-Path $androidStage "cmdline-tools" # Ubica la carpeta de herramientas incluida en el archivo.
if (-not (Test-Path -LiteralPath (Join-Path $sdkToolsStage "bin\sdkmanager.bat"))) { throw "El paquete Android no contiene sdkmanager.bat en la ruta prevista." } # Comprueba la estructura del paquete.
New-Item -ItemType Directory -Force -Path (Join-Path $sdkRoot "cmdline-tools") | Out-Null # Crea la estructura estándar del Android SDK.
Move-Item -LiteralPath $sdkToolsStage -Destination (Join-Path $sdkRoot "cmdline-tools\latest") # Instala sdkmanager en la carpeta estándar.
$env:ANDROID_HOME = $sdkRoot # Configura la ruta del SDK para las herramientas de compilación.
$env:ANDROID_SDK_ROOT = $sdkRoot # Configura la ruta del SDK para Godot y Android.
$sdkManager = Join-Path $sdkRoot "cmdline-tools\latest\bin\sdkmanager.bat" # Guarda la ruta del gestor de paquetes Android.
Write-Host "Aceptando las licencias del SDK Android con tu autorización e instalando los componentes de Godot..." # Informa que se aplicará la autorización solicitada.
1..40 | ForEach-Object { "y" } | & $sdkManager "--sdk_root=$sdkRoot" --licenses | Out-Null # Acepta los términos del SDK necesarios para instalar sus paquetes.
if ($LASTEXITCODE -ne 0) { throw "No se pudieron registrar las licencias de Android SDK." } # Comprueba que el registro de licencias terminara correctamente.
& $sdkManager "--sdk_root=$sdkRoot" "platform-tools" "build-tools;35.0.1" "platforms;android-35" "cmdline-tools;latest" "cmake;3.10.2.4988404" "ndk;28.1.13356709" # Instala las versiones requeridas por la guía oficial de Godot 4.7.
if ($LASTEXITCODE -ne 0) { throw "La instalación de los paquetes Android SDK falló." } # Detiene la exportación si falta un componente.
Write-Host "Descargando plantillas oficiales de Godot 4.7.2..." # Informa el último paquete necesario.
Invoke-WebRequest -Uri $templatesUrl -OutFile $templatesArchive # Descarga las plantillas de exportación de Godot.
$templatesZip = Join-Path $tempRoot "godot_templates.zip" # Crea un nombre ZIP para el archivo TPZ.
Copy-Item -LiteralPath $templatesArchive -Destination $templatesZip # Prepara el paquete TPZ para Expand-Archive.
$templatesStage = Join-Path $tempRoot "templates_stage" # Define la carpeta temporal para extraer las plantillas.
Expand-Archive -Path $templatesZip -DestinationPath $templatesStage -Force # Extrae los archivos de exportación.
$androidTemplateFiles = Get-ChildItem -LiteralPath $templatesStage -Recurse -File | Where-Object { $_.Name -in @("android_debug.apk", "android_release.apk", "android_source.zip") } # Busca las tres plantillas Android.
if ($androidTemplateFiles.Count -lt 2) { throw "El paquete de Godot no contiene las plantillas Android esperadas." } # Comprueba que se hayan descargado las plantillas Android.
New-Item -ItemType Directory -Force -Path $templatePath | Out-Null # Crea la carpeta de plantillas específica de Godot 4.7.2.
foreach ($templateFile in $androidTemplateFiles) { Copy-Item -LiteralPath $templateFile.FullName -Destination (Join-Path $templatePath $templateFile.Name) -Force } # Copia las plantillas Android a la carpeta de Godot.
$keytool = Join-Path $jdkPath "bin\keytool.exe" # Localiza keytool dentro del JDK instalado.
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $keystorePath) | Out-Null # Crea la carpeta privada para la clave de depuración.
if (-not (Test-Path -LiteralPath $keystorePath)) { & $keytool -genkeypair -keystore $keystorePath -storepass android -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US" | Out-Null } # Crea una clave local de depuración solo si aún no existe.
if ($LASTEXITCODE -ne 0) { throw "No se pudo crear la clave local para firmar la APK de prueba." } # Comprueba que la clave pueda usarse para firmar.
$settingsPath = Join-Path $env:APPDATA "Godot\editor_settings-4.7.tres" # Define la configuración del editor usada por la exportación.
if (Test-Path -LiteralPath $settingsPath) { $settingsText = Get-Content -LiteralPath $settingsPath -Raw; $settingsText = [regex]::Replace($settingsText, '(?m)^export/android/java_sdk_path\s*=\s*".*"$', ('export/android/java_sdk_path = "' + $jdkPath.Replace('\', '/') + '"')); $settingsText = [regex]::Replace($settingsText, '(?m)^export/android/android_sdk_path\s*=\s*".*"$', ('export/android/android_sdk_path = "' + $sdkRoot.Replace('\', '/') + '"')); Set-Content -LiteralPath $settingsPath -Value $settingsText -Encoding utf8 } # Registra las rutas Java y Android en la configuración del editor.
Write-Host "Exportando El Equilibrio a la carpeta Escritorio..." # Informa que empieza la generación del APK.
& $godotPath --headless --path $projectPath --export-debug Android $apkPath --verbose # Genera una APK de depuración para instalarla en un teléfono.
if ($LASTEXITCODE -ne 0) { throw "Godot terminó con error durante la exportación Android." } # Propaga cualquier error de exportación.
if (-not (Test-Path -LiteralPath $apkPath -PathType Leaf)) { throw "Godot terminó sin crear la APK esperada en el Escritorio." } # Comprueba que el archivo solicitado exista.
$apk = Get-Item -LiteralPath $apkPath # Lee los datos de la APK exportada.
Write-Host ("APK creada: " + $apk.FullName + " (" + [math]::Round($apk.Length / 1MB, 1) + " MB)") # Informa la ubicación y el tamaño del instalador.

