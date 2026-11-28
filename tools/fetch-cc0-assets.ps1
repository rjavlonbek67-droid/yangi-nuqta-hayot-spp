$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '..\public\assets'
$ua = @{ 'User-Agent' = 'YangiNuqtaHayotSPP/1.0' }

function Get-Json([string]$url) {
  $raw = & curl.exe -fsSL --retry 3 --connect-timeout 20 --max-time 90 -A "YangiNuqtaHayotSPP/1.0" $url
  if ($LASTEXITCODE -ne 0) { throw "Could not read $url" }
  return $raw | ConvertFrom-Json
}

function Save-Remote([string]$url, [string]$dest) {
  $dir = Split-Path $dest -Parent
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
  if ((Test-Path $dest) -and (Get-Item $dest).Length -gt 0) { return }
  Write-Host "  get $dest"
  & curl.exe -fL --retry 3 --connect-timeout 20 --max-time 180 -A "YangiNuqtaHayotSPP/1.0" -o $dest $url
  if ($LASTEXITCODE -ne 0) { throw "Could not download $url" }
}

$models = @(
  @{ id = 'boulder_01'; role = 'rock'; folder = 'Environment/Nature/Rocks/boulder_01' },
  @{ id = 'rock_01'; role = 'rock'; folder = 'Environment/Nature/Rocks/rock_01' },
  @{ id = 'street_lamp_01'; role = 'streetlight'; folder = 'Environment/StreetProps/street_lamp_01' },
  @{ id = 'fire_hydrant'; role = 'hydrant'; folder = 'Environment/StreetProps/fire_hydrant' },
  @{ id = 'modular_chainlink_fence'; role = 'fence'; folder = 'Environment/StreetProps/modular_chainlink_fence' }
)

$textures = @(
  @{ id = 'asphalt_01'; role = 'asphalt'; folder = 'Environment/Textures/asphalt_01' },
  @{ id = 'concrete_floor_worn_001'; role = 'concrete'; folder = 'Environment/Textures/concrete_floor_worn_001' },
  @{ id = 'concrete_wall_008'; role = 'concrete-wall'; folder = 'Environment/Textures/concrete_wall_008' },
  @{ id = 'red_brick_03'; role = 'brick'; folder = 'Environment/Textures/red_brick_03' },
  @{ id = 'rough_plaster_brick'; role = 'plaster'; folder = 'Environment/Textures/rough_plaster_brick' },
  @{ id = 'painted_plaster_wall'; role = 'paint'; folder = 'Environment/Textures/painted_plaster_wall' },
  @{ id = 'grey_roof_tiles'; role = 'roof'; folder = 'Environment/Textures/grey_roof_tiles' },
  @{ id = 'grass_path_3'; role = 'grass'; folder = 'Environment/Textures/grass_path_3' },
  @{ id = 'aerial_grass_rock'; role = 'ground'; folder = 'Environment/Textures/aerial_grass_rock' },
  @{ id = 'coast_sand_01'; role = 'sand'; folder = 'Environment/Textures/coast_sand_01' },
  @{ id = 'brown_mud_leaves_01'; role = 'dirt'; folder = 'Environment/Textures/brown_mud_leaves_01' },
  @{ id = 'wood_cabinet_worn_long'; role = 'wood'; folder = 'Environment/Textures/wood_cabinet_worn_long' }
)

$foliage = @(
  @{ id = 'pine_tree_01'; role = 'tree'; folder = 'Environment/Nature/Trees/pine_tree_01' },
  @{ id = 'fir_tree_01'; role = 'tree'; folder = 'Environment/Nature/Trees/fir_tree_01' },
  @{ id = 'pine_sapling_medium'; role = 'bush'; folder = 'Environment/Nature/Trees/pine_sapling_medium' }
)

$catalog = @()

foreach ($plant in $foliage) {
  Write-Host "foliage $($plant.id)"
  $files = Get-Json "https://api.polyhaven.com/files/$($plant.id)"
  $destRoot = Join-Path $root ($plant.folder -replace '/', '\')
  $saved = @()
  foreach ($map in @('bark_diff')) {
    $entry = $files.$map.'1k'.jpg
    if (-not $entry) { throw "Missing $map for $($plant.id)" }
    $name = Split-Path $entry.url -Leaf
    Save-Remote $entry.url (Join-Path $destRoot "textures\$name")
    $saved += "assets/$($plant.folder)/textures/$name"
  }
  $catalog += [ordered]@{
    name = $plant.id
    source = "https://polyhaven.com/a/$($plant.id)"
    license = 'CC0-1.0'
    licenseUrl = 'https://polyhaven.com/license'
    format = 'texture-mesh'
    role = $plant.role
    location = $saved[0]
    note = 'The published mesh is hundreds of megabytes, so it is not shipped. The bark map is applied to a generated trunk; the crown is generated geometry.'
    maps = $saved
  }
}

foreach ($model in $models) {
  Write-Host "model $($model.id)"
  $files = Get-Json "https://api.polyhaven.com/files/$($model.id)"
  $gltf = $files.gltf.'1k'.gltf
  $destRoot = Join-Path $root ($model.folder -replace '/', '\')
  $mainName = Split-Path $gltf.url -Leaf
  Save-Remote $gltf.url (Join-Path $destRoot $mainName)
  foreach ($prop in $gltf.include.PSObject.Properties) {
    Save-Remote $prop.Value.url (Join-Path $destRoot ($prop.Name -replace '/', '\'))
  }
  $catalog += [ordered]@{
    name = $model.id
    source = "https://polyhaven.com/a/$($model.id)"
    license = 'CC0-1.0'
    licenseUrl = 'https://polyhaven.com/license'
    format = 'glTF'
    role = $model.role
    location = "assets/$($model.folder)/$mainName"
  }
}

foreach ($texture in $textures) {
  Write-Host "texture $($texture.id)"
  $files = Get-Json "https://api.polyhaven.com/files/$($texture.id)"
  $destRoot = Join-Path $root ($texture.folder -replace '/', '\')
  $saved = @()
  foreach ($map in @('Diffuse', 'nor_gl')) {
    $entry = $files.$map.'1k'.jpg
    if (-not $entry) { continue }
    $name = Split-Path $entry.url -Leaf
    Save-Remote $entry.url (Join-Path $destRoot $name)
    $saved += "assets/$($texture.folder)/$name"
  }
  $catalog += [ordered]@{
    name = $texture.id
    source = "https://polyhaven.com/a/$($texture.id)"
    license = 'CC0-1.0'
    licenseUrl = 'https://polyhaven.com/license'
    format = 'JPEG'
    role = $texture.role
    location = $saved[0]
    maps = $saved
  }
}

$catalogPath = Join-Path $root 'catalog.json'
$catalog | ConvertTo-Json -Depth 6 | Set-Content -Path $catalogPath -Encoding utf8
Write-Host "catalog $($catalog.Count) entries"
