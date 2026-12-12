# FUJIHENG Local Product & SEO Admin Server (http://localhost:8851/)
$ErrorActionPreference = 'Stop'
$root      = Split-Path -Parent $MyInvocation.MyCommand.Path
$adminHtml = Join-Path $root 'admin\index.html'
$rawPath   = Join-Path $root 'src\data\old-site-raw.json'
$addPath   = Join-Path $root 'src\data\catalog-additions.json'
$ovPath    = Join-Path $root 'src\data\product-overrides.json'
$buildPs1  = Join-Path $root 'build.ps1'

function Get-DefaultProductImage($prod, [string]$catSlug) {
  $sku = if ($prod.product -and $prod.product.sku) { "$($prod.product.sku)" } else { "$($prod.h1)" }
  $txt = "$sku $($prod.title) $($prod.description)"
  switch ($catSlug) {
    'engines' {
      if ($sku -match '^ZS' -or $txt -match 'water-cooled|horizontal') { return '/assets/images/catalog/sub-engine-zs.jpg' }
      if ($txt -match 'v-twin|2v\d' -and $txt -match 'diesel') { return '/assets/images/catalog/sub-engine-vtwin-diesel.jpg' }
      if ($txt -match 'v-twin|2v\d') { return '/assets/images/catalog/sub-engine-vtwin.jpg' }
      if ($sku -match '20-AK' -or $txt -match 'kerosene') { return '/assets/images/catalog/sub-engine-kerosene.jpg' }
      if ($sku -match 'FSH20|EY20' -or $txt -match 'EY20') { return '/assets/images/catalog/sub-engine-ey20.jpg' }
      if ($sku -match 'FSH28|EY28') { return '/assets/images/catalog/sub-engine-28d.jpg' }
      if ($sku -match '173|178|186|188|192|195|198' -or $txt -match 'diesel') { return '/assets/images/catalog/sub-engine-diesel.jpg' }
      if ($sku -match '390|420|460' -or $txt -match '13\s*HP|15\s*HP|16\s*HP|18\s*HP') { return '/assets/images/catalog/sub-engine-ohv-lg.jpg' }
      return '/assets/images/catalog/sub-engine-ohv.jpg'
    }
    'generators' {
      if ($sku -match '5500i|9000i|7500i') { return '/assets/images/catalog/sub-gen-inverter-lg.jpg' }
      if ($sku -match '1200i|2000i|2200i') { return '/assets/images/catalog/sub-gen-inverter-sm.jpg' }
      if ($sku -match '\di|inverter' -or $txt -match 'inverter') { return '/assets/images/catalog/sub-gen-inverter.jpg' }
      if ($sku -match '12000S|15000S|20000S|10000DS|11000DS' -or $txt -match 'v-twin') { return '/assets/images/catalog/sub-gen-diesel-vtwin.jpg' }
      if ($sku -match 'DS|S$' -or $txt -match 'silent|soundproof') { return '/assets/images/catalog/sub-gen-diesel-silent.jpg' }
      if ($sku -match 'D\(E\)W|DW|DE|D$' -or $txt -match 'welder|diesel') { return '/assets/images/catalog/sub-gen-diesel-open.jpg' }
      if ($sku -match '8500|9000|10000|12000') { return '/assets/images/catalog/sub-gen-gas-10000.jpg' }
      if ($sku -match '5500|6500|7500') { return '/assets/images/catalog/sub-gen-gas-6500.jpg' }
      return '/assets/images/catalog/sub-gen-gas-open.jpg'
    }
    'water-pumps' {
      if ($sku -match 'PTG' -or $txt -match 'EY20') { return '/assets/images/catalog/sub-pump-ptg.jpg' }
      if ($sku -match 'WP\d+I' -or $txt -match 'cast iron|high-pressure|high pressure') { return '/assets/images/catalog/sub-pump-iron.jpg' }
      if ($sku -match 'D$' -or $txt -match 'diesel') { return '/assets/images/catalog/sub-pump-diesel.jpg' }
      return '/assets/images/catalog/sub-pump-gas.jpg'
    }
    'garden-machinery' {
      if ($sku -match 'FSHS' -or $txt -match 'sprayer') {
        if ($txt -match 'frame|plunger') { return '/assets/images/catalog/sub-garden-sprayer-frame.jpg' }
        return '/assets/images/catalog/sub-garden-sprayer.jpg'
      }
      return '/assets/images/catalog/sub-garden-washer.jpg'
    }
    'agricultural-machinery' {
      if ($sku -match 'FC' -or $txt -match 'diesel') { return '/assets/images/catalog/sub-agri-tiller-diesel.jpg' }
      return '/assets/images/catalog/sub-agri-tiller-gas.jpg'
    }
    'construction-machinery' { return '/assets/images/prod-construction.jpg' }
    default { return '/assets/images/prod-generator.jpg' }
  }
}

