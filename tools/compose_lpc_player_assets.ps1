# Define los archivos de entrada del paquete LPC y de los créditos.
param(
	[string]$ArchivePath = "",
	[string]$CreditsPath = "",
	[string]$OutputRoot = (Join-Path $PSScriptRoot "..\assets\characters\player\lpc")
)

# Carga las bibliotecas del sistema que leen ZIP y PNG.
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.IO.Compression.FileSystem

# Resuelve la ruta final y crea las carpetas de salida necesarias.
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$LayersRoot = Join-Path $OutputRoot "layers"
$SheetsRoot = Join-Path $OutputRoot "sheets"
$BundledArchivePath = Join-Path $OutputRoot "lpc_source.zip"
$BundledCreditsPath = Join-Path $OutputRoot "credits.csv"
if ([string]::IsNullOrWhiteSpace($ArchivePath)) {
	$ArchivePath = if (Test-Path -LiteralPath $BundledArchivePath) { $BundledArchivePath } else { "C:\Users\mwinnker\Downloads\lpc_male_item_animations_2026-10-23T18-24-51.zip" }
}
if ([string]::IsNullOrWhiteSpace($CreditsPath)) {
	$CreditsPath = if (Test-Path -LiteralPath $BundledCreditsPath) { $BundledCreditsPath } else { "C:\Users\mwinnker\Downloads\credits.csv" }
}
New-Item -ItemType Directory -Force -Path $LayersRoot, $SheetsRoot | Out-Null

# Conserva el ZIP original y los créditos recibidos junto al recurso derivado.
if ([System.IO.Path]::GetFullPath($ArchivePath) -ne [System.IO.Path]::GetFullPath($BundledArchivePath)) {
	Copy-Item -LiteralPath $ArchivePath -Destination $BundledArchivePath -Force
}
if ([System.IO.Path]::GetFullPath($CreditsPath) -ne [System.IO.Path]::GetFullPath($BundledCreditsPath)) {
	Copy-Item -LiteralPath $CreditsPath -Destination $BundledCreditsPath -Force
}

# Abre el ZIP sin extraer archivos fuera de la carpeta de recursos del jugador.
$Archive = [System.IO.Compression.ZipFile]::OpenRead($ArchivePath)
try {
	# Obtiene únicamente las capas estándar que forman las animaciones elegidas.
	$AnimationFolders = $Archive.Entries | Where-Object { $_.FullName -match '^standard/[^/]+/[^/]+\.png$' }
	$AnimationNames = $AnimationFolders | ForEach-Object { ($_.FullName -split '/')[1] } | Sort-Object -Unique
	foreach ($AnimationName in $AnimationNames) {
		# Crea una carpeta por animación para mantener las capas originales editables.
		$AnimationLayerPath = Join-Path $LayersRoot $AnimationName
		New-Item -ItemType Directory -Force -Path $AnimationLayerPath | Out-Null
		$Entries = @($AnimationFolders | Where-Object { $_.FullName -like "standard/$AnimationName/*.png" })
		foreach ($Entry in $Entries) {
			# Extrae cada PNG preservando el nombre de capa indicado por el generador.
			$LayerName = [System.IO.Path]::GetFileName($Entry.FullName)
			$LayerPath = Join-Path $AnimationLayerPath $LayerName
			$InputStream = $Entry.Open()
			$OutputStream = [System.IO.File]::Create($LayerPath)
			try {
				$InputStream.CopyTo($OutputStream)
			} finally {
				$OutputStream.Dispose()
				$InputStream.Dispose()
			}
		}

		# Ordena las capas del fondo al frente y coloca la sombra bajo el personaje.
		$OrderedLayers = @($Entries | Sort-Object {
			$FileName = [System.IO.Path]::GetFileName($_.FullName)
			if ($FileName -match '\bshadow\b') { return -100 }
			if ($FileName -match '^([0-9]+)') { return [int]$Matches[1] }
			return 0
		})
		$Canvas = [System.Drawing.Bitmap]::new(832, 256, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
		$Graphics = [System.Drawing.Graphics]::FromImage($Canvas)
		$Graphics.Clear([System.Drawing.Color]::Transparent)
		$Graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
		try {
			foreach ($Entry in $OrderedLayers) {
				# Superpone cada capa con su alfa en el mismo lienzo de 13 por 4 fotogramas.
				$LayerPath = Join-Path (Join-Path $LayersRoot $AnimationName) ([System.IO.Path]::GetFileName($Entry.FullName))
				$LayerBitmap = [System.Drawing.Bitmap]::new($LayerPath)
				try {
					$Graphics.DrawImage($LayerBitmap, [System.Drawing.Rectangle]::new(0, 0, 832, 256))
				} finally {
					$LayerBitmap.Dispose()
				}
			}
			# Guarda la hoja completa para inspeccionar o volver a extraer otras direcciones.
			$Canvas.Save((Join-Path $SheetsRoot "$AnimationName.png"), [System.Drawing.Imaging.ImageFormat]::Png)
		} finally {
			$Graphics.Dispose()
			$Canvas.Dispose()
		}
	}
} finally {
	# Cierra el archivo y libera el bloqueo del paquete original.
	$Archive.Dispose()
}
