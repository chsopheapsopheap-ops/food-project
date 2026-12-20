# Download one Cambodian food photo per menu item into assets/images/.
# Each file is named after the dish (e.g. "Beef Lok Lak" -> beef_lok_lak.jpg)
# so the app can load it straight from the assets bundle.
#
# Usage (from the project folder):
#   powershell -ExecutionPolicy Bypass -File .\tool\download_food_images.ps1

$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $projectRoot 'assets\images'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$endpoint = 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image'

# File name  ->  image prompt (must match DatabaseService.assetFor())
$items = @(
    @{ File = 'kuy_teav.jpg';        Size = 'square';        Prompt = 'Cambodian kuy teav pork noodle soup in a white bowl with rice noodles, sliced pork, fresh herbs and lime, professional food photography, top view, warm light' },
    @{ File = 'nom_banh_chok.jpg';   Size = 'square';        Prompt = 'Cambodian nom banh chok rice vermicelli noodles with green fish curry sauce, fresh vegetables and herbs, professional food photography, warm light' },
    @{ File = 'bai_sach_chrouk.jpg'; Size = 'square';        Prompt = 'Cambodian bai sach chrouk grilled pork with steamed rice, pickled vegetables and cucumber, professional food photography, warm light' },
    @{ File = 'iced_khmer_coffee.jpg'; Size = 'square';      Prompt = 'Cambodian iced coffee with condensed milk in a tall glass with ice cubes, professional drink photography, bright background' },
    @{ File = 'fresh_coconut.jpg';   Size = 'square';        Prompt = 'fresh young coconut water served in the coconut with a straw on a wooden table, professional beverage photography, tropical mood' },
    @{ File = 'sugarcane_juice.jpg'; Size = 'square';        Prompt = 'fresh sugarcane juice in a glass with ice and lime, Cambodian street drink photography, bright natural light' },
    @{ File = 'sankhya_lapov.jpg';   Size = 'square';        Prompt = 'Cambodian sankhya lapov pumpkin coconut custard dessert served in a small pumpkin, professional dessert photography, elegant plating' },
    @{ File = 'khmer_food_hero.jpg'; Size = 'landscape_4_3'; Prompt = 'Cambodian food spread on a wooden table with fish amok, beef lok lak, red curry, fresh herbs and jasmine rice, professional food photography, warm golden light, top view' }
)

foreach ($item in $items) {
    $url = "$endpoint`?prompt=$([uri]::EscapeDataString($item.Prompt))&image_size=$($item.Size)"
    $dest = Join-Path $outDir $item.File

    Write-Host "Downloading $($item.File) ..." -ForegroundColor Cyan
    try {
        Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing -TimeoutSec 120
        $size = (Get-Item $dest).Length
        Write-Host "  OK  $($item.File)  ($size bytes)" -ForegroundColor Green
    }
    catch {
        Write-Host "  FAILED  $($item.File): $($_.Exception.Message)" -ForegroundColor Red
    }
}

Write-Host ''
Write-Host "Done. Files are in: $outDir" -ForegroundColor Yellow
Write-Host 'Run "flutter pub get" afterwards so the new assets are picked up.' -ForegroundColor Yellow