function Load-Overrides {
  $map = @{}
  if (Test-Path $ovPath) {
    $obj = Get-Content $ovPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($obj) {
      foreach ($p in $obj.PSObject.Properties) { $map[$p.Name] = $p.Value }
    }
  }
  return $map
}

function Save-Overrides($map) {
  $json = ConvertTo-Json $map -Depth 8
  [System.IO.File]::WriteAllText($ovPath, $json, [System.Text.UTF8Encoding]::new($false))
}

function Get-AllProductsList {
  $raw = Get-Content $rawPath -Raw -Encoding UTF8 | ConvertFrom-Json
  $ovMap = Load-Overrides
  $list = [System.Collections.Generic.List[object]]::new()
  $seen = @{}
  $sources = @($raw | Where-Object { $_.ok -and $_.product -ne $null })
  if (Test-Path $addPath) {
    $adds = Get-Content $addPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $sources += @($adds)
  }
  foreach ($item in $sources) {
    if ($seen.ContainsKey($item.path.ToLower())) { continue }
    $seen[$item.path.ToLower()] = $true
    $cat = ($item.path -split '/')[2]
    $sku = if ($item.product -and $item.product.sku) { "$($item.product.sku)" } else { "$($item.h1)" }
    $defImg = Get-DefaultProductImage $item $cat
    $ov = if ($ovMap.ContainsKey($item.path)) { $ovMap[$item.path] } else { $null }
    if ($ov -and $ov.PSObject.Properties['deleted'] -and $ov.deleted) { continue }
    $customImg = if ($ov -and $ov.PSObject.Properties['customImage'] -and $ov.customImage) { "$($ov.customImage)" } else { '' }
    $specs = if ($ov -and $ov.PSObject.Properties['specs'] -and $ov.specs) { @($ov.specs) } else { @($item.product.additionalProperty) }
    $kw = if ($ov -and $ov.PSObject.Properties['keywords'] -and $ov.keywords) { "$($ov.keywords)" } else { "$sku, FUJIHENG, FSH, $cat, OEM China" }

    $list.Add([ordered]@{
      path         = $item.path
      cat          = $cat
      sku          = $sku
      title        = if ($ov -and $ov.title) { "$($ov.title)" } else { "$($item.title)" }
      h1           = if ($ov -and $ov.h1) { "$($ov.h1)" } else { "$($item.h1)" }
      description  = if ($ov -and $ov.description) { "$($ov.description)" } else { "$($item.description)" }
      keywords     = $kw
      defaultImage = $defImg
      customImage  = $customImg
      image        = if ($customImg) { $customImg } else { $defImg }
      specs        = $specs
      hasOverride  = ($null -ne $ov)
    })
  }
  return $list
}

function Send-Json($res, $obj, [int]$status = 200) {
  $res.StatusCode = $status
  $res.ContentType = 'application/json; charset=utf-8'
  $bytes = [System.Text.Encoding]::UTF8.GetBytes((ConvertTo-Json $obj -Depth 8))
  $res.ContentLength64 = $bytes.Length
  $res.OutputStream.Write($bytes, 0, $bytes.Length)
}

