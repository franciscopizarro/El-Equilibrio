$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$potionDir=(Resolve-Path 'assets/items/pociones_estrella').Path
$potionSource=[System.Drawing.Bitmap]::new((Join-Path $potionDir 'pocion_estrella_fuente_v1.png'))
$potionFrameWidth=64; $potionFrameHeight=80
$potionBase=[System.Drawing.Bitmap]::new($potionFrameWidth,$potionFrameHeight)
$potionMask=[bool[,]]::new($potionFrameWidth,$potionFrameHeight)
$potionMaskTop=999; $potionMaskBottom=0; $potionMaskCount=0
$potionGreen=[System.Drawing.Color]::FromArgb(255,53,201,87)
$potionEmpty=[System.Drawing.Color]::FromArgb(255,41,54,59)
# Frasco estrellado completo; conserva el lienzo nativo de 64 por 80.
for($potionY=0;$potionY -lt 80;$potionY++) { for($potionX=0;$potionX -lt 64;$potionX++) {
 $potionColor=$potionSource.GetPixel($potionX,$potionY)
 $potionTargetX=$potionX; $potionTargetY=$potionY
 if($potionColor.A -eq 0) { continue }
 $potionIsLiquid=$potionColor.G -gt 45 -and $potionColor.G-$potionColor.R -gt 10 -and $potionColor.G-$potionColor.B -gt 8
 if($potionIsLiquid) {
  $potionMask[$potionTargetX,$potionTargetY]=$true
  $potionMaskTop=[Math]::Min($potionMaskTop,$potionTargetY);$potionMaskBottom=[Math]::Max($potionMaskBottom,$potionTargetY);$potionMaskCount++
  $potionBase.SetPixel($potionTargetX,$potionTargetY,$potionEmpty)
 } else { $potionBase.SetPixel($potionTargetX,$potionTargetY,$potionColor) }
} }
if($potionMaskCount -lt 200) { throw 'No se reconoció toda la zona del líquido.' }
$potionBase.Save((Join-Path $potionDir 'frasco_estrella_base_v1.png'),[System.Drawing.Imaging.ImageFormat]::Png)
$potionSheet=[System.Drawing.Bitmap]::new(320,80)
$potionSheetGraphics=[System.Drawing.Graphics]::FromImage($potionSheet)
$potionReport=@()
$potionPercents=@(100,75,50,25,0)
for($potionIndex=0;$potionIndex -lt 5;$potionIndex++) {
 $potionPercent=$potionPercents[$potionIndex]
 $potionFrame=$potionBase.Clone([System.Drawing.Rectangle]::new(0,0,64,80),[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
 $potionLayer=[System.Drawing.Bitmap]::new(64,80)
 $potionHeight=[int][Math]::Round(($potionMaskBottom-$potionMaskTop+1)*$potionPercent/100)
 $potionSurface=$potionMaskBottom+1-$potionHeight
 $potionCount=0
 for($potionY=0;$potionY -lt 80;$potionY++) { for($potionX=0;$potionX -lt 64;$potionX++) {
  if($potionMask[$potionX,$potionY] -and $potionY -ge $potionSurface) {
   $potionFrame.SetPixel($potionX,$potionY,$potionGreen)
   $potionLayer.SetPixel($potionX,$potionY,$potionGreen)
   $potionCount++
  }
 } }
 $potionSuffix=$potionPercent.ToString('000')
 $potionFrame.Save((Join-Path $potionDir ('pocion_estrella_verde_'+$potionSuffix+'_v1.png')),[System.Drawing.Imaging.ImageFormat]::Png)
 $potionLayer.Save((Join-Path $potionDir ('liquido_estrella_verde_'+$potionSuffix+'_v1.png')),[System.Drawing.Imaging.ImageFormat]::Png)
 $potionSheetGraphics.DrawImageUnscaled($potionFrame,$potionIndex*64,0)
 $potionReport+=@{state=$potionPercent;green_pixels=$potionCount;surface=$potionSurface}
 $potionFrame.Dispose(); $potionLayer.Dispose()
}
$potionSheet.Save((Join-Path $potionDir 'pocion_estrella_verde_estados_v1.png'),[System.Drawing.Imaging.ImageFormat]::Png)
$potionSheetGraphics.Dispose()
# Vista ampliada solo para revisar los sprites; los PNG editables conservan su tamaño nativo.
$potionPreview=[System.Drawing.Bitmap]::new(1440,440)
$potionPreviewGraphics=[System.Drawing.Graphics]::FromImage($potionPreview)
$potionPreviewGraphics.Clear([System.Drawing.Color]::FromArgb(16,28,36))
$potionPreviewGraphics.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$potionPreviewGraphics.PixelOffsetMode=[System.Drawing.Drawing2D.PixelOffsetMode]::Half
$potionPreviewFont=[System.Drawing.Font]::new('Arial',19)
$potionTitleFont=[System.Drawing.Font]::new('Arial',22)
$potionPreviewGraphics.DrawString('POCIÓN ESTRELLA · CINCO ESTADOS · VERDE PLANO #35C957',$potionTitleFont,[System.Drawing.Brushes]::White,20,12)
for($potionIndex=0;$potionIndex -lt 5;$potionIndex++) {
 $potionDest=[System.Drawing.Rectangle]::new(20+$potionIndex*280,70,256,320)
 $potionPreviewGraphics.DrawImage($potionSheet,$potionDest,$potionIndex*64,0,64,80,[System.Drawing.GraphicsUnit]::Pixel)
 $potionPreviewGraphics.DrawString(@('Llena','75 %','50 %','25 %','Vacía')[$potionIndex],$potionPreviewFont,[System.Drawing.Brushes]::White,(80+$potionIndex*280),395)
}
$potionPreview.Save((Join-Path (Resolve-Path 'docs/concepts/pociones_estrella').Path 'pociones_estrella_estados_muestra_v1.png'),[System.Drawing.Imaging.ImageFormat]::Png)
$potionPreviewGraphics.Dispose();$potionPreview.Dispose();$potionPreviewFont.Dispose();$potionTitleFont.Dispose()
$potionSheet.Dispose();$potionBase.Dispose();$potionSource.Dispose()
@{frame_size=@(64,80);sheet_size=@(320,80);liquid_hex='#35C957';mask_pixels=$potionMaskCount;states=$potionReport} | ConvertTo-Json -Depth 6 | Set-Content -Encoding utf8 (Join-Path $potionDir 'estados_v1.json')
Write-Output 'Cinco estados preparados con frasco idéntico y líquido de un único color.'