function Read-BodyJson($req) {
  $sr = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
  $raw = $sr.ReadToEnd()
  $sr.Dispose()
  return ($raw | ConvertFrom-Json)
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add('http://localhost:8851/')
$listener.Start()
Write-Output 'FUJIHENG Product Admin Studio listening at http://localhost:8851/'

$mime = @{'.html'='text/html; charset=utf-8'; '.css'='text/css; charset=utf-8'; '.js'='application/javascript; charset=utf-8'; '.jpg'='image/jpeg'; '.jpeg'='image/jpeg'; '.png'='image/png'; '.webp'='image/webp'}

while ($listener.IsListening) {
  $ctx = $listener.GetContext()
  $req = $ctx.Request
  $res = $ctx.Response
  $urlPath = $req.Url.AbsolutePath

  try {
    if ($urlPath -eq '/' -or $urlPath -eq '/admin' -or $urlPath -eq '/admin/') {
      $res.ContentType = 'text/html; charset=utf-8'
      $bytes = [System.IO.File]::ReadAllBytes($adminHtml)
      $res.ContentLength64 = $bytes.Length
      $res.OutputStream.Write($bytes, 0, $bytes.Length)
    }
    elseif ($urlPath.StartsWith('/assets/')) {
      $rel = $urlPath.TrimStart('/').Replace('/', '\')
      $file = Join-Path (Join-Path $root 'src') $rel
      if (Test-Path $file -PathType Leaf) {
        $ext = [System.IO.Path]::GetExtension($file).ToLower()
        $res.ContentType = if ($mime.ContainsKey($ext)) { $mime[$ext] } else { 'application/octet-stream' }
        $bytes = [System.IO.File]::ReadAllBytes($file)
        $res.ContentLength64 = $bytes.Length
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
      } else { $res.StatusCode = 404 }
    }
    elseif ($urlPath -eq '/api/products' -and $req.HttpMethod -eq 'GET') {
      Send-Json $res (Get-AllProductsList)
    }
    elseif ($urlPath -eq '/api/upload-image' -and $req.HttpMethod -eq 'POST') {
      $body = Read-BodyJson $req
      $safeSku = ($body.sku -replace '[^a-zA-Z0-9_-]', '-').ToLower()
      $ext = [System.IO.Path]::GetExtension($body.filename).ToLower()
      if ($ext -notin @('.jpg','.jpeg','.png','.webp')) { $ext = '.jpg' }
      $b64 = ($body.dataUrl -split ',', 2)[1]
      $imgBytes = [Convert]::FromBase64String($b64)
      $srcDir = Join-Path $root 'src\assets\images\products'
      $dstDir = Join-Path $root 'dist\assets\images\products'
      New-Item -ItemType Directory -Force -Path $srcDir, $dstDir | Out-Null
      $fname = "$safeSku$ext"
      [System.IO.File]::WriteAllBytes((Join-Path $srcDir $fname), $imgBytes)
      [System.IO.File]::WriteAllBytes((Join-Path $dstDir $fname), $imgBytes)
      Send-Json $res @{ ok = $true; imageUrl = "/assets/images/products/$fname" }
    }
    elseif ($urlPath -eq '/api/product/save' -and $req.HttpMethod -eq 'POST') {
      $body = Read-BodyJson $req
      $ovMap = Load-Overrides
      $ovMap[$body.path] = [ordered]@{
        title       = $body.title
        h1          = $body.h1
        description = $body.description
        keywords    = $body.keywords
        customImage = $body.customImage
        specs       = @($body.specs)
      }
      Save-Overrides $ovMap
      if ($body.rebuild) {
        & powershell -ExecutionPolicy Bypass -File $buildPs1 | Out-Null
      }
      Send-Json $res @{ ok = $true; rebuilt = [bool]$body.rebuild }
    }
    elseif ($urlPath -eq '/api/product/create' -and $req.HttpMethod -eq 'POST') {
      $body = Read-BodyJson $req
      $slug = ($body.sku -replace '[^a-zA-Z0-9_-]', '-').ToLower()
      $newPath = "/products/$($body.cat)/$slug"
      $adds = if (Test-Path $addPath) { [System.Collections.Generic.List[object]]@((Get-Content $addPath -Raw -Encoding UTF8 | ConvertFrom-Json)) } else { [System.Collections.Generic.List[object]]::new() }
      $newObj = [ordered]@{
        ok          = $true
        path        = $newPath
        title       = $body.title
        h1          = $body.sku
        description = $body.description
        product     = [ordered]@{
          sku                = $body.sku
          category           = $body.cat
          additionalProperty = @(
            [ordered]@{ '@type' = 'PropertyValue'; name = 'Model'; value = $body.sku },
            [ordered]@{ '@type' = 'PropertyValue'; name = 'OEM Support'; value = 'Color, Logo, Carton & Manual' }
          )
        }
      }
      $adds.Add($newObj)
      [System.IO.File]::WriteAllText($addPath, (ConvertTo-Json $adds -Depth 8), [System.Text.UTF8Encoding]::new($false))
      if ($body.keywords) {
        $ovMap = Load-Overrides
        $ovMap[$newPath] = [ordered]@{
          title = $body.title; h1 = $body.sku; description = $body.description;
          keywords = $body.keywords; customImage = ''; specs = $newObj.product.additionalProperty
        }
        Save-Overrides $ovMap
      }
      Send-Json $res @{ ok = $true; path = $newPath }
    }
    elseif ($urlPath -eq '/api/product/delete' -and $req.HttpMethod -eq 'POST') {
      $body = Read-BodyJson $req
      $ovMap = Load-Overrides
      $ovMap[$body.path] = [ordered]@{ deleted = $true }
      Save-Overrides $ovMap
      if (Test-Path $addPath) {
        $adds = @(Get-Content $addPath -Raw -Encoding UTF8 | ConvertFrom-Json)
        $kept = @($adds | Where-Object { $_.path -ne $body.path })
        if ($kept.Count -ne $adds.Count) {
          [System.IO.File]::WriteAllText($addPath, (ConvertTo-Json $kept -Depth 8), [System.Text.UTF8Encoding]::new($false))
        }
      }
      if ($body.rebuild) {
        & powershell -ExecutionPolicy Bypass -File $buildPs1 | Out-Null
      }
      Send-Json $res @{ ok = $true }
    }
    elseif ($urlPath -eq '/api/rebuild' -and $req.HttpMethod -eq 'POST') {
      & powershell -ExecutionPolicy Bypass -File $buildPs1 | Out-Null
      Send-Json $res @{ ok = $true }
    }
    else {
      $res.StatusCode = 404
    }
  } catch {
    Send-Json $res @{ ok = $false; error = $_.Exception.Message } 500
  } finally {
    $res.Close()
  }
}
