<#
.SYNOPSIS
  FUJIHENG Production Multi-Language Static Site Generator (EN / ES / PT)
  Zero external dependencies. Compiles all 71 real products, 10 categories,
  7 guides, 4 applications + core pages into Cloudflare Pages-ready `dist/`.
#>
param([switch]$HomeOnly)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$dist = Join-Path $root 'dist'
$cfg  = Get-Content (Join-Path $root 'src\data\site-config.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$raw  = Get-Content (Join-Path $root 'src\data\old-site-raw.json') -Raw -Encoding UTF8 | ConvertFrom-Json

# Clean & prepare dist/ (skip full wipe in -HomeOnly mode for instant homepage iteration)
if (-not $HomeOnly -and (Test-Path $dist)) { Remove-Item $dist -Recurse -Force }
New-Item -ItemType Directory -Force -Path (Join-Path $dist 'assets\images') | Out-Null
Copy-Item (Join-Path $root 'src\assets\styles.css') (Join-Path $dist 'assets\styles.css') -Force
Copy-Item (Join-Path $root 'src\assets\app.js')     (Join-Path $dist 'assets\app.js') -Force
Copy-Item (Join-Path $root 'src\assets\images\*')   (Join-Path $dist 'assets\images\') -Recurse -Force
$pdfSrc = Join-Path $root 'src\assets\Fujiheng-2026-Catalog.pdf'
if (Test-Path $pdfSrc) { Copy-Item $pdfSrc (Join-Path $dist 'assets\Fujiheng-2026-Catalog.pdf') -Force }
foreach ($ico in @('favicon.ico', 'favicon.png')) {
  $icoSrc = Join-Path $root "src\assets\$ico"
  if (Test-Path $icoSrc) { Copy-Item $icoSrc (Join-Path $dist $ico) -Force }
}

# Helpers
function HtmlEsc([string]$s) {
  if ([string]::IsNullOrEmpty($s)) { return '' }
  $cA = [char]0x00C3
  $cM = [char]0x00D7
  $cD = [char]0x2014
  $clean = $s.Replace("$cA$cM", ([char]0x00D7).ToString()).Replace("$cA$cD", ([char]0x00D7).ToString()) -replace 'â€[^\s\w]|â–|â€”', '–' -replace 'Ã—', '×' -replace 'Â°', '°' -replace 'Â', ''
  return [System.Net.WebUtility]::HtmlEncode($clean)
}

function Write-DistFile([string]$relPath, [string]$content) {
  $full = Join-Path $dist ($relPath.TrimStart('/').Replace('/', '\'))
  $dir = Split-Path -Parent $full
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
  [System.IO.File]::WriteAllText($full, $content, [System.Text.UTF8Encoding]::new($false))
}

function Get-CategoryImage([string]$catSlug) {
  switch ($catSlug) {
    'engines'                { return '/assets/images/prod-engine.jpg' }
    'generators'             { return '/assets/images/prod-generator.jpg' }
    'water-pumps'            { return '/assets/images/prod-pump.jpg' }
    'construction-machinery' { return '/assets/images/prod-construction.jpg' }
    'garden-machinery'       { return '/assets/images/prod-garden.jpg' }
    'agricultural-machinery' { return '/assets/images/prod-agriculture.jpg' }
    default                  { return '/assets/images/prod-generator.jpg' }
  }
}

function Get-ProductImage($prod, [string]$catSlug) {
  if ($prod.PSObject.Properties['customImage'] -and $prod.customImage) { return "$($prod.customImage)" }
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
    default { return (Get-CategoryImage $catSlug) }
  }
}

# Language Dictionaries (EN / ES / PT)
$LANGS = @(
  @{
    code = 'en'; prefix = ''; label = 'EN';
    nav = @{
      home='Home'; products='Products'; custom='Customization'; mfg='Manufacturing & Quality';
      apps='Applications'; about='About'; contact='Contact';
      eng='Engines'; engGas='Gasoline engines'; engDiesel='Diesel engines';
      gen='Generators'; genGas='Gasoline generators'; genDiesel='Diesel generators';
      pump='Water Pumps'; con='Construction Machinery'; gar='Garden Machinery'; agr='Agricultural Machinery';
      aboutCo='About Fujiheng'; cert='Certifications & quality'; guides='Buying Guides'; news='Industry News'; quote='Request Quote'
    };
    hero = @{
      s1K='CONSTRUCTION SERIES · RM80'; s1T='TAMPING RAMMER RM80'; s1D='1,000 kg Impact Force. Engineered for Trench & Road Compaction.';
      s2K='INDUSTRIAL DIESEL GENERATORS'; s2T='FUJIHENG POWER SETS'; s2D='Direct-Factory 1.8 to 1,000 kW · 60Hz Americas & 50Hz Europe Output.';
      s3K='HIGH-PRESSURE WATER PUMP'; s3T='DIESEL PUMP WP30I'; s3D='Up to 105m Lift Head. Cast-Iron Volute & Electric Start Reliability.';
      s4K='AGRICULTURAL MACHINERY'; s4T='POWER TILLER WG6.5'; s4D='10 HP Gear-Driven Diesel Cultivator Built for Heavy Farmland.';
      t1='Tamping Rammer'; t2='Silent Generator'; t3='Water Pump'; t4='Power Tiller';
      learn='Learn More'; quote='Request Quote';
    };
    ui = @{
      allProducts='All Products'; specs='View Full Specs ›'; addQuote='+ Add to Quote'; reqQuote='Request Quote ›';
      techSpecs='Technical Specifications'; loading='Container Loading & OEM Delivery';
      backCatalog='All Products'; searchPh='Search model, HP, kW, GX160, 186FA...';
      quoteTitle='Quotation List'; submitRfq='Submit Factory RFQ'; waChat='Or chat directly on WhatsApp ›';
      modelsHeading='Flagship Export Models'; modelsSub='Standardized specifications ready for mixed-SKU 20GP & 40HQ containers.';
      indHeading='Explore Fujiheng in Every Industry'; indSub='Factory-configured for distributors, rental fleets, and OEM builders across Latin America, North America, and Europe.';
      selHeading='Precision OEM Selector'; selSub='Verify Honda/Yanmar/Robin engine compatibility or calculate generator surge capacity for 60Hz Americas and 50Hz European grids.';
      builtHeading='Built in Yancheng. Proven Worldwide.'; builtSub='Direct factory control from incoming component metrology to 100% full-load verification.';
      homeTitle='China OEM Engines, Generators & Power Machinery | FUJIHENG';
      homeDesc="ISO 9001 & SGS verified Chinese factory (est. 2011) of {MODEL_COUNT} models: Honda GX/Yanmar-class engines, 60Hz/50Hz generators, water pumps, compactors and tillers.";
      ctaSub='Yancheng Fujiheng export engineers reply within 24 hours · English · Español · Português';
      tiles=@(
        @{ k='MODELS · GASOLINE & DIESEL'; t='Engines Series'; d='Honda GX, Robin EY20, Yanmar 173F–1105F & V-Twin engines.' },
        @{ k='MODELS · 60Hz & 50Hz'; t='Generator & Welder Sets'; d='Tri-fuel inverter, AVR open-frame, silent diesel & 200A welders.' },
        @{ k='MODELS · UP TO 105M HEAD'; t='Water Pumps'; d='2"–6" gasoline, diesel & 105m cast-iron high-pressure pumps.' },
        @{ k='MODELS · JOBSITE & RENTAL'; t='Construction Machinery'; d='Plate compactors, RM80 rammers, power trowels & road cutters.' },
        @{ k='MODELS · GASOLINE & DIESEL'; t='Agricultural Tillers'; d='5–13 HP gear & chain-driven rotary cultivators (100–135cm).' },
        @{ k='MODELS · UP TO 248 BAR'; t='Garden & Power Sprayers'; d='2200–3600 PSI petrol/diesel pressure washers & orchard sprayers.' }
      );
      indTabs=@('Standby Power','Irrigation & Water','Construction','OEM & Private Label');
      indInitK='AMERICAS 60Hz · EUROPE 50Hz'; indInitT='Commercial & Residential Standby Power';
      indInitD='Factory-configured 110/220V 60Hz (Americas) and 230/400V 50Hz (Europe) silent diesel and inverter generator sets with ATS readiness and 100% load-bank certification.';
      svc=@(
        @{ t='Direct OEM Factory'; d='Est. 2011 in Yancheng, Jiangsu' },
        @{ t='24-Hour Engineering Quote'; d='FOB pricing, CAD drawings & MOQ' },
        @{ t='CE · ISO · SGS Verified'; d='Export-ready compliance packs' },
        @{ t='5-Year Spare Parts'; d='Guaranteed after-sales continuity' }
      );
      ft=@{ fam='Product Families'; eng='Engineering'; co='Company'; contact='Export Contact'; cat='2026 PDF Catalog'; catDesc='Receive our full 1.8–1,000 kW catalog and container loading sheets.'; emailPh='Business email'; send='Send'; highPow='High-Power 20–1,000 kW'; standby='Standby Power Solutions' };
      dr=@{ name='Your Name *'; company='Company / Distributor *'; email='Business Email *'; msg='Quantity (e.g. 1×20GP), voltage/frequency, or OEM branding notes...' };
      newsSec=@{ kicker='NEWS & INSIGHTS'; title='Latest News & Export Briefings'; all='View All News' };
      supSec=@{
        kicker='SUPPORT & DOWNLOADS'; title='Engineering Resources & After-Sales';
        c1T='2026 PDF Catalog'; c1S='Full {MODEL_COUNT}-Model Technical Catalog (13.8 MB · Instant Download)'; c1B='Download PDF';
        c2T='CAD & PTO Drawings'; c2S='Engine mounting footprints & crankshaft drawings in 24h'; c2B='Request Drawing';
        c3T='OEM & Container Loading'; c3S='Private-label branding & mixed 20GP / 40HQ container plans'; c3B='Explore OEM';
        c4T='5-Year Spare Parts & QC'; c4S='ISO 9001, CE, SGS & 100% dynamic load-bank testing'; c4B='View Quality'
      }
    }
  },
  @{
    code = 'es'; prefix = '/es'; label = 'ES';
    nav = @{
      home='Inicio'; products='Productos'; custom='Personalización'; mfg='Fabricación y calidad';
      apps='Aplicaciones'; about='Sobre Fujiheng'; contact='Contacto';
      eng='Motores'; engGas='Motores a gasolina'; engDiesel='Motores diésel';
      gen='Generadores'; genGas='Generadores a gasolina'; genDiesel='Generadores diésel';
      pump='Bombas de agua'; con='Maquinaria de construcción'; gar='Maquinaria de jardín'; agr='Maquinaria agrícola';
      aboutCo='Sobre Fujiheng'; cert='Certificaciones y calidad'; guides='Guías Técnicas'; news='Noticias'; quote='Cotizar'
    };
    hero = @{
      s1K='SERIE CONSTRUCCIÓN · RM80'; s1T='APISONADORA RM80'; s1D='1,000 kg de Fuerza de Impacto para Compactación de Zanjas y Carreteras.';
      s2K='GENERADORES DIÉSEL INDUSTRIALES'; s2T='FUJIHENG POWER SETS'; s2D='Directo de Fábrica 1.8 a 1,000 kW · 60Hz Latinoamérica y 50Hz Europa.';
      s3K='MOTOBOMBA DE ALTA PRESIÓN'; s3T='MOTOBOMBA DIÉSEL WP30I'; s3D='Hasta 105m de Altura. Cuerpo de Hierro Fundido y Arranque Eléctrico.';
      s4K='MAQUINARIA AGRÍCOLA'; s4T='MOTOCULTOR WG6.5'; s4D='Transmisión por Engranajes 10 HP Diésel para Terrenos Exigentes.';
      t1='Apisonadora'; t2='Generador'; t3='Motobomba'; t4='Motocultor';
      learn='Ver Más'; quote='Solicitar Cotización';
    };
    ui = @{
      allProducts='Todos los Productos'; specs='Ver Especificaciones ›'; addQuote='+ Cotizar'; reqQuote='Solicitar Cotización ›';
      techSpecs='Especificaciones Técnicas'; loading='Carga en Contenedor y Entrega OEM';
      backCatalog='Todos los Productos'; searchPh='Buscar modelo, HP, kW, GX160, 186FA...';
      quoteTitle='Lista de Cotización'; submitRfq='Enviar Solicitud de Fábrica'; waChat='O chatea por WhatsApp ›';
      modelsHeading='Modelos Insignia de Exportación'; modelsSub='Especificaciones estandarizadas listas para contenedores mixtos 20GP y 40HQ.';
      indHeading='Fujiheng en Cada Industria'; indSub='Configurados de fábrica para distribuidores y fabricantes OEM en Latinoamérica y Europa.';
      selHeading='Selector OEM de Precisión'; selSub='Verifica compatibilidad GX160/186FA/EY20 o calcula la potencia kW para redes 60Hz y 50Hz.';
      builtHeading='Fabricado en Yancheng. Probado en el Mundo.'; builtSub='Control directo de fábrica desde metrología de componentes hasta pruebas al 100% de carga.';
      homeTitle='Fábrica OEM de Motores, Generadores y Maquinaria | FUJIHENG';
      homeDesc="Fabricante chino ISO 9001 y SGS (desde 2011) con {MODEL_COUNT} modelos: motores tipo Honda GX/Yanmar, generadores 60Hz/50Hz, motobombas, compactadoras y motocultores.";
      ctaSub='Ingenieros de exportación de Yancheng Fujiheng responden en 24 horas · Español · English · Português';
      tiles=@(
        @{ k='MODELOS · GASOLINA Y DIÉSEL'; t='Serie de Motores'; d='Motores tipo Honda GX, Robin EY20, Yanmar 173F–1105F y V-Twin.' },
        @{ k='MODELOS · 60Hz Y 50Hz'; t='Generadores y Motosoldadoras'; d='Inverter tri-combustible, AVR marco abierto, diésel silenciosos y 200A.' },
        @{ k='MODELOS · HASTA 105M ALTURA'; t='Motobombas de Agua'; d='Motobombas 2"–6" gasolina, diésel y hierro fundido de alta presión 105m.' },
        @{ k='MODELOS · OBRA Y ALQUILER'; t='Maquinaria de Construcción'; d='Planchas compactadoras, apisonadoras RM80, allanadoras y cortadoras.' },
        @{ k='MODELOS · GASOLINA Y DIÉSEL'; t='Motocultores Agrícolas'; d='Motocultores de 5–13 HP por engranajes y cadena (100–135 cm).' },
        @{ k='MODELOS · HASTA 248 BAR'; t='Hidrolavadoras y Fumigadoras'; d='Hidrolavadoras 2200–3600 PSI gasolina/diésel y pulverizadoras agrícolas.' }
      );
      indTabs=@('Energía de Respaldo','Riego y Agua','Construcción','OEM y Marca Privada');
      indInitK='AMÉRICAS 60Hz · EUROPA 50Hz'; indInitT='Energía de Respaldo Comercial y Residencial';
      indInitD='Generadores diésel silenciosos e inverter configurados de fábrica en 110/220V 60Hz (Latinoamérica) y 230/400V 50Hz (Europa), listos para ATS y probados al 100% de carga.';
      svc=@(
        @{ t='Fábrica OEM Directa'; d='Fundada en 2011 en Yancheng, China' },
        @{ t='Cotización en 24 Horas'; d='Precios FOB, planos CAD y MOQ' },
        @{ t='Certificación CE · ISO · SGS'; d='Documentación completa de exportación' },
        @{ t='Repuestos por 5 Años'; d='Garantía continua de postventa' }
      );
      ft=@{ fam='Familias de Productos'; eng='Ingeniería'; co='Empresa'; contact='Contacto Exportación'; cat='Catálogo PDF 2026'; catDesc='Recibe nuestro catálogo completo de 1.8–1,000 kW y tablas de contenedores.'; emailPh='Correo corporativo'; send='Enviar'; highPow='Alta Potencia 20–1,000 kW'; standby='Soluciones de Respaldo' };
      dr=@{ name='Su Nombre *'; company='Empresa / Distribuidor *'; email='Correo Corporativo *'; msg='Cantidad (ej. 1×20GP), voltaje/frecuencia o notas de marca OEM...' };
      newsSec=@{ kicker='NOTICIAS Y ANÁLISIS'; title='Últimas Noticias e Informes de Exportación'; all='Ver Todas las Noticias' };
      supSec=@{
        kicker='SOPORTE Y DESCARGAS'; title='Recursos de Ingeniería y Postventa';
        c1T='Catálogo PDF 2026'; c1S='Catálogo técnico completo de {MODEL_COUNT} modelos (13.8 MB · Descarga directa)'; c1B='Descargar PDF';
        c2T='Planos CAD y Ejes PTO'; c2S='Dimensiones de montaje y ejes de cigüeñal en 24 horas'; c2B='Solicitar Plano';
        c3T='OEM y Contenedores'; c3S='Marca privada y consolidación mixta 20GP / 40HQ'; c3B='Ver OEM';
        c4T='Repuestos 5 Años y QC'; c4S='ISO 9001, CE, SGS y pruebas al 100% de carga'; c4B='Ver Calidad'
      }
    }
  },
  @{
    code = 'pt'; prefix = '/pt'; label = 'PT';
    nav = @{
      home='Início'; products='Produtos'; custom='Personalização'; mfg='Fabricação e qualidade';
      apps='Aplicações'; about='Sobre a Fujiheng'; contact='Contato';
      eng='Motores'; engGas='Motores a gasolina'; engDiesel='Motores diesel';
      gen='Geradores'; genGas='Geradores a gasolina'; genDiesel='Geradores diesel';
      pump="Bombas d'água"; con='Máquinas para construção'; gar='Máquinas para jardinagem'; agr='Máquinas agrícolas';
      aboutCo='Sobre a Fujiheng'; cert='Certificações e qualidade'; guides='Guias Técnicos'; news='Notícias'; quote='Orçamento'
    };
    hero = @{
      s1K='SÉRIE CONSTRUÇÃO · RM80'; s1T='COMPACTADOR RM80'; s1D='1.000 kg de Força de Impacto para Obras Viárias e Valas.';
      s2K='GERADORES DIESEL INDUSTRIAIS'; s2T='FUJIHENG POWER SETS'; s2D='Direto da Fábrica 1,8 a 1.000 kW · 60Hz Américas e 50Hz Europa.';
      s3K='MOTOBOMBA ALTA PRESSÃO'; s3T='MOTOBOMBA DIESEL WP30I'; s3D='Até 105m de Altura Manométrica. Corpo em Ferro Fundido e Partida Elétrica.';
      s4K='MÁQUINAS AGRÍCOLAS'; s4T='MOTOCULTIVADOR WG6.5'; s4D='Tração por Engrenagens 10 HP Diesel para Solo Pesado.';
      t1='Compactador'; t2='Gerador'; t3='Motobomba'; t4='Motocultivador';
      learn='Saiba Mais'; quote='Pedir Orçamento';
    };
    ui = @{
      allProducts='Todos os Produtos'; specs='Ver Especificações ›'; addQuote='+ Orçamento'; reqQuote='Pedir Orçamento ›';
      techSpecs='Especificações Técnicas'; loading='Carregamento em Contêiner e Entrega OEM';
      backCatalog='Todos os Produtos'; searchPh='Buscar modelo, HP, kW, GX160, 186FA...';
      quoteTitle='Lista de Orçamento'; submitRfq='Enviar Solicitação de Fábrica'; waChat='Ou fale no WhatsApp ›';
      modelsHeading='Modelos de Exportação em Destaque'; modelsSub='Especificações padronizadas prontas para contêineres mistos 20GP e 40HQ.';
      indHeading='Fujiheng em Cada Setor'; indSub='Configurados de fábrica para distribuidores e montadoras OEM na América Latina e Europa.';
      selHeading='Seletor OEM de Precisão'; selSub='Verifique compatibilidade GX160/186FA/EY20 ou dimensione grupos geradores 60Hz e 50Hz.';
      builtHeading='Fabricado em Yancheng. Comprovado no Mundo.'; builtSub='Controle direto de fábrica com teste de carga 100% antes do embarque.';
      homeTitle='Fábrica OEM de Motores, Geradores e Máquinas | FUJIHENG';
      homeDesc="Fabricante chinês ISO 9001 e SGS (desde 2011) com {MODEL_COUNT} modelos: motores GX/Yanmar, geradores 60/50Hz, motobombas, compactadores e cultivadores.";
      ctaSub='Engenheiros de exportação da Yancheng Fujiheng respondem em 24 horas · Português · Español · English';
      tiles=@(
        @{ k='MODELOS · GASOLINA E DIESEL'; t='Série de Motores'; d='Motores classe Honda GX, Robin EY20, Yanmar 173F–1105F e V-Twin.' },
        @{ k='MODELOS · 60Hz E 50Hz'; t='Geradores e Motosoldas'; d='Inverter tri-combustível, AVR aberto, diesel silenciosos e solda 200A.' },
        @{ k='MODELOS · ATÉ 105M ALTURA'; t="Motobombas d'Água"; d='Motobombas 2"–6" gasolina, diesel e ferro fundido alta pressão 105m.' },
        @{ k='MODELOS · OBRA E LOCAÇÃO'; t='Máquinas para Construção'; d='Placas vibratórias, compactadores RM80, acabadoras e cortadoras de piso.' },
        @{ k='MODELOS · GASOLINA E DIESEL'; t='Motocultivadores Agrícolas'; d='Motocultivadores 5–13 HP por engrenagens e corrente (100–135 cm).' },
        @{ k='MODELOS · ATÉ 248 BAR'; t='Lavadoras e Pulverizadores'; d='Lavadoras de alta pressão 2200–3600 PSI gasolina/diesel e pulverizadores.' }
      );
      indTabs=@('Energia Standby','Irrigação e Água','Construção Civil','OEM e Marca Própria');
      indInitK='AMÉRICAS 60Hz · EUROPA 50Hz'; indInitT='Energia Standby Comercial e Residencial';
      indInitD='Grupos geradores diesel silenciosos e inverter configurados de fábrica em 110/220V 60Hz (Brasil/Américas) e 230/400V 50Hz (Europa), prontos para QTA/ATS e testados em 100% de carga.';
      svc=@(
        @{ t='Fábrica OEM Direta'; d='Fundada em 2011 em Yancheng, China' },
        @{ t='Orçamento em 24 Horas'; d='Preços FOB, desenhos CAD e MOQ' },
        @{ t='Certificado CE · ISO · SGS'; d='Documentação completa de exportação' },
        @{ t='Peças por 5 Anos'; d='Suporte garantido de pós-venda' }
      );
      ft=@{ fam='Linhas de Produtos'; eng='Engenharia'; co='Empresa'; contact='Contato Exportação'; cat='Catálogo PDF 2026'; catDesc='Receba nosso catálogo completo de 1,8–1.000 kW e tabelas de contêineres.'; emailPh='E-mail corporativo'; send='Enviar'; highPow='Alta Potência 20–1.000 kW'; standby='Soluções de Energia Standby' };
      dr=@{ name='Seu Nome *'; company='Empresa / Distribuidor *'; email='E-mail Corporativo *'; msg='Quantidade (ex. 1×20GP), tensão/frequência ou requisitos OEM...' };
      newsSec=@{ kicker='NOTÍCIAS E MERCADO'; title='Últimas Notícias e Guias de Exportação'; all='Ver Todas as Notícias' };
      supSec=@{
        kicker='SUPORTE E DOWNLOADS'; title='Recursos de Engenharia e Pós-Venda';
        c1T='Catálogo PDF 2026'; c1S='Catálogo técnico completo com {MODEL_COUNT} modelos (13.8 MB · Download imediato)'; c1B='Baixar PDF';
        c2T='Desenhos CAD e Eixos PTO'; c2S='Medidas de montagem e eixos de virabrequim em 24 horas'; c2B='Pedir Desenho';
        c3T='OEM e Contêineres'; c3S='Marca própria e consolidação mista 20GP / 40HQ'; c3B='Ver OEM';
        c4T='Peças 5 Anos e QC'; c4S='ISO 9001, CE, SGS e teste de carga 100%'; c4B='Ver Qualidade'
      }
    }
  }
)

# Parse extracted data cleanly + merge 39-page official PDF catalog additions
$products   = [System.Collections.Generic.List[object]]::new()
$seenPaths  = @{}
foreach ($item in ($raw | Where-Object { $_.ok -and $_.product -ne $null })) {
  $products.Add($item)
  $seenPaths[$item.path.ToLower()] = $true
}
$addPath = Join-Path $root 'src\data\catalog-additions.json'
if (Test-Path $addPath) {
  $additions = Get-Content $addPath -Raw -Encoding UTF8 | ConvertFrom-Json
  foreach ($a in $additions) {
    if (-not $seenPaths.ContainsKey($a.path.ToLower())) {
      $products.Add($a)
      $seenPaths[$a.path.ToLower()] = $true
    }
  }
}
# Apply admin overrides from product-overrides.json (customImage, SEO title/desc/keywords, specs, deleted)
$ovPath = Join-Path $root 'src\data\product-overrides.json'
if (Test-Path $ovPath) {
  $ovObj = Get-Content $ovPath -Raw -Encoding UTF8 | ConvertFrom-Json
  if ($ovObj) {
    $filteredProducts = [System.Collections.Generic.List[object]]::new()
    foreach ($pItem in $products) {
      $ovProp = $ovObj.PSObject.Properties[$pItem.path]
      if ($ovProp -and $ovProp.Value) {
        $ov = $ovProp.Value
        if ($ov.PSObject.Properties['deleted'] -and $ov.deleted) { continue }
        if ($ov.PSObject.Properties['title'] -and $ov.title)             { $pItem.title = "$($ov.title)" }
        if ($ov.PSObject.Properties['h1'] -and $ov.h1)                   { $pItem.h1 = "$($ov.h1)" }
        if ($ov.PSObject.Properties['description'] -and $ov.description) { $pItem.description = "$($ov.description)" }
        if ($ov.PSObject.Properties['keywords'] -and $ov.keywords)       { $pItem | Add-Member -NotePropertyName 'keywords' -NotePropertyValue "$($ov.keywords)" -Force }
        if ($ov.PSObject.Properties['customImage'] -and $ov.customImage) { $pItem | Add-Member -NotePropertyName 'customImage' -NotePropertyValue "$($ov.customImage)" -Force }
        if ($ov.PSObject.Properties['specs'] -and $ov.specs)             { $pItem.product.additionalProperty = @($ov.specs) }
      }
      $filteredProducts.Add($pItem)
    }
    $products = $filteredProducts
  }
}
$categories = @($raw | Where-Object { $_.ok -and $_.path -match '^/products/' -and $_.product -eq $null })
$guides     = @($raw | Where-Object { $_.ok -and $_.path -match '^/guides/' })
$apps       = @($raw | Where-Object { $_.ok -and $_.path -match '^/applications/' })
$newsPath   = Join-Path $root 'src\data\news.json'
$newsList   = if (Test-Path $newsPath) { @(Get-Content $newsPath -Raw -Encoding UTF8 | ConvertFrom-Json) } else { @() }

$cntEng  = @($products | Where-Object { ($_.path -split '/')[2] -eq 'engines' }).Count
$cntGen  = @($products | Where-Object { ($_.path -split '/')[2] -eq 'generators' }).Count
$cntPump = @($products | Where-Object { ($_.path -split '/')[2] -eq 'water-pumps' }).Count
$cntCon  = @($products | Where-Object { ($_.path -split '/')[2] -eq 'construction-machinery' }).Count
$cntAgr  = @($products | Where-Object { ($_.path -split '/')[2] -eq 'agricultural-machinery' }).Count
$cntGar  = @($products | Where-Object { ($_.path -split '/')[2] -eq 'garden-machinery' }).Count

# Sync dynamic total model count across all tri-lingual UI strings (homeDesc, PDF catalog card)
foreach ($langObj in $LANGS) {
  $langObj.ui.homeDesc = $langObj.ui.homeDesc -replace '\{MODEL_COUNT\}', "$($products.Count)"
  $langObj.ui.supSec.c1S = $langObj.ui.supSec.c1S -replace '\{MODEL_COUNT\}', "$($products.Count)"
}

# Generate compact global search index JSON for header quick-search
$searchIdx = @($products | ForEach-Object {
  $catSlug = ($_.path -split '/')[2]
  $sku = if ($_.product.sku) { $_.product.sku } else { $_.h1 }
  $specShort = ($_.product.additionalProperty | Select-Object -First 3 | ForEach-Object { "$($_.value)" }) -join ' · '
  [ordered]@{
    sku  = $sku
    t    = $_.h1
    cat  = $catSlug
    path = ($_.path.TrimEnd('/') + '/')
    img  = (Get-ProductImage $_ $catSlug)
    spec = $specShort
    kw   = "$sku $($_.title) $($_.keywords) $specShort"
  }
})
$searchJson = $searchIdx | ConvertTo-Json -Depth 4 -Compress
[System.IO.File]::WriteAllText((Join-Path $dist 'assets\search-index.json'), $searchJson, (New-Object System.Text.UTF8Encoding($false)))

# Org JSON-LD (GEO-enhanced: foundingDate, slogan, areaServed, knowsAbout, multilingual contactPoint)
$orgSchema = @"
{
  "@context": "https://schema.org",
  "@graph": [
    {
      "@type": "Organization",
      "@id": "$($cfg.domain)/#organization",
      "name": "$($cfg.legalName)",
      "alternateName": ["FUJIHENG", "FSH", "盐城富士恒动力机械有限公司"],
      "slogan": "$($cfg.slogan)",
      "foundingDate": "2011",
      "url": "$($cfg.domain)/",
      "logo": "$($cfg.domain)/assets/images/fsh-logo.jpg",
      "email": "$($cfg.email)",
      "telephone": "$($cfg.phoneE164)",
      "description": "ISO 9001 and SGS verified Chinese OEM manufacturer and exporter of $($products.Count) models across air-cooled and water-cooled engines (5.0-36 HP), gasoline and diesel generator sets (1.2-1,000 kW), water pumps (up to 105m head), construction machinery, agricultural power tillers, and commercial pressure washers for Latin America, North America, and Europe.",
      "areaServed": ["Latin America", "North America", "Europe", "Global"],
      "knowsAbout": [
        "Air-Cooled OHV Gasoline Engines (GX160, GX200, GX390, EY20 Class)",
        "Air-Cooled & Water-Cooled Diesel Engines (173F, 178F, 186FA, 192F, ZS Series)",
        "60Hz Americas and 50Hz Europe Silent Diesel Generator Sets (1.2–1,000 kW)",
        "Engine-Driven Agricultural & High-Pressure Cast-Iron Water Pumps",
        "Tamping Rammers, Vibratory Plate Compactors, Concrete Cutters & Power Trowels",
        "Gear-Driven Gasoline & Diesel Agricultural Power Tillers",
        "Commercial Petrol High-Pressure Washers & Power Sprayers"
      ],
      "address": {
        "@type": "PostalAddress",
        "streetAddress": "$($cfg.address.street)",
        "addressLocality": "$($cfg.address.city)",
        "addressRegion": "$($cfg.address.region)",
        "addressCountry": "$($cfg.address.country)"
      },
      "contactPoint": {
        "@type": "ContactPoint",
        "telephone": "$($cfg.phoneE164)",
        "email": "$($cfg.email)",
        "contactType": "sales",
        "availableLanguage": ["English", "Spanish", "Portuguese", "Chinese"]
      },
      "sameAs": [
        "$($cfg.social.linkedin)",
        "$($cfg.social.youtube)",
        "$($cfg.social.facebook)",
        "$($cfg.social.instagram)"
      ]
    },
    {
      "@type": "WebSite",
      "@id": "$($cfg.domain)/#website",
      "url": "$($cfg.domain)/",
      "name": "FUJIHENG Power Machinery",
      "publisher": { "@id": "$($cfg.domain)/#organization" }
    }
  ]
}
"@

# Fixed Regional GA4 Consent Mode v2 (EEA/UK/CH denied by default; Americas/LatAm/RoW granted!)
$analyticsHead = @"
  <script>
    (function () {
      var id = '$($cfg.analytics.ga4Id)';
      window.dataLayer = window.dataLayer || [];
      window.gtag = function () { window.dataLayer.push(arguments); };
      gtag('consent', 'default', {
        ad_storage: 'denied',
        ad_user_data: 'denied',
        ad_personalization: 'denied',
        analytics_storage: 'denied',
        region: ['AT','BE','BG','HR','CY','CZ','DK','EE','FI','FR','DE','GR','HU','IE','IT','LV','LT','LU','MT','NL','PL','PT','RO','SK','SI','ES','SE','IS','LI','NO','GB','CH']
      });
      gtag('consent', 'default', {
        ad_storage: 'denied',
        ad_user_data: 'denied',
        ad_personalization: 'denied',
        analytics_storage: 'granted'
      });
      var s = document.createElement('script');
      s.async = true;
      s.src = 'https://www.googletagmanager.com/gtag/js?id=' + id;
      document.head.appendChild(s);
      gtag('js', new Date());
      gtag('config', id);
    })();
  </script>
"@

$sitemapEntries = New-Object System.Collections.Generic.List[string]

$buildDate = (Get-Date -Format 'yyyy-MM-dd')

function Norm-Path([string]$path) {
  if ([string]::IsNullOrEmpty($path) -or $path -eq '/') { return '/' }
  $clean = $path.Trim()
  if (-not $clean.StartsWith('/')) { $clean = '/' + $clean }
  if ($clean -match '#') { return $clean }
  if (-not $clean.EndsWith('/')) { $clean = $clean + '/' }
  return $clean
}

function Localize-Text([string]$s, [string]$lang) {
  if ([string]::IsNullOrEmpty($s) -or $lang -eq 'en') { return $s }
  $out = $s -replace '\|\s*Fujiheng\b', '| FUJIHENG'
  if ($lang -eq 'es') {
    $pairs = @(
      @('Diesel Welder Generator', 'Motosoldadora Diésel'),
      @('Welder Generator', 'Motosoldadora'),
      @('Silent Diesel Generator', 'Generador Diésel Silencioso'),
      @('Tri-Fuel Inverter Generator', 'Generador Inverter Tri-Combustible'),
      @('Inverter Generator', 'Generador Inverter'),
      @('Diesel Generator Set Manufacturer', 'Fabricante de Generadores Diésel'),
      @('Gasoline Generator Set Manufacturer', 'Fabricante de Generadores a Gasolina'),
      @('Generator Set Manufacturer', 'Fabricante de Generadores'),
      @('Diesel Generator', 'Generador Diésel'),
      @('Gasoline Generator', 'Generador a Gasolina'),
      @('Generator Sets', 'Grupos Electrógenos'),
      @('Generator', 'Generador'),
      @('Diesel Engine Manufacturer', 'Fabricante de Motores Diésel'),
      @('Gasoline Engine Manufacturer', 'Fabricante de Motores a Gasolina'),
      @('Engine Manufacturer', 'Fabricante de Motores'),
      @('Air-Cooled Diesel Engine', 'Motor Diésel Enfriado por Aire'),
      @('Diesel Engine', 'Motor Diésel'),
      @('Gasoline Engine', 'Motor a Gasolina'),
      @('V-Twin Diesel', 'Diésel Bicilíndrico V-Twin'),
      @('Engine', 'Motor'),
      @('High-Pressure Cast-Iron Diesel Water Pump', 'Motobomba Diésel Alta Presión Hierro Fundido'),
      @('High-Pressure Diesel Water Pump', 'Motobomba Diésel de Alta Presión'),
      @('Diesel Water Pump', 'Motobomba Diésel'),
      @('Gasoline Water Pump', 'Motobomba a Gasolina'),
      @('Water Pump Manufacturer', 'Fabricante de Motobombas de Agua'),
      @('Water Pumps', 'Motobombas de Agua'),
      @('Water Pump', 'Motobomba de Agua'),
      @('Vibratory Plate Compactor', 'Plancha Compactadora Vibratoria'),
      @('Plate Compactor', 'Plancha Compactadora'),
      @('Tamping Rammer', 'Apisonadora Tipo Bailarina'),
      @('Concrete Cutter', 'Cortadora de Concreto'),
      @('Power Trowel', 'Allanadora de Concreto'),
      @('Concrete Vibrator', 'Vibrador de Concreto'),
      @('Construction Machinery', 'Maquinaria de Construcción'),
      @('Diesel Walking Tractor', 'Tractor de Dos Ruedas Diésel'),
      @('Walking Tractor', 'Tractor de Dos Ruedas'),
      @('Hand Tractor', 'Motocultor de Mano'),
      @('Diesel Power Tiller', 'Motocultor Diésel'),
      @('Gasoline Power Tiller', 'Motocultor a Gasolina'),
      @('Power Tiller', 'Motocultor'),
      @('Agricultural Machinery', 'Maquinaria Agrícola'),
      @('Pressure Washer', 'Hidrolavadora de Alta Presión'),
      @('Power Sprayer', 'Fumigadora Motorizada'),
      @('Garden Machinery', 'Maquinaria de Jardín'),
      @('Engineering Buying Guides', 'Guías Técnicas de Compra'),
      @('Buying Guide', 'Guía de Compra'),
      @('Request a quote or drawing.', 'Solicite cotización FOB o plano CAD.'),
      @('Request a quote.', 'Solicite cotización directa de fábrica.'),
      @('is a ', 'es un '),
      @('Manufacturer', 'Fabricante'),
      @('Supplier', 'Proveedor'),
      @('Wholesale', 'Mayorista'),
      @('Industrial', 'Industrial')
    )
    foreach ($pair in $pairs) { $out = [regex]::Replace($out, [regex]::Escape($pair[0]), $pair[1], 'IgnoreCase') }
  } elseif ($lang -eq 'pt') {
    $pairs = @(
      @('Diesel Welder Generator', 'Motosolda Diesel'),
      @('Welder Generator', 'Motosolda'),
      @('Silent Diesel Generator', 'Gerador Diesel Silencioso'),
      @('Tri-Fuel Inverter Generator', 'Gerador Inverter Tri-Combustível'),
      @('Inverter Generator', 'Gerador Inverter'),
      @('Diesel Generator Set Manufacturer', 'Fabricante de Geradores Diesel'),
      @('Gasoline Generator Set Manufacturer', 'Fabricante de Geradores a Gasolina'),
      @('Generator Set Manufacturer', 'Fabricante de Geradores'),
      @('Diesel Generator', 'Gerador Diesel'),
      @('Gasoline Generator', 'Gerador a Gasolina'),
      @('Generator Sets', 'Grupos Geradores'),
      @('Generator', 'Gerador'),
      @('Diesel Engine Manufacturer', 'Fabricante de Motores Diesel'),
      @('Gasoline Engine Manufacturer', 'Fabricante de Motores a Gasolina'),
      @('Engine Manufacturer', 'Fabricante de Motores'),
      @('Air-Cooled Diesel Engine', 'Motor Diesel Refrigerado a Ar'),
      @('Diesel Engine', 'Motor Diesel'),
      @('Gasoline Engine', 'Motor a Gasolina'),
      @('V-Twin Diesel', 'Diesel Bicilíndrico V-Twin'),
      @('Engine', 'Motor'),
      @('High-Pressure Cast-Iron Diesel Water Pump', 'Motobomba Diesel Alta Pressão Ferro Fundido'),
      @('High-Pressure Diesel Water Pump', 'Motobomba Diesel de Alta Pressão'),
      @('Diesel Water Pump', 'Motobomba Diesel'),
      @('Gasoline Water Pump', 'Motobomba a Gasolina'),
      @('Water Pump Manufacturer', "Fabricante de Motobombas d'Água"),
      @('Water Pumps', "Motobombas d'Água"),
      @('Water Pump', "Motobomba d'Água"),
      @('Vibratory Plate Compactor', 'Placa Vibratória Compactadora'),
      @('Plate Compactor', 'Placa Vibratória'),
      @('Tamping Rammer', 'Compactador de Percussão'),
      @('Concrete Cutter', 'Cortadora de Piso e Concreto'),
      @('Power Trowel', 'Acabadora de Piso'),
      @('Concrete Vibrator', 'Vibrador de Concreto'),
      @('Construction Machinery', 'Máquinas para Construção'),
      @('Diesel Walking Tractor', 'Microtrator Diesel'),
      @('Walking Tractor', 'Microtrator'),
      @('Hand Tractor', 'Tratorito Manual'),
      @('Diesel Power Tiller', 'Motocultivador Diesel'),
      @('Gasoline Power Tiller', 'Motocultivador a Gasolina'),
      @('Power Tiller', 'Motocultivador'),
      @('Agricultural Machinery', 'Máquinas Agrícolas'),
      @('Pressure Washer', 'Lavadora de Alta Pressão'),
      @('Power Sprayer', 'Pulverizador Motorizado'),
      @('Garden Machinery', 'Máquinas para Jardinagem'),
      @('Engineering Buying Guides', 'Guias Técnicos de Compra'),
      @('Buying Guide', 'Guia de Compra'),
      @('Request a quote or drawing.', 'Solicite orçamento FOB ou desenho CAD.'),
      @('Request a quote.', 'Solicite orçamento direto de fábrica.'),
      @('is a ', 'é um '),
      @('Manufacturer', 'Fabricante'),
      @('Supplier', 'Fornecedor'),
      @('Wholesale', 'Atacado')
    )
    foreach ($pair in $pairs) { $out = [regex]::Replace($out, [regex]::Escape($pair[0]), $pair[1], 'IgnoreCase') }
  }
  return $out
}

function JsonEsc([string]$s) {
  if ([string]::IsNullOrEmpty($s)) { return '' }
  return ($s -replace '\\', '\\\\' -replace '"', '\"' -replace "`r|`n", ' ')
}

function New-InnerSchema($L, [string]$pageType, [string]$pagePath, [string]$pageName, [string]$pageDesc, [array]$crumbs, [string]$imgPath = '/assets/images/hero-rammer-2560.jpg') {
  $p = $L.prefix
  $np = Norm-Path $pagePath
  $url = if ($np -eq '/') { if ($p) { "$($cfg.domain)$p/" } else { "$($cfg.domain)/" } } else { "$($cfg.domain)$p$np" }
  $fullImg = if ($imgPath -match '^https?://') { $imgPath } else { "$($cfg.domain)$imgPath" }
  $locName = Localize-Text $pageName $L.code
  $locDesc = Localize-Text $pageDesc $L.code
  $pos = 1
  $crumbItems = ($crumbs | ForEach-Object {
    $cu = Norm-Path $_.u
    $cUrl = if ($cu -eq '/') { if ($p) { "$($cfg.domain)$p/" } else { "$($cfg.domain)/" } } else { "$($cfg.domain)$p$cu" }
    $obj = "{`"@type`":`"ListItem`",`"position`":$pos,`"name`":`"$(JsonEsc (Localize-Text $_.n $L.code))`",`"item`":`"$cUrl`"}"
    $pos++
    $obj
  }) -join ','
  $extraFields = if ($pageType -eq 'TechArticle') {
    ",`"headline`":`"$(JsonEsc $locName)`",`"datePublished`":`"$buildDate`",`"dateModified`":`"$buildDate`",`"author`":{`"@type`":`"Person`",`"name`":`"Noah Sun`",`"jobTitle`":`"Export Sales Manager`",`"worksFor`":{`"@id`":`"$($cfg.domain)/#organization`"}},`"publisher`":{`"@id`":`"$($cfg.domain)/#organization`"},`"image`":`"$fullImg`""
  } elseif ($pageType -eq 'Service') {
    ",`"provider`":{`"@id`":`"$($cfg.domain)/#organization`"},`"areaServed`":[`"Latin America`",`"North America`",`"Europe`",`"Global`"]"
  } else { '' }
  return "{`"@context`":`"https://schema.org`",`"@graph`":[{`"@type`":`"BreadcrumbList`",`"itemListElement`":[$crumbItems]},{`"@type`":`"$pageType`",`"name`":`"$(JsonEsc $locName)`",`"description`":`"$(JsonEsc $locDesc)`",`"url`":`"$url`"$extraFields}]}"
}

function Trim-Meta([string]$s, [int]$maxLen, [switch]$isTitle) {
  if ([string]::IsNullOrEmpty($s)) { return '' }
  $t = ($s -replace '\s+', ' ').Trim()
  $t = $t -replace '\|\s*Fujiheng\b', '| FUJIHENG'
  if ($t.Length -le $maxLen) { return $t }
  if ($isTitle -and $t -match '\|\s*FUJIHENG$') {
    $core = ($t -replace '\s*\|\s*FUJIHENG$', '').Trim()
    $limit = $maxLen - 11
    if ($core.Length -gt $limit) {
      # Drop secondary pipe segment cleanly if present
      if ($core.Contains('|')) {
        $seg0 = ($core -split '\|')[0].Trim()
        if ($seg0.Length -ge 18 -and $seg0.Length -le $limit) { return "$seg0 | FUJIHENG" }
      }
      $cut = $core.Substring(0, $limit)
      $sp = $cut.LastIndexOf(' ')
      if ($sp -gt [int]($limit * 0.55)) { $cut = $cut.Substring(0, $sp) }
      $core = $cut.TrimEnd(' ', ',', '-', '|', ':', ';', '.', '&')
    }
    return "$core | FUJIHENG"
  }
  $cut = $t.Substring(0, $maxLen)
  $lastDot = $cut.LastIndexOf('.')
  if ($lastDot -gt [int]($maxLen * 0.65)) { return $cut.Substring(0, $lastDot + 1).Trim() }
  $lastSp = $cut.LastIndexOf(' ')
  if ($lastSp -gt [int]($maxLen * 0.65)) { $cut = $cut.Substring(0, $lastSp) }
  return ($cut.TrimEnd(' ', ',', '-', '|', ':', ';', '&') + '.')
}

function Render-Layout($L, [string]$canonicalPath, [string]$title, [string]$desc, [string]$bodyHtml, [string]$extraJsonLd = '', [string]$keywords = '', [string]$ogImage = '/assets/images/hero-rammer-2560.jpg') {
  $p = $L.prefix
  $np = Norm-Path $canonicalPath
  $title = Trim-Meta (Localize-Text $title $L.code) 65 -isTitle
  $desc  = Trim-Meta (Localize-Text $desc $L.code) 158
  $fullOgImg = if ($ogImage -match '^https?://') { $ogImage } else { "$($cfg.domain)$ogImage" }
  $fullCanon = if ($np -eq '/') { if ($p -eq '') { "$($cfg.domain)/" } else { "$($cfg.domain)$p/" } } else { "$($cfg.domain)$p$np" }
  $enHref = if ($np -eq '/') { "$($cfg.domain)/" } else { "$($cfg.domain)$np" }
  $esHref = if ($np -eq '/') { "$($cfg.domain)/es/" } else { "$($cfg.domain)/es$np" }
  $ptHref = if ($np -eq '/') { "$($cfg.domain)/pt/" } else { "$($cfg.domain)/pt$np" }

  $enSwitch = $np
  $esSwitch = if ($np -eq '/') { '/es/' } else { "/es$np" }
  $ptSwitch = if ($np -eq '/') { '/pt/' } else { "/pt$np" }

  $extraLdTag = if ($extraJsonLd) { "<script type=`"application/ld+json`">$extraJsonLd</script>" } else { '' }

  # Auto-optimize image loading attributes across all 414 pages (LCP fetchpriority=high on slide 1, lazy on all below-fold images)
  $bodyHtml = [regex]::Replace($bodyHtml, '<img\b([^>]*)>', {
    param($m)
    $attrs = $m.Groups[1].Value
    if ($attrs -match 'hero-rammer-2560\.jpg') {
      if ($attrs -notmatch 'fetchpriority=') { $attrs += ' fetchpriority="high" decoding="async"' }
      return "<img$attrs>"
    }
    if ($attrs -notmatch 'loading=') { $attrs += ' loading="lazy" decoding="async"' }
    return "<img$attrs>"
  })

  $pageHtml = @"
<!DOCTYPE html>
<html lang="$($L.code)">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <link rel="icon" href="/favicon.ico" sizes="any">
  <link rel="icon" type="image/png" href="/favicon.png">
  <title>$(HtmlEsc $title)</title>
  <meta name="description" content="$(HtmlEsc $desc)">
  <link rel="canonical" href="$fullCanon">
  <link rel="alternate" hreflang="en" href="$enHref">
  <link rel="alternate" hreflang="es" href="$esHref">
  <link rel="alternate" hreflang="pt" href="$ptHref">
  <link rel="alternate" hreflang="x-default" href="$enHref">
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="$($cfg.legalName)">
  <meta property="og:title" content="$(HtmlEsc $title)">
  <meta property="og:description" content="$(HtmlEsc $desc)">
  <meta property="og:url" content="$fullCanon">
  <meta property="og:image" content="$fullOgImg">
  <meta name="twitter:card" content="summary_large_image">
  <meta name="twitter:title" content="$(HtmlEsc $title)">
  <meta name="twitter:description" content="$(HtmlEsc $desc)">
  <meta name="twitter:image" content="$fullOgImg">
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Open+Sans:wght@400;500;600;700&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="/assets/styles.css?v=20270101a">
  <script type="application/ld+json">$orgSchema</script>
  $extraLdTag
$analyticsHead
</head>
<body>
  <header class="site-header" id="siteHeader">
    <div class="nav-wrap">
      <a href="$($p)/" class="brand-logo" aria-label="FSH FUJIHENG Home">
        <img src="/assets/images/fsh-logo.jpg" alt="FSH FUJIHENG Official Logo">
        <span>FUJIHENG</span>
      </a>
      <nav>
        <ul class="nav-menu">
          <li><a href="$($p)/">$($L.nav.home)</a></li>
          <li>
            <a href="$p/products/">$($L.nav.products) ▾</a>
            <ul class="nav-dropdown">
              <li><a href="$p/products/engines">$($L.nav.eng)</a></li>
              <li><a href="$p/products/engines/gasoline" class="sub-item">$($L.nav.engGas)</a></li>
              <li><a href="$p/products/engines/diesel" class="sub-item">$($L.nav.engDiesel)</a></li>
              <li class="drop-sep"></li>
              <li><a href="$p/products/generators">$($L.nav.gen)</a></li>
              <li><a href="$p/products/generators/gasoline" class="sub-item">$($L.nav.genGas)</a></li>
              <li><a href="$p/products/generators/diesel" class="sub-item">$($L.nav.genDiesel)</a></li>
              <li class="drop-sep"></li>
              <li><a href="$p/products/water-pumps">$($L.nav.pump)</a></li>
              <li><a href="$p/products/construction-machinery">$($L.nav.con)</a></li>
              <li><a href="$p/products/garden-machinery">$($L.nav.gar)</a></li>
              <li><a href="$p/products/agricultural-machinery">$($L.nav.agr)</a></li>
            </ul>
          </li>
          <li><a href="$p/customization">$($L.nav.custom)</a></li>
          <li><a href="$p/certifications">$($L.nav.mfg)</a></li>
          <li><a href="$($p)/#industries">$($L.nav.apps)</a></li>
          <li>
            <a href="$p/about">$($L.nav.about) ▾</a>
            <ul class="nav-dropdown">
              <li><a href="$p/about">$($L.nav.aboutCo)</a></li>
              <li><a href="$p/certifications">$($L.nav.cert)</a></li>
              <li><a href="$p/guides/">$($L.nav.guides)</a></li>
              <li><a href="$p/news/">$($L.nav.news)</a></li>
            </ul>
          </li>
          <li><a href="$p/contact">$($L.nav.contact)</a></li>
        </ul>
      </nav>
      <div class="nav-right">
        <button class="icon-btn" id="openSearchBtn" aria-label="Search Products" title="Search $($products.Count) Models">
          <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
            <circle cx="11" cy="11" r="7"/><line x1="21" y1="21" x2="16.65" y2="16.65"/>
          </svg>
        </button>
        <div class="lang-group" aria-label="Language">
          <a href="$enSwitch" class="lang-btn $(if($L.code -eq 'en'){'active'})">EN</a>
          <span class="lang-sep">/</span>
          <a href="$esSwitch" class="lang-btn $(if($L.code -eq 'es'){'active'})">ES</a>
          <span class="lang-sep">/</span>
          <a href="$ptSwitch" class="lang-btn $(if($L.code -eq 'pt'){'active'})">PT</a>
        </div>
        <button class="icon-btn" id="openQuoteBtn" aria-label="Quote List">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
            <path d="M6 2L3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/>
            <line x1="3" y1="6" x2="21" y2="6"/><path d="M16 10a4 4 0 0 1-8 0"/>
          </svg>
          <span class="bag-badge" id="bagCount">0</span>
        </button>
        <a href="#" class="nav-cta" id="navQuoteBtn">$($L.nav.quote)</a>
        <button class="mobile-menu-btn" id="mobileMenuBtn" aria-label="Toggle Menu" aria-expanded="false">
          <span></span><span></span><span></span>
        </button>
      </div>
    </div>
    <div class="global-search-bar" id="globalSearchBar" aria-hidden="true">
      <div class="global-search-inner">
        <div class="global-search-input-wrap">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="11" cy="11" r="7"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>
          <input type="search" id="globalSearchInput" placeholder="$($L.ui.searchPh)" autocomplete="off">
          <button type="button" class="global-search-close" id="closeSearchBtn" aria-label="Close Search">×</button>
        </div>
        <div class="global-search-results" id="globalSearchResults"></div>
      </div>
    </div>
    <div class="mobile-nav-drawer" id="mobileNavDrawer">
      <a href="$($p)/">$($L.nav.home)</a>
      <a href="$p/products/">$($L.nav.products)</a>
      <div class="mobile-sub-links">
        <a href="$p/products/engines">$($L.nav.eng)</a>
        <a href="$p/products/generators">$($L.nav.gen)</a>
        <a href="$p/products/water-pumps">$($L.nav.pump)</a>
        <a href="$p/products/construction-machinery">$($L.nav.con)</a>
        <a href="$p/products/agricultural-machinery">$($L.nav.agr)</a>
        <a href="$p/products/garden-machinery">$($L.nav.gar)</a>
      </div>
      <a href="$p/customization">$($L.nav.custom)</a>
      <a href="$p/certifications">$($L.nav.mfg)</a>
      <a href="$p/about">$($L.nav.aboutCo)</a>
      <a href="$p/news/">$($L.nav.news)</a>
      <a href="$p/contact">$($L.nav.contact)</a>
      <a href="#" class="mobile-drawer-cta" id="mobileNavQuoteBtn">$($L.nav.quote)</a>
    </div>
  </header>

  $bodyHtml

  <footer class="site-footer">
    <div class="footer-inner">
      <div class="footer-cols">
        <div class="footer-col">
          <h5>$($L.ui.ft.fam)</h5>
          <ul>
            <li><a href="$p/products/engines">$($L.nav.eng) ($cntEng)</a></li>
            <li><a href="$p/products/generators">$($L.nav.gen) ($cntGen)</a></li>
            <li><a href="$p/products/water-pumps">$($L.nav.pump) ($cntPump)</a></li>
            <li><a href="$p/products/construction-machinery">$($L.nav.con) ($cntCon)</a></li>
            <li><a href="$p/products/agricultural-machinery">$($L.nav.agr) ($cntAgr)</a></li>
            <li><a href="$p/products/garden-machinery">$($L.nav.gar) ($cntGar)</a></li>
          </ul>
        </div>
        <div class="footer-col">
          <h5>$($L.ui.ft.eng)</h5>
          <ul>
            <li><a href="$p/customization">$($L.nav.custom)</a></li>
            <li><a href="$p/certifications">$($L.nav.mfg)</a></li>
            <li><a href="$p/guides/">$($L.nav.guides) (7)</a></li>
            <li><a href="$p/applications/standby-and-site-power">$($L.ui.ft.standby)</a></li>
          </ul>
        </div>
        <div class="footer-col">
          <h5>$($L.ui.ft.co)</h5>
          <ul>
            <li><a href="$p/about">$($L.nav.aboutCo)</a></li>
            <li><a href="$p/certifications">$($L.nav.cert)</a></li>
            <li><a href="$p/news/">$($L.nav.news)</a></li>
            <li><a href="$p/high-power-generators">$($L.ui.ft.highPow)</a></li>
          </ul>
        </div>
        <div class="footer-col">
          <h5>$($L.ui.ft.contact)</h5>
          <ul class="footer-contact-list">
            <li>
              <a href="mailto:$($cfg.email)" class="contact-line">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9"><rect x="2" y="4" width="20" height="16" rx="2"/><path d="M22 6l-10 7L2 6"/></svg>
                <span>$($cfg.email)</span>
              </a>
            </li>
            <li>
              <a href="tel:$($cfg.phoneE164)" class="contact-line">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9"><path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6 19.79 19.79 0 0 1-3.07-8.67A2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72c.12.96.36 1.9.7 2.81a2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.27-1.27a2 2 0 0 1 2.11-.45c.91.34 1.85.58 2.81.7A2 2 0 0 1 22 16.92z"/></svg>
                <span>$($cfg.phoneE164)</span>
              </a>
            </li>
            <li style="font-size:12px;color:#737373;">Yancheng, Jiangsu, China</li>
          </ul>
          <div class="social-circle-row" aria-label="Social Media">
            <button type="button" class="social-circle-btn" title="WeChat: $($cfg.wechat)" onclick="if(navigator.clipboard){navigator.clipboard.writeText('$($cfg.wechat)');}if(window.showToast){showToast('WeChat: $($cfg.wechat) (Copied)');}else{alert('WeChat: $($cfg.wechat)');}" aria-label="WeChat">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor"><path d="M9.5 4C5.36 4 2 6.8 2 10.25c0 1.94 1.07 3.67 2.74 4.82L4 17.5l2.63-1.32c.9.25 1.86.38 2.87.38.28 0 .56-.02.83-.05A5.3 5.3 0 0 1 10 14.75c0-3.18 2.91-5.75 6.5-5.75.34 0 .68.03 1 .08C16.82 6.13 13.5 4 9.5 4zm-2.4 4.9a1 1 0 1 1 0-2 1 1 0 0 1 0 2zm4.8 0a1 1 0 1 1 0-2 1 1 0 0 1 0 2z"/><path d="M16.5 10c-3.04 0-5.5 2.13-5.5 4.75s2.46 4.75 5.5 4.75c.72 0 1.4-.12 2.04-.33L20.5 20.2l-.55-1.85A4.6 4.6 0 0 0 22 14.75C22 12.13 19.54 10 16.5 10zm-1.8 3.9a.85.85 0 1 1 0-1.7.85.85 0 0 1 0 1.7zm3.6 0a.85.85 0 1 1 0-1.7.85.85 0 0 1 0 1.7z"/></svg>
            </button>
            <a href="$($cfg.social.facebook)" target="_blank" rel="noopener" class="social-circle-btn" aria-label="Facebook">
              <svg width="17" height="17" viewBox="0 0 24 24" fill="currentColor"><path d="M14 13.5h2.5l1-4H14v-2c0-1.03 0-2 2-2h1.5V2.14c-.326-.043-1.557-.14-2.857-.14C11.928 2 10 3.657 10 6.7v2.8H7v4h3V22h4v-8.5z"/></svg>
            </a>
            <a href="$($cfg.social.instagram)" target="_blank" rel="noopener" class="social-circle-btn" aria-label="Instagram">
              <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="18" height="18" rx="5"/><circle cx="12" cy="12" r="4"/><circle cx="17.5" cy="6.5" r="1" fill="currentColor" stroke="none"/></svg>
            </a>
            <a href="$($cfg.social.tiktok)" target="_blank" rel="noopener" class="social-circle-btn" aria-label="TikTok">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor"><path d="M19.59 6.69a4.83 4.83 0 0 1-3.77-4.25V2h-3.45v13.67a2.89 2.89 0 0 1-2.88 2.5 2.89 2.89 0 0 1-2.89-2.89 2.89 2.89 0 0 1 2.89-2.89c.28 0 .54.04.79.1V9.01a6.27 6.27 0 0 0-.79-.05 6.34 6.34 0 0 0-6.34 6.34 6.34 6.34 0 0 0 6.34 6.34 6.34 6.34 0 0 0 6.34-6.34V8.8a8.18 8.18 0 0 0 4.78 1.53V6.88a4.85 4.85 0 0 1-1.02-.19z"/></svg>
            </a>
          </div>
        </div>
        <div class="footer-col">
          <h5>$($L.ui.ft.cat)</h5>
          <p>$($L.ui.ft.catDesc)</p>
          <a href="/assets/Fujiheng-2026-Catalog.pdf" download="Fujiheng-2026-Catalog.pdf" class="text-link" style="display:inline-block;margin:2px 0 12px;font-size:13px;font-weight:600;color:var(--fsh-blue-deep);">↓ $($L.ui.supSec.c1B) (13.8 MB) ›</a>
          <form class="sub-form" id="subForm">
            <input type="email" placeholder="$($L.ui.ft.emailPh)" required>
            <button type="submit">$($L.ui.ft.send)</button>
          </form>
        </div>
      </div>
      <div class="footer-bottom">
        <span>© 2026 $($cfg.legalName) All Rights Reserved.</span>
        <div class="footer-socials">
          <a href="$p/privacy-policy/">Privacy Policy</a>
          <a href="$p/terms/">Terms of Use</a>
          <a href="$($cfg.social.linkedin)" target="_blank" rel="noopener">LinkedIn</a>
          <a href="$($cfg.social.youtube)" target="_blank" rel="noopener">YouTube</a>
          <a href="$($cfg.social.facebook)" target="_blank" rel="noopener">Facebook</a>
          <a href="$($cfg.social.instagram)" target="_blank" rel="noopener">Instagram</a>
        </div>
      </div>
    </div>
  </footer>

  <div class="drawer-backdrop" id="drawerBackdrop"></div>
  <aside class="rfq-drawer" id="rfqDrawer" aria-label="Quotation Request">
    <div class="drawer-head">
      <h3>$($L.ui.quoteTitle)</h3>
      <button class="drawer-close" id="closeDrawerBtn" aria-label="Close">×</button>
    </div>
    <div class="drawer-body">
      <div id="cartList"></div>
      <form class="drawer-form" id="drawerForm">
        <input type="text" name="website" class="hp-field" tabindex="-1" autocomplete="off">
        <input type="text" name="name" placeholder="$($L.ui.dr.name)" required>
        <input type="text" name="company" placeholder="$($L.ui.dr.company)" required>
        <input type="email" name="email" placeholder="$($L.ui.dr.email)" required>
        <select name="market">
          <option>Latin America (60Hz / 50Hz)</option>
          <option>North America (US / Canada · 60Hz)</option>
          <option>Europe (EU / UK · 50Hz)</option>
          <option>Other Export Market</option>
        </select>
        <textarea name="message" rows="3" placeholder="$($L.ui.dr.msg)"></textarea>
        <button type="submit" class="pill-btn pill-dark" style="width:100%;">$($L.ui.submitRfq)</button>
        <a id="drawerWaLink" href="https://wa.me/$($cfg.whatsapp)" target="_blank" rel="noopener" style="text-align:center;font-size:13px;color:#0070d5;margin-top:4px;">$($L.ui.waChat)</a>
      </form>
    </div>
  </aside>
  <div class="toast" id="toast"></div>
  <script src="/assets/app.js?v=20261226a"></script>
</body>
</html>
"@
  # Enforce canonical trailing-slash format on every internal page link (nav, breadcrumbs, cards, guides, news, footer)
  $pageHtml = [regex]::Replace($pageHtml, 'href="((?:/(?!/)[^"#?]*|https://fujihengpower\.com/[^"#?]*))([#?][^"]*)?"', {
    param($m)
    $u = $m.Groups[1].Value
    $suffix = $m.Groups[2].Value
    if ($u -ne '/' -and -not $u.EndsWith('/') -and $u -notmatch '\.[a-zA-Z0-9]{2,5}$') {
      $u = "$u/"
    }
    return "href=`"$u$suffix`""
  })
  return $pageHtml
}

function Add-SitemapUrl([string]$canonicalPath, [string]$realLastmod = '') {
  $np = Norm-Path $canonicalPath
  $en = if ($np -eq '/') { "$($cfg.domain)/" } else { "$($cfg.domain)$np" }
  $es = if ($np -eq '/') { "$($cfg.domain)/es/" } else { "$($cfg.domain)/es$np" }
  $pt = if ($np -eq '/') { "$($cfg.domain)/pt/" } else { "$($cfg.domain)/pt$np" }
  $lmTag = if ($realLastmod) { "`n    <lastmod>$realLastmod</lastmod>" } else { '' }
  foreach ($locUrl in @($en, $es, $pt)) {
    $entry = @"
  <url>
    <loc>$locUrl</loc>
    <xhtml:link rel="alternate" hreflang="en" href="$en"/>
    <xhtml:link rel="alternate" hreflang="es" href="$es"/>
    <xhtml:link rel="alternate" hreflang="pt" href="$pt"/>
    <xhtml:link rel="alternate" hreflang="x-default" href="$en"/>$lmTag
  </url>
"@
    $sitemapEntries.Add($entry)
  }
}

# ==================== BUILD ALL 3 LANGUAGES (EN / ES / PT) ====================
$totalFiles = 0

foreach ($L in $LANGS) {
  $p = $L.prefix
  $topNews = @($newsList | Sort-Object date -Descending | Select-Object -First 3)
  $homeNewsRows = ($topNews | ForEach-Object {
    @"
        <a href="$p/news/$($_.slug)" class="honda-news-row">
          <time class="honda-news-date">$($_.date.Replace('-', '.'))</time>
          <span class="honda-news-cat">$(HtmlEsc $_.category)</span>
          <span class="honda-news-title">$(HtmlEsc $_.title)</span>
          <span class="honda-news-arrow" aria-hidden="true">→</span>
        </a>
"@
  }) -join "`n"

  # 1. FLAGSHIP HOMEPAGE (DJI PURE-WHITE STYLE)
  $homeBody = @"
  <section class="hero-carousel hero-poster-mode" aria-label="Featured Flagship Launches">
    <!-- Slide 1: 重型冲击夯 RM80 (16:9 Poster Banner) -->
    <div class="hero-slide slide-poster active">
      <img src="/assets/images/hero-rammer-2560.jpg" alt="FUJIHENG RM80 Heavy-Duty Tamping Rammer with 4.0 HP Robin Engine">
      <div class="poster-vignette"></div>
      <div class="sr-only"><h2>$($L.hero.s1T)</h2><p>$($L.hero.s1D)</p></div>
      <div class="poster-actions">
        <a href="$p/products/construction-machinery/rm80" class="pill-btn pill-white">$($L.hero.learn)</a>
        <button class="pill-btn pill-fsh add-quote" data-id="RM80" data-name="RM80 Tamping Rammer" data-spec="88 kg · 1,000 kg Force · EH12 / GX160">$($L.hero.quote)</button>
      </div>
    </div>

    <!-- Slide 2: 工业静音柴油发电机 (16:9 Poster Banner) -->
    <div class="hero-slide slide-poster">
      <img src="/assets/images/hero-generator-2560.jpg" alt="FUJIHENG Critical Standby Industrial Silent Diesel Generator Set">
      <div class="poster-vignette"></div>
      <div class="sr-only"><h2>$($L.hero.s2T)</h2><p>$($L.hero.s2D)</p></div>
      <div class="poster-actions">
        <a href="$p/products/generators/diesel" class="pill-btn pill-white">$($L.hero.learn)</a>
        <button class="pill-btn pill-fsh add-quote" data-id="FSH11000DS" data-name="FUJIHENG Silent Diesel Generator" data-spec="60Hz Americas · 50Hz Europe · Digital Controller">$($L.hero.quote)</button>
      </div>
    </div>

    <!-- Slide 3: 柴油高压消防灌溉水泵 (16:9 Poster Banner) -->
    <div class="hero-slide slide-poster">
      <img src="/assets/images/hero-pump-2560.jpg" alt="FUJIHENG High-Pressure Diesel Water Pump for Firefighting and Irrigation">
      <div class="poster-vignette"></div>
      <div class="sr-only"><h2>$($L.hero.s3T)</h2><p>$($L.hero.s3D)</p></div>
      <div class="poster-actions">
        <a href="$p/products/water-pumps/wp30i" class="pill-btn pill-white">$($L.hero.learn)</a>
        <button class="pill-btn pill-fsh add-quote" data-id="WP30I" data-name="WP30I Cast-Iron High-Pressure Diesel Pump" data-spec="3&quot; · 105m Lift Head · Electric Start">$($L.hero.quote)</button>
      </div>
    </div>

    <!-- Slide 4: 农业微耕机 / 手扶拖拉机 (16:9 Poster Banner) -->
    <div class="hero-slide slide-poster">
      <img src="/assets/images/hero-tiller-2560.jpg" alt="FUJIHENG Compact Walking Tractor and Diesel Power Tiller for Farmland Cultivation">
      <div class="poster-vignette"></div>
      <div class="sr-only"><h2>$($L.hero.s4T)</h2><p>$($L.hero.s4D)</p></div>
      <div class="poster-actions">
        <a href="$p/products/agricultural-machinery/wg6-5-135fc-zc" class="pill-btn pill-white">$($L.hero.learn)</a>
        <button class="pill-btn pill-fsh add-quote" data-id="WG6.5-135FC-ZC" data-name="WG6.5-135FC-ZC 10HP Diesel Power Tiller" data-spec="135cm Width · Full Gear · 144/40HQ">$($L.hero.quote)</button>
      </div>
    </div>

    <button class="hero-arrow prev" id="heroPrev" aria-label="Previous"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><polyline points="15 18 9 12 15 6"/></svg></button>
    <button class="hero-arrow next" id="heroNext" aria-label="Next"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><polyline points="9 18 15 12 9 6"/></svg></button>
    <div class="hero-indicators">
      <button class="hero-ind active"><span>$($L.hero.t1)</span><div class="hero-ind-bar"></div></button>
      <button class="hero-ind"><span>$($L.hero.t2)</span><div class="hero-ind-bar"></div></button>
      <button class="hero-ind"><span>$($L.hero.t3)</span><div class="hero-ind-bar"></div></button>
      <button class="hero-ind"><span>$($L.hero.t4)</span><div class="hero-ind-bar"></div></button>
    </div>
  </section>

  <!-- GRAND MINIMALIST BRAND STATEMENT (SINGLE H1, ULTRA CLEAN) -->
  <section class="brand-positioning">
    <div class="brand-positioning-inner" style="max-width:960px;">
      <h1>$(if($L.code -eq 'es'){'Fabricante OEM de Motores, Generadores y Maquinaria'}elseif($L.code -eq 'pt'){'Fabricante OEM de Motores, Geradores e Máquinas'}else{'OEM Manufacturer of Engines, Generators &amp; Power Machinery'})</h1>
      <p style="margin:0 auto 24px;">$(if($L.code -eq 'es'){"Fábrica directa en Yancheng desde 2011 · $($products.Count) modelos · ISO 9001, CE y SGS · 60Hz y 50Hz."}elseif($L.code -eq 'pt'){"Fábrica direta em Yancheng desde 2011 · $($products.Count) modelos · ISO 9001, CE e SGS · 60Hz e 50Hz."}else{"Yancheng direct factory since 2011 · $($products.Count) models · ISO 9001, CE &amp; SGS · 60Hz Americas &amp; 50Hz Europe."})</p>
      <div style="display:flex;justify-content:center;gap:14px;flex-wrap:wrap;align-items:center;">
        <button class="pill-btn pill-fsh add-quote" data-id="FACTORY-CATALOG" data-name="2026 Factory FOB Price List &amp; Catalog" data-spec="$($products.Count) Models · Mixed 20GP/40HQ · OEM">$($L.hero.quote)</button>
        <a href="$p/products/" class="pill-btn pill-outline-dark">$($L.ui.allProducts) ($($products.Count))</a>
      </div>
    </div>
  </section>

  <!-- DJI 2-COL PRODUCT SHOWCASE DIRECTLY BELOW HERO -->
  <section class="showcase-grid-wrap">
    <div class="showcase-grid">
      <article class="showcase-tile">
        <div class="tile-copy">
          <div class="tile-kicker">$cntEng $($L.ui.tiles[0].k)</div>
          <h2 class="tile-title">$($L.ui.tiles[0].t)</h2>
          <p class="tile-desc">$($L.ui.tiles[0].d)</p>
          <div class="tile-links">
            <a href="$p/products/engines" class="text-link">$($L.hero.learn) ›</a>
            <button class="text-link add-quote" data-id="FSH160" data-name="Engines Series ($cntEng Models)" data-spec="5.0–36 HP · Gasoline & Diesel">$($L.ui.reqQuote)</button>
          </div>
        </div>
        <div class="tile-visual"><img src="/assets/images/prod-engine.png" alt="FSH Honda GX and Yanmar class OEM Gasoline and Diesel Engines"></div>
      </article>
      <article class="showcase-tile">
        <div class="tile-copy">
          <div class="tile-kicker">$cntGen $($L.ui.tiles[1].k)</div>
          <h2 class="tile-title">$($L.ui.tiles[1].t)</h2>
          <p class="tile-desc">$($L.ui.tiles[1].d)</p>
          <div class="tile-links">
            <a href="$p/products/generators" class="text-link">$($L.hero.learn) ›</a>
            <button class="text-link add-quote" data-id="FSH6500DS" data-name="Generator Sets ($cntGen Models)" data-spec="1.2–1,000 kW · AVR / ATS">$($L.ui.reqQuote)</button>
          </div>
        </div>
        <div class="tile-visual"><img src="/assets/images/prod-generator.png" alt="FSH Silent Diesel and Tri-Fuel Inverter Generator Sets"></div>
      </article>
      <article class="showcase-tile">
        <div class="tile-copy">
          <div class="tile-kicker">$cntPump $($L.ui.tiles[2].k)</div>
          <h2 class="tile-title">$($L.ui.tiles[2].t)</h2>
          <p class="tile-desc">$($L.ui.tiles[2].d)</p>
          <div class="tile-links">
            <a href="$p/products/water-pumps" class="text-link">$($L.hero.learn) ›</a>
            <button class="text-link add-quote" data-id="FSHWP30" data-name="Water Pumps ($cntPump Models)" data-spec="2&quot;–6&quot; · Up to 105m Head">$($L.ui.reqQuote)</button>
          </div>
        </div>
        <div class="tile-visual"><img src="/assets/images/prod-pump.png" alt="FSH Self-Priming Gasoline Diesel and High-Pressure Water Pumps"></div>
      </article>
      <article class="showcase-tile">
        <div class="tile-copy">
          <div class="tile-kicker">$cntCon $($L.ui.tiles[3].k)</div>
          <h2 class="tile-title">$($L.ui.tiles[3].t)</h2>
          <p class="tile-desc">$($L.ui.tiles[3].d)</p>
          <div class="tile-links">
            <a href="$p/products/construction-machinery" class="text-link">$($L.hero.learn) ›</a>
            <button class="text-link add-quote" data-id="FSHC-90" data-name="Construction Machinery ($cntCon Models)" data-spec="Compactors · Rammers · Cutters">$($L.ui.reqQuote)</button>
          </div>
        </div>
        <div class="tile-visual"><img src="/assets/images/prod-construction.png" alt="FSH Tamping Rammers and Vibratory Plate Compactors"></div>
      </article>
      <article class="showcase-tile">
        <div class="tile-copy">
          <div class="tile-kicker">$cntAgr $($L.ui.tiles[4].k)</div>
          <h2 class="tile-title">$($L.ui.tiles[4].t)</h2>
          <p class="tile-desc">$($L.ui.tiles[4].d)</p>
          <div class="tile-links">
            <a href="$p/products/agricultural-machinery" class="text-link">$($L.hero.learn) ›</a>
            <button class="text-link add-quote" data-id="WG6.5-135FC-ZC" data-name="Agricultural Power Tillers ($cntAgr Models)" data-spec="5–13 HP · Full Gear Drive">$($L.ui.reqQuote)</button>
          </div>
        </div>
        <div class="tile-visual"><img src="/assets/images/prod-agriculture.png" alt="FSH Diesel and Gasoline Agricultural Power Tillers"></div>
      </article>
      <article class="showcase-tile">
        <div class="tile-copy">
          <div class="tile-kicker">$cntGar $($L.ui.tiles[5].k)</div>
          <h2 class="tile-title">$($L.ui.tiles[5].t)</h2>
          <p class="tile-desc">$($L.ui.tiles[5].d)</p>
          <div class="tile-links">
            <a href="$p/products/garden-machinery" class="text-link">$($L.hero.learn) ›</a>
            <button class="text-link add-quote" data-id="FSHW360B" data-name="Garden Machinery ($cntGar Models)" data-spec="Up to 248 Bar · Power Sprayers">$($L.ui.reqQuote)</button>
          </div>
        </div>
        <div class="tile-visual"><img src="/assets/images/prod-garden.png" alt="FSH Commercial Petrol and Diesel Pressure Washers and Power Sprayers"></div>
      </article>
    </div>
  </section>

  <!-- INDUSTRY SOLUTIONS -->
  <section class="industry-section" id="industries">
    <div class="container-wide">
      <div class="section-center-head"><h2>$($L.ui.indHeading)</h2><p>$($L.ui.indSub)</p></div>
      <div class="industry-tabs" role="tablist">
        <button class="ind-tab active" data-ind="standby">$($L.ui.indTabs[0])</button>
        <button class="ind-tab" data-ind="irrigation">$($L.ui.indTabs[1])</button>
        <button class="ind-tab" data-ind="construction">$($L.ui.indTabs[2])</button>
        <button class="ind-tab" data-ind="oem">$($L.ui.indTabs[3])</button>
      </div>
      <div class="industry-stage">
        <div class="industry-media"><img id="indImg" src="/assets/images/ind-standby.jpg" alt="Fujiheng silent diesel generator set for commercial standby power"></div>
        <div class="industry-copy">
          <div class="industry-kicker" id="indKicker">$($L.ui.indInitK)</div>
          <h3 id="indTitle">$($L.ui.indInitT)</h3>
          <p id="indDesc">$($L.ui.indInitD)</p>
          <div style="display:flex;gap:12px;flex-wrap:wrap;align-items:center;">
            <button class="pill-btn pill-dark add-quote" data-id="OEM-SOLUTION" data-name="Regional Distributor / OEM Solution" data-spec="Americas 60Hz / Europe 50Hz">$($L.hero.quote)</button>
            <a href="$p/applications/standby-and-site-power/" class="text-link">Standby ›</a>
            <a href="$p/applications/irrigation-and-drainage/" class="text-link">Irrigation ›</a>
            <a href="$p/applications/road-and-concrete-works/" class="text-link">Construction ›</a>
            <a href="$p/applications/farm-mechanisation/" class="text-link">Agriculture ›</a>
          </div>
        </div>
      </div>
    </div>
  </section>

  <!-- HONDA-STYLE MINIMALIST LATEST NEWS -->
  <section class="honda-news-section" id="latest-news">
    <div class="container-narrow">
      <div class="honda-sec-head">
        <span class="honda-kicker">$($L.ui.newsSec.kicker)</span>
        <h2>$($L.ui.newsSec.title)</h2>
      </div>
      <div class="honda-news-list">
$homeNewsRows
      </div>
      <div class="honda-sec-foot">
        <a href="$p/news/" class="honda-more-link">$($L.ui.newsSec.all) <span>→</span></a>
      </div>
    </div>
  </section>

  <!-- HONDA-STYLE 2x2 ARCHITECTURAL SUPPORT & DOWNLOADS GRID -->
  <section class="honda-support-section" id="support-downloads">
    <div class="container-narrow">
      <div class="honda-sec-head">
        <span class="honda-kicker">$($L.ui.supSec.kicker)</span>
        <h2>$($L.ui.supSec.title)</h2>
      </div>
      <div class="honda-support-grid">
        <a href="/assets/Fujiheng-2026-Catalog.pdf" download="Fujiheng-2026-Catalog.pdf" class="honda-sup-card">
          <div class="honda-sup-icon">
            <svg viewBox="0 0 24 24"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="12" y1="18" x2="12" y2="12"/><polyline points="9 15 12 18 15 15"/></svg>
          </div>
          <div class="honda-sup-body">
            <h3>$($L.ui.supSec.c1T)</h3>
            <p>$($L.ui.supSec.c1S)</p>
            <span class="honda-sup-cta">$($L.ui.supSec.c1B) →</span>
          </div>
        </a>
        <button type="button" class="honda-sup-card add-quote" data-id="CAD-PTO-DRAWING" data-name="CAD &amp; PTO Shaft Dimensional Drawings" data-spec="Honda GX / Yanmar 186FA / Robin EY20 Footprints">
          <div class="honda-sup-icon">
            <svg viewBox="0 0 24 24"><rect x="3" y="3" width="18" height="18" rx="1"/><line x1="3" y1="9" x2="21" y2="9"/><line x1="9" y1="21" x2="9" y2="9"/></svg>
          </div>
          <div class="honda-sup-body">
            <h3>$($L.ui.supSec.c2T)</h3>
            <p>$($L.ui.supSec.c2S)</p>
            <span class="honda-sup-cta">$($L.ui.supSec.c2B) →</span>
          </div>
        </button>
        <a href="$p/customization" class="honda-sup-card">
          <div class="honda-sup-icon">
            <svg viewBox="0 0 24 24"><path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/><polyline points="3.27 6.96 12 12.01 20.73 6.96"/><line x1="12" y1="22.08" x2="12" y2="12"/></svg>
          </div>
          <div class="honda-sup-body">
            <h3>$($L.ui.supSec.c3T)</h3>
            <p>$($L.ui.supSec.c3S)</p>
            <span class="honda-sup-cta">$($L.ui.supSec.c3B) →</span>
          </div>
        </a>
        <a href="$p/certifications" class="honda-sup-card">
          <div class="honda-sup-icon">
            <svg viewBox="0 0 24 24"><path d="M12 2L3 7v6c0 5.5 3.8 10 9 11 5.2-1 9-5.5 9-11V7l-9-5z"/><path d="M9 12l2 2 4-4"/></svg>
          </div>
          <div class="honda-sup-body">
            <h3>$($L.ui.supSec.c4T)</h3>
            <p>$($L.ui.supSec.c4S)</p>
            <span class="honda-sup-cta">$($L.ui.supSec.c4B) →</span>
          </div>
        </a>
      </div>
    </div>
  </section>

  <!-- 30-SECOND EQUIPMENT QUICK-MATCH + BUYER FAQ -->
  <section style="background:#f7f8fa;padding:56px 24px 48px;border-top:1px solid #e5e7eb;">
    <div class="container-narrow">
      <div class="honda-sec-head" style="margin-bottom:24px;">
        <span class="honda-kicker">30-SECOND FACTORY QUICK-MATCH</span>
        <h2>$(if($L.code -eq 'es'){'Encuentre su Maquinaria en 30 Segundos'}elseif($L.code -eq 'pt'){'Encontre sua Máquina em 30 Segundos'}else{'Find the Right Export Model in 30 Seconds'})</h2>
      </div>
      <div class="logistics-grid" style="grid-template-columns:repeat(auto-fit,minmax(220px,1fr));margin-bottom:36px;">
        <div class="log-box" style="background:#fff;text-align:left;padding:20px;">
          <small>50 / 60 Hz · 4 FUELS</small>
          <strong style="display:block;margin:4px 0 8px;">Need Generator Sizing?</strong>
          <p style="font-size:13px;color:#525252;line-height:1.55;margin:0 0 12px;">Match kW/kVA, Gasoline / LPG / NG / Diesel, 50/60 Hz &amp; altitude in 30 seconds.</p>
          <a href="$p/generator-sizing-calculator/" class="text-link">Open Sizing Calculator ›</a>
        </div>
        <div class="log-box" style="background:#fff;text-align:left;padding:20px;">
          <small>1.5–6 INCH · UP TO 105 M (344 FT)</small>
          <strong style="display:block;margin:4px 0 8px;">Irrigation, Fire or Chemical?</strong>
          <p style="font-size:13px;color:#525252;line-height:1.55;margin:0 0 12px;">Compare 17 gas &amp; diesel water, high-pressure fire &amp; seawater chemical pumps (20–160 m&sup3;/h · 88–704 GPM).</p>
          <a href="$p/water-pump-sizing-calculator/" class="text-link">Pump Sizing Calculator ›</a> &nbsp;·&nbsp; <a href="$p/products/water-pumps/" class="text-link">All 17 Models ›</a>
        </div>
        <div class="log-box" style="background:#fff;text-align:left;padding:20px;">
          <small>GX160 · EY20 · 186F · V-TWIN · ZH</small>
          <strong style="display:block;margin:4px 0 8px;">OEM Engine Replacement?</strong>
          <p style="font-size:13px;color:#525252;line-height:1.55;margin:0 0 12px;">32 drop-in gas, diesel &amp; water-cooled engines (4.3–36 HP) with keyed, tapered, or threaded PTO shafts.</p>
          <a href="$p/products/engines/" class="text-link">Browse 32 Engines ›</a> &nbsp;·&nbsp; <a href="$p/guides/oem-engine-pto-shaft-and-mounting-guide/" class="text-link">PTO Shaft Guide ›</a>
        </div>
        <div class="log-box" style="background:#fff;text-align:left;padding:20px;">
          <small>5–18 HP · TILLERS &amp; WALKING TRACTOR</small>
          <strong style="display:block;margin:4px 0 8px;">Farm &amp; Orchard Tillage?</strong>
          <p style="font-size:13px;color:#525252;line-height:1.55;margin:0 0 12px;">Compare 5–13 HP gear-drive tillers (100–135 cm) and the 18HP ZS1105 walking tractor.</p>
          <a href="$p/products/agricultural-machinery/" class="text-link">Compare 10 Models ›</a> &nbsp;·&nbsp; <a href="$p/guides/power-tiller-vs-walking-tractor/" class="text-link">Sizing Guide ›</a>
        </div>
        <div class="log-box" style="background:#fff;text-align:left;padding:20px;">
          <small>10–50 KN · RAMMERS &amp; CONCRETE</small>
          <strong style="display:block;margin:4px 0 8px;">Compaction &amp; Concrete Works?</strong>
          <p style="font-size:13px;color:#525252;line-height:1.55;margin:0 0 12px;">Compare 12 rammers, forward/reversible plate compactors, power trowels, cutters &amp; vibrators.</p>
          <a href="$p/products/construction-machinery/" class="text-link">Compare 12 Models ›</a> &nbsp;·&nbsp; <a href="$p/guides/tamping-rammer-vs-plate-compactor/" class="text-link">Rammer vs. Plate ›</a>
        </div>
        <div class="log-box" style="background:#fff;text-align:left;padding:20px;">
          <small>60HZ · 50HZ · TRI-FUEL</small>
          <strong style="display:block;margin:4px 0 8px;">Importing by Region?</strong>
          <p style="font-size:13px;color:#525252;line-height:1.55;margin:0 0 12px;">Dedicated export specs for <a href="$p/markets/60hz-generators-latin-america/" class="text-link">Latin America 60Hz</a>, <a href="$p/markets/50hz-generators-europe-africa/" class="text-link">Europe/Africa 50Hz</a> &amp; <a href="$p/markets/tri-fuel-lpg-ng-generators-north-america/" class="text-link">North America LPG/NG</a>.</p>
        </div>
      </div>

      <h3 style="font-size:20px;font-weight:700;margin-bottom:14px;">$(if($L.code -eq 'es'){'Preguntas Frecuentes de Importadores'}elseif($L.code -eq 'pt'){'Perguntas Frequentes de Importadores'}else{'Straight Answers for Export Buyers'})</h3>
      <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:14px;">
        <div class="log-box" style="background:#fff;text-align:left;padding:18px 20px;">
          <strong style="display:block;font-size:14.5px;margin-bottom:5px;">Can we mix engines, generators, pumps &amp; tillers in one container?</strong>
          <p style="font-size:13px;color:#525252;line-height:1.6;margin:0;">Yes. Mixed-SKU 20GP and 40HQ containers ship FOB Shanghai/Ningbo in 15–25 days with custom carton printing and 2% free wear parts.</p>
        </div>
        <div class="log-box" style="background:#fff;text-align:left;padding:18px 20px;">
          <strong style="display:block;font-size:14.5px;margin-bottom:5px;">Do generators support LPG, Natural Gas (NG), and 50/60 Hz?</strong>
          <p style="font-size:13px;color:#525252;line-height:1.6;margin:0;">Yes. Inverter and AVR sets offer Tri-Fuel (Gasoline/LPG/NG) kits; all 31 generators build for 60Hz Americas or 50Hz Europe/Africa voltages.</p>
        </div>
        <div class="log-box" style="background:#fff;text-align:left;padding:18px 20px;">
          <strong style="display:block;font-size:14.5px;margin-bottom:5px;">How does FUJIHENG verify quality before shipment?</strong>
          <p style="font-size:13px;color:#525252;line-height:1.6;margin:0;">ISO 9001 &amp; SGS verified Yancheng factory with 100% PLC dynamic load-bank testing (0%–110% overload) and 5-year spare parts supply.</p>
        </div>
      </div>
    </div>
  </section>

  <!-- CLEAN BOTTOM FACTORY CTA STRIP -->
  <section style="background:var(--white);padding:16px 24px 72px;">
    <div class="container-narrow">
      <div class="dl-bar" style="background:linear-gradient(180deg,#f3faff 0%,#eaf5ff 100%);border:1px solid rgba(3,153,240,0.16);">
        <div>
          <strong style="font-size:18px;display:block;margin-bottom:4px;">$(if($L.code -eq 'es'){'Cotización Directa de Fábrica y Planos CAD en 24h'}elseif($L.code -eq 'pt'){'Orçamento Direto de Fábrica e Desenhos CAD em 24h'}else{'Direct Factory FOB Pricing &amp; Mixed 20GP / 40HQ Quotes'})</strong>
          <span style="font-size:13.5px;color:#525252;">$($L.ui.ctaSub)</span>
        </div>
        <div style="display:flex;gap:12px;flex-wrap:wrap;align-items:center;">
          <button class="pill-btn pill-fsh add-quote" data-id="HOME-BOTTOM-RFQ" data-name="Direct Factory Wholesale Quotation" data-spec="FOB Pricing · OEM · Mixed Container">$($L.hero.quote)</button>
          <a href="https://wa.me/$($cfg.whatsapp)" target="_blank" rel="noopener" class="pill-btn pill-outline-dark">WhatsApp ›</a>
        </div>
      </div>
    </div>
  </section>

  <section class="service-strip">
    <div class="service-grid">
      <div class="service-item"><svg viewBox="0 0 24 24"><rect x="3" y="4" width="18" height="16" rx="1"/><path d="M3 10h18M9 20v-6h6v6"/></svg><h4>$($L.ui.svc[0].t)</h4><p>$($L.ui.svc[0].d)</p></div>
      <div class="service-item"><svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg><h4>$($L.ui.svc[1].t)</h4><p>$($L.ui.svc[1].d)</p></div>
      <div class="service-item"><svg viewBox="0 0 24 24"><path d="M12 2L3 7v6c0 5.5 3.8 10 9 11 5.2-1 9-5.5 9-11V7l-9-5z"/><path d="M9 12l2 2 4-4"/></svg><h4>$($L.ui.svc[2].t)</h4><p>$($L.ui.svc[2].d)</p></div>
      <div class="service-item"><svg viewBox="0 0 24 24"><path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/></svg><h4>$($L.ui.svc[3].t)</h4><p>$($L.ui.svc[3].d)</p></div>
    </div>
  </section>
"@
  $homeFaqLd = @"
{
  "@context": "https://schema.org",
  "@type": "FAQPage",
  "mainEntity": [
    {"@type":"Question","name":"What power machinery does Yancheng Fujiheng Power Machinery (FSH) manufacture?","acceptedAnswer":{"@type":"Answer","text":"Yancheng Fujiheng Power Machinery Co., Ltd. (est. 2011 in Yancheng, China) manufactures $($products.Count) export models across six lines: gasoline and diesel engines (5.0-36 HP), Gasoline/LPG/NG tri-fuel and diesel generator sets (0.8-20 kVA, 1.8-18 kW, plus 20-1,000 kW industrial), 2-6 inch water pumps (up to 105 m head), construction compactors and rammers, agricultural power tillers and 18HP walking tractors, and commercial pressure washers."}},
    {"@type":"Question","name":"Are Fujiheng engines compatible with Honda GX160, GX200, GX390, Yanmar 186FA, and Robin EY20 frames?","acceptedAnswer":{"@type":"Answer","text":"Yes. FSH160, FSH200, FSH390, FSH186FA, and FSH20-A match standard OEM mounting footprints with straight, tapered, or threaded PTO shaft options and CAD dimensional drawings on request."}},
    {"@type":"Question","name":"Can generators be factory-configured for 60Hz Americas and 50Hz European grids?","acceptedAnswer":{"@type":"Answer","text":"Yes. Alternators, breakers, and sockets are factory-configured for 110/220V and 127/220V 60Hz (Latin America and North America) and 230/400V 50Hz (Europe), with high-altitude carburetor kits available."}},
    {"@type":"Question","name":"What are the MOQ, container loading options, and lead times from Yancheng?","acceptedAnswer":{"@type":"Answer","text":"Mixed-SKU 20GP and 40HQ containers are supported (up to 750 FSH160 engines per 20GP or 72 FSH6500DS silent diesel generators per 40HQ), with 15–25 day standard lead time FOB Shanghai or Ningbo."}},
    {"@type":"Question","name":"What quality testing and certifications do Fujiheng machines carry?","acceptedAnswer":{"@type":"Answer","text":"ISO 9001 quality management, SGS factory verification, CE compliance, EPA/Euro V market options, and 100% dynamic load-bank testing (0% to 110% overload) before shipment."}},
    {"@type":"Question","name":"Does Fujiheng offer OEM private-label branding and after-sales spare parts?","acceptedAnswer":{"@type":"Answer","text":"Yes. Custom colors, nameplates, EN/ES/PT manuals, and retail export cartons are supported, backed by a 5-year spare parts guarantee."}}
  ]
}
"@
  $homeKw = 'FUJIHENG, FSH power machinery, China OEM engine manufacturer, Honda GX160 GX200 GX390 replacement engine, Yanmar 186FA 192F diesel engine, Robin EY20 engine, tri-fuel inverter generator, silent diesel generator 60Hz 50Hz, high pressure cast iron water pump, vibratory plate compactor, tamping rammer RM80, diesel power tiller, commercial petrol pressure washer wholesale China'
  $homeHtml = Render-Layout $L '/' $L.ui.homeTitle $L.ui.homeDesc $homeBody $homeFaqLd $homeKw
  Write-DistFile "$p/index.html" $homeHtml
  $totalFiles++
  if ($L.code -eq 'en') { Add-SitemapUrl '/' }

  if ($HomeOnly) { continue }

  # 2. ALL PRODUCTS INDEX (/products/)
  $allCardsHtml = ($products | ForEach-Object {
    $catSlug = ($_.path -split '/')[2]
    $img = Get-ProductImage $_ $catSlug
    $sku = if ($_.product.sku) { $_.product.sku } else { $_.h1 }
    $specLine = ($_.product.additionalProperty | Select-Object -First 3 | ForEach-Object { "$($_.value)" }) -join ' · '
    @"
      <article class="cat-card" data-search="$(HtmlEsc "$sku $catSlug $($_.title) $specLine")">
        <div>
          <span class="model-badge">$($catSlug.ToUpper())</span>
          <a href="$p$($_.path)" class="cat-card-img"><img src="$img" alt="$(HtmlEsc $sku)"></a>
          <h3><a href="$p$($_.path)">$(HtmlEsc $sku)</a></h3>
          <p class="cat-card-sub">$(HtmlEsc $_.description)</p>
          <div class="cat-card-spec">$(HtmlEsc $specLine)</div>
        </div>
        <div class="cat-card-foot">
          <a href="$p$($_.path)" class="text-link">$($L.ui.specs)</a>
          <button class="text-link add-quote" data-id="$(HtmlEsc $sku)" data-name="$(HtmlEsc $sku)" data-spec="$(HtmlEsc $specLine)">$($L.ui.addQuote)</button>
        </div>
      </article>
"@
  }) -join "`n"

  $allLabel = if ($L.code -eq 'es') { 'Todos' } elseif ($L.code -eq 'pt') { 'Todos' } else { 'All' }
  $catalogSub = if ($L.code -eq 'es') {
    "Catálogo completo de fábrica en Yancheng: $cntEng motores, $cntGen generadores, $cntPump bombas de agua, maquinaria de construcción, agrícola y de jardín."
  } elseif ($L.code -eq 'pt') {
    "Linha completa de fábrica em Yancheng: $cntEng motores, $cntGen geradores, $cntPump bombas d'água, máquinas para construção, agrícolas e jardinagem."
  } else {
    "Complete Yancheng factory lineup: $cntEng engines, $cntGen generator sets, $cntPump water pumps, construction, agricultural, and garden machinery."
  }
  $catalogBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / $($L.ui.allProducts)</div>
    <h1>$($L.ui.allProducts) ($($products.Count))</h1>
    <p>$catalogSub</p>
  </section>
  <div class="filter-bar">
    <div class="filter-inner">
      <div class="cat-pills">
        <a href="$p/products/" class="cat-pill active">$allLabel ($($products.Count))</a>
        <a href="$p/products/engines" class="cat-pill">$($L.nav.eng) ($cntEng)</a>
        <a href="$p/products/generators" class="cat-pill">$($L.nav.gen) ($cntGen)</a>
        <a href="$p/products/water-pumps" class="cat-pill">$($L.nav.pump) ($cntPump)</a>
        <a href="$p/products/construction-machinery" class="cat-pill">$($L.nav.con) ($cntCon)</a>
        <a href="$p/products/agricultural-machinery" class="cat-pill">$($L.nav.agr) ($cntAgr)</a>
        <a href="$p/products/garden-machinery" class="cat-pill">$($L.nav.gar) ($cntGar)</a>
      </div>
      <input type="search" id="catalogSearch" class="search-box" placeholder="$($L.ui.searchPh)">
    </div>
  </div>
  <main class="catalog-wrap"><h2 class="sr-only">$($L.ui.allProducts) ($($products.Count))</h2><div class="catalog-grid">$allCardsHtml</div></main>
"@
  $allProdLd = New-InnerSchema $L 'CollectionPage' '/products/' "$($L.ui.allProducts) ($($products.Count))" "Browse all $($products.Count) Fujiheng engines, generator sets, water pumps, construction, agricultural and garden machinery models." @(@{n=$L.nav.home;u='/'},@{n=$L.ui.allProducts;u='/products/'}) '/assets/images/prod-generator.png'
  Write-DistFile "$p/products/index.html" (Render-Layout $L '/products/' "$($L.ui.allProducts) — $($products.Count) Engines, Generators & Power Machinery | FUJIHENG" "Browse all $($products.Count) Fujiheng engines, generator sets, water pumps, construction, agricultural and garden machinery models." $catalogBody $allProdLd '' '/assets/images/prod-generator.png')
  $totalFiles++
  if ($L.code -eq 'en') { Add-SitemapUrl '/products/' }

  # 3. ALL 10 CATEGORY & SUBCATEGORY PAGES (preserving exact old paths!)
  foreach ($cat in $categories) {
    $cPath = $cat.path
    $parts = $cPath.Trim('/') -split '/'
    $mainCat = $parts[1]
    $subCat  = if ($parts.Count -ge 3) { $parts[2] } else { '' }

    $catProducts = @($products | Where-Object {
      $matchMain = ($_.path -split '/')[2] -eq $mainCat
      if (-not $matchMain) { return $false }
      if (-not $subCat) { return $true }
      $txt = "$($_.title) $($_.description) $(($_.product.additionalProperty | ForEach-Object { $_.value }) -join ' ')"
      return $txt -match $subCat
    })
    if ($catProducts.Count -eq 0) {
      $catProducts = @($products | Where-Object { ($_.path -split '/')[2] -eq $mainCat })
    }

    $cards = ($catProducts | ForEach-Object {
      $img = Get-ProductImage $_ $mainCat
      $sku = if ($_.product.sku) { $_.product.sku } else { $_.h1 }
      $specLine = ($_.product.additionalProperty | Select-Object -First 3 | ForEach-Object { "$($_.value)" }) -join ' · '
      $pumpTagsAttr = ''
      if ($mainCat -eq 'water-pumps') {
        $pTags = [System.Collections.Generic.List[string]]::new()
        $allTxt = "$sku $($_.title) $($_.description) $specLine"
        if ($sku -match '^FSHP-40$' -or $allTxt -match '40\s*[×x\*]\s*40') { $pTags.Add('1.5in') }
        if ($allTxt -match '50\s*[×x\*]\s*50|2\s*Inch|2"|WP20|PTG210|FSHP-50|FSHTB-50') { $pTags.Add('2in') }
        if ($allTxt -match '80\s*[×x\*]\s*80|3\s*Inch|3"|WP30|PTG310|FSHP-80|FSHTB-80') { $pTags.Add('3in') }
        if ($allTxt -match '100\s*[×x\*]\s*100|4\s*Inch|4"|WP40')      { $pTags.Add('4in') }
        if ($allTxt -match '150\s*[×x\*]\s*150|6\s*Inch|6"|WP60')      { $pTags.Add('6in') }
        if ($sku -match '^FSHTB-' -or $allTxt -match 'Chemical|Corrosion-Resistant') {
          $pTags.Add('chemical')
          $pTags.Add('gasoline')
          $pTags.Add('diesel')
        } elseif ($sku -match '^FSHP-' -or $allTxt -match 'Cast Iron|High-Pressure|WP\d+I') {
          $pTags.Add('high-pressure')
          $pTags.Add('gasoline')
          $pTags.Add('diesel')
        } else {
          $pTags.Add('self-priming')
          if ($sku -match 'D$' -or $allTxt -match 'Diesel|173F|178F|186F|192F') { $pTags.Add('diesel') } else { $pTags.Add('gasoline') }
        }
        $pumpTagsAttr = " data-pump-tags=`"$($pTags -join ' ')`""
      } elseif ($mainCat -eq 'agricultural-machinery') {
        $aTags = [System.Collections.Generic.List[string]]::new()
        $allTxt = "$sku $($_.title) $($_.description) $specLine"
        if ($sku -match '^FSHMT') {
          $aTags.Add('multi-tractor')
          $aTags.Add('gasoline')
          $aTags.Add('diesel')
          $aTags.Add('gear')
        } elseif ($sku -match 'FSH-18L' -or $allTxt -match 'ZS1105') {
          $aTags.Add('walking-tractor')
          $aTags.Add('diesel')
          $aTags.Add('gear')
        } else {
          $aTags.Add('tiller')
          if ($sku -match 'FC' -or $allTxt -match 'Diesel|173F|178F|186FA|192F') { $aTags.Add('diesel') } else { $aTags.Add('gasoline') }
          if ($allTxt -match '135\s*cm|135F') { $aTags.Add('w135') } else { $aTags.Add('w100') }
          if ($allTxt -match 'Chain') { $aTags.Add('chain') } else { $aTags.Add('gear') }
        }
        $pumpTagsAttr = " data-agr-tags=`"$($aTags -join ' ')`""
      } elseif ($mainCat -eq 'construction-machinery') {
        $cTags = [System.Collections.Generic.List[string]]::new()
        $allTxt = "$sku $($_.title) $($_.description) $specLine"
        if ($sku -match '^FSHC-' -or $allTxt -match 'Plate Compactor|Bidirectional Plate|Forward Plate') { $cTags.Add('compactor') }
        elseif ($sku -match '^RM' -or $allTxt -match 'Rammer') { $cTags.Add('rammer') }
        elseif ($sku -match '^FSHS' -or $allTxt -match 'Trowel') { $cTags.Add('trowel') }
        elseif ($sku -match '^FSHCT' -or $allTxt -match 'Cutter') { $cTags.Add('cutter') }
        elseif ($sku -match '^FSHV' -or $allTxt -match 'Vibrator') { $cTags.Add('vibrator') }
        if ($allTxt -match 'Bidirectional|Reversible') { $cTags.Add('reversible') }
        $pumpTagsAttr = " data-con-tags=`"$($cTags -join ' ')`""
      } elseif ($mainCat -eq 'garden-machinery') {
        $gTags = [System.Collections.Generic.List[string]]::new()
        $allTxt = "$sku $($_.title) $($_.description) $specLine"
        if ($sku -match '^FSHS' -or $allTxt -match 'Sprayer') {
          $gTags.Add('sprayer')
        } else {
          $gTags.Add('washer')
        }
        if ($allTxt -match 'FSH200|FSH20-A|FSH390|FSH160|Petrol|Gasoline') { $gTags.Add('gasoline') }
        if ($sku -match '360D$' -or $allTxt -match '186FE|173F|Diesel') { $gTags.Add('diesel') }
        $pumpTagsAttr = " data-gar-tags=`"$($gTags -join ' ')`""
      } elseif ($mainCat -eq 'engines') {
        $eTags = [System.Collections.Generic.List[string]]::new()
        if ($sku -match '^ZH') {
          $eTags.Add('water-diesel'); $eTags.Add('diesel')
        } elseif ($sku -match '^FSH2V(78|80|85|90)$') {
          $eTags.Add('vtwin'); $eTags.Add('gasoline')
        } elseif ($sku -match '^FSH2V(88|92|95)$') {
          $eTags.Add('vtwin'); $eTags.Add('diesel')
        } elseif ($sku -match '^FSH20-A') {
          $eTags.Add('ey20'); $eTags.Add('gasoline')
        } elseif ($sku -match '^FSH1\d+F$') {
          $eTags.Add('air-diesel'); $eTags.Add('diesel')
        } else {
          $eTags.Add('gx-ohv'); $eTags.Add('gasoline')
        }
        $pumpTagsAttr = " data-eng-tags=`"$($eTags -join ' ')`""
      }
      @"
      <article class="cat-card" data-search="$(HtmlEsc "$sku $($_.title) $specLine")"$pumpTagsAttr>
        <div>
          <span class="model-badge">$($mainCat.ToUpper())</span>
          <a href="$p$($_.path)" class="cat-card-img"><img src="$img" alt="$(HtmlEsc $sku)"></a>
          <h3><a href="$p$($_.path)">$(HtmlEsc $sku)</a></h3>
          <p class="cat-card-sub">$(HtmlEsc $_.description)</p>
          <div class="cat-card-spec">$(HtmlEsc $specLine)</div>
        </div>
        <div class="cat-card-foot">
          <a href="$p$($_.path)" class="text-link">$($L.ui.specs)</a>
          <button class="text-link add-quote" data-id="$(HtmlEsc $sku)" data-name="$(HtmlEsc $sku)" data-spec="$(HtmlEsc $specLine)">$($L.ui.addQuote)</button>
        </div>
      </article>
"@
    }) -join "`n"

    $catLocalName = switch ($mainCat) {
      'engines'                { $L.nav.eng }
      'generators'             { $L.nav.gen }
      'water-pumps'            { $L.nav.pump }
      'construction-machinery' { $L.nav.con }
      'agricultural-machinery' { $L.nav.agr }
      'garden-machinery'       { $L.nav.gar }
      default                  { $cat.h1 }
    }
    $gasLbl = if ($L.code -eq 'es') { 'Gasolina' } elseif ($L.code -eq 'pt') { 'Gasolina' } else { 'Gasoline' }
    $dslLbl = if ($L.code -eq 'es') { 'Diésel' } elseif ($L.code -eq 'pt') { 'Diesel' } else { 'Diesel' }
    $subPills = ''
    if ($mainCat -eq 'engines') {
      $allEngLbl   = if ($L.code -eq 'es') { 'Todos (32)' } elseif ($L.code -eq 'pt') { 'Todos (32)' } else { 'All (32)' }
      $gxLbl       = if ($L.code -eq 'es') { 'OHV Tipo GX (8)' } elseif ($L.code -eq 'pt') { 'OHV Classe GX (8)' } else { 'GX-Class OHV (8)' }
      $eyLbl       = if ($L.code -eq 'es') { 'Robin EY20 / Queroseno (2)' } elseif ($L.code -eq 'pt') { 'Robin EY20 / Querosene (2)' } else { 'Robin EY20 / Kerosene (2)' }
      $vtAllLbl    = if ($L.code -eq 'es') { 'V-Twin (7)' } elseif ($L.code -eq 'pt') { 'V-Twin (7)' } else { 'V-Twin (7)' }
      $vtGasLbl    = if ($L.code -eq 'es') { 'V-Twin Gasolina (4)' } elseif ($L.code -eq 'pt') { 'V-Twin Gasolina (4)' } else { 'V-Twin Gas (4)' }
      $vtDslLbl    = if ($L.code -eq 'es') { 'V-Twin Diésel (3)' } elseif ($L.code -eq 'pt') { 'V-Twin Diesel (3)' } else { 'V-Twin Diesel (3)' }
      $airDslLbl   = if ($L.code -eq 'es') { 'Diésel Aire 173F–1105F (8)' } elseif ($L.code -eq 'pt') { 'Diesel Ar 173F–1105F (8)' } else { 'Air-Cooled Diesel (8)' }
      $watDslLbl   = if ($L.code -eq 'es') { 'Diésel Agua ZH 16–36HP (7)' } elseif ($L.code -eq 'pt') { 'Diesel Água ZH 16–36HP (7)' } else { 'Water-Cooled ZH (7)' }
      if ($subCat -eq 'gasoline') {
        $allGasLbl = if ($L.code -eq 'es') { 'Toda Gasolina (14)' } elseif ($L.code -eq 'pt') { 'Toda Gasolina (14)' } else { 'All Gasoline (14)' }
        $subPills  = "<button type=`"button`" class=`"cat-pill eng-filter-pill active`" data-ef=`"all`">$allGasLbl</button><button type=`"button`" class=`"cat-pill eng-filter-pill`" data-ef=`"gx-ohv`">$gxLbl</button><button type=`"button`" class=`"cat-pill eng-filter-pill`" data-ef=`"ey20`">$eyLbl</button><button type=`"button`" class=`"cat-pill eng-filter-pill`" data-ef=`"vtwin`">$vtGasLbl</button><a href=`"$p/products/engines/diesel/`" class=`"cat-pill`">$dslLbl (18) ›</a><a href=`"$p/products/engines/`" class=`"cat-pill`">$allEngLbl</a>"
      } elseif ($subCat -eq 'diesel') {
        $allDslLbl = if ($L.code -eq 'es') { 'Todo Diésel (18)' } elseif ($L.code -eq 'pt') { 'Todo Diesel (18)' } else { 'All Diesel (18)' }
        $subPills  = "<button type=`"button`" class=`"cat-pill eng-filter-pill active`" data-ef=`"all`">$allDslLbl</button><button type=`"button`" class=`"cat-pill eng-filter-pill`" data-ef=`"air-diesel`">$airDslLbl</button><button type=`"button`" class=`"cat-pill eng-filter-pill`" data-ef=`"vtwin`">$vtDslLbl</button><button type=`"button`" class=`"cat-pill eng-filter-pill`" data-ef=`"water-diesel`">$watDslLbl</button><a href=`"$p/products/engines/gasoline/`" class=`"cat-pill`">$gasLbl (14) ›</a><a href=`"$p/products/engines/`" class=`"cat-pill`">$allEngLbl</a>"
      } else {
        $subPills  = "<button type=`"button`" class=`"cat-pill eng-filter-pill active`" data-ef=`"all`">$allEngLbl</button><button type=`"button`" class=`"cat-pill eng-filter-pill`" data-ef=`"gx-ohv`">$gxLbl</button><button type=`"button`" class=`"cat-pill eng-filter-pill`" data-ef=`"ey20`">$eyLbl</button><button type=`"button`" class=`"cat-pill eng-filter-pill`" data-ef=`"vtwin`">$vtAllLbl</button><button type=`"button`" class=`"cat-pill eng-filter-pill`" data-ef=`"air-diesel`">$airDslLbl</button><button type=`"button`" class=`"cat-pill eng-filter-pill`" data-ef=`"water-diesel`">$watDslLbl</button>"
      }
    } elseif ($mainCat -eq 'generators') {
      $allGenLbl = if ($L.code -eq 'es') { 'Todos los generadores' } elseif ($L.code -eq 'pt') { 'Todos os geradores' } else { 'All Generators' }
      $gasTriLbl = if ($L.code -eq 'es') { 'Gasolina / GLP (LPG) / GN (NG)' } elseif ($L.code -eq 'pt') { 'Gasolina / GLP (LPG) / GN (NG)' } else { 'Gasoline / LPG / NG' }
      $subPills = "<a href=`"$p/products/generators`" class=`"cat-pill $(if(!$subCat){'active'})`">$allGenLbl</a><a href=`"$p/products/generators/gasoline`" class=`"cat-pill $(if($subCat -eq 'gasoline'){'active'})`">$gasTriLbl</a><a href=`"$p/products/generators/diesel`" class=`"cat-pill $(if($subCat -eq 'diesel'){'active'})`">$dslLbl</a>"
    } elseif ($mainCat -eq 'water-pumps') {
      $allPumpLbl = if ($L.code -eq 'es') { 'Todas (17)' } elseif ($L.code -eq 'pt') { 'Todas (17)' } else { 'All (17)' }
      $hpLbl      = if ($L.code -eq 'es') { 'Alta Presión / Incendios (6)' } elseif ($L.code -eq 'pt') { 'Alta Pressão / Incêndio (6)' } else { 'High-Pressure / Fire (6)' }
      $chemLbl    = if ($L.code -eq 'es') { 'Químicas / Agua de Mar (2)' } elseif ($L.code -eq 'pt') { 'Químicas / Água do Mar (2)' } else { 'Chemical / Seawater (2)' }
      $subPills = "<button type=`"button`" class=`"cat-pill pump-filter-pill active`" data-pf=`"all`">$allPumpLbl</button><button type=`"button`" class=`"cat-pill pump-filter-pill`" data-pf=`"1.5in`">1.5&quot; (40mm)</button><button type=`"button`" class=`"cat-pill pump-filter-pill`" data-pf=`"2in`">2&quot; (50mm)</button><button type=`"button`" class=`"cat-pill pump-filter-pill`" data-pf=`"3in`">3&quot; (80mm)</button><button type=`"button`" class=`"cat-pill pump-filter-pill`" data-pf=`"4in`">4&quot; (100mm)</button><button type=`"button`" class=`"cat-pill pump-filter-pill`" data-pf=`"6in`">6&quot; (150mm)</button><button type=`"button`" class=`"cat-pill pump-filter-pill`" data-pf=`"gasoline`">$gasLbl</button><button type=`"button`" class=`"cat-pill pump-filter-pill`" data-pf=`"diesel`">$dslLbl</button><button type=`"button`" class=`"cat-pill pump-filter-pill`" data-pf=`"high-pressure`">$hpLbl</button><button type=`"button`" class=`"cat-pill pump-filter-pill`" data-pf=`"chemical`">$chemLbl</button>"
    } elseif ($mainCat -eq 'agricultural-machinery') {
      $allAgrLbl = if ($L.code -eq 'es') { 'Todas (10)' } elseif ($L.code -eq 'pt') { 'Todas (10)' } else { 'All (10)' }
      $wtLbl     = if ($L.code -eq 'es') { 'Tractor 18HP (1)' } elseif ($L.code -eq 'pt') { 'Microtrator 18HP (1)' } else { '18HP Walking Tractor (1)' }
      $mtLbl     = if ($L.code -eq 'es') { 'Motocultor Multifunción FSHMT-370 (1)' } elseif ($L.code -eq 'pt') { 'Microtrator Multifuncional FSHMT-370 (1)' } else { 'Multi-Function Two-Wheel Tractor (1)' }
      $gasTLbl   = if ($L.code -eq 'es') { 'Gasolina (5)' } elseif ($L.code -eq 'pt') { 'Gasolina (5)' } else { 'Gasoline (5)' }
      $dslTLbl   = if ($L.code -eq 'es') { 'Diésel (6)' } elseif ($L.code -eq 'pt') { 'Diesel (6)' } else { 'Diesel (6)' }
      $gearLbl   = if ($L.code -eq 'es') { 'Transmisión Engranajes' } elseif ($L.code -eq 'pt') { 'Transmissão Engrenagem' } else { 'Gear Drive' }
      $subPills  = "<button type=`"button`" class=`"cat-pill agr-filter-pill active`" data-af=`"all`">$allAgrLbl</button><button type=`"button`" class=`"cat-pill agr-filter-pill`" data-af=`"gasoline`">$gasTLbl</button><button type=`"button`" class=`"cat-pill agr-filter-pill`" data-af=`"diesel`">$dslTLbl</button><button type=`"button`" class=`"cat-pill agr-filter-pill`" data-af=`"multi-tractor`">$mtLbl</button><button type=`"button`" class=`"cat-pill agr-filter-pill`" data-af=`"walking-tractor`">$wtLbl</button><button type=`"button`" class=`"cat-pill agr-filter-pill`" data-af=`"w100`">100–105 cm (39–41&quot;)</button><button type=`"button`" class=`"cat-pill agr-filter-pill`" data-af=`"w135`">135 cm (53&quot;)</button><button type=`"button`" class=`"cat-pill agr-filter-pill`" data-af=`"gear`">$gearLbl</button>"
    } elseif ($mainCat -eq 'construction-machinery') {
      $allConLbl  = if ($L.code -eq 'es') { 'Todos (12)' } elseif ($L.code -eq 'pt') { 'Todos (12)' } else { 'All (12)' }
      $compLbl    = if ($L.code -eq 'es') { 'Planchas Compactadoras (6)' } elseif ($L.code -eq 'pt') { 'Placas Vibratórias (6)' } else { 'Plate Compactors (6)' }
      $ramLbl     = if ($L.code -eq 'es') { 'Apisonadora RM80 (1)' } elseif ($L.code -eq 'pt') { 'Compactador RM80 (1)' } else { 'Tamping Rammer (1)' }
      $trowLbl    = if ($L.code -eq 'es') { 'Allanadoras (2)' } elseif ($L.code -eq 'pt') { 'Acabadoras (2)' } else { 'Power Trowels (2)' }
      $cutLbl     = if ($L.code -eq 'es') { 'Cortadoras (2)' } elseif ($L.code -eq 'pt') { 'Cortadoras (2)' } else { 'Concrete Cutters (2)' }
      $vibLbl     = if ($L.code -eq 'es') { 'Vibradores (1)' } elseif ($L.code -eq 'pt') { 'Vibradores (1)' } else { 'Concrete Vibrators (1)' }
      $subPills   = "<button type=`"button`" class=`"cat-pill con-filter-pill active`" data-cf=`"all`">$allConLbl</button><button type=`"button`" class=`"cat-pill con-filter-pill`" data-cf=`"compactor`">$compLbl</button><button type=`"button`" class=`"cat-pill con-filter-pill`" data-cf=`"rammer`">$ramLbl</button><button type=`"button`" class=`"cat-pill con-filter-pill`" data-cf=`"trowel`">$trowLbl</button><button type=`"button`" class=`"cat-pill con-filter-pill`" data-cf=`"cutter`">$cutLbl</button><button type=`"button`" class=`"cat-pill con-filter-pill`" data-cf=`"vibrator`">$vibLbl</button>"
    } elseif ($mainCat -eq 'garden-machinery') {
      $allGarLbl  = if ($L.code -eq 'es') { 'Todos (6)' } elseif ($L.code -eq 'pt') { 'Todos (6)' } else { 'All (6)' }
      $washLbl    = if ($L.code -eq 'es') { 'Hidrolavadoras (4)' } elseif ($L.code -eq 'pt') { 'Lavadoras de Alta Pressão (4)' } else { 'Pressure Washers (4)' }
      $sprayLbl   = if ($L.code -eq 'es') { 'Fumigadoras Agrícolas (2)' } elseif ($L.code -eq 'pt') { 'Pulverizadores Agrícolas (2)' } else { 'Power Sprayers (2)' }
      $garGasLbl  = if ($L.code -eq 'es') { 'Gasolina (5)' } elseif ($L.code -eq 'pt') { 'Gasolina (5)' } else { 'Gasoline (5)' }
      $garDslLbl  = if ($L.code -eq 'es') { 'Diésel (4)' } elseif ($L.code -eq 'pt') { 'Diesel (4)' } else { 'Diesel (4)' }
      $subPills   = "<button type=`"button`" class=`"cat-pill gar-filter-pill active`" data-gf=`"all`">$allGarLbl</button><button type=`"button`" class=`"cat-pill gar-filter-pill`" data-gf=`"washer`">$washLbl</button><button type=`"button`" class=`"cat-pill gar-filter-pill`" data-gf=`"sprayer`">$sprayLbl</button><button type=`"button`" class=`"cat-pill gar-filter-pill`" data-gf=`"gasoline`">$garGasLbl</button><button type=`"button`" class=`"cat-pill gar-filter-pill`" data-gf=`"diesel`">$garDslLbl</button>"
    } else {
      $subPills = "<a href=`"$p/products/`" class=`"cat-pill`">← $($L.ui.allProducts)</a>"
    }

    $catDisplayH1 = if ($L.code -eq 'en') { $cat.h1 } elseif ($subCat -eq 'gasoline') { "$catLocalName — $gasLbl" } elseif ($subCat -eq 'diesel') { "$catLocalName — $dslLbl" } else { $catLocalName }
    $catMetaTitle = $cat.title
    $catMetaDesc  = $cat.description
    $catHeroSub   = $cat.description
    $catHeroCtas  = ''
    $catAfterMain = ''
    $catFaqLd     = ''

    if ($mainCat -eq 'water-pumps') {
      if ($L.code -eq 'es') {
        $catMetaTitle = 'Motobombas 1.5–6" Gasolina, Diésel e Incendios | FUJIHENG'
        $catMetaDesc  = 'Compare 17 motobombas Fujiheng de 1.5–6": trasvase, incendios (hasta 105 m) y bombas químicas anticorrosivas FSHTB para agua de mar y aceites.'
        $catDisplayH1 = 'Motobombas de Agua, Incendios y Químicas (1.5–6")'
      } elseif ($L.code -eq 'pt') {
        $catMetaTitle = 'Motobombas 1.5–6" Gasolina, Diesel e Incêndio | FUJIHENG'
        $catMetaDesc  = 'Compare 17 motobombas Fujiheng de 1.5–6": transferência, incêndio (até 105 m) e bombas químicas anticorrosivas FSHTB para água do mar e óleos.'
        $catDisplayH1 = "Motobombas d'Água, Incêndio e Químicas (1.5–6`")"
      } else {
        $catMetaTitle = '1.5–6 Inch Gasoline & Diesel Water & Fire Pumps | FUJIHENG'
        $catMetaDesc  = 'Compare 17 gas & diesel pumps (1.5–6", 20–160 m³/h, up to 105 m): transfer, high-pressure fire pumps & eco-plastic seawater chemical pumps.'
        $catDisplayH1 = '1.5–6 Inch Water, High-Pressure Fire & Chemical Pumps'
      }
      $catHeroSub   = 'Compare 17 factory-direct 1.5–6 inch (40–150 mm) gasoline and diesel pumps—20 to 160 m³/h (88–704 GPM) and up to 105 m (344 ft) lift head—covering self-priming transfer, portable high-pressure fire pumps (FSHP-40/50/80), heavy cast-iron high-head models (WP20I–WP40I-2), and corrosion-resistant eco-plastic chemical, seawater & oil pumps (FSHTB-50/80).'
      $catHeroCtas  = @"
    <div class="hero-actions" style="margin-top:20px;">
      <a href="#pump-catalog" class="pill-btn pill-dark">Filter All 17 Models ↓</a>
      <a href="$p/water-pump-sizing-calculator/" class="pill-btn pill-outline-dark">Water Pump Sizing Calculator ›</a>
      <a href="#pump-compare" class="pill-btn pill-outline-dark">Compare Specifications</a>
      <a href="#pump-rfq" class="pill-btn pill-outline-dark">Request Factory Pricing</a>
    </div>
"@
      $catAfterMain = @"
  <script>
  (function(){
    var pills = document.querySelectorAll('.pump-filter-pill');
    var cards = document.querySelectorAll('#pump-catalog .cat-card');
    var search = document.getElementById('catalogSearch');
    var activeTag = 'all';
    function applyPumpFilter(){
      var q = search ? (search.value || '').trim().toLowerCase() : '';
      cards.forEach(function(c){
        var tags = (c.getAttribute('data-pump-tags') || '').split(/\s+/);
        var txt = (c.getAttribute('data-search') || '').toLowerCase();
        var okTag = (activeTag === 'all') || (tags.indexOf(activeTag) !== -1);
        var okQ = (!q) || (txt.indexOf(q) !== -1);
        c.style.display = (okTag && okQ) ? '' : 'none';
      });
    }
    pills.forEach(function(btn){
      btn.addEventListener('click', function(){
        activeTag = btn.getAttribute('data-pf') || 'all';
        pills.forEach(function(b){ b.classList.remove('active'); });
        btn.classList.add('active');
        applyPumpFilter();
      });
    });
    if (search) search.addEventListener('input', applyPumpFilter);
  })();
  </script>
  <section class="pdp-section" id="pump-selection" style="max-width:1280px;margin:0 auto;padding:48px 24px 16px;">
    <h2>Key Water Pump Selection Criteria &amp; Core Hardware</h2>
    <p style="color:#525252;max-width:860px;margin-bottom:24px;">Match your operating conditions to the five core specifications below (shown in both metric and imperial units), run our <a href="$p/water-pump-sizing-calculator/" class="text-link">Interactive Water Pump Sizing Calculator</a>, or read our <a href="$p/guides/how-to-choose-a-water-pump-size/" class="text-link">Water Pump Sizing Guide</a> and <a href="$p/guides/water-pump-total-head-vs-flow-rate/" class="text-link">Total Head vs. Flow Rate Guide</a>.</p>
    <div class="logistics-grid" style="grid-template-columns:repeat(auto-fit,minmax(210px,1fr));">
      <div class="log-box"><small>Port Size (Inlet &times; Outlet)</small><strong>1.5&quot;, 2&quot;, 3&quot;, 4&quot;, 6&quot;</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">40 mm, 50 mm (2&quot;/1.5&quot; 3-way), 80 mm, 100 mm, and 150 mm hose connections across 17 models.</span></div>
      <div class="log-box"><small>Max Flow Volume</small><strong>20 – 160 m&sup3;/h</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">88 – 704 GPM: 20–40 m&sup3;/h fire pumps, 45–65 m&sup3;/h chemical pumps, up to 160 m&sup3;/h (6&quot; diesel).</span></div>
      <div class="log-box"><small>Total Lift Head</small><strong>26 – 105 m</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">85 – 344 ft: 26–46 m transfer/chemical; 75–105 m (246–344 ft) FSHP &amp; cast-iron WP fire pumps.</span></div>
      <div class="log-box"><small>Max Suction Lift</small><strong>Up to 8 m (26 ft)</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">Self-priming suction with ceramic-carbon mechanical seals and foot strainer.</span></div>
      <div class="log-box"><small>Fuel &amp; Pump Material</small><strong>Aluminum · Cast-Iron · Eco-Plastic</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">Gas/diesel engines with aluminum (FSHWP/FSHP), cast-iron (WP), or corrosion-resistant plastic (FSHTB).</span></div>
    </div>
  </section>

  <section class="pdp-section" id="pump-compare" style="max-width:1280px;margin:0 auto;padding:36px 24px 16px;">
    <h2>1.5–6 Inch Water, Fire &amp; Chemical Pump Comparison (Metric &amp; GPM / ft)</h2>
    <p style="color:#525252;max-width:860px;margin-bottom:20px;">Compare all 17 FUJIHENG self-priming transfer, high-pressure firefighting (FSHP), cast-iron high-head (WP), and corrosion-resistant eco-plastic chemical/seawater (FSHTB) pumps by port size, fuel, flow (m&sup3;/h &amp; GPM), and head (m &amp; ft).</p>
    <div style="overflow-x:auto;">
      <table class="spec-sheet">
        <thead>
          <tr>
            <th>Model</th>
            <th>Port Size</th>
            <th>Pump Type</th>
            <th>Fuel / Engine</th>
            <th>Max Flow (m&sup3;/h · GPM)</th>
            <th>Max Head (m · ft)</th>
            <th>Net Weight</th>
            <th>Primary Duty</th>
          </tr>
        </thead>
        <tbody>
          <tr><td><a href="$p/products/water-pumps/fshwp20/" class="text-link"><strong>FSHWP20</strong></a></td><td>2&quot; (50 mm)</td><td>Self-Priming</td><td>Gasoline (GX160)</td><td>36 m&sup3;/h (158 GPM)</td><td>46 m (151 ft) · 8 m suction</td><td>26 kg</td><td>Portable transfer &amp; garden irrigation</td></tr>
          <tr><td><a href="$p/products/water-pumps/fshptg210/" class="text-link"><strong>FSHPTG210</strong></a></td><td>2&quot; (50 mm)</td><td>Self-Priming</td><td>Gasoline (EY20 / FSH20-A)</td><td>36 m&sup3;/h (158 GPM)</td><td>46 m (151 ft) · 8 m suction</td><td>26 kg</td><td>Farm water transfer (EY20 service markets)</td></tr>
          <tr><td><a href="$p/products/water-pumps/fshwp20d/" class="text-link"><strong>FSHWP20D</strong></a></td><td>2&quot; (50 mm)</td><td>Self-Priming</td><td>Diesel (173F)</td><td>36 m&sup3;/h (158 GPM)</td><td>46 m (151 ft) · 8 m suction</td><td>35 kg</td><td>Continuous small-farm diesel irrigation</td></tr>
          <tr><td><a href="$p/products/water-pumps/fshwp30/" class="text-link"><strong>FSHWP30</strong></a></td><td>3&quot; (80 mm)</td><td>Self-Priming</td><td>Gasoline (GX200)</td><td>60 m&sup3;/h (264 GPM)</td><td>32 m (105 ft) · 8 m suction</td><td>28 kg</td><td>General farmland irrigation &amp; drainage</td></tr>
          <tr><td><a href="$p/products/water-pumps/fshptg310/" class="text-link"><strong>FSHPTG310</strong></a></td><td>3&quot; (80 mm)</td><td>Self-Priming</td><td>Gasoline (EY20 / FSH20-A)</td><td>60 m&sup3;/h (264 GPM)</td><td>32 m (105 ft) · 8 m suction</td><td>28 kg</td><td>Site dewatering &amp; transfer (EY20 markets)</td></tr>
          <tr><td><a href="$p/products/water-pumps/fshwp30d/" class="text-link"><strong>FSHWP30D</strong></a></td><td>3&quot; (80 mm)</td><td>Self-Priming</td><td>Diesel (178F)</td><td>60 m&sup3;/h (264 GPM)</td><td>32 m (105 ft) · 8 m suction</td><td>52 kg</td><td>Heavy-duty multi-hour farm irrigation</td></tr>
          <tr><td><a href="$p/products/water-pumps/fshwp40/" class="text-link"><strong>FSHWP40</strong></a></td><td>4&quot; (100 mm)</td><td>Self-Priming</td><td>Gasoline (GX390)</td><td>80 m&sup3;/h (352 GPM)</td><td>28 m (92 ft) · 8 m suction</td><td>32 kg</td><td>High-flow field irrigation &amp; flood drainage</td></tr>
          <tr><td><a href="$p/products/water-pumps/fshwp40d/" class="text-link"><strong>FSHWP40D</strong></a></td><td>4&quot; (100 mm)</td><td>Self-Priming</td><td>Diesel (186F, 10 HP)</td><td>80 m&sup3;/h (352 GPM)</td><td>28 m (92 ft) · 8 m suction</td><td>69 kg</td><td>Continuous high-volume diesel drainage</td></tr>
          <tr><td><a href="$p/products/water-pumps/fshwp60d/" class="text-link"><strong>FSHWP60D</strong></a></td><td>6&quot; (150 mm)</td><td>Self-Priming</td><td>Diesel (192F)</td><td>160 m&sup3;/h (704 GPM)</td><td>26 m (85 ft) · 8 m suction</td><td>100 kg</td><td>Bulk flood drainage &amp; canal pumping</td></tr>
          <tr><td><a href="$p/products/water-pumps/fshp-40/" class="text-link"><strong>FSHP-40</strong></a></td><td>1.5&quot; (40 mm)</td><td><strong>High-Pressure Fire</strong></td><td>Gas (FSH210 7HP) / Diesel (FSH178F 7HP)</td><td>20 m&sup3;/h (88 GPM)</td><td><strong>75 m (246 ft)</strong> · 8 m suction</td><td>26 kg</td><td>Portable firefighting &amp; hillside sprinklers</td></tr>
          <tr><td><a href="$p/products/water-pumps/fshp-50/" class="text-link"><strong>FSHP-50</strong></a></td><td>2&quot; &times; 2&quot;/1.5&quot;</td><td><strong>High-Pressure Fire</strong></td><td>Gas (FSH210 7HP) / Diesel (FSH178F 7HP)</td><td>30 m&sup3;/h (132 GPM)</td><td><strong>95 m (312 ft)</strong> · 8 m suction</td><td>30 kg</td><td>3-way fire fighting &amp; mountain irrigation</td></tr>
          <tr><td><a href="$p/products/water-pumps/fshp-80/" class="text-link"><strong>FSHP-80</strong></a></td><td>3&quot; (80 mm)</td><td><strong>High-Pressure Fire</strong></td><td>Gas (FSH420 15HP) / Diesel (FSH186FA 10HP)</td><td>40 m&sup3;/h (176 GPM)</td><td><strong>105 m (344 ft)</strong> · 8 m suction</td><td>50 kg</td><td>Long-range firefighting &amp; high-lift irrigation</td></tr>
          <tr><td><a href="$p/products/water-pumps/wp20i/" class="text-link"><strong>WP20I</strong></a></td><td>2&quot; (50 mm)</td><td>Cast-Iron High-Pressure</td><td>Gas (FSH210) / Diesel (FSH178F)</td><td>30 m&sup3;/h (132 GPM)</td><td>80 m (262 ft)</td><td>31 / 53 kg</td><td>Hillside irrigation &amp; booster lines</td></tr>
          <tr><td><a href="$p/products/water-pumps/wp30i/" class="text-link"><strong>WP30I</strong></a></td><td>3&quot; (80 mm)</td><td>Cast-Iron High-Pressure</td><td>Gas (FSH390) / Diesel (FSH186F)</td><td>42 m&sup3;/h (185 GPM)</td><td>105 m (344 ft)</td><td>55 kg</td><td>High-elevation spraying &amp; rural firefighting</td></tr>
          <tr><td><a href="$p/products/water-pumps/wp40i-2/" class="text-link"><strong>WP40I-2</strong></a></td><td>4&quot; (100 mm)</td><td>Cast-Iron High-Pressure</td><td>Gas (FSH420) / Diesel (FSH192F)</td><td>110 m&sup3;/h (484 GPM)</td><td>75 m (246 ft)</td><td>58 / 68 kg</td><td>Long-distance high-flow booster irrigation</td></tr>
          <tr><td><a href="$p/products/water-pumps/fshtb-50/" class="text-link"><strong>FSHTB-50</strong></a></td><td>2&quot; (50 mm)</td><td><strong>Eco-Plastic Chemical</strong></td><td>Gas (FSH210 7HP) / Diesel (FSH178F 7HP)</td><td>45 m&sup3;/h (198 GPM)</td><td>37 m (121 ft) · 8 m suction</td><td>29 kg</td><td>Seawater, light oils &amp; corrosive liquids</td></tr>
          <tr><td><a href="$p/products/water-pumps/fshtb-80/" class="text-link"><strong>FSHTB-80</strong></a></td><td>3&quot; (80 mm)</td><td><strong>Eco-Plastic Chemical</strong></td><td>Gas (FSH210 7HP) / Diesel (FSH178F 7HP)</td><td>65 m&sup3;/h (286 GPM)</td><td>30 m (98 ft) · 8 m suction</td><td>32 kg</td><td>High-flow seawater, oil &amp; liquid fertilizer</td></tr>
        </tbody>
      </table>
    </div>
  </section>

  <section class="pdp-section" id="pump-rfq" style="max-width:1280px;margin:0 auto;padding:36px 24px 16px;">
    <div class="dl-bar" style="align-items:flex-start;flex-direction:column;gap:16px;">
      <div>
        <h2 style="font-size:22px;margin-bottom:8px;">Request Factory Pricing &amp; Model Sizing</h2>
        <p style="font-size:14px;color:#525252;margin-bottom:10px;">To get an accurate FOB quotation and 20GP/40HQ container loading plan within 24 hours, include four details in your inquiry:</p>
        <ul style="margin:0 0 4px 18px;font-size:14px;color:#262626;line-height:1.7;">
          <li><strong>Required Total Head &amp; Suction Lift</strong> (vertical elevation from water source to outlet, in meters)</li>
          <li><strong>Target Flow Rate &amp; Port Size</strong> (m&sup3;/h or GPM, and 2&quot;, 3&quot;, 4&quot;, or 6&quot; hose size)</li>
          <li><strong>Fuel &amp; Starting Preference</strong> (Gasoline or Diesel, recoil or electric start)</li>
          <li><strong>Destination Port / Country</strong> &amp; estimated order quantity (mixed-SKU containers accepted)</li>
        </ul>
      </div>
      <div style="display:flex;gap:12px;flex-wrap:wrap;">
        <button class="pill-btn pill-dark add-quote" data-id="WATER-PUMPS-RFQ" data-name="2–6 Inch Water Pumps Factory Quote" data-spec="Provide Head, Flow, Fuel &amp; Destination Port">Request Water Pump Quote</button>
        <a href="$p/contact/" class="pill-btn pill-outline-dark">Contact Export Team</a>
      </div>
    </div>
  </section>

  <section class="pdp-section" id="pump-faq" style="max-width:1280px;margin:0 auto;padding:32px 24px 64px;">
    <h2>Frequently Asked Questions</h2>
    <div style="display:grid;gap:16px;margin-top:16px;">
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">What is the difference between standard self-priming pumps and high-pressure fire pumps?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Standard self-priming centrifugal pumps (<a href="$p/products/water-pumps/fshwp20/" class="text-link">FSHWP20</a> through <a href="$p/products/water-pumps/fshwp60d/" class="text-link">FSHWP60D</a> and <a href="$p/products/water-pumps/fshptg210/" class="text-link">FSHPTG210</a>/<a href="$p/products/water-pumps/fshptg310/" class="text-link">FSHPTG310</a>) prioritize high water volume (36–160 m&sup3;/h) at 26–46 m total head for flat-field irrigation and drainage. Portable high-pressure fire pumps (<a href="$p/products/water-pumps/fshp-40/" class="text-link">FSHP-40</a> 75 m, <a href="$p/products/water-pumps/fshp-50/" class="text-link">FSHP-50</a> 95 m 3-way outlet, <a href="$p/products/water-pumps/fshp-80/" class="text-link">FSHP-80</a> 105 m) and cast-iron high-pressure models (<a href="$p/products/water-pumps/wp20i/" class="text-link">WP20I</a>, <a href="$p/products/water-pumps/wp30i/" class="text-link">WP30I</a>, <a href="$p/products/water-pumps/wp40i-2/" class="text-link">WP40I-2</a>) generate 75–105 m lift head for steep hills, sprinkler pipelines, and firefighting.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">Should I choose a gasoline or diesel water pump?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Gasoline models (26–32 kg on 2&quot;–4&quot; self-priming units) are lighter, lower upfront cost, and easy to relocate between job sites. Diesel models (173F–192F engines, 35–100 kg) offer lower fuel burn per hour and stronger continuous-duty endurance for daily farm irrigation and 6-inch drainage (<a href="$p/products/water-pumps/fshwp60d/" class="text-link">FSHWP60D</a>).</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">What is the maximum suction lift on 2–6 inch self-priming models?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">All FUJIHENG 2–6 inch self-priming water pumps are rated for up to 8 m vertical suction head. For reliable priming and full flow, use a non-collapsible suction hose with airtight couplings and a bottom strainer basket.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">How many water pumps fit into a 20FT container?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Standard 20FT loading capacities are 330 units for 2&quot;–3&quot; gasoline transfer pumps (FSHWP20, FSHWP30, FSHPTG210, FSHPTG310), high-pressure fire pumps (FSHP-40, FSHP-50), and chemical pumps (FSHTB-50, FSHTB-80), 270 units for FSHWP40, 220 units for FSHWP20D, 192 units for FSHP-80, 176 units for FSHWP30D, 128 units for FSHWP40D, and 105 units for FSHWP60D. Mixed-model containers are supported.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">What mechanical seals and starting options are available?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Self-priming transfer models use ceramic-carbon mechanical seals and offer recoil or electric start configurations depending on engine model. OEM carton printing, nameplate branding, and spare seal/strainer kits can be packed with export orders.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">When should I choose FSHTB-50 or FSHTB-80 eco-plastic chemical pumps?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Choose <a href="$p/products/water-pumps/fshtb-50/" class="text-link">FSHTB-50</a> (2&quot;, 45 m&sup3;/h, 37 m head) or <a href="$p/products/water-pumps/fshtb-80/" class="text-link">FSHTB-80</a> (3&quot;, 65 m&sup3;/h, 30 m head) when pumping seawater, liquid fertilizers, light oils, or mildly corrosive chemicals that would corrode standard aluminum or cast-iron housings. Both run on 7HP gasoline (FSH210) or diesel (FSH178F) engines.</p>
      </div>
    </div>
  </section>
"@
      $catFaqLd = ',{"@type":"FAQPage","mainEntity":[{"@type":"Question","name":"What is the difference between standard self-priming pumps and high-pressure fire pumps?","acceptedAnswer":{"@type":"Answer","text":"Standard self-priming centrifugal pumps (FSHWP20 to FSHWP60D and FSHPTG210/310) deliver 36-160 m3/h at 26-46 m total head for irrigation and drainage. High-pressure fire pumps (FSHP-40 75m, FSHP-50 95m, FSHP-80 105m) and cast-iron models (WP20I, WP30I, WP40I-2) deliver 75-105 m lift head for hillside irrigation, sprinkler boosters, and firefighting."}},{"@type":"Question","name":"Should I choose a gasoline or diesel water pump?","acceptedAnswer":{"@type":"Answer","text":"Gasoline water pumps (26-32 kg for 1.5-4 inch models) are lighter and easier to move for intermittent transfer. Diesel water pumps (173F-192F engines, 35-100 kg) provide lower hourly fuel consumption and higher endurance for continuous agricultural irrigation and 6-inch high-volume drainage."}},{"@type":"Question","name":"What is the maximum suction lift on 1.5-6 inch self-priming models?","acceptedAnswer":{"@type":"Answer","text":"FUJIHENG 1.5-6 inch self-priming centrifugal water pumps are rated for up to 8 m vertical suction head when fitted with airtight suction hoses and a foot strainer."}},{"@type":"Question","name":"How many water pumps fit into a 20FT container?","acceptedAnswer":{"@type":"Answer","text":"20FT loading is 330 units for FSHWP20/FSHWP30/FSHPTG210/FSHPTG310/FSHP-40/FSHP-50/FSHTB-50/FSHTB-80, 270 units for FSHWP40, 220 units for FSHWP20D, 192 units for FSHP-80, 176 units for FSHWP30D, 128 units for FSHWP40D, and 105 units for FSHWP60D. Mixed-SKU containers are supported."}},{"@type":"Question","name":"When should I choose FSHTB-50 or FSHTB-80 eco-plastic chemical pumps?","acceptedAnswer":{"@type":"Answer","text":"Choose FSHTB-50 (2 inch, 45 m3/h, 37 m head) or FSHTB-80 (3 inch, 65 m3/h, 30 m head) eco-friendly corrosion-resistant plastic chemical pumps when transferring seawater, liquid fertilizers, light oils, or corrosive liquids that would damage aluminum or cast-iron volutes."}}]}'
    } elseif ($mainCat -eq 'generators') {
      if (-not $subCat) {
        if ($L.code -eq 'es') {
          $catMetaTitle = 'Generadores Gasolina, GLP, Gas Natural y Diésel | FUJIHENG'
          $catMetaDesc  = 'Compare 31 generadores Fujiheng a gasolina, tri-combustible GLP/GN (LPG/NG) inverter y AVR, diésel silenciosos y motosoldas 50/60 Hz. Solicite cotización.'
          $catDisplayH1 = 'Generadores a Gasolina, GLP (LPG), Gas Natural (NG) y Diésel 50/60 Hz'
        } elseif ($L.code -eq 'pt') {
          $catMetaTitle = 'Geradores Gasolina, GLP (LPG), GN (NG) e Diesel | FUJIHENG'
          $catMetaDesc  = 'Compare 31 geradores Fujiheng a gasolina, tri-combustível GLP/GN (LPG/NG) inverter e AVR, diesel silenciosos e motosoldas 50/60 Hz. Solicite orçamento.'
          $catDisplayH1 = 'Geradores a Gasolina, GLP (LPG), Gás Natural (NG) e Diesel 50/60 Hz'
        } else {
          $catMetaTitle = 'Gasoline, LPG, NG & Diesel Generators (50/60 Hz) | FUJIHENG'
          $catMetaDesc  = 'Compare 31 FUJIHENG Gasoline, Tri-Fuel LPG/NG inverter & AVR, silent diesel, and welder generators (0.8–20 kVA / 1.8–18 kW) for 50/60 Hz. Get specs & quotes.'
          $catDisplayH1 = 'Gasoline, LPG, Natural Gas (NG) & Diesel Generators for 50/60 Hz Markets'
        }
        $catHeroSub = 'Factory-direct generator sets covering 4 fuel types—Gasoline, LPG (Propane), Natural Gas (NG), and Diesel—including Tri-Fuel (Gas/LPG/NG) inverter (1.2–9.5 kVA) and AVR open-frame sets (0.8–20 kVA), open & silent diesel (1.8–18 kW), and 180–200A diesel welder-generators for 50 Hz or 60 Hz grids (110–240V 1-Ph & 220/380V–230/400V 3-Ph). Filter by fuel or model below and request PDF datasheets, 20GP loading plans, or FOB pricing.'
      } elseif ($subCat -eq 'gasoline') {
        $catMetaTitle = 'Gasoline & Tri-Fuel LPG / NG Generators (50/60 Hz) | FUJIHENG'
        $catMetaDesc  = 'Compare 15 FUJIHENG Gasoline, LPG & Natural Gas (NG) tri-fuel inverter (1.2–9.5 kVA) and AVR open-frame generators (0.8–20 kVA) for 50/60 Hz. Get quotes.'
        if ($L.code -eq 'en') { $catDisplayH1 = 'Gasoline & Tri-Fuel (LPG / NG) Generators' }
        $catHeroSub   = 'Tri-fuel Gasoline / LPG (Propane) / Natural Gas (NG) inverter generators (1.2–9.5 kVA, 58–66 dB) and AVR open-frame sets (0.8–20 kVA) configured for 50 Hz or 60 Hz markets (110/120/220/230/240V & 220/380V–230/400V). Request PDF datasheets and factory quotes.'
      } elseif ($subCat -eq 'diesel') {
        $catMetaTitle = 'Open-Frame, Silent & Welder Diesel Generators 50/60 Hz | Fujiheng'
        $catMetaDesc  = 'Compare FUJIHENG 1.8–18 kW open-frame, silent single-cylinder & V-twin diesel generators and 180–200A welder sets for 50/60 Hz grids. Request specs & pricing.'
        $catHeroSub   = 'Air-cooled open-frame diesel (1.8–8.0 kW), 72 dB silent canopy diesel (4.6–18.0 kW, single-cylinder & V-Twin), and 180–200A diesel welder-generators configured for 50/60 Hz single-phase or three-phase grids. Request factory datasheets and FOB quotes.'
      }

      $catHeroCtas = @"
    <div style="max-width:980px;margin:20px auto 0;display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:10px;text-align:left;">
      <div style="background:#f7f8fa;border:1px solid #e5e7eb;border-radius:8px;padding:11px 14px;font-size:12.5px;line-height:1.5;"><strong style="display:block;color:#111;margin-bottom:2px;">4 Fuel Options (Tri-Fuel &amp; Diesel)</strong>Gasoline · LPG (Propane) · Natural Gas (NG) · Diesel</div>
      <div style="background:#f7f8fa;border:1px solid #e5e7eb;border-radius:8px;padding:11px 14px;font-size:12.5px;line-height:1.5;"><strong style="display:block;color:#111;margin-bottom:2px;">50 / 60 Hz &amp; Voltages</strong>110/120/220/230/240V 1-Ph · 220/380V &amp; 230/400V 3-Ph</div>
      <div style="background:#f7f8fa;border:1px solid #e5e7eb;border-radius:8px;padding:11px 14px;font-size:12.5px;line-height:1.5;"><strong style="display:block;color:#111;margin-bottom:2px;">Filter Options</strong>Switch All / Gasoline·LPG·NG / Diesel or search LPG, NG, kW, silent</div>
      <div style="background:#f7f8fa;border:1px solid #e5e7eb;border-radius:8px;padding:11px 14px;font-size:12.5px;line-height:1.5;"><strong style="display:block;color:#111;margin-bottom:2px;">Factory Documentation</strong>PDF datasheets, LPG/NG kit specs, 20GP loading &amp; FOB quotes</div>
    </div>
    <div class="hero-actions" style="margin-top:20px;">
      <a href="#gen-catalog" class="pill-btn pill-dark">Browse Models ($($catProducts.Count)) ↓</a>
      <a href="#gen-fuels" class="pill-btn pill-outline-dark">Compare LPG / NG / Diesel Fuels</a>
      <button class="pill-btn pill-outline-dark add-quote" data-id="GENERATOR-DATASHEET-RFQ" data-name="50/60 Hz Gasoline, LPG, NG &amp; Diesel Generator Quote" data-spec="Specify kW/kVA, Fuel (Gas/LPG/NG/Diesel), 50/60 Hz &amp; Voltage">Request Datasheet &amp; Quote</button>
    </div>
"@
      $catAfterMain = @"
  <section class="pdp-section" id="gen-fuels" style="max-width:1280px;margin:0 auto;padding:44px 24px 12px;">
    <h2>Multi-Fuel Generator Options: Gasoline, LPG, Natural Gas (NG) &amp; Diesel</h2>
    <p style="color:#525252;max-width:880px;margin-bottom:20px;">FUJIHENG supplies dedicated diesel sets alongside <strong>Tri-Fuel (Gasoline / LPG / NG)</strong> inverter and AVR generators so regional distributors can serve both grid-backup homes and commercial sites.</p>
    <div class="logistics-grid" style="grid-template-columns:repeat(auto-fit,minmax(240px,1fr));">
      <div class="log-box" style="text-align:left;padding:18px 20px;">
        <small>Tri-Fuel Option 1</small>
        <strong style="display:block;margin:4px 0 6px;">LPG (Propane)</strong>
        <span style="font-size:13px;color:#525252;line-height:1.55;">Clean-burning bottled gas with long shelf life—popular for emergency backup across North &amp; Latin America on <a href="$p/products/generators/fsh1500i/" class="text-link">FSH1500i</a>–<a href="$p/products/generators/fsh9000ie/" class="text-link">FSH9000iE</a> and AVR <a href="$p/products/generators/fsh2500/" class="text-link">FSH2500</a>–<a href="$p/products/generators/fsh20000/" class="text-link">FSH20000</a>.</span>
      </div>
      <div class="log-box" style="text-align:left;padding:18px 20px;">
        <small>Tri-Fuel Option 2</small>
        <strong style="display:block;margin:4px 0 6px;">Natural Gas (NG)</strong>
        <span style="font-size:13px;color:#525252;line-height:1.55;">Connects directly to municipal low-pressure gas pipelines for uninterrupted standby backup without refueling cans—supported on FUJIHENG Tri-Fuel inverter &amp; AVR models.</span>
      </div>
      <div class="log-box" style="text-align:left;padding:18px 20px;">
        <small>Tri-Fuel Option 3</small>
        <strong style="display:block;margin:4px 0 6px;">Gasoline (Petrol)</strong>
        <span style="font-size:13px;color:#525252;line-height:1.55;">Highest portable rated output (0.8–20 kVA), light weight, and universal fuel availability for jobsites, mobile tools, and portable home backup.</span>
      </div>
      <div class="log-box" style="text-align:left;padding:18px 20px;">
        <small>Heavy Continuous Duty</small>
        <strong style="display:block;margin:4px 0 6px;">Diesel (Open &amp; Silent)</strong>
        <span style="font-size:13px;color:#525252;line-height:1.55;">High fuel economy and long engine life across 1.8–18 kW air-cooled sets (<a href="$p/products/generators/fsh6500ds/" class="text-link">FSH6500DS</a>–<a href="$p/products/generators/fsh20000s/" class="text-link">FSH20000S</a>), 180–200A welders, and <a href="$p/high-power-generators/" class="text-link">20–1,000 kW industrial gensets</a>.</span>
      </div>
    </div>
  </section>

  <section class="pdp-section" id="gen-series" style="max-width:1280px;margin:0 auto;padding:36px 24px 16px;">
    <h2>Generator Series Comparison (50 / 60 Hz Export Lineup)</h2>
    <p style="color:#525252;max-width:860px;margin-bottom:20px;">Compare FUJIHENG generator families by fuel type (Gasoline, LPG, NG, Diesel), rated output, frequency/voltage support, acoustic enclosure, and representative models—or explore our <a href="$p/high-power-generators/" class="text-link">20–1,000 kW Water-Cooled Industrial Generators</a> for prime and standby commercial projects.</p>
    <div style="overflow-x:auto;">
      <table class="spec-sheet">
        <thead>
          <tr>
            <th>Generator Series</th>
            <th>Fuel Type</th>
            <th>Output Range</th>
            <th>Frequency &amp; Voltage</th>
            <th>Noise @ 7 m</th>
            <th>Representative Models</th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td><strong>Tri-Fuel Inverter Sets</strong></td>
            <td><strong>Gasoline / LPG / NG</strong></td>
            <td>1.2 – 9.5 kVA</td>
            <td>50 / 60 Hz · 110 / 120 / 230 V (1-Ph)</td>
            <td>58 – 66 dB(A)</td>
            <td><a href="$p/products/generators/fsh1500i/" class="text-link">FSH1500i</a> · <a href="$p/products/generators/fsh3000i/" class="text-link">FSH3000i</a> · <a href="$p/products/generators/fsh5500ie/" class="text-link">FSH5500iE</a> · <a href="$p/products/generators/fsh9000ie/" class="text-link">FSH9000iE</a></td>
          </tr>
          <tr>
            <td><strong>Gasoline / Tri-Fuel AVR Open-Frame</strong></td>
            <td><strong>Gasoline / LPG / NG (Tri-Fuel)</strong></td>
            <td>0.8 – 9.0 kVA (1-Cyl)<br>11 – 21 kVA (V-Twin)</td>
            <td>50 / 60 Hz · 110–240 V 1-Ph · 220/380 V &amp; 230/400 V 3-Ph</td>
            <td>Open Frame</td>
            <td><a href="$p/products/generators/fsh2500/" class="text-link">FSH2500</a> · <a href="$p/products/generators/fsh6500/" class="text-link">FSH6500</a> · <a href="$p/products/generators/fsh10000/" class="text-link">FSH10000</a> · <a href="$p/products/generators/fsh20000/" class="text-link">FSH20000</a></td>
          </tr>
          <tr>
            <td><strong>Open-Frame Air-Cooled Diesel</strong></td>
            <td>Diesel (170F – 195F)</td>
            <td>1.8 – 8.0 kW</td>
            <td>50 / 60 Hz · 110–240 V 1-Ph · 220/380 V 3-Ph</td>
            <td>77 – 80 dB(A)</td>
            <td><a href="$p/products/generators/fsh2000d-e/" class="text-link">FSH2000D/E</a> · <a href="$p/products/generators/fsh6500d-e/" class="text-link">FSH6500D/E</a> · <a href="$p/products/generators/fsh10000d-e/" class="text-link">FSH10000D/E</a></td>
          </tr>
          <tr>
            <td><strong>Silent Canopy Diesel (1-Cyl)</strong></td>
            <td>Diesel (186F – 1100F)</td>
            <td>4.6 – 10.5 kW</td>
            <td>50 / 60 Hz · 110–240 V 1-Ph · 220/380 V 3-Ph</td>
            <td>72 dB(A)</td>
            <td><a href="$p/products/generators/fsh6500ds/" class="text-link">FSH6500DS</a> · <a href="$p/products/generators/fsh8500ds/" class="text-link">FSH8500DS</a> · <a href="$p/products/generators/fsh11000ds/" class="text-link">FSH11000DS</a></td>
          </tr>
          <tr>
            <td><strong>V-Twin Silent Diesel</strong></td>
            <td>Diesel (2V88 / 2V92 / 2V95)</td>
            <td>10.0 – 18.0 kW</td>
            <td>50 / 60 Hz · 110–240 V 1-Ph · 220/380 V 3-Ph</td>
            <td>Silent Canopy</td>
            <td><a href="$p/products/generators/fsh12000s/" class="text-link">FSH12000S</a> · <a href="$p/products/generators/fsh15000s/" class="text-link">FSH15000S</a> · <a href="$p/products/generators/fsh20000s/" class="text-link">FSH20000S</a></td>
          </tr>
          <tr>
            <td><strong>Diesel Welder-Generators</strong></td>
            <td>Diesel (188FE / 192FE)</td>
            <td>4.6 – 7.0 kW + 180–200A DC</td>
            <td>50 / 60 Hz · 110–240 V &amp; 220/380 V · 1.6–4.0 mm rod</td>
            <td>77 dB(A) Open / Silent Opt.</td>
            <td><a href="$p/products/generators/fsh6500dew/" class="text-link">FSH6500D(E)W</a> · <a href="$p/products/generators/fsh7500dew/" class="text-link">FSH7500D(E)W</a></td>
          </tr>
          <tr>
            <td><strong>Industrial Water-Cooled Gensets</strong></td>
            <td>Diesel (Multi-Cylinder)</td>
            <td>20 – 1,000 kW</td>
            <td>50 / 60 Hz · Custom 3-Phase Voltage &amp; ATS</td>
            <td>Open / Super-Silent</td>
            <td><a href="$p/high-power-generators/" class="text-link">Explore 20–1,000 kW Industrial Series ›</a></td>
          </tr>
        </tbody>
      </table>
    </div>
  </section>

  <section class="pdp-section" id="gen-rfq" style="max-width:1280px;margin:0 auto;padding:36px 24px 16px;">
    <div class="dl-bar" style="align-items:flex-start;flex-direction:column;gap:16px;">
      <div>
        <h2 style="font-size:22px;margin-bottom:8px;">Request Generator Datasheets, LPG/NG Specs &amp; Factory Pricing</h2>
        <p style="font-size:14px;color:#525252;margin-bottom:10px;">Send four project parameters to receive matched PDF specification sheets, 20GP/40HQ container loading plans, and FOB quotes within 24 hours:</p>
        <ul style="margin:0 0 4px 18px;font-size:14px;color:#262626;line-height:1.7;">
          <li><strong>Required Output (kW / kVA)</strong> and whether loads include inductive motors or sensitive electronics</li>
          <li><strong>Destination Grid Standard</strong>: <strong>60 Hz</strong> (110/120V, 120/240V, 220/380V) or <strong>50 Hz</strong> (220/230/240V, 230/400V)</li>
          <li><strong>Fuel &amp; Enclosure</strong>: Gasoline, <strong>Dual/Tri-Fuel (Gasoline + LPG + Natural Gas NG)</strong>, Open-Frame Diesel, Silent Diesel, or Welder-Generator</li>
          <li><strong>Order Quantity &amp; Destination Port</strong> (OEM logo, canopy color, socket type &amp; 2% wear-parts kit supported)</li>
        </ul>
      </div>
      <div style="display:flex;gap:12px;flex-wrap:wrap;">
        <button class="pill-btn pill-dark add-quote" data-id="GENERATORS-RFQ" data-name="50/60 Hz Gasoline, LPG, NG &amp; Diesel Generator Quote" data-spec="Provide kW/kVA, Fuel (Gas/LPG/NG/Diesel), 50/60 Hz &amp; Port">Request Generator Quote &amp; Datasheets</button>
        <a href="$p/guides/how-to-choose-a-diesel-generator/" class="pill-btn pill-outline-dark">Read 50/60 Hz Sizing Guide</a>
        <a href="$p/contact/" class="pill-btn pill-outline-dark">Contact Export Engineers</a>
      </div>
    </div>
  </section>

  <section class="pdp-section" id="gen-faq" style="max-width:1280px;margin:0 auto;padding:32px 24px 64px;">
    <h2>Generator Export &amp; Multi-Fuel FAQs</h2>
    <div style="display:grid;gap:16px;margin-top:16px;">
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">Which FUJIHENG generator models support LPG (Propane) and Natural Gas (NG)?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">All 5 FUJIHENG inverter generators (<a href="$p/products/generators/fsh1500i/" class="text-link">FSH1500i</a>, <a href="$p/products/generators/fsh2000i/" class="text-link">FSH2000i</a>, <a href="$p/products/generators/fsh3000i/" class="text-link">FSH3000i</a>, <a href="$p/products/generators/fsh5500ie/" class="text-link">FSH5500iE</a>, <a href="$p/products/generators/fsh9000ie/" class="text-link">FSH9000iE</a>) and our AVR open-frame series (<a href="$p/products/generators/fsh1500/" class="text-link">FSH1500</a> through <a href="$p/products/generators/fsh20000/" class="text-link">FSH20000</a>) are available with factory-fitted Tri-Fuel (Gasoline / LPG / NG) carburetors and pressure regulators for dual-fuel or tri-fuel switching.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">Can FUJIHENG configure generator sets for both 50 Hz and 60 Hz markets?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Yes. All 31 active gasoline, tri-fuel LPG/NG inverter, open-frame diesel, silent diesel, and welder-generator models support 50 Hz (3,000 RPM) or 60 Hz (3,600 RPM) factory builds with regional voltage and receptacle panels (110/120V, 220/230/240V single-phase, or 220/380V and 230/400V three-phase).</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">When should buyers choose a Tri-Fuel inverter vs. an AVR or silent diesel set?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Choose Tri-Fuel LPG/NG inverter models (<a href="$p/products/generators/fsh1500i/" class="text-link">FSH1500i</a>–<a href="$p/products/generators/fsh9000ie/" class="text-link">FSH9000iE</a>, 58–66 dB) for quiet home backup and voltage-sensitive electronics; choose AVR open-frame gasoline/tri-fuel (<a href="$p/products/generators/fsh2500/" class="text-link">FSH2500</a>–<a href="$p/products/generators/fsh20000/" class="text-link">FSH20000</a>) or open diesel (<a href="$p/products/generators/fsh2000d-e/" class="text-link">FSH2000D/E</a>–<a href="$p/products/generators/fsh10000d-e/" class="text-link">FSH10000D/E</a>) for rugged jobsite tools; and choose silent diesel canopies (<a href="$p/products/generators/fsh6500ds/" class="text-link">FSH6500DS</a>–<a href="$p/products/generators/fsh20000s/" class="text-link">FSH20000S</a>, 72 dB) for continuous commercial standby power.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">What technical documents and factory testing are provided before shipment?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Every generator model can be quoted with PDF specification datasheets, container loading tables (e.g., 66–72 silent diesel sets or 96–132 open-frame sets per 20GP), and custom control-panel/socket confirmation. All sets undergo dynamic load-bank testing prior to crating.</p>
      </div>
    </div>
  </section>
"@
      if (-not $subCat) {
        $catFaqLd = ',{"@type":"FAQPage","mainEntity":[{"@type":"Question","name":"Which FUJIHENG generator models support LPG (Propane) and Natural Gas (NG)?","acceptedAnswer":{"@type":"Answer","text":"All 5 FUJIHENG inverter generators (FSH1500i through FSH9000iE, 1.2-9.5 kVA) and AVR open-frame series (FSH1500 through FSH20000, 0.8-20 kVA) are available with factory-fitted Tri-Fuel (Gasoline / LPG / Natural Gas NG) carburetors and regulators."}},{"@type":"Question","name":"Can FUJIHENG configure generator sets for both 50 Hz and 60 Hz markets?","acceptedAnswer":{"@type":"Answer","text":"Yes. All 31 active FUJIHENG gasoline, tri-fuel LPG/NG inverter, open-frame diesel, silent diesel, and welder-generator models support 50 Hz or 60 Hz factory configuration with 110/120/220/230/240V single-phase and 220/380V or 230/400V three-phase options."}},{"@type":"Question","name":"When should buyers choose a Tri-Fuel inverter vs. an AVR or silent diesel set?","acceptedAnswer":{"@type":"Answer","text":"Tri-fuel LPG/NG inverter sets (FSH1500i-FSH9000iE, 58-66 dB) suit quiet backup and electronics; AVR open-frame gasoline/tri-fuel and open diesel sets suit portable jobsite tools; silent diesel canopies (FSH6500DS-FSH20000S, 4.6-18 kW) suit continuous residential and commercial standby power."}},{"@type":"Question","name":"What technical documents and factory testing are provided before shipment?","acceptedAnswer":{"@type":"Answer","text":"FUJIHENG supplies PDF specification datasheets, 20GP/40HQ container loading plans, control-panel and socket confirmation, and 100% dynamic load-bank testing before shipment."}}]}'
      }
    } elseif ($mainCat -eq 'agricultural-machinery') {
      if ($L.code -eq 'es') {
        $catMetaTitle = 'Motocultores y Tractores de Dos Ruedas 5–18 HP | FUJIHENG'
        $catMetaDesc  = 'Compare 10 máquinas Fujiheng: motocultores 5–13 HP, motocultor multifunción FSHMT-370 con TDF 990 rpm y tractor de dos ruedas FSH-18L 18HP ZS1105.'
        $catDisplayH1 = 'Motocultores y Tractores de Dos Ruedas (5–18 HP)'
      } elseif ($L.code -eq 'pt') {
        $catMetaTitle = 'Motocultivadores e Microtratores Diesel 5–18 HP | FUJIHENG'
        $catMetaDesc  = 'Compare 10 máquinas Fujiheng: motocultivadores 5–13 HP, microtrator multifuncional FSHMT-370 com TDP 990 rpm e microtrator diesel FSH-18L 18HP ZS1105.'
        $catDisplayH1 = 'Motocultivadores e Microtratores Diesel (5–18 HP)'
      } else {
        $catMetaTitle = '5–18 HP Power Tillers & Diesel Walking Tractors | FUJIHENG'
        $catMetaDesc  = 'Compare 10 FUJIHENG machines: 5–13 HP gas & diesel power tillers, FSHMT-370 multi-function two-wheel tractor (990 rpm PTO) & 18HP ZS1105 walking tractor.'
        $catDisplayH1 = '5–18 HP Power Tillers & Diesel Walking Tractors'
      }
      $catHeroSub  = 'Compare 10 factory-direct agricultural machines: 7–13 HP gasoline rotary tillers, 5–13 HP air-cooled diesel gear-drive tillers (100–135 cm / 39–53" wide, 24–40 blades), the FSHMT-370 multi-function two-wheel tractor (6.5–13 HP, all-gear 3F+3R, 990 rpm PTO, 180° rotating handlebar), and the heavy-duty 18HP ZS1105 water-cooled diesel walking tractor with 600 mm (24") 18-blade rotavator.'
      $catHeroCtas = @"
    <div class="hero-actions" style="margin-top:20px;">
      <a href="#agr-catalog" class="pill-btn pill-dark">Filter All 10 Models ↓</a>
      <a href="#agr-compare" class="pill-btn pill-outline-dark">Compare All 10 Specs</a>
      <a href="$p/guides/power-tiller-vs-walking-tractor/" class="pill-btn pill-outline-dark">Tiller vs. Walking Tractor Guide ›</a>
      <a href="#agr-rfq" class="pill-btn pill-outline-dark">Request Factory Pricing</a>
    </div>
"@
      $catAfterMain = @"
  <script>
  (function(){
    var pills = document.querySelectorAll('.agr-filter-pill');
    var cards = document.querySelectorAll('#agr-catalog .cat-card');
    var search = document.getElementById('catalogSearch');
    var activeTag = 'all';
    function applyAgrFilter(){
      var q = search ? (search.value || '').trim().toLowerCase() : '';
      cards.forEach(function(c){
        var tags = (c.getAttribute('data-agr-tags') || '').split(/\s+/);
        var txt = (c.getAttribute('data-search') || '').toLowerCase();
        var okTag = (activeTag === 'all') || (tags.indexOf(activeTag) !== -1);
        var okQ = (!q) || (txt.indexOf(q) !== -1);
        c.style.display = (okTag && okQ) ? '' : 'none';
      });
    }
    pills.forEach(function(btn){
      btn.addEventListener('click', function(){
        activeTag = btn.getAttribute('data-af') || 'all';
        pills.forEach(function(b){ b.classList.remove('active'); });
        btn.classList.add('active');
        applyAgrFilter();
      });
    });
    if (search) search.addEventListener('input', applyAgrFilter);
  })();
  </script>
  <section class="pdp-section" id="agr-selection" style="max-width:1280px;margin:0 auto;padding:48px 24px 16px;">
    <h2>Key Selection Criteria: Power Tillers, Multi-Function Two-Wheel Tractor &amp; 18HP Walking Tractor</h2>
    <p style="color:#525252;max-width:860px;margin-bottom:24px;">Match your farmland size, soil hardness, and attachment needs across our three tillage architectures—or read our detailed <a href="$p/guides/power-tiller-vs-walking-tractor/" class="text-link">Rotary Power Tiller vs. 18HP Walking Tractor Guide</a>.</p>
    <div class="logistics-grid" style="grid-template-columns:repeat(auto-fit,minmax(210px,1fr));">
      <div class="log-box"><small>Tillage Architecture</small><strong>Mid-Tine, Multi-Function &amp; Rear-Rotavator</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">8 compact mid-tine WG power tillers (75–125 kg), 1 multi-function FSHMT-370 two-wheel tractor (120 kg, 990 rpm PTO) + 1 dual-purpose walking tractor (508 kg).</span></div>
      <div class="log-box"><small>Power &amp; Fuel</small><strong>5 – 18 HP</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">7–13 HP OHV gasoline, 5–13 HP 173F–192F air-cooled diesel, and 17–18 HP ZS1105 water-cooled diesel.</span></div>
      <div class="log-box"><small>Working Width (cm · in)</small><strong>60 – 135 cm</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">100–135 cm (39&quot;–53&quot;) 24–40 blade rotary tillers; 60 cm (24&quot;) 18-blade deep rotavator on FSH-18L.</span></div>
      <div class="log-box"><small>Drive &amp; Gears</small><strong>2F+1R · 3F+3R · 6F+2R</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">Chain-belt or full gear drive on WG tillers; all-gear 3F+3R (or 2R) on FSHMT-370; 6 forward + 2 reverse on FSH-18L.</span></div>
      <div class="log-box"><small>Tires &amp; 40HQ Loading</small><strong>144 – 280 pcs / 40HQ</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">4.00-8, 4.00/5.00-10, 5.00-12 &amp; 6.00-12 agricultural lug tires; iron frame + export carton packaging.</span></div>
    </div>
  </section>

  <section class="pdp-section" id="agr-compare" style="max-width:1280px;margin:0 auto;padding:36px 24px 16px;">
    <h2>All 10 Power Tillers &amp; Walking Tractors Specification Comparison</h2>
    <p style="color:#525252;max-width:860px;margin-bottom:20px;">Compare every FUJIHENG agricultural model side-by-side by engine, drive &amp; shifting, working width (cm &amp; inches), blade count, tires, weight, and 40HQ container loading.</p>
    <div style="overflow-x:auto;">
      <table class="spec-sheet">
        <thead>
          <tr>
            <th>Model</th>
            <th>Category &amp; Drive</th>
            <th>Engine / Fuel</th>
            <th>Tilling Width</th>
            <th>Blades &amp; Gears</th>
            <th>Tire Size</th>
            <th>Net Weight</th>
            <th>40HQ Qty</th>
          </tr>
        </thead>
        <tbody>
          <tr><td><a href="$p/products/agricultural-machinery/wg4-0-95fq-d/" class="text-link"><strong>WG4.0-95FQ-D</strong></a></td><td>Tiller · Chain+Belt</td><td>FSH210 (7 HP Gas)</td><td>100 cm (39&quot;)</td><td>24 pcs · 2F+1R</td><td>4.00-8</td><td>75 kg</td><td>280 pcs</td></tr>
          <tr><td><a href="$p/products/agricultural-machinery/wg4-0-100fq-zc/" class="text-link"><strong>WG4.0-100FQ-ZC</strong></a></td><td>Tiller · Full Gear</td><td>FSH210 (7 HP Gas)</td><td>100 cm (39&quot;)</td><td>24 pcs · 2F+1R</td><td>4.00-8</td><td>85 kg</td><td>280 pcs</td></tr>
          <tr><td><a href="$p/products/agricultural-machinery/wg4-5-105fq-zc/" class="text-link"><strong>WG4.5-105FQ-ZC</strong></a></td><td>Tiller · Full Gear</td><td>FSH270 (9 HP Gas)</td><td>105 cm (41&quot;)</td><td>32 pcs · 2F+1R</td><td>5.00-12</td><td>100 kg</td><td>144 pcs</td></tr>
          <tr><td><a href="$p/products/agricultural-machinery/wg6-5-135fq-zc/" class="text-link"><strong>WG6.5-135FQ-ZC</strong></a></td><td>Tiller · Full Gear</td><td>FSH390 (13 HP Gas)</td><td>135 cm (53&quot;)</td><td>40 pcs · 2F+1R</td><td>5.00-12</td><td>105 kg</td><td>144 pcs</td></tr>
          <tr><td><a href="$p/products/agricultural-machinery/wg4-0-100fc-zc/" class="text-link"><strong>WG4.0-100FC-ZC</strong></a></td><td>Tiller · Full Gear</td><td>FSH173F (5 HP Diesel)</td><td>100 cm (39&quot;)</td><td>24 pcs · 2F+1R</td><td>4.00-8</td><td>105 kg</td><td>198 pcs</td></tr>
          <tr><td><a href="$p/products/agricultural-machinery/wg4-5-105fc-zc/" class="text-link"><strong>WG4.5-105FC-ZC</strong></a></td><td>Tiller · Full Gear</td><td>FSH178F (6 HP Diesel)</td><td>105 cm (41&quot;)</td><td>32 pcs · 2F+1R</td><td>5.00-12</td><td>100 kg</td><td>144 pcs</td></tr>
          <tr><td><a href="$p/products/agricultural-machinery/wg6-5-135fc-zc/" class="text-link"><strong>WG6.5-135FC-ZC</strong></a></td><td>Tiller · Full Gear</td><td>FSH186FA (10 HP Diesel)</td><td>135 cm (53&quot;)</td><td>40 pcs · 2F+1R</td><td>5.00-12</td><td>115 kg</td><td>144 pcs</td></tr>
          <tr><td><a href="$p/products/agricultural-machinery/wg7-5-135fc-zc/" class="text-link"><strong>WG7.5-135FC-ZC</strong></a></td><td>Tiller · Full Gear</td><td>FSH192F (13 HP Diesel)</td><td>135 cm (53&quot;)</td><td>40 pcs · 2F+1R</td><td>6.00-12</td><td>125 kg</td><td>144 pcs</td></tr>
          <tr><td><a href="$p/products/agricultural-machinery/fshmt-370/" class="text-link"><strong>FSHMT-370</strong></a></td><td><strong>Multi-Function Two-Wheel Tractor · All Gear</strong></td><td>6.5 / 7 / 9 / 13 HP Gas or Diesel</td><td>Rotary tiller + 990 rpm PTO implements</td><td><strong>3F+3R</strong> (or 2R) · 180° handlebar</td><td>5.00-10 / 4.00-10</td><td>120 kg</td><td>On request</td></tr>
          <tr><td><a href="$p/products/agricultural-machinery/fsh-18l/" class="text-link"><strong>FSH-18L</strong></a></td><td><strong>Walking Tractor · Dual-Purpose</strong></td><td><strong>ZS1105 (17–18 HP Water-Cooled Diesel)</strong></td><td>60 cm (24&quot;) Rotavator</td><td>18 pcs · <strong>6F+2R</strong></td><td>6.00-12</td><td>363 / 468 kg (508 kg working)</td><td>On request</td></tr>
        </tbody>
      </table>
    </div>
  </section>

  <section class="pdp-section" id="agr-rfq" style="max-width:1280px;margin:0 auto;padding:36px 24px 16px;">
    <div class="dl-bar" style="align-items:flex-start;flex-direction:column;gap:16px;">
      <div>
        <h2 style="font-size:22px;margin-bottom:8px;">Request Agricultural Machinery Datasheets &amp; 40HQ Factory Quotes</h2>
        <p style="font-size:14px;color:#525252;margin-bottom:10px;">Send four field parameters to get exact FOB pricing, attachment compatibility, and container loading plans within 24 hours:</p>
        <ul style="margin:0 0 4px 18px;font-size:14px;color:#262626;line-height:1.7;">
          <li><strong>Soil &amp; Crop Type</strong>: Dryland vegetable plots, orchards, paddy fields, or heavy hardpan soil</li>
          <li><strong>Machine Class &amp; Fuel</strong>: 7–13 HP Gasoline Tiller, 5–13 HP Air-Cooled Diesel Tiller, FSHMT-370 Multi-Function Two-Wheel Tractor (6.5–13 HP), or 18HP ZS1105 Walking Tractor</li>
          <li><strong>Working Width &amp; Implements</strong>: 100 / 105 / 135 cm dryland blades or 600 mm rear rotavator, plow &amp; trailer hitch</li>
          <li><strong>Destination Port &amp; Order Qty</strong> (iron-frame export cartons, OEM color/logo &amp; mixed 20GP/40HQ loading)</li>
        </ul>
      </div>
      <div style="display:flex;gap:12px;flex-wrap:wrap;">
        <button class="pill-btn pill-dark add-quote" data-id="AGRI-MACHINERY-RFQ" data-name="Power Tillers &amp; 18HP Walking Tractor Quote" data-spec="Provide Soil Type, Fuel, Width &amp; Destination Port">Request Agricultural Quote</button>
        <a href="$p/contact/" class="pill-btn pill-outline-dark">Contact Export Team</a>
      </div>
    </div>
  </section>

  <section class="pdp-section" id="agr-faq" style="max-width:1280px;margin:0 auto;padding:32px 24px 64px;">
    <h2>Agricultural Machinery FAQs</h2>
    <div style="display:grid;gap:16px;margin-top:16px;">
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">What makes the FSHMT-370 different from a standard rotary power tiller?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">The <a href="$p/products/agricultural-machinery/fshmt-370/" class="text-link">FSHMT-370</a> is a multi-function two-wheel tractor (120 kg) with all-gear direct transmission, 3 forward + 3 (or 2) reverse gears, a 990 rpm PTO (at 3,600 rpm engine speed), and a handlebar that adjusts in height and sideways and rotates 180°. It is offered with 6.5, 7, 9, or 13 HP engines, electric or recoil start, and 5.00×10 or 4.00×10 wheels.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">What is the difference between a WG rotary power tiller and the FSH-18L walking tractor?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">WG series power tillers (75–125 kg, 5–13 HP) mount 24–40 rotary blades directly on the axle for nimble 100–135 cm tilling in orchards, greenhouses, and vegetable plots. The <a href="$p/products/agricultural-machinery/fsh-18l/" class="text-link">FSH-18L</a> (508 kg working weight, ZS1105 17–18 HP water-cooled diesel, 6F+2R gears) is a dual-purpose single-axle tractor built for heavy deep rototilling (600 mm rear rotavator) plus pulling trailers, plows, and farm implements.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">Should I choose gear drive or chain-belt drive on a rotary power tiller?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Full gear-drive models (<a href="$p/products/agricultural-machinery/wg4-0-100fq-zc/" class="text-link">WG4.0-100FQ-ZC</a> through <a href="$p/products/agricultural-machinery/wg7-5-135fc-zc/" class="text-link">WG7.5-135FC-ZC</a>) deliver stronger torque transfer and longer service life in hard clay or stony soils. Chain-and-belt drive (<a href="$p/products/agricultural-machinery/wg4-0-95fq-d/" class="text-link">WG4.0-95FQ-D</a>, 75 kg) lowers unit cost and weight for lighter garden and soft-soil cultivation.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">How are FUJIHENG power tillers packed and how many fit in a 40HQ container?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">WG series tillers ship in heavy-duty iron frames inside export cartons (1 pc/ctn): 280 pcs/40HQ for 7HP gasoline models (WG4.0-95FQ-D &amp; WG4.0-100FQ-ZC), 198 pcs/40HQ for WG4.0-100FC-ZC, and 144 pcs/40HQ for 105–135 cm models (WG4.5 to WG7.5).</p>
      </div>
    </div>
  </section>
"@
      $catFaqLd = ',{"@type":"FAQPage","mainEntity":[{"@type":"Question","name":"What makes the FSHMT-370 different from a standard rotary power tiller?","acceptedAnswer":{"@type":"Answer","text":"The FSHMT-370 is a 120 kg multi-function two-wheel tractor with all-gear direct transmission, 3 forward and 3 (or 2) reverse gears, a 990 rpm PTO at 3,600 rpm engine speed, and a height/sideways adjustable handlebar that rotates 180 degrees. It is offered with 6.5, 7, 9, or 13 HP engines, electric or recoil start, and 5.00x10 or 4.00x10 wheels."}},{"@type":"Question","name":"What is the difference between a WG rotary power tiller and the FSH-18L walking tractor?","acceptedAnswer":{"@type":"Answer","text":"WG series power tillers (75-125 kg, 5-13 HP) mount 24-40 rotary blades on the axle for nimble 100-135 cm tilling in orchards and vegetable farms. The FSH-18L (508 kg working weight, ZS1105 17-18 HP water-cooled diesel, 6F+2R gears) is a heavy single-axle walking tractor for deep 600 mm rear rototilling and pulling plows or trailers."}},{"@type":"Question","name":"Should I choose gear drive or chain-belt drive on a rotary power tiller?","acceptedAnswer":{"@type":"Answer","text":"Full gear-drive models (WG4.0-100FQ-ZC through WG7.5-135FC-ZC) offer higher torque durability for hard soils, while chain-belt drive (WG4.0-95FQ-D, 75 kg) provides lower weight and budget-friendly cultivation for softer plots."}},{"@type":"Question","name":"How many FUJIHENG power tillers fit in a 40HQ container?","acceptedAnswer":{"@type":"Answer","text":"Packed in iron frames inside export cartons, 40HQ loading is 280 units for WG4.0-95FQ-D and WG4.0-100FQ-ZC, 198 units for WG4.0-100FC-ZC, and 144 units for WG4.5-105 and WG6.5/WG7.5-135 models."}}]}'
    } elseif ($mainCat -eq 'construction-machinery') {
      if ($L.code -eq 'es') {
        $catMetaTitle = 'Compactadoras, Apisonadoras y Equipos de Concreto | FUJIHENG'
        $catMetaDesc  = 'Compare 12 equipos Fujiheng: planchas compactadoras (10–50 kN), apisonadora RM80, allanadoras, cortadoras de concreto y vibradores. Cotización de fábrica.'
        $catDisplayH1 = 'Compactadoras, Apisonadoras y Equipos de Concreto'
      } elseif ($L.code -eq 'pt') {
        $catMetaTitle = 'Compactadores, Placas Vibratórias e Concreto | FUJIHENG'
        $catMetaDesc  = 'Compare 12 máquinas Fujiheng: placas vibratórias (10–50 kN), compactador RM80, acabadoras de piso, cortadoras de concreto e vibradores. Orçamento FOB.'
        $catDisplayH1 = 'Compactadores, Placas Vibratórias e Máquinas para Concreto'
      } else {
        $catMetaTitle = 'Plate Compactors, Tamping Rammers & Concrete Tools | FUJIHENG'
        $catMetaDesc  = 'Compare 12 FUJIHENG plate compactors (10–50 kN / 2,250–11,240 lbf), RM80 tamping rammer, power trowels, concrete cutters & vibrators. Request FOB pricing.'
        $catDisplayH1 = 'Plate Compactors, Tamping Rammers & Concrete Equipment'
      }
      $catHeroSub  = 'Compare 12 engine-driven jobsite machines for contractors and rental fleets: forward & reversible plate compactors (10–50 kN / 2,250–11,240 lbf), RM80 tamping rammer (88 kg / 194 lbs), 580–1,000 mm power trowels, 400–500 mm concrete road cutters, and 28–60 mm concrete vibrators—powered by GX160–GX420, Robin EY20/EH12, or 178F–192F diesel engines.'
      $catHeroCtas = @"
    <div class="hero-actions" style="margin-top:20px;">
      <a href="#con-catalog" class="pill-btn pill-dark">Filter All 12 Models ↓</a>
      <a href="#con-compare" class="pill-btn pill-outline-dark">Compare All 12 Specs</a>
      <a href="$p/guides/tamping-rammer-vs-plate-compactor/" class="pill-btn pill-outline-dark">Rammer vs. Plate Guide ›</a>
      <a href="#con-rfq" class="pill-btn pill-outline-dark">Request Rental/OEM Quote</a>
    </div>
"@
      $catAfterMain = @"
  <script>
  (function(){
    var pills = document.querySelectorAll('.con-filter-pill');
    var cards = document.querySelectorAll('#con-catalog .cat-card');
    var search = document.getElementById('catalogSearch');
    var activeTag = 'all';
    function applyConFilter(){
      var q = search ? (search.value || '').trim().toLowerCase() : '';
      cards.forEach(function(c){
        var tags = (c.getAttribute('data-con-tags') || '').split(/\s+/);
        var txt = (c.getAttribute('data-search') || '').toLowerCase();
        var okTag = (activeTag === 'all') || (tags.indexOf(activeTag) !== -1);
        var okQ = (!q) || (txt.indexOf(q) !== -1);
        c.style.display = (okTag && okQ) ? '' : 'none';
      });
    }
    pills.forEach(function(btn){
      btn.addEventListener('click', function(){
        activeTag = btn.getAttribute('data-cf') || 'all';
        pills.forEach(function(b){ b.classList.remove('active'); });
        btn.classList.add('active');
        applyConFilter();
      });
    });
    if (search) search.addEventListener('input', applyConFilter);
  })();
  </script>
  <section class="pdp-section" id="con-selection" style="max-width:1280px;margin:0 auto;padding:48px 24px 16px;">
    <h2>Jobsite Selection Criteria (Metric &amp; Imperial Specs)</h2>
    <p style="color:#525252;max-width:860px;margin-bottom:24px;">Match your equipment to soil cohesion, slab finishing, or road-cutting requirements—or read our <a href="$p/guides/tamping-rammer-vs-plate-compactor/" class="text-link">Tamping Rammer vs. Plate Compactor Guide</a>.</p>
    <div class="logistics-grid" style="grid-template-columns:repeat(auto-fit,minmax(210px,1fr));">
      <div class="log-box"><small>Soil &amp; Workflow Fit</small><strong>5 Jobsite Categories</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">Cohesive trench ramming (RM80), granular/asphalt plates (6 models), slab trowels, cutters &amp; vibrators.</span></div>
      <div class="log-box"><small>Impact Force (3 Duty Tiers)</small><strong>10 – 50 kN (2,250–11,240 lbf)</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">Light 10–13 kN (2,250–2,920 lbf) · Medium 20 kN (4,500 lbf) · Heavy Reversible 35–50 kN (7,870–11,240 lbf).</span></div>
      <div class="log-box"><small>OEM &amp; Engine Flexibility</small><strong>Gas · Diesel · Bare Chassis</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">GX160–GX420, EY20/EH12, 178F–192F diesel, or private-label engine-less frames for local engine assembly.</span></div>
      <div class="log-box"><small>Jobsite Accessories</small><strong>Water Tank · Pad · Wheels</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">FSHC-90T asphalt water tank, paver pads, wheel kits, 35 L cutter tanks &amp; 5 vibrator couplings.</span></div>
      <div class="log-box"><small>20GP Rental Fleet Loading</small><strong>36 – 108 pcs / 20GP</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">108 forward plates, 55–60 heavy reversible plates, or 36 concrete cutters per 20GP container.</span></div>
    </div>
  </section>

  <section class="pdp-section" id="con-compare" style="max-width:1280px;margin:0 auto;padding:36px 24px 16px;">
    <h2>All 12 Construction &amp; Concrete Machines Specification Comparison</h2>
    <p style="color:#525252;max-width:860px;margin-bottom:20px;">Compare impact force (kN &amp; lbf), plate/blade/head size (mm &amp; inches), operating weight (kg &amp; lbs), engine options, and 20GP container loading.</p>
    <div style="overflow-x:auto;">
      <table class="spec-sheet">
        <thead>
          <tr>
            <th>Model</th>
            <th>Equipment Type</th>
            <th>Force / Size</th>
            <th>Plate / Blade / Head</th>
            <th>Engine Options</th>
            <th>Weight (kg · lbs)</th>
            <th>20GP Qty</th>
          </tr>
        </thead>
        <tbody>
          <tr><td><a href="$p/products/construction-machinery/rm80/" class="text-link"><strong>RM80</strong></a></td><td>Tamping Rammer</td><td>~10 kN (1,000 kg / 2,200 lbf) · 450–650 BPM</td><td>300 &times; 310 mm (11.8&quot; &times; 12.2&quot;)</td><td>GX160 / EY20 / EH12 / GXR120</td><td>88 kg (194 lbs)</td><td>On request</td></tr>
          <tr><td><a href="$p/products/construction-machinery/fshc-60/" class="text-link"><strong>FSHC-60</strong></a></td><td>Forward Plate</td><td>10 kN (2,250 lbf) · 5,600 VPM</td><td>510 &times; 350 mm (20&quot; &times; 13.8&quot;)</td><td>GX160 / EY20</td><td>60 kg (132 lbs)</td><td>108 pcs</td></tr>
          <tr><td><a href="$p/products/construction-machinery/fshc-90/" class="text-link"><strong>FSHC-90</strong></a></td><td>Forward Plate</td><td>13 kN (2,920 lbf) · 5,600 VPM</td><td>550 &times; 420 mm (21.6&quot; &times; 16.5&quot;)</td><td>GX160 / EY20</td><td>85 kg (187 lbs)</td><td>108 pcs</td></tr>
          <tr><td><a href="$p/products/construction-machinery/fshc-90t/" class="text-link"><strong>FSHC-90T</strong></a></td><td>Forward Plate (Water Tank)</td><td>13 kN (2,920 lbf) · 5,600 VPM</td><td>550 &times; 420 mm (21.6&quot; &times; 16.5&quot;)</td><td>GX160 / EY20</td><td>85 kg (187 lbs)</td><td>108 pcs</td></tr>
          <tr><td><a href="$p/products/construction-machinery/fshc-100/" class="text-link"><strong>FSHC-100</strong></a></td><td>Forward Plate</td><td>20 kN (4,500 lbf) · 5,600 VPM</td><td>610 &times; 460 mm (24&quot; &times; 18.1&quot;)</td><td>GX160 / EY20</td><td>97 kg (214 lbs)</td><td>108 pcs</td></tr>
          <tr><td><a href="$p/products/construction-machinery/fshc-160/" class="text-link"><strong>FSHC-160</strong></a></td><td>Reversible Plate</td><td><strong>35 kN (7,870 lbf)</strong> · 3,840 VPM</td><td>690 &times; 480 mm (27.2&quot; &times; 18.9&quot;)</td><td>GX390 / 178F / 186F Diesel</td><td>160 kg (353 lbs)</td><td>60 pcs</td></tr>
          <tr><td><a href="$p/products/construction-machinery/fshc-330/" class="text-link"><strong>FSHC-330</strong></a></td><td>Reversible Plate</td><td><strong>50 kN (11,240 lbf)</strong> · 3,600 VPM</td><td>900 &times; 680 mm (35.4&quot; &times; 26.8&quot;)</td><td>GX420 / 186F / 192F Diesel</td><td>305 kg (672 lbs)</td><td>55 pcs</td></tr>
          <tr><td><a href="$p/products/construction-machinery/fshs60/" class="text-link"><strong>FSHS60</strong></a></td><td>Power Trowel (Edging)</td><td>60–100 rpm · 4 Blades</td><td>580 mm (23&quot;) Dia.</td><td>EY20 5HP / GX200 6.5HP</td><td>65 kg (143 lbs)</td><td>On request</td></tr>
          <tr><td><a href="$p/products/construction-machinery/fshs100/" class="text-link"><strong>FSHS100</strong></a></td><td>Power Trowel (Slab)</td><td>50–130 rpm · 4 Blades</td><td>1,000 mm (39&quot;) Dia.</td><td>EY20 5HP / GX200 6.5HP</td><td>80 kg (176 lbs)</td><td>On request</td></tr>
          <tr><td><a href="$p/products/construction-machinery/fshct400/" class="text-link"><strong>FSHCT400</strong></a></td><td>Concrete Road Cutter</td><td>17 cm (6.7&quot;) Max Cut · 35 L Tank</td><td>30–40 cm (12&quot;–16&quot;) Blade</td><td>FSH390 13HP Gas / FSH186F 10HP Diesel</td><td>130 kg (287 lbs)</td><td>36 pcs</td></tr>
          <tr><td><a href="$p/products/construction-machinery/fshct500/" class="text-link"><strong>FSHCT500</strong></a></td><td>Concrete Road Cutter</td><td>18 cm (7.1&quot;) Max Cut · 35 L Tank</td><td>45–50 cm (16&quot;–18&quot;) Blade</td><td>FSH390 13HP Gas / FSH186F 10HP Diesel</td><td>145 kg (320 lbs)</td><td>36 pcs</td></tr>
          <tr><td><a href="$p/products/construction-machinery/fshv-series/" class="text-link"><strong>FSHV-SERIES</strong></a></td><td>Concrete Vibrator</td><td>9,800–12,000 VPM · 6 m Shaft</td><td>28 / 32 / 38 / 45 / 50 / 60 mm</td><td>FSH20-A / FSH160</td><td>22 kg (48 lbs) Drive</td><td>High</td></tr>
        </tbody>
      </table>
    </div>
  </section>

  <section class="pdp-section" id="con-rfq" style="max-width:1280px;margin:0 auto;padding:36px 24px 16px;">
    <div class="dl-bar" style="align-items:flex-start;flex-direction:column;gap:16px;">
      <div>
        <h2 style="font-size:22px;margin-bottom:8px;">Request Contractor &amp; Rental-Fleet Factory Pricing</h2>
        <p style="font-size:14px;color:#525252;margin-bottom:10px;">Include four specifications for matched datasheets, mixed 20GP/40HQ loading plans, and FOB quotes within 24 hours:</p>
        <ul style="margin:0 0 4px 18px;font-size:14px;color:#262626;line-height:1.7;">
          <li><strong>Equipment Mix</strong>: Rammers, Forward/Reversible Compactors (kN class), Power Trowels, Cutters, or Vibrators</li>
          <li><strong>Engine Specification</strong>: FUJIHENG OEM GX/EY20-class gasoline, air-cooled diesel (178F–192F), or engine-less chassis</li>
          <li><strong>Jobsite Accessories</strong>: Asphalt water tank (FSHC-90T), wheel kit, spare trowel blades, or vibrator coupling type (Pin / Butterfly / Dynapac / Japan / Malaysia)</li>
          <li><strong>Destination Port &amp; Container Qty</strong> (mixed-SKU 20GP / 40HQ &amp; OEM frame colors supported)</li>
        </ul>
      </div>
      <div style="display:flex;gap:12px;flex-wrap:wrap;">
        <button class="pill-btn pill-dark add-quote" data-id="CONSTRUCTION-RFQ" data-name="Construction &amp; Concrete Equipment Factory Quote" data-spec="Provide Models, Engine Type, Accessories &amp; Port">Request Construction Quote</button>
        <a href="$p/contact/" class="pill-btn pill-outline-dark">Contact Export Team</a>
      </div>
    </div>
  </section>

  <section class="pdp-section" id="con-faq" style="max-width:1280px;margin:0 auto;padding:32px 24px 64px;">
    <h2>Construction Equipment FAQs</h2>
    <div style="display:grid;gap:16px;margin-top:16px;">
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">When should I use the RM80 tamping rammer vs. an FSHC plate compactor?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Use the <a href="$p/products/construction-machinery/rm80/" class="text-link">RM80 tamping rammer</a> (88 kg, ~10 kN / 2,200 lbf, 300&times;310 mm shoe) for cohesive clay soils, narrow utility trenches, and foundation backfills. Use <a href="$p/products/construction-machinery/fshc-60/" class="text-link">FSHC-60</a>–<a href="$p/products/construction-machinery/fshc-330/" class="text-link">FSHC-330</a> plate compactors (10–50 kN / 2,250–11,240 lbf) for granular sand, gravel sub-bases, pavers, and asphalt patching (<a href="$p/products/construction-machinery/fshc-90t/" class="text-link">FSHC-90T</a> with water tank).</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">Which vibrator poker couplings does FUJIHENG FSHV-SERIES support?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Our <a href="$p/products/construction-machinery/fshv-series/" class="text-link">FSHV-SERIES</a> drive units (22 kg, FSH20-A / FSH160 engine) ship with all five regional quick-coupling standards—Pin Type, Butterfly, Dynapac, Japan (hex), and Malaysia—paired with 28, 32, 38, 45, 50, or 60 mm poker heads on 6 m flexible shafts.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">Can rental fleets order gasoline or diesel options across compactors and cutters?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Yes. Heavy reversible compactors (<a href="$p/products/construction-machinery/fshc-160/" class="text-link">FSHC-160</a> 35 kN &amp; <a href="$p/products/construction-machinery/fshc-330/" class="text-link">FSHC-330</a> 50 kN) and concrete cutters (<a href="$p/products/construction-machinery/fshct400/" class="text-link">FSHCT400</a> &amp; <a href="$p/products/construction-machinery/fshct500/" class="text-link">FSHCT500</a>) are available with both gasoline (GX390/GX420 class) and air-cooled diesel (178F/186F/192F) engines.</p>
      </div>
    </div>
  </section>
"@
      $catFaqLd = ',{"@type":"FAQPage","mainEntity":[{"@type":"Question","name":"When should I use the RM80 tamping rammer vs. an FSHC plate compactor?","acceptedAnswer":{"@type":"Answer","text":"Use the RM80 tamping rammer (88 kg, ~10 kN / 2,200 lbf) for cohesive clay soils, narrow utility trenches, and foundation backfills. Use FSHC-60 through FSHC-330 plate compactors (10-50 kN / 2,250-11,240 lbf) for granular sand, gravel sub-bases, pavers, and asphalt."}},{"@type":"Question","name":"Which vibrator poker couplings does FUJIHENG FSHV-SERIES support?","acceptedAnswer":{"@type":"Answer","text":"FSHV-SERIES concrete vibrators support Pin Type, Butterfly, Dynapac, Japan, and Malaysia couplings with 28 to 60 mm poker heads and 6 m flexible shafts."}},{"@type":"Question","name":"Can rental fleets order gasoline or diesel options across compactors and cutters?","acceptedAnswer":{"@type":"Answer","text":"Yes. Heavy reversible plate compactors (FSHC-160 35 kN, FSHC-330 50 kN) and concrete cutters (FSHCT400, FSHCT500) offer both gasoline (GX390/GX420 class) and air-cooled diesel (178F/186F/192F) engines."}}]}'
    } elseif ($mainCat -eq 'garden-machinery') {
      if ($L.code -eq 'es') {
        $catMetaTitle = 'Hidrolavadoras 2200–3600 PSI y Fumigadoras | FUJIHENG'
        $catMetaDesc  = 'Compare 6 equipos Fujiheng: hidrolavadoras gasolina y diésel de 165–248 bar (2200–3600 PSI, 2.25–4.81 GPM) y fumigadoras agrícolas de 13–40 L/min.'
        $catDisplayH1 = 'Hidrolavadoras Comerciales (2200–3600 PSI) y Fumigadoras Agrícolas'
      } elseif ($L.code -eq 'pt') {
        $catMetaTitle = 'Lavadoras 2200–3600 PSI e Pulverizadores | FUJIHENG'
        $catMetaDesc  = 'Compare 6 equipamentos Fujiheng: lavadoras gasolina e diesel de 165–248 bar (2200–3600 PSI, 2.25–4.81 GPM) e pulverizadores agrícolas de 13–40 L/min.'
        $catDisplayH1 = 'Lavadoras de Alta Pressão (2200–3600 PSI) e Pulverizadores Agrícolas'
      } else {
        $catMetaTitle = '2200–3600 PSI Gas/Diesel Pressure Washers & Sprayers | FUJIHENG'
        $catMetaDesc  = 'Compare 6 commercial gas & diesel pressure washers (165–248 bar / 2,200–3,600 PSI, 2.25–4.81 GPM) and 13–40 L/min orchard sprayers. Request FOB quote.'
        $catDisplayH1 = 'Commercial Gas & Diesel Pressure Washers & Power Sprayers'
      }
      $catHeroSub  = 'Compare 6 engine-driven commercial cleaning & agricultural spraying units: 4 high-pressure washers from 165 to 248 bar (2,200–3,600 PSI) and 510 to 1,092 L/h (2.25–4.81 GPM, up to ~17,300 Cleaning Units) with 6.5–13 HP gasoline or 10 HP diesel engines, plus 2 high-flow orchard power sprayers (13–40 L/min, 10–40 bar).'
      $catHeroCtas = @"
    <div class="hero-actions" style="margin-top:20px;">
      <a href="#gar-catalog" class="pill-btn pill-dark">Filter All 6 Models ↓</a>
      <a href="#gar-compare" class="pill-btn pill-outline-dark">Compare PSI, GPM &amp; Bar</a>
      <a href="$p/guides/commercial-pressure-washer-psi-gpm-guide/" class="pill-btn pill-outline-dark">PSI &amp; GPM Sizing Guide ›</a>
      <a href="#gar-rfq" class="pill-btn pill-outline-dark">Request Factory Quote</a>
    </div>
"@
      $catAfterMain = @"
  <script>
  (function(){
    var pills = document.querySelectorAll('.gar-filter-pill');
    var cards = document.querySelectorAll('#gar-catalog .cat-card');
    var search = document.getElementById('catalogSearch');
    var activeTag = 'all';
    function applyGarFilter(){
      var q = search ? (search.value || '').trim().toLowerCase() : '';
      cards.forEach(function(c){
        var tags = (c.getAttribute('data-gar-tags') || '').split(/\s+/);
        var txt = (c.getAttribute('data-search') || '').toLowerCase();
        var okTag = (activeTag === 'all') || (tags.indexOf(activeTag) !== -1);
        var okQ = (!q) || (txt.indexOf(q) !== -1);
        c.style.display = (okTag && okQ) ? '' : 'none';
      });
    }
    pills.forEach(function(btn){
      btn.addEventListener('click', function(){
        activeTag = btn.getAttribute('data-gf') || 'all';
        pills.forEach(function(b){ b.classList.remove('active'); });
        btn.classList.add('active');
        applyGarFilter();
      });
    });
    if (search) search.addEventListener('input', applyGarFilter);
  })();
  </script>
  <section class="pdp-section" id="gar-selection" style="max-width:1280px;margin:0 auto;padding:48px 24px 16px;">
    <h2>Commercial Selection Criteria (PSI, GPM, Bar &amp; L/min)</h2>
    <p style="color:#525252;max-width:860px;margin-bottom:24px;">Match pressure, water flow, and engine fuel to fleet washing, concrete cleaning, or orchard spraying—or read our <a href="$p/guides/commercial-pressure-washer-psi-gpm-guide/" class="text-link">Commercial Pressure Washer PSI, GPM &amp; Diesel Guide</a>.</p>
    <div class="logistics-grid" style="grid-template-columns:repeat(auto-fit,minmax(210px,1fr));">
      <div class="log-box"><small>Pressure Range</small><strong>165 – 248 bar (2,200–3,600 PSI)</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">2,200 PSI light commercial, 2,700 PSI mid-duty, and 3,600 PSI heavy jobsite &amp; fleet degreasing.</span></div>
      <div class="log-box"><small>Flow &amp; Cleaning Units</small><strong>2.25 – 4.81 GPM (~17,300 CU)</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">510–1,092 L/h (8.5–18.2 L/min). High GPM rinses grease and mud up to 3.5&times; faster than 2.2 GPM units.</span></div>
      <div class="log-box"><small>Gasoline &amp; Diesel Power</small><strong>5.0 – 13 HP Engines</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">Honda GX / Robin EY20-class petrol (FSH160–FSH390) and Yanmar-class diesel (FSH173F / FSH186FE).</span></div>
      <div class="log-box"><small>Start &amp; Mobility</small><strong>Manual / Electric Start</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">All 4 pressure washers support recoil or 12V key-start on compact steel frames (30–97 kg).</span></div>
      <div class="log-box"><small>Orchard &amp; Crop Spraying</small><strong>13 – 40 L/min (3.4–10.6 GPM)</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">FSHS22A (10–40 bar) &amp; FSHS30A-D (20–35 bar) power sprayers built for fruit trees &amp; plantations.</span></div>
    </div>
  </section>

  <section class="pdp-section" id="gar-compare" style="max-width:1280px;margin:0 auto;padding:36px 24px 16px;">
    <h2>All 6 Pressure Washers &amp; Power Sprayers Comparison</h2>
    <p style="color:#525252;max-width:860px;margin-bottom:20px;">Compare verified bar / PSI, water flow in L/h, L/min &amp; US GPM, Cleaning Units (PSI &times; GPM), engine options, start type, and net weight.</p>
    <div style="overflow-x:auto;">
      <table class="spec-sheet">
        <thead>
          <tr>
            <th>Model</th>
            <th>Type</th>
            <th>Pressure (bar · PSI)</th>
            <th>Water Flow (L/h · L/min · GPM)</th>
            <th>Cleaning Units</th>
            <th>Engine &amp; Fuel</th>
            <th>Start &amp; Weight</th>
          </tr>
        </thead>
        <tbody>
          <tr><td><a href="$p/products/garden-machinery/fshw220/" class="text-link"><strong>FSHW220</strong></a></td><td>Pressure Washer</td><td>165 bar (2,200 PSI)</td><td>510 L/h · 8.5 L/min (2.25 GPM)</td><td>~4,950 CU</td><td>FSH200 / FSH20-A (6.5 HP Gas)</td><td>Manual / Electric · 30 kg (66 lbs)</td></tr>
          <tr><td><a href="$p/products/garden-machinery/fshw270/" class="text-link"><strong>FSHW270</strong></a></td><td>Pressure Washer</td><td>186 bar (2,700 PSI)</td><td>756 L/h · 12.6 L/min (3.33 GPM)</td><td>~8,990 CU</td><td>FSH200 / FSH20-A / FSH173F (6.5 HP Gas/Diesel)</td><td>Manual / Electric · 48 kg (106 lbs)</td></tr>
          <tr><td><a href="$p/products/garden-machinery/fshw360b/" class="text-link"><strong>FSHW360B</strong></a></td><td>Commercial Washer</td><td><strong>248 bar (3,600 PSI)</strong></td><td><strong>1,092 L/h · 18.2 L/min (4.81 GPM)</strong></td><td><strong>~17,300 CU</strong></td><td>FSH390 (13 HP Gas)</td><td>Manual / Electric · 82 kg (181 lbs)</td></tr>
          <tr><td><a href="$p/products/garden-machinery/fshw360d/" class="text-link"><strong>FSHW360D</strong></a></td><td>Diesel Washer</td><td><strong>248 bar (3,600 PSI)</strong></td><td><strong>1,092 L/h · 18.2 L/min (4.81 GPM)</strong></td><td><strong>~17,300 CU</strong></td><td><strong>FSH186FE (10 HP Diesel)</strong></td><td>Manual / Electric · 97 kg (214 lbs)</td></tr>
          <tr><td><a href="$p/products/garden-machinery/fshs22a/" class="text-link"><strong>FSHS22A</strong></a></td><td>Power Sprayer</td><td>10–40 bar (145–580 PSI)</td><td>13–22 L/min (3.4–5.8 GPM)</td><td>800–1,200 rpm</td><td>FSH20-A / FSH160 / FSH173F (5.0–5.5 HP Gas/Diesel)</td><td>Trolley Frame · 28 kg (62 lbs)</td></tr>
          <tr><td><a href="$p/products/garden-machinery/fshs30a-d/" class="text-link"><strong>FSHS30A-D</strong></a></td><td>High-Flow Sprayer</td><td>20–35 bar (290–508 PSI)</td><td><strong>30–40 L/min (7.9–10.6 GPM)</strong></td><td>High-Flow Farm</td><td>FSH20-A / FSH160 / FSH173F (5.0–5.5 HP Gas/Diesel)</td><td>Heavy Frame · 40 kg (88 lbs)</td></tr>
        </tbody>
      </table>
    </div>
  </section>

  <section class="pdp-section" id="gar-rfq" style="max-width:1280px;margin:0 auto;padding:36px 24px 16px;">
    <div class="dl-bar" style="align-items:flex-start;flex-direction:column;gap:16px;">
      <div>
        <h2 style="font-size:22px;margin-bottom:8px;">Request Pressure Washer &amp; Power Sprayer Factory Pricing</h2>
        <p style="font-size:14px;color:#525252;margin-bottom:10px;">Send four parameters for datasheets, mixed-SKU 20GP/40HQ loading plans, and FOB Shanghai/Ningbo quotes within 24 hours:</p>
        <ul style="margin:0 0 4px 18px;font-size:14px;color:#262626;line-height:1.7;">
          <li><strong>Target Pressure &amp; Flow</strong>: 2,200 / 2,700 / 3,600 PSI (165–248 bar) washer, or 13–22 / 30–40 L/min orchard power sprayer</li>
          <li><strong>Fuel &amp; Engine Class</strong>: Gasoline (FSH160 / FSH200 / FSH20-A / FSH390) or Diesel (FSH173F / FSH186FE)</li>
          <li><strong>Starting System &amp; Accessories</strong>: Recoil manual start or 12V electric start, hose length, spray lance / quick-connect nozzles</li>
          <li><strong>Destination Port &amp; Order Qty</strong> (mixed containers with engines, generators, water pumps &amp; tillers supported)</li>
        </ul>
      </div>
      <div style="display:flex;gap:12px;flex-wrap:wrap;">
        <button class="pill-btn pill-dark add-quote" data-id="GARDEN-RFQ" data-name="Pressure Washers &amp; Power Sprayers Factory Quote" data-spec="Specify PSI/Bar, Flow (GPM or L/min), Gas/Diesel, Start &amp; Port">Request Factory Quote</button>
        <a href="$p/contact/" class="pill-btn pill-outline-dark">Contact Export Team</a>
      </div>
    </div>
  </section>

  <section class="pdp-section" id="gar-faq" style="max-width:1280px;margin:0 auto;padding:32px 24px 64px;">
    <h2>Pressure Washer &amp; Power Sprayer FAQs</h2>
    <div style="display:grid;gap:16px;margin-top:16px;">
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">Why do commercial buyers compare GPM and Cleaning Units (PSI &times; GPM), not just PSI?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">PSI breaks loose dirt and oil, while GPM carries debris away. For example, our <a href="$p/products/garden-machinery/fshw220/" class="text-link">FSHW220</a> delivers 2,200 PSI at 2.25 GPM (~4,950 CU), whereas <a href="$p/products/garden-machinery/fshw360b/" class="text-link">FSHW360B</a> and <a href="$p/products/garden-machinery/fshw360d/" class="text-link">FSHW360D</a> deliver 3,600 PSI at 4.81 GPM (~17,300 CU)—cleaning concrete, plant equipment, and heavy trucks roughly 3.5&times; faster.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">What is the difference between FSHW360B (13 HP Gasoline) and FSHW360D (10 HP Diesel)?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Both deliver the exact same 248 bar (3,600 PSI) and 1,092 L/h (4.81 GPM) hydraulic output with manual or electric start. <a href="$p/products/garden-machinery/fshw360b/" class="text-link">FSHW360B</a> (82 kg, FSH390 13 HP gas) offers lower upfront cost and lighter transport, while <a href="$p/products/garden-machinery/fshw360d/" class="text-link">FSHW360D</a> (97 kg, FSH186FE 10 HP diesel) is built for continuous multi-shift diesel jobsites, mines, and farms where diesel fuel is already on site.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">When should I choose FSHS22A or FSHS30A-D power sprayers instead of a pressure washer?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">High-pressure washers (165–248 bar) are engineered for hard-surface cleaning and would damage crops. For orchard pest control, vineyard misting, and livestock disinfection, choose <a href="$p/products/garden-machinery/fshs22a/" class="text-link">FSHS22A</a> (10–40 bar, 13–22 L/min) or <a href="$p/products/garden-machinery/fshs30a-d/" class="text-link">FSHS30A-D</a> (20–35 bar, 30–40 L/min), both configurable with 5.0–5.5 HP gasoline or FSH173F diesel engines.</p>
      </div>
    </div>
  </section>
"@
      $catFaqLd = ',{"@type":"FAQPage","mainEntity":[{"@type":"Question","name":"Why do commercial buyers compare GPM and Cleaning Units (PSI x GPM), not just PSI?","acceptedAnswer":{"@type":"Answer","text":"PSI breaks loose dirt and grease while GPM flushes debris away. FSHW220 delivers 2,200 PSI at 2.25 GPM (~4,950 CU), while FSHW360B and FSHW360D deliver 3,600 PSI at 4.81 GPM (~17,300 CU) for roughly 3.5x faster heavy commercial cleaning."}},{"@type":"Question","name":"What is the difference between FSHW360B (13 HP Gasoline) and FSHW360D (10 HP Diesel)?","acceptedAnswer":{"@type":"Answer","text":"Both deliver 248 bar (3,600 PSI) and 1,092 L/h (4.81 GPM) with manual or electric start. FSHW360B (82 kg, FSH390 gas) is lighter with lower initial cost, while FSHW360D (97 kg, FSH186FE diesel) suits continuous multi-shift diesel jobsites and agricultural fleets."}},{"@type":"Question","name":"When should I choose FSHS22A or FSHS30A-D power sprayers instead of a pressure washer?","acceptedAnswer":{"@type":"Answer","text":"Use 165-248 bar pressure washers for concrete, vehicles, and machinery. For orchards, plantations, and crop protection, choose FSHS22A (10-40 bar, 13-22 L/min) or FSHS30A-D (20-35 bar, 30-40 L/min) agricultural power sprayers with gasoline or FSH173F diesel engines."}}]}'
    } elseif ($mainCat -eq 'engines') {
      if ($subCat -eq 'gasoline') {
        if ($L.code -eq 'es') {
          $catMetaTitle = 'Motores Gasolina OHV, V-Twin y Queroseno 5–32 HP | FUJIHENG'
          $catMetaDesc  = 'Compare 14 motores a gasolina y queroseno: monocilíndricos OHV 163–459 cc (5.5–18 HP), Robin EY20/EY20K y V-Twin eléctricos de hasta 24 kW máx.'
          $catDisplayH1 = 'Motores OEM a Gasolina, V-Twin y Queroseno (4.3–32 HP)'
        } elseif ($L.code -eq 'pt') {
          $catMetaTitle = 'Motores Gasolina OHV, V-Twin e Querosene 5–32 HP | FUJIHENG'
          $catMetaDesc  = 'Compare 14 motores a gasolina e querosene: monocilíndricos OHV 163–459 cc (5.5–18 HP), Robin EY20/EY20K e V-Twin elétricos de até 24 kW máx.'
          $catDisplayH1 = 'Motores OEM a Gasolina, V-Twin e Querosene (4.3–32 HP)'
        } else {
          $catMetaTitle = '5–32 HP OHV, V-Twin & Kerosene Gasoline Engines | FUJIHENG'
          $catMetaDesc  = 'Compare 14 gasoline & kerosene OEM engines: GX-class OHV (163–459 cc, 5.5–18 HP), Robin EY20/EY20K (4.3–5 HP) & V-Twin (669–999 cc, up to 24 kW max).'
          $catDisplayH1 = 'Gasoline OHV, V-Twin & Kerosene OEM Engines (4.3–32 HP)'
        }
        $catHeroSub = 'Compare 14 factory-direct gasoline & kerosene engines for OEM equipment builders and aftermarket distributors: 8 Honda GX-class OHV single-cylinder engines (163–459 cc, 5.5–18 HP), 2 Robin EY20/EY20K side-valve engines (169–183 cc), and 4 electric-start V-Twin OHV engines (669–999 cc, 12–24 kW max) with custom keyed, tapered, threaded, or gear-reduction PTO shafts.'
      } elseif ($subCat -eq 'diesel') {
        if ($L.code -eq 'es') {
          $catMetaTitle = 'Motores Diésel 5.5–36 HP (Aire, V-Twin y Agua) | FUJIHENG'
          $catMetaDesc  = 'Compare 18 motores diésel OEM: refrigerados por aire 173F–1105F, bicilíndricos V-Twin 2V88–2V95 (12–20 kW) y horizontales por agua ZH 16–36 HP.'
          $catDisplayH1 = 'Motores Diésel OEM: Aire, V-Twin y Enfriados por Agua (5.5–36 HP)'
        } elseif ($L.code -eq 'pt') {
          $catMetaTitle = 'Motores Diesel 5.5–36 HP (Ar, V-Twin e Água) | FUJIHENG'
          $catMetaDesc  = 'Compare 18 motores diesel OEM: refrigerados a ar 173F–1105F, bicilíndricos V-Twin 2V88–2V95 (12–20 kW) e horizontais a água ZH de 16 a 36 HP.'
          $catDisplayH1 = 'Motores Diesel OEM: Ar, V-Twin e Refrigerados a Água (5.5–36 HP)'
        } else {
          $catMetaTitle = '5.5–36 HP Air-Cooled, V-Twin & ZH Diesel Engines | FUJIHENG'
          $catMetaDesc  = 'Compare 18 OEM diesel engines: Yanmar-class air-cooled 173F–1105F (5.5–16 HP), V-Twin 2V88–2V95 (12–20 kW) & horizontal water-cooled ZH 16–36 HP.'
          $catDisplayH1 = 'Air-Cooled, V-Twin & Water-Cooled Diesel Engines (5.5–36 HP)'
        }
        $catHeroSub = 'Compare 18 direct-injection OEM diesel engines across 3 architectures: 8 Yanmar-class air-cooled single-cylinder engines (173F–1105F, 247–761 cc, 192–312 pcs/20GP), 3 air-cooled V-Twin diesel engines (2V88–2V95, 875–1,247 cc, up to 20 kW), and 7 horizontal water-cooled ZH engines (16–36 HP, evaporative or radiator cooling) for pumps, gensets, tractors, and heavy equipment.'
      } else {
        if ($L.code -eq 'es') {
          $catMetaTitle = 'Motores OEM Gasolina, Diésel y V-Twin (4.3–36 HP) | FUJIHENG'
          $catMetaDesc  = 'Compare 32 motores OEM Fujiheng: OHV tipo GX (5.5–18 HP), Robin EY20, bicilíndricos V-Twin hasta 24 kW y diésel enfriados por agua ZH de 16 a 36 HP.'
          $catDisplayH1 = 'Motores OEM Gasolina, Diésel, V-Twin y Enfriados por Agua (4.3–36 HP)'
        } elseif ($L.code -eq 'pt') {
          $catMetaTitle = 'Motores OEM Gasolina, Diesel e V-Twin (4.3–36 HP) | FUJIHENG'
          $catMetaDesc  = 'Compare 32 motores OEM Fujiheng: OHV classe GX (5.5–18 HP), Robin EY20, bicilíndricos V-Twin até 24 kW e diesel refrigerados a água ZH de 16 a 36 HP.'
          $catDisplayH1 = 'Motores OEM Gasolina, Diesel, V-Twin e Refrigerados a Água (4.3–36 HP)'
        } else {
          $catMetaTitle = 'Gasoline, Diesel & V-Twin OEM Engines (4.3–36 HP) | FUJIHENG'
          $catMetaDesc  = 'Compare 32 OEM engines: Honda GX-class OHV (5.5–18 HP), Robin EY20, V-Twin gas/diesel up to 24 kW & water-cooled ZH diesel (16–36 HP). Keyed/taper PTO.'
          $catDisplayH1 = 'Gasoline, Diesel, V-Twin & Water-Cooled OEM Engines (4.3–36 HP)'
        }
        $catHeroSub = 'Compare 32 factory-direct horizontal-shaft OEM engines across 5 proven families: Honda GX-class OHV gasoline (163–459 cc), Robin EY20/EY20K gas & kerosene, air-cooled V-Twin gas & diesel (669–1,247 cc, up to 24 kW), Yanmar-class single-cylinder air-cooled diesel (173F–1105F), and horizontal water-cooled ZH diesel (16–36 HP)—with custom PTO shafts and 2D/3D CAD mounting drawings.'
      }
      $catHeroCtas = @"
    <div class="hero-actions" style="margin-top:20px;">
      <a href="#eng-catalog" class="pill-btn pill-dark">Filter Engines ↓</a>
      <a href="#eng-pto" class="pill-btn pill-outline-dark">PTO Shaft Options</a>
      <a href="#eng-compare" class="pill-btn pill-outline-dark">Compare All 5 Families</a>
      <a href="$p/guides/oem-engine-pto-shaft-and-mounting-guide/" class="pill-btn pill-outline-dark">OEM PTO &amp; CAD Guide ›</a>
      $(if(!$subCat){"<a href=`"$p/products/engines/gasoline/`" class=`"pill-btn pill-outline-dark`">Gasoline (14) ›</a><a href=`"$p/products/engines/diesel/`" class=`"pill-btn pill-outline-dark`">Diesel (18) ›</a>"}else{''})
    </div>
"@
      $catAfterMain = @"
  <script>
  (function(){
    var pills = document.querySelectorAll('.eng-filter-pill');
    var cards = document.querySelectorAll('#eng-catalog .cat-card');
    var search = document.getElementById('catalogSearch');
    var activeTag = 'all';
    function applyEngFilter(){
      var q = search ? (search.value || '').trim().toLowerCase() : '';
      cards.forEach(function(c){
        var tags = (c.getAttribute('data-eng-tags') || '').split(/\s+/);
        var txt = (c.getAttribute('data-search') || '').toLowerCase();
        var okTag = (activeTag === 'all') || (tags.indexOf(activeTag) !== -1);
        var okQ = (!q) || (txt.indexOf(q) !== -1);
        c.style.display = (okTag && okQ) ? '' : 'none';
      });
    }
    pills.forEach(function(btn){
      btn.addEventListener('click', function(){
        activeTag = btn.getAttribute('data-ef') || 'all';
        pills.forEach(function(b){ b.classList.remove('active'); });
        btn.classList.add('active');
        applyEngFilter();
      });
    });
    if (search) search.addEventListener('input', applyEngFilter);
  })();
  </script>
  <section class="pdp-section" id="eng-selection" style="max-width:1280px;margin:0 auto;padding:48px 24px 16px;">
    <h2>OEM Engine Selection Criteria (Mounting, PTO Shaft &amp; Architecture)</h2>
    <p style="color:#525252;max-width:860px;margin-bottom:24px;">Specify the right FUJIHENG replacement or OEM build engine by architecture, PTO shaft code, and base footprint—or read our <a href="$p/guides/oem-engine-pto-shaft-and-mounting-guide/" class="text-link">OEM Engine PTO Shaft &amp; Mounting Guide</a>.</p>
    <div class="logistics-grid" style="grid-template-columns:repeat(auto-fit,minmax(210px,1fr));">
      <div class="log-box"><small>5 Engine Architectures</small><strong>4.3 – 36 HP (163 cc – 1.8 L)</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">GX OHV gas, Robin EY20/K gas &amp; kerosene, V-Twin gas/diesel, air-cooled 173F–1105F &amp; water-cooled ZH.</span></div>
      <div class="log-box"><small>PTO Shaft Options</small><strong>Keyed · Tapered · Threaded</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">Q/S straight keyed (19.05/20/25.4 mm), V/T generator taper, P pump thread, plus 2:1 / 6:1 gear reduction.</span></div>
      <div class="log-box"><small>Drop-In OEM Footprints</small><strong>GX · EY20 · Yanmar · ZH</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">Standardized bolt patterns &amp; CCW PTO rotation matching Honda GX160–390, Robin EY20, Yanmar L-series &amp; JD/ZH.</span></div>
      <div class="log-box"><small>Start &amp; Cooling Options</small><strong>Recoil · Electric · Radiator</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">Recoil or 12V electric start with charging coil; evaporative hopper, water-pump, or radiator cooling on ZH.</span></div>
      <div class="log-box"><small>20GP Export Density</small><strong>192 – 750 Units / 20GP</strong><span style="display:block;font-size:12.5px;color:#525252;margin-top:6px;">Up to 750 FSH160, 450 FSH20-AK, 312 FSH173F, 220 FSH178F, or 192 FSH186F–1105F engines per 20GP.</span></div>
    </div>
  </section>

  <section class="pdp-section" id="eng-pto" style="max-width:1280px;margin:0 auto;padding:36px 24px 16px;">
    <h2>PTO Output Shaft &amp; OEM Application Matrix</h2>
    <p style="color:#525252;max-width:860px;margin-bottom:20px;">All horizontal single-cylinder and V-Twin engines rotate <strong>counterclockwise (CCW)</strong> facing the PTO shaft. Confirm your shaft code and dimensional CAD drawing before tooling or container booking.</p>
    <div style="overflow-x:auto;">
      <table class="spec-sheet">
        <thead>
          <tr>
            <th>PTO Shaft Type</th>
            <th>Industry Code</th>
            <th>Typical Diameters / Specs</th>
            <th>Primary OEM Equipment</th>
            <th>Matching FUJIHENG Series</th>
          </tr>
        </thead>
        <tbody>
          <tr><td><strong>Straight Keyed Shaft</strong></td><td>Q / S Type</td><td>3/4&quot; (19.05 mm), 20 mm, 1&quot; (25.4 mm) w/ keyway</td><td>Water pumps, pressure washers, plate compactors, cutters, trowels, air compressors</td><td><a href="$p/products/engines/fsh160/" class="text-link">FSH160</a>–<a href="$p/products/engines/fsh460/" class="text-link">FSH460</a> · <a href="$p/products/engines/fsh20-a/" class="text-link">FSH20-A</a> · <a href="$p/products/engines/fsh173f/" class="text-link">FSH173F</a>–<a href="$p/products/engines/fsh1105f/" class="text-link">FSH1105F</a></td></tr>
          <tr><td><strong>Tapered Shaft</strong></td><td>V / T Type</td><td>1:5 or 1:10 generator taper w/ internal bolt thread</td><td>Single- &amp; three-phase 50/60 Hz AVR generators, welder-generators</td><td><a href="$p/products/engines/fsh200/" class="text-link">FSH200</a>–<a href="$p/products/engines/fsh460/" class="text-link">FSH460</a> · <a href="$p/products/engines/fsh2v78/" class="text-link">FSH2V78</a>–<a href="$p/products/engines/fsh2v95/" class="text-link">FSH2V95</a> · <a href="$p/products/engines/fsh186fa/" class="text-link">FSH186F</a>–<a href="$p/products/engines/fsh192f/" class="text-link">FSH192F</a></td></tr>
          <tr><td><strong>Threaded Direct-Drive Shaft</strong></td><td>P Type</td><td>External UNF / metric pump thread</td><td>Direct-coupled self-priming &amp; high-pressure irrigation pumps</td><td><a href="$p/products/engines/fsh160/" class="text-link">FSH160</a> · <a href="$p/products/engines/fsh200/" class="text-link">FSH200</a> · <a href="$p/products/engines/fsh20-a/" class="text-link">FSH20-A</a> · <a href="$p/products/engines/fsh173f/" class="text-link">FSH173F</a></td></tr>
          <tr><td><strong>Gear-Reduction / Clutch</strong></td><td>R / L Type</td><td>2:1 wet clutch or 6:1 internal gear reduction</td><td>Rotary power tillers, concrete mixers, winches, slow-speed farm drives</td><td><a href="$p/products/engines/fsh160/" class="text-link">FSH160</a> · <a href="$p/products/engines/fsh200/" class="text-link">FSH200</a> · <a href="$p/products/engines/fsh270/" class="text-link">FSH270</a> · <a href="$p/products/engines/fsh390/" class="text-link">FSH390</a></td></tr>
          <tr><td><strong>Flywheel Belt Pulley</strong></td><td>ZH Horizontal</td><td>Multi-groove V-belt pulley (2,200 rpm rated)</td><td>Walking tractors, large irrigation pumps, grain mills, belt-drive gensets</td><td><a href="$p/products/engines/zh1100/" class="text-link">ZH1100</a>–<a href="$p/products/engines/zh1138/" class="text-link">ZH1138</a> (16–36 HP)</td></tr>
        </tbody>
      </table>
    </div>
  </section>

  <section class="pdp-section" id="eng-compare" style="max-width:1280px;margin:0 auto;padding:36px 24px 16px;">
    <h2>All 5 FUJIHENG Engine Families Comparison (32 Active Models)</h2>
    <p style="color:#525252;max-width:860px;margin-bottom:20px;">Compare displacement, power output, cooling, start configuration, net weight, and 20GP container density across our entire 32-model OEM lineup.</p>
    <div style="overflow-x:auto;">
      <table class="spec-sheet">
        <thead>
          <tr>
            <th>Engine Family</th>
            <th>Models (Qty)</th>
            <th>Displacement</th>
            <th>Output Range</th>
            <th>Cooling &amp; Start</th>
            <th>Net Weight</th>
            <th>Key Reference Models</th>
          </tr>
        </thead>
        <tbody>
          <tr><td><strong>GX-Class OHV Gasoline</strong></td><td>8 Models</td><td>163 – 459 cc</td><td>5.5 – 18 HP (4.1 – 12 kW)</td><td>Air-Cooled OHV · Recoil / Electric</td><td>16 – 38 kg</td><td><a href="$p/products/engines/fsh160/" class="text-link">FSH160</a> · <a href="$p/products/engines/fsh200/" class="text-link">FSH200</a> · <a href="$p/products/engines/fsh210/" class="text-link">FSH210</a> · <a href="$p/products/engines/fsh270/" class="text-link">FSH270</a> · <a href="$p/products/engines/fsh390/" class="text-link">FSH390</a> · <a href="$p/products/engines/fsh420/" class="text-link">FSH420</a> · <a href="$p/products/engines/fsh440/" class="text-link">FSH440</a> · <a href="$p/products/engines/fsh460/" class="text-link">FSH460</a></td></tr>
          <tr><td><strong>Robin EY20 Gas &amp; Kerosene</strong></td><td>2 Models</td><td>169 – 183 cc</td><td>4.3 – 5.0 HP (3.2 – 3.7 kW)</td><td>Air-Cooled Side-Valve · Recoil</td><td>16 kg</td><td><a href="$p/products/engines/fsh20-a/" class="text-link">FSH20-A (5HP Gas)</a> · <a href="$p/products/engines/fsh20-ak/" class="text-link">FSH20-AK (4.3HP Kerosene, 450/20GP)</a></td></tr>
          <tr><td><strong>V-Twin Air-Cooled Gasoline</strong></td><td>4 Models</td><td>669 – 999 cc</td><td>12.0 – 24.0 kW Max</td><td>Air-Cooled V-Twin OHV · Electric</td><td>44 – 57 kg</td><td><a href="$p/products/engines/fsh2v78/" class="text-link">FSH2V78</a> · <a href="$p/products/engines/fsh2v80/" class="text-link">FSH2V80</a> · <a href="$p/products/engines/fsh2v85/" class="text-link">FSH2V85</a> · <a href="$p/products/engines/fsh2v90/" class="text-link">FSH2V90</a></td></tr>
          <tr><td><strong>Air-Cooled Single-Cyl Diesel</strong></td><td>8 Models</td><td>247 – 761 cc</td><td>3.7 – 12.5 kW (5.5 – 16+ HP)</td><td>Air-Cooled DI · Recoil / Electric</td><td>28 – 65 kg</td><td><a href="$p/products/engines/fsh173f/" class="text-link">FSH173F</a> (312/20GP) · <a href="$p/products/engines/fsh178f/" class="text-link">FSH178F</a> (220/20GP) · <a href="$p/products/engines/fsh186fa/" class="text-link">FSH186F</a>–<a href="$p/products/engines/fsh1105f/" class="text-link">FSH1105F</a> (192/20GP)</td></tr>
          <tr><td><strong>V-Twin Air-Cooled Diesel</strong></td><td>3 Models</td><td>875 – 1,247 cc</td><td>12.0 – 20.0 kW Max</td><td>Air-Cooled V-Twin DI · Recoil / Electric</td><td>70 – 90 kg</td><td><a href="$p/products/engines/fsh2v88/" class="text-link">FSH2V88</a> · <a href="$p/products/engines/fsh2v92/" class="text-link">FSH2V92</a> · <a href="$p/products/engines/fsh2v95/" class="text-link">FSH2V95</a></td></tr>
          <tr><td><strong>Horizontal Water-Cooled Diesel</strong></td><td>7 Models</td><td>0.903 – 1.798 L</td><td><strong>16 – 36 HP @ 2,200 rpm</strong></td><td>Evaporative / Radiator · Crank / Electric</td><td>156 – 260 kg</td><td><a href="$p/products/engines/zh1100/" class="text-link">ZH1100 (16HP)</a> · <a href="$p/products/engines/zh1105/" class="text-link">ZH1105 (18HP)</a> · <a href="$p/products/engines/zh1110/" class="text-link">ZH1110</a> · <a href="$p/products/engines/zh1115/" class="text-link">ZH1115</a> · <a href="$p/products/engines/zh1125/" class="text-link">ZH1125</a> · <a href="$p/products/engines/zh1133/" class="text-link">ZH1133</a> · <a href="$p/products/engines/zh1138/" class="text-link">ZH1138 (36HP)</a></td></tr>
        </tbody>
      </table>
    </div>
  </section>

  <section class="pdp-section" id="eng-rfq" style="max-width:1280px;margin:0 auto;padding:36px 24px 16px;">
    <div class="dl-bar" style="align-items:flex-start;flex-direction:column;gap:16px;">
      <div>
        <h2 style="font-size:22px;margin-bottom:8px;">Request OEM Engine CAD Drawings &amp; Factory Pricing</h2>
        <p style="font-size:14px;color:#525252;margin-bottom:10px;">Share four engineering parameters for dimensional PTO drawings, 20GP/40HQ loading plans, and FOB Shanghai/Ningbo pricing within 24 hours:</p>
        <ul style="margin:0 0 4px 18px;font-size:14px;color:#262626;line-height:1.7;">
          <li><strong>Target Model or Replacement Class</strong>: Honda GX160–GX390, Robin EY20/EY20K, V-Twin (669–1,247 cc), Yanmar 173F–1105F, or ZH1100–ZH1138</li>
          <li><strong>PTO Output Shaft Spec</strong>: Keyed straight (19.05 / 20 / 25.4 mm), generator taper, pump thread, or 2:1 / 6:1 reduction gear</li>
          <li><strong>Configuration &amp; Compliance</strong>: Recoil vs. 12V electric start, air-cleaner type (oil-bath / dual-element / cyclone), fuel tank color &amp; CE/EPA/Euro V</li>
          <li><strong>Destination Port &amp; Container Qty</strong> (mixed-SKU containers and private-label recoil/tank decals supported)</li>
        </ul>
      </div>
      <div style="display:flex;gap:12px;flex-wrap:wrap;">
        <button class="pill-btn pill-dark add-quote" data-id="OEM-ENGINE-RFQ" data-name="OEM Gasoline, Diesel &amp; V-Twin Engine Quote" data-spec="Specify Model/HP, PTO Shaft (Keyed/Tapered/Threaded), Start &amp; Port">Request CAD &amp; Factory Quote</button>
        <a href="$p/contact/" class="pill-btn pill-outline-dark">Contact Export Team</a>
      </div>
    </div>
  </section>

  <section class="pdp-section" id="eng-faq" style="max-width:1280px;margin:0 auto;padding:32px 24px 64px;">
    <h2>OEM Engine &amp; Replacement FAQs</h2>
    <div style="display:grid;gap:16px;margin-top:16px;">
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">Are FUJIHENG OHV &amp; diesel engines drop-in replacements for Honda GX, Robin EY20, and Yanmar L-series?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Yes. Our <a href="$p/products/engines/fsh160/" class="text-link">FSH160</a>/<a href="$p/products/engines/fsh200/" class="text-link">FSH200</a>/<a href="$p/products/engines/fsh390/" class="text-link">FSH390</a> match Honda GX160/GX200/GX390 base bolt circles and CCW PTO rotation; <a href="$p/products/engines/fsh20-a/" class="text-link">FSH20-A</a> matches Robin EY20 (see our <a href="$p/guides/ey20-engine-replacement/" class="text-link">EY20 Replacement Guide</a>); and <a href="$p/products/engines/fsh173f/" class="text-link">FSH173F</a>–<a href="$p/products/engines/fsh192f/" class="text-link">FSH192F</a> match standard Yanmar air-cooled diesel footprints.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">Which PTO crankshaft options can FUJIHENG supply for OEM orders?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">We manufacture straight keyed shafts (Q/S-type: 19.05 mm / 3/4&quot;, 20 mm, 25.4 mm / 1&quot;), generator tapered shafts (V/T-type), threaded pump shafts (P-type), and 2:1 or 6:1 gear-reduction outputs. Read our <a href="$p/guides/oem-engine-pto-shaft-and-mounting-guide/" class="text-link">OEM PTO Shaft &amp; Mounting Guide</a> for shaft selection.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">When should I choose air-cooled diesel (173F–1105F) vs. horizontal water-cooled ZH diesel (16–36 HP)?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Choose compact air-cooled 3,000/3,600 rpm engines (<a href="$p/products/engines/fsh173f/" class="text-link">FSH173F</a>–<a href="$p/products/engines/fsh1105f/" class="text-link">FSH1105F</a>, 28–65 kg) for portable pumps, generators, tillers, and compactors. Choose heavy 2,200 rpm horizontal water-cooled engines (<a href="$p/products/engines/zh1100/" class="text-link">ZH1100</a>–<a href="$p/products/engines/zh1138/" class="text-link">ZH1138</a>, 156–260 kg net) for walking tractors, high-head irrigation sets, and continuous agricultural mills.</p>
      </div>
      <div class="log-box" style="text-align:left;padding:20px 22px;">
        <strong style="display:block;font-size:15.5px;margin-bottom:6px;">Does FUJIHENG supply V-Twin engines for high-output commercial equipment?</strong>
        <p style="font-size:14px;color:#525252;line-height:1.65;margin:0;">Yes. We build 4 electric-start V-Twin gasoline engines (<a href="$p/products/engines/fsh2v78/" class="text-link">FSH2V78</a>–<a href="$p/products/engines/fsh2v90/" class="text-link">FSH2V90</a>, 669–999 cc, up to 24 kW max) and 3 V-Twin diesel engines (<a href="$p/products/engines/fsh2v88/" class="text-link">FSH2V88</a>–<a href="$p/products/engines/fsh2v95/" class="text-link">FSH2V95</a>, 875–1,247 cc, up to 20 kW max) for 10–18 kW gensets, commercial turf machines, and heavy hydraulic packs.</p>
      </div>
    </div>
  </section>
"@
      $catFaqLd = ',{"@type":"FAQPage","mainEntity":[{"@type":"Question","name":"Are FUJIHENG OHV and diesel engines drop-in replacements for Honda GX, Robin EY20, and Yanmar L-series?","acceptedAnswer":{"@type":"Answer","text":"Yes. FSH160, FSH200, and FSH390 match Honda GX160/GX200/GX390 base bolt circles and CCW PTO rotation; FSH20-A matches Robin EY20; and FSH173F through FSH192F match Yanmar air-cooled diesel footprints."}},{"@type":"Question","name":"Which PTO crankshaft options can FUJIHENG supply for OEM orders?","acceptedAnswer":{"@type":"Answer","text":"FUJIHENG supplies straight keyed shafts (19.05 mm / 3/4 in, 20 mm, 25.4 mm / 1 in), generator tapered shafts, threaded pump shafts, and 2:1 or 6:1 gear-reduction boxes."}},{"@type":"Question","name":"When should I choose air-cooled diesel (173F-1105F) vs. horizontal water-cooled ZH diesel (16-36 HP)?","acceptedAnswer":{"@type":"Answer","text":"Choose compact 28-65 kg air-cooled 173F-1105F engines for portable pumps, generators, tillers, and compactors. Choose 156-260 kg horizontal water-cooled ZH1100-ZH1138 engines (16-36 HP at 2,200 rpm) for walking tractors, heavy irrigation pumps, and continuous agricultural duty."}},{"@type":"Question","name":"Does FUJIHENG supply V-Twin engines for high-output commercial equipment?","acceptedAnswer":{"@type":"Answer","text":"Yes. FUJIHENG manufactures 4 electric-start V-Twin gasoline engines (FSH2V78-FSH2V90, 669-999 cc, up to 24 kW max) and 3 V-Twin diesel engines (FSH2V88-FSH2V95, 875-1,247 cc, up to 20 kW max)."}}]}'
    }

    $catGuideStrip = if ($mainCat -eq 'water-pumps') {
      "<div style=`"max-width:1280px;margin:0 auto 24px;padding:14px 20px;background:#f7f8fa;border:1px solid #e5e7eb;border-radius:10px;display:flex;flex-wrap:wrap;justify-content:space-between;gap:14px;align-items:center;font-size:14px;`"><div style=`"display:flex;flex-wrap:wrap;gap:14px;align-items:center;`"><strong>Tools &amp; Guides:</strong> <a href=`"$p/water-pump-sizing-calculator/`" class=`"text-link`">Water Pump Sizing Calculator ›</a> <a href=`"$p/guides/how-to-choose-a-water-pump-size/`" class=`"text-link`">How to Choose a Pump Size (1.5–6&quot;) ›</a> <a href=`"$p/guides/seawater-alkaline-diesel-chemical-pump-guide/`" class=`"text-link`">Seawater, Alkaline &amp; Diesel Chemical Pump Guide ›</a> <a href=`"$p/guides/water-pump-total-head-vs-flow-rate/`" class=`"text-link`">Total Head vs. Flow Rate ›</a></div><button class=`"pill-btn pill-dark add-quote`" style=`"padding:8px 18px;font-size:13px;`" data-id=`"PUMP-LIST-RFQ`" data-name=`"1.5–6 Inch Water, Fire &amp; Chemical Pumps Quote`" data-spec=`"Specify Fluid, Head (m/ft), Flow (m³/h or GPM), Fuel &amp; Port`">Request Pump Quote</button></div>"
    } elseif ($mainCat -eq 'generators') {
      "<div style=`"max-width:1280px;margin:0 auto 24px;padding:14px 20px;background:#f7f8fa;border:1px solid #e5e7eb;border-radius:10px;display:flex;flex-wrap:wrap;justify-content:space-between;gap:14px;align-items:center;font-size:14px;`"><div style=`"display:flex;flex-wrap:wrap;gap:14px;align-items:center;`"><strong>Tools &amp; Guides:</strong> <a href=`"$p/generator-sizing-calculator/`" class=`"text-link`">50/60 Hz Sizing Calculator ›</a> <a href=`"$p/guides/lpg-vs-natural-gas-vs-gasoline-generators/`" class=`"text-link`">LPG vs. NG vs. Gasoline ›</a> <a href=`"$p/guides/silent-vs-open-frame-diesel-generators/`" class=`"text-link`">Silent vs. Open Diesel ›</a> <a href=`"$p/high-power-generators/`" class=`"text-link`">20–1,000 kW Industrial ›</a></div><button class=`"pill-btn pill-dark add-quote`" style=`"padding:8px 18px;font-size:13px;`" data-id=`"GEN-LIST-RFQ`" data-name=`"Gasoline, LPG, NG &amp; Diesel Generator Quote`" data-spec=`"50/60 Hz · Specify Fuel (Gas/LPG/NG/Diesel), kW &amp; Voltage`">Request Datasheets &amp; Quote</button></div>"
    } elseif ($mainCat -eq 'engines') {
      "<div style=`"max-width:1280px;margin:0 auto 24px;padding:14px 20px;background:#f7f8fa;border:1px solid #e5e7eb;border-radius:10px;display:flex;flex-wrap:wrap;justify-content:space-between;gap:14px;align-items:center;font-size:14px;`"><div style=`"display:flex;flex-wrap:wrap;gap:14px;align-items:center;`"><strong>OEM Guides:</strong> <a href=`"$p/guides/oem-engine-pto-shaft-and-mounting-guide/`" class=`"text-link`">PTO Shaft &amp; Mounting Guide ›</a> <a href=`"$p/guides/ey20-engine-replacement/`" class=`"text-link`">Robin EY20 Replacement ›</a> <a href=`"$p/guides/gx160-vs-186f/`" class=`"text-link`">GX160 vs. 186F Diesel ›</a> <a href=`"$p/guides/how-to-choose-a-5-5-hp-engine/`" class=`"text-link`">163cc 5.5HP Checklist ›</a></div><button class=`"pill-btn pill-dark add-quote`" style=`"padding:8px 18px;font-size:13px;`" data-id=`"ENG-LIST-RFQ`" data-name=`"OEM Gasoline &amp; Diesel Engine Quote`" data-spec=`"Specify Model/HP, PTO Shaft Type, Start &amp; 20GP Qty`">Request CAD &amp; Quote</button></div>"
    } elseif ($mainCat -eq 'agricultural-machinery') {
      "<div style=`"max-width:1280px;margin:0 auto 24px;padding:14px 20px;background:#f7f8fa;border:1px solid #e5e7eb;border-radius:10px;display:flex;flex-wrap:wrap;justify-content:space-between;gap:14px;align-items:center;font-size:14px;`"><div style=`"display:flex;flex-wrap:wrap;gap:14px;align-items:center;`"><strong>Selection Guide:</strong> <a href=`"$p/guides/power-tiller-vs-walking-tractor/`" class=`"text-link`">Rotary Power Tiller (5–13 HP) vs. 18HP Diesel Walking Tractor ›</a> <a href=`"$p/products/agricultural-machinery/fsh-18l/`" class=`"text-link`">Flagship FSH-18L 18HP Walking Tractor ›</a></div><button class=`"pill-btn pill-dark add-quote`" style=`"padding:8px 18px;font-size:13px;`" data-id=`"AGR-LIST-RFQ`" data-name=`"Power Tillers &amp; Walking Tractor Quote`" data-spec=`"Specify HP, Fuel, Tilling Width &amp; 40HQ Qty`">Request Factory Quote</button></div>"
    } elseif ($mainCat -eq 'construction-machinery') {
      "<div style=`"max-width:1280px;margin:0 auto 24px;padding:14px 20px;background:#f7f8fa;border:1px solid #e5e7eb;border-radius:10px;display:flex;flex-wrap:wrap;justify-content:space-between;gap:14px;align-items:center;font-size:14px;`"><div style=`"display:flex;flex-wrap:wrap;gap:14px;align-items:center;`"><strong>Jobsite Guides:</strong> <a href=`"$p/guides/tamping-rammer-vs-plate-compactor/`" class=`"text-link`">Tamping Rammer vs. Plate Compactor (Soil &amp; kN Guide) ›</a> <a href=`"$p/products/construction-machinery/rm80/`" class=`"text-link`">RM80 Tamping Rammer ›</a></div><button class=`"pill-btn pill-dark add-quote`" style=`"padding:8px 18px;font-size:13px;`" data-id=`"CON-LIST-RFQ`" data-name=`"Construction Compactors &amp; Concrete Quote`" data-spec=`"Specify kN Class, Engine &amp; 20GP Qty`">Request Factory Quote</button></div>"
    } elseif ($mainCat -eq 'garden-machinery') {
      "<div style=`"max-width:1280px;margin:0 auto 24px;padding:14px 20px;background:#f7f8fa;border:1px solid #e5e7eb;border-radius:10px;display:flex;flex-wrap:wrap;justify-content:space-between;gap:14px;align-items:center;font-size:14px;`"><div style=`"display:flex;flex-wrap:wrap;gap:14px;align-items:center;`"><strong>Selection Guide:</strong> <a href=`"$p/guides/commercial-pressure-washer-psi-gpm-guide/`" class=`"text-link`">Commercial Gas vs. Diesel Pressure Washers (PSI, GPM &amp; Bar) ›</a> <a href=`"$p/products/garden-machinery/fshw360d/`" class=`"text-link`">FSHW360D 3600 PSI Diesel ›</a></div><button class=`"pill-btn pill-dark add-quote`" style=`"padding:8px 18px;font-size:13px;`" data-id=`"GAR-LIST-RFQ`" data-name=`"Pressure Washers &amp; Power Sprayers Quote`" data-spec=`"Specify PSI/Bar, GPM or L/min, Fuel &amp; Port`">Request Factory Quote</button></div>"
    } else { '' }
    $mainCatalogId = if ($mainCat -eq 'water-pumps') { 'pump-catalog' } elseif ($mainCat -eq 'generators') { 'gen-catalog' } elseif ($mainCat -eq 'engines') { 'eng-catalog' } elseif ($mainCat -eq 'agricultural-machinery') { 'agr-catalog' } elseif ($mainCat -eq 'construction-machinery') { 'con-catalog' } elseif ($mainCat -eq 'garden-machinery') { 'gar-catalog' } else { 'category-catalog' }
    $catSearchPh = if ($mainCat -eq 'generators') {
      if ($L.code -eq 'es') { 'Buscar modelo, GLP, LPG, NG, kW, silencioso, inverter...' } elseif ($L.code -eq 'pt') { 'Buscar modelo, GLP, LPG, NG, kW, silencioso, inverter...' } else { 'Search model, LPG, NG, tri-fuel, kW, silent, inverter...' }
    } elseif ($mainCat -eq 'engines') {
      if ($L.code -eq 'es') { 'Buscar GX160, EY20, 186F, V-Twin, ZH1105, 13HP, diésel...' } elseif ($L.code -eq 'pt') { 'Buscar GX160, EY20, 186F, V-Twin, ZH1105, 13HP, diesel...' } else { 'Search GX160, EY20, 186F, V-Twin, ZH1105, 13HP, diesel...' }
    } elseif ($mainCat -eq 'garden-machinery') {
      if ($L.code -eq 'es') { 'Buscar PSI, bar, GPM, diésel, FSHW360D, fumigadora...' } elseif ($L.code -eq 'pt') { 'Buscar PSI, bar, GPM, diesel, FSHW360D, pulverizador...' } else { 'Search PSI, bar, GPM, diesel, FSHW360D, sprayer...' }
    } else { $L.ui.searchPh }
    $catBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / <a href="$p/products/">$($L.nav.products)</a> / $(HtmlEsc $catDisplayH1)</div>
    <h1>$(HtmlEsc $catDisplayH1)</h1>
    <p>$(HtmlEsc $catHeroSub)</p>
    $catHeroCtas
  </section>
  <div class="filter-bar">
    <div class="filter-inner">
      <div class="cat-pills">$subPills</div>
      <input type="search" id="catalogSearch" class="search-box" placeholder="$catSearchPh">
    </div>
  </div>
  <main class="catalog-wrap" id="$mainCatalogId">$catGuideStrip<h2 class="sr-only">$(HtmlEsc $catDisplayH1) Models</h2><div class="catalog-grid">$cards</div></main>
  $catAfterMain
"@
    $catOgImg = Get-CategoryImage $mainCat
    $catLd = New-InnerSchema $L 'CollectionPage' $cPath $catDisplayH1 $catMetaDesc @(@{n=$L.nav.home;u='/'},@{n=$L.nav.products;u='/products/'},@{n=$catDisplayH1;u=$cPath}) $catOgImg
    if ($catFaqLd) { $catLd = $catLd -replace '\]\}$', "$catFaqLd]}" }
    Write-DistFile "$p$cPath/index.html" (Render-Layout $L $cPath $catMetaTitle $catMetaDesc $catBody $catLd '' $catOgImg)
    $totalFiles++
    if ($L.code -eq 'en') { Add-SitemapUrl $cPath }
  }

  # 4. ALL 71 INDIVIDUAL PRODUCT DETAIL PAGES (DJI STYLE + FULL REAL SPECS + PRODUCT JSON-LD)
  foreach ($prod in $products) {
    $catSlug = ($prod.path -split '/')[2]
    $img = Get-ProductImage $prod $catSlug
    $sku = if ($prod.product.sku) { $prod.product.sku } else { $prod.h1 }
    $props = @($prod.product.additionalProperty)
    $topKpis = ($props | Select-Object -First 4 | ForEach-Object {
      "<div class=`"pdp-kpi`"><strong>$(HtmlEsc $_.value)</strong><span>$(HtmlEsc $_.name)</span></div>"
    }) -join "`n"
    $specRows = ($props | ForEach-Object {
      "<tr><th>$(HtmlEsc $_.name)</th><td>$(HtmlEsc $_.value)</td></tr>"
    }) -join "`n"
    $prodKw = if ($prod.PSObject.Properties['keywords'] -and $prod.keywords) { "$($prod.keywords)" } else { "$sku, FUJIHENG, FSH, $catSlug, OEM China manufacturer" }
    $specRows += "`n<tr><th>OEM Compatibility &amp; Search Tags</th><td>$(HtmlEsc $prodKw)</td></tr>"
    $seoH1 = if ($prod.title -and $prod.title.Length -lt 65) { ($prod.title -split '\|')[0].Trim() } else { "$sku — $($prod.product.category)" }
    $shortSpec = ($props | Select-Object -First 2 | ForEach-Object { "$($_.value)" }) -join ' · '

    $pdpCatLabel = switch ($catSlug) {
      'engines'                { $L.nav.eng }
      'generators'             { $L.nav.gen }
      'water-pumps'            { $L.nav.pump }
      'construction-machinery' { $L.nav.con }
      'agricultural-machinery' { $L.nav.agr }
      'garden-machinery'       { $L.nav.gar }
      default                  { $catSlug }
    }
    $prodUrl = "$($cfg.domain)$p$(Norm-Path $prod.path)"
    $catUrl  = "$($cfg.domain)$p/products/$catSlug/"
    $homeUrl = if ($p) { "$($cfg.domain)$p/" } else { "$($cfg.domain)/" }
    $locProdDesc = Localize-Text $prod.description $L.code
    $propJsonItems = ($props | Where-Object { $_.name -and $_.value } | ForEach-Object {
      "        {`"@type`":`"PropertyValue`",`"name`":`"$(JsonEsc "$($_.name)")`",`"value`":`"$(JsonEsc "$($_.value)")`"}"
    }) -join ",`n"
    $additionalPropJson = if ($propJsonItems) { ",`n      `"additionalProperty`": [`n$propJsonItems`n      ]" } else { '' }
    $prodLd = @"
{
  "@context": "https://schema.org",
  "@graph": [
    {
      "@type": "BreadcrumbList",
      "itemListElement": [
        {"@type":"ListItem","position":1,"name":"$(JsonEsc $L.nav.home)","item":"$homeUrl"},
        {"@type":"ListItem","position":2,"name":"$(JsonEsc $pdpCatLabel)","item":"$catUrl"},
        {"@type":"ListItem","position":3,"name":"$(JsonEsc $sku)","item":"$prodUrl"}
      ]
    },
    {
      "@type": "ItemPage",
      "@id": "$prodUrl#webpage",
      "name": "$(JsonEsc $seoH1)",
      "url": "$prodUrl",
      "inLanguage": "$($L.code)",
      "description": "$(JsonEsc $locProdDesc)",
      "primaryImageOfPage": {
        "@type": "ImageObject",
        "url": "$($cfg.domain)$img"
      },
      "mainEntity": {"@id":"$prodUrl#product"},
      "publisher": {"@id":"$($cfg.domain)/#organization"},
      "keywords": "$(JsonEsc $prodKw)"
    },
    {
      "@type": "Product",
      "@id": "$prodUrl#product",
      "name": "$(JsonEsc $seoH1)",
      "alternateName": "$(JsonEsc $sku)",
      "sku": "$(JsonEsc $sku)",
      "mpn": "$(JsonEsc $sku)",
      "url": "$prodUrl",
      "image": ["$($cfg.domain)$img"],
      "description": "$(JsonEsc $locProdDesc)",
      "category": "$(JsonEsc $pdpCatLabel)",
      "brand": {
        "@type": "Brand",
        "name": "FUJIHENG"
      },
      "manufacturer": {
        "@id": "$($cfg.domain)/#organization"
      }$additionalPropJson
    }
  ]
}
"@
    $pdpBody = @"
  <div class="sub-nav">
    <div class="sub-nav-inner">
      <div class="sub-model-name">$(HtmlEsc $sku)</div>
      <div class="sub-links">
        <a href="#overview">Overview</a>
        <a href="#specs">$($L.ui.techSpecs)</a>
        <a href="#logistics">$($L.ui.loading)</a>
        <button class="pill-btn pill-dark add-quote" style="padding:7px 18px;font-size:13px;" data-id="$(HtmlEsc $sku)" data-name="$(HtmlEsc $sku)" data-spec="$(HtmlEsc $shortSpec)">$($L.hero.quote)</button>
      </div>
    </div>
  </div>
  <nav class="filter-bar" aria-label="Product Categories" style="top:auto;position:relative;border-top:none;">
    <div class="filter-inner">
      <div class="cat-pills">
        <a href="$p/products/" class="cat-pill">$($L.ui.allProducts) ($($products.Count))</a>
        <a href="$p/products/engines" class="cat-pill $(if($catSlug -eq 'engines'){'active'})">$($L.nav.eng) ($cntEng)</a>
        <a href="$p/products/generators" class="cat-pill $(if($catSlug -eq 'generators'){'active'})">$($L.nav.gen) ($cntGen)</a>
        <a href="$p/products/water-pumps" class="cat-pill $(if($catSlug -eq 'water-pumps'){'active'})">$($L.nav.pump) ($cntPump)</a>
        <a href="$p/products/construction-machinery" class="cat-pill $(if($catSlug -eq 'construction-machinery'){'active'})">$($L.nav.con) ($cntCon)</a>
        <a href="$p/products/agricultural-machinery" class="cat-pill $(if($catSlug -eq 'agricultural-machinery'){'active'})">$($L.nav.agr) ($cntAgr)</a>
        <a href="$p/products/garden-machinery" class="cat-pill $(if($catSlug -eq 'garden-machinery'){'active'})">$($L.nav.gar) ($cntGar)</a>
      </div>
    </div>
  </nav>
  <section class="pdp-hero" id="overview" style="padding-top:36px;">
    <div class="breadcrumb" style="margin-bottom:14px;"><a href="$($p)/">$($L.nav.home)</a> / <a href="$p/products/">$($L.nav.products)</a> / <a href="$p/products/$catSlug">$(HtmlEsc $pdpCatLabel)</a> / <span>$(HtmlEsc $sku)</span></div>
    <div class="pdp-kicker">$($catSlug.ToUpper()) · DIRECT OEM FACTORY</div>
    <h1>$(HtmlEsc $seoH1)</h1>
    <p>$(HtmlEsc $prod.description)</p>
    <div class="hero-actions">
      <button class="pill-btn pill-dark add-quote" data-id="$(HtmlEsc $sku)" data-name="$(HtmlEsc $sku)" data-spec="$(HtmlEsc $shortSpec)">$($L.ui.addQuote)</button>
      <a href="#specs" class="pill-btn pill-outline-dark">$($L.ui.techSpecs)</a>
    </div>
    <div class="pdp-stage"><img src="$img" alt="$(HtmlEsc $sku)"></div>
    <div class="pdp-kpis">$topKpis</div>
  </section>
  <section class="pdp-section" id="specs">
    <h2>$($L.ui.techSpecs)</h2>
    <table class="spec-sheet">$specRows</table>
  </section>
  <section class="pdp-section" id="logistics" style="padding-top:0;">
    <h2>$($L.ui.loading)</h2>
    <div class="logistics-grid">
      <div class="log-box"><small>Grid / Region</small><strong>60Hz Americas · 50Hz EU</strong></div>
      <div class="log-box"><small>Factory QC</small><strong>100% Load Tested</strong></div>
      <div class="log-box"><small>Lead Time</small><strong>15–25 Days FOB</strong></div>
      <div class="log-box"><small>OEM Support</small><strong>Color · Label · PTO</strong></div>
    </div>
    <div class="dl-bar">
      <div>
        <strong style="font-size:16px;display:block;margin-bottom:4px;">Need PDF Datasheet, CAD Mounting Drawing & Container Loading?</strong>
        <span style="font-size:13px;color:#525252;">Direct from Yancheng Fujiheng export engineers within 24 hours.</span>
      </div>
      <button class="pill-btn pill-dark add-quote" data-id="$(HtmlEsc $sku)-PACK" data-name="$(HtmlEsc $sku) Engineering & Quote Pack" data-spec="PDF + CAD + FOB Pricing">Request Engineering Pack</button>
    </div>
  </section>
"@
    Write-DistFile "$p$($prod.path)/index.html" (Render-Layout $L $prod.path $prod.title $prod.description $pdpBody $prodLd $prodKw $img)
    $totalFiles++
    if ($L.code -eq 'en') { Add-SitemapUrl $prod.path }
  }

  # 5. GUIDES INDEX + 11 ENGINEERING GUIDES (7 BASE + 4 HIGH-INTENT B2B GUIDES)
  $extraGuides = @(
    [pscustomobject]@{
      path = '/guides/lpg-vs-natural-gas-vs-gasoline-generators'
      title = 'LPG vs. Natural Gas (NG) vs. Gasoline Generators | FUJIHENG'
      h1 = 'LPG (Propane) vs. Natural Gas (NG) vs. Gasoline Generators: Tri-Fuel Guide'
      description = 'Compare LPG, Natural Gas (NG), and Gasoline output, storage, fuel cost, and 50/60 Hz Tri-Fuel generator configurations across 1.2–20 kVA models.'
    },
    [pscustomobject]@{
      path = '/guides/high-altitude-generator-engine-sizing'
      title = 'High-Altitude Generator & Engine Sizing Guide | FUJIHENG'
      h1 = 'High-Altitude Generator & Engine Derating Guide (1,000–4,000 m)'
      description = 'Calculate altitude power loss (~3% per 300 m) for gasoline and diesel generators in Mexico City, Bogotá, Quito, and highland export markets.'
    },
    [pscustomobject]@{
      path = '/guides/generator-fuel-consumption-and-noise-chart'
      title = 'Generator Noise (dB) & Fuel Runtime Chart (1.2–18 kW) | FUJIHENG'
      h1 = 'Generator Noise Levels (dB), Tank Capacity & Runtime Reference Chart'
      description = 'Compare real 7m noise ratings (58–80 dB), fuel tanks, and continuous runtime across inverter, open-frame, and silent diesel generators.'
    },
    [pscustomobject]@{
      path = '/guides/silent-vs-open-frame-diesel-generators'
      title = 'Silent vs. Open-Frame Diesel Generators: 20GP Guide | FUJIHENG'
      h1 = 'Silent vs. Open-Frame Diesel Generators: Noise, Weight & 20GP Loading'
      description = 'Compare 72 dB silent canopy diesel sets against 77–80 dB open-frame sets: power output (1.8–18 kW), net weight, 20GP container qty, and B2B buyer fit.'
    },
    [pscustomobject]@{
      path = '/guides/power-tiller-vs-walking-tractor'
      title = 'Power Tiller vs. 18HP Diesel Walking Tractor Guide | FUJIHENG'
      h1 = 'Rotary Power Tiller (5–13 HP) vs. 18HP Diesel Walking Tractor: How to Choose'
      description = 'Compare mid-tine rotary power tillers (100–135 cm, 75–125 kg) against the 18HP ZS1105 walking tractor (600 mm rotavator, 6F+2R gears) by soil and farm size.'
    },
    [pscustomobject]@{
      path = '/guides/tamping-rammer-vs-plate-compactor'
      title = 'Tamping Rammer vs. Plate Compactor (Soil & kN Guide) | FUJIHENG'
      h1 = 'Tamping Rammer vs. Plate Compactor: Soil Type, Impact Force & 20GP Guide'
      description = 'Choose between an 88 kg tamping rammer (RM80) and 10–50 kN forward or reversible plate compactors by soil cohesion, trench width, and 20GP loading.'
    },
    [pscustomobject]@{
      path = '/guides/commercial-pressure-washer-psi-gpm-guide'
      title = 'Commercial Pressure Washer PSI, GPM & Diesel Guide | FUJIHENG'
      h1 = 'Commercial Gas vs. Diesel Pressure Washers: PSI, GPM & Bar Sizing Guide'
      description = 'Compare 2,200–3,600 PSI (165–248 bar) and 2.25–4.81 GPM commercial gas & diesel pressure washers, Cleaning Units (PSI × GPM), and orchard power sprayers.'
    },
    [pscustomobject]@{
      path = '/guides/oem-engine-pto-shaft-and-mounting-guide'
      title = 'OEM Engine PTO Shaft Guide: Keyed, Tapered & Gear | FUJIHENG'
      h1 = 'OEM Engine PTO Shaft & Mounting Guide: Keyed, Tapered, Threaded & Reduction'
      description = 'Match horizontal engine PTO shafts (Q/S keyed, V/T tapered, P threaded, 2:1/6:1 reduction), CCW rotation, and GX/EY20/186F mounting footprints for OEM.'
    },
    [pscustomobject]@{
      path = '/guides/seawater-alkaline-diesel-chemical-pump-guide'
      title = 'Seawater, Alkaline & Diesel Chemical Pump Selection | FUJIHENG'
      h1 = 'How to Choose & Operate a Corrosion-Resistant Pump for Seawater, Alkaline Water & Diesel'
      description = 'Choose eco-plastic chemical pumps (FSHTB-50/80) over aluminum for seawater, alkaline water & diesel transfer—plus seal selection, flushing & safety rules.'
    }
  )
  $allGuides = @($guides) + @($extraGuides)

  $guideCards = ($allGuides | ForEach-Object {
    @"
      <article class="editorial-card">
        <div>
          <div class="editorial-num">ENGINEERING GUIDE</div>
          <h3><a href="$p$($_.path)">$(HtmlEsc $_.h1)</a></h3>
          <p>$(HtmlEsc $_.description)</p>
        </div>
        <a href="$p$($_.path)" class="text-link">Read Guide ›</a>
      </article>
"@
  }) -join "`n"

  $guidesIdxLd = New-InnerSchema $L 'CollectionPage' '/guides/' 'Engineering Buying Guides | FUJIHENG' 'Practical OEM selection guides for gasoline/diesel engines, tri-fuel LPG/NG & silent generators, and 2–6 inch water pumps.' @(@{n=$L.nav.home;u='/'},@{n=$L.nav.guides;u='/guides/'}) '/assets/images/mfg-dyno.jpg'
  Write-DistFile "$p/guides/index.html" (Render-Layout $L '/guides/' 'Engineering Buying Guides | FUJIHENG' 'Practical OEM selection guides for gasoline/diesel engines, tri-fuel LPG/NG & silent generators, and 2–6 inch water pumps.' @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / $($L.nav.guides)</div>
    <h1>Engineering &amp; Buying Guides</h1>
    <p>Technical checklists, fuel &amp; noise charts, altitude derating tables, and OEM sizing guides for importers and distributors across Latin America, North America, Europe, and Africa.</p>
    <div class="hero-actions" style="margin-top:20px;">
      <a href="$p/generator-sizing-calculator/" class="pill-btn pill-dark">50/60 Hz Generator Calculator ›</a>
      <a href="$p/water-pump-sizing-calculator/" class="pill-btn pill-outline-dark">Water Pump Sizing Calculator ›</a>
    </div>
  </section>
  <section class="editorial-section"><div class="container-narrow"><h2 class="sr-only">OEM Buying &amp; Engineering Guides</h2><div class="editorial-grid">$guideCards</div></div></section>
"@ $guidesIdxLd '' '/assets/images/mfg-dyno.jpg')
  $totalFiles++
  if ($L.code -eq 'en') { Add-SitemapUrl '/guides/' }

  foreach ($g in $allGuides) {
    $gTitle = $g.title
    $gH1    = $g.h1
    $gDesc  = $g.description
    $gExtra = ''
    if ($g.path -eq '/guides/how-to-choose-a-water-pump-size') {
      if ($L.code -eq 'es') {
        $gTitle = 'Cómo Elegir una Motobomba: Caudal, Altura y Diámetro'
        $gH1    = 'Cómo Elegir una Motobomba de Agua: Caudal, Altura y Diámetro (2–6")'
        $gDesc  = 'Elija su motobomba según caudal, altura total, diámetro de manguera y fuente de agua. Vea cómo seleccionar modelos de 2 a 6 pulgadas.'
      } elseif ($L.code -eq 'pt') {
        $gTitle = 'Como Escolher Motobomba: Vazão, Altura e Bitola (2–6")'
        $gH1    = 'Como Escolher uma Motobomba: Vazão, Altura Manométrica e Bitola (2–6")'
        $gDesc  = 'Escolha sua motobomba pela vazão, altura manométrica, bitola e fonte de água. Veja como esses fatores definem modelos de 2 a 6 polegadas.'
      } else {
        $gTitle = 'How to Choose a Water Pump Size: Flow Rate, Head & Pipe Size'
        $gH1    = 'How to Choose a Water Pump Size: Flow Rate, Head & Pipe Size'
        $gDesc  = 'Choose a pump by required flow, total head, pipe size and water source. See how these factors affect 2–6 inch pump selection.'
      }
      $gExtra = @"
    <h2>Quick Answer: How to Choose the Right Water Pump Size</h2>
    <p>To size a 2–6 inch gasoline or diesel water pump correctly, match four field requirements in order:</p>
    <ol>
      <li><strong>Match pipe size to required flow rate</strong>: <strong>2&quot; (50 mm)</strong> moves up to 30–36 m&sup3;/h, <strong>3&quot; (80 mm)</strong> moves 42–60 m&sup3;/h, <strong>4&quot; (100 mm)</strong> moves 80–110 m&sup3;/h, and <strong>6&quot; (150 mm)</strong> moves up to 160 m&sup3;/h.</li>
      <li><strong>Check total dynamic head (vertical lift + hose friction)</strong>: If total head is under 26–46 m, select a standard self-priming centrifugal pump; if you need 50–105 m lift for steep hills or sprinklers, select a cast-iron high-pressure pump.</li>
      <li><strong>Verify water source &amp; suction depth</strong>: Keep vertical suction height under <strong>8 m</strong> and match hose strainers to ponds, canals, tanks, or shallow wells.</li>
      <li><strong>Pick gasoline or diesel fuel</strong>: Choose gasoline (26–32 kg) for portable intermittent transfer, or air-cooled diesel (173F–192F) for multi-hour daily irrigation and heavy drainage.</li>
    </ol>
    <p>Already know your port size and head? Jump directly to all 12 models on our <a href="$p/products/water-pumps/" class="text-link">2–6 Inch Gasoline &amp; Diesel Water Pumps</a> page to compare specs and request factory pricing.</p>

    <h2>How Flow Rate, Total Head &amp; Pipe Size Affect Pump Selection</h2>
    <p>A centrifugal pump never delivers its maximum flow rate and maximum head at the same time. As vertical elevation and hose length increase, resistance rises and delivered flow drops. Undersizing your hose diameter adds heavy friction loss—for example, running a 2-inch hose on a 3-inch pump chokes output and wastes fuel. For the full calculation formula, see <a href="$p/guides/water-pump-total-head-vs-flow-rate/" class="text-link">Total Head vs. Flow Rate: How to Calculate Your Duty Point</a>.</p>
    <p>As a practical benchmark, a <strong>3-inch self-priming pump (<a href="$p/products/water-pumps/fshwp30/" class="text-link">FSHWP30</a> / <a href="$p/products/water-pumps/fshwp30d/" class="text-link">FSHWP30D</a>)</strong> delivers up to <strong>60 m&sup3;/h (~264 GPM)</strong> at low discharge head, moving 10,000 gallons (38 m&sup3;) in roughly 38–45 minutes depending on hose layout.</p>
    <table class="spec-sheet" style="margin:24px 0;">
      <thead><tr><th>Pipe Size (Inlet &times; Outlet)</th><th>Catalog Max Flow</th><th>Catalog Max Total Head</th><th>Est. Time for 10,000 Gal (38 m&sup3;)</th><th>FUJIHENG Models</th></tr></thead>
      <tbody>
        <tr><td><strong>2-Inch (50 mm)</strong></td><td>36 m&sup3;/h (158 GPM) Std.<br>30 m&sup3;/h (132 GPM) High-Press.</td><td>46 m (Standard, 8 m suction)<br>80 m (Cast-Iron High-Pressure)</td><td>~63–76 min</td><td><a href="$p/products/water-pumps/fshwp20/" class="text-link">FSHWP20</a> · <a href="$p/products/water-pumps/fshptg210/" class="text-link">FSHPTG210</a> · <a href="$p/products/water-pumps/fshwp20d/" class="text-link">FSHWP20D</a> · <a href="$p/products/water-pumps/wp20i/" class="text-link">WP20I</a></td></tr>
        <tr><td><strong>3-Inch (80 mm)</strong></td><td>60 m&sup3;/h (264 GPM) Std.<br>42 m&sup3;/h (185 GPM) High-Press.</td><td>32 m (Standard, 8 m suction)<br>105 m (Cast-Iron High-Pressure)</td><td>~38–54 min</td><td><a href="$p/products/water-pumps/fshwp30/" class="text-link">FSHWP30</a> · <a href="$p/products/water-pumps/fshptg310/" class="text-link">FSHPTG310</a> · <a href="$p/products/water-pumps/fshwp30d/" class="text-link">FSHWP30D</a> · <a href="$p/products/water-pumps/wp30i/" class="text-link">WP30I</a></td></tr>
        <tr><td><strong>4-Inch (100 mm)</strong></td><td>80 m&sup3;/h (352 GPM) Std.<br>110 m&sup3;/h (484 GPM) High-Press.</td><td>28 m (Standard, 8 m suction)<br>75 m (Cast-Iron High-Pressure)</td><td>~21–29 min</td><td><a href="$p/products/water-pumps/fshwp40/" class="text-link">FSHWP40</a> · <a href="$p/products/water-pumps/fshwp40d/" class="text-link">FSHWP40D</a> · <a href="$p/products/water-pumps/wp40i-2/" class="text-link">WP40I-2</a></td></tr>
        <tr><td><strong>6-Inch (150 mm)</strong></td><td>160 m&sup3;/h (704 GPM)</td><td>26 m (8 m suction)</td><td>~14–16 min</td><td><a href="$p/products/water-pumps/fshwp60d/" class="text-link">FSHWP60D Diesel</a></td></tr>
      </tbody>
    </table>

    <h2>How to Pick a Model by Application</h2>
    <ul>
      <li><strong>Small farms, orchards &amp; tank transfer (2-inch)</strong>: Choose <a href="$p/products/water-pumps/fshwp20/" class="text-link">FSHWP20</a> (GX160 gasoline, 26 kg) or <a href="$p/products/water-pumps/fshptg210/" class="text-link">FSHPTG210</a> (EY20-class gasoline) for portable water transfer, or <a href="$p/products/water-pumps/fshwp20d/" class="text-link">FSHWP20D</a> (173F diesel) for longer daily runtime.</li>
      <li><strong>General farmland irrigation &amp; jobsite dewatering (3-inch)</strong>: Choose <a href="$p/products/water-pumps/fshwp30/" class="text-link">FSHWP30</a> (GX200 gasoline, 60 m&sup3;/h) or <a href="$p/products/water-pumps/fshwp30d/" class="text-link">FSHWP30D</a> (178F diesel, 60 m&sup3;/h) when balancing fast transfer speed with manageable hose weight.</li>
      <li><strong>Large-field flood irrigation &amp; bulk drainage (4-inch &amp; 6-inch)</strong>: Step up to <a href="$p/products/water-pumps/fshwp40/" class="text-link">FSHWP40</a> / <a href="$p/products/water-pumps/fshwp40d/" class="text-link">FSHWP40D</a> (80 m&sup3;/h) or the 6-inch <a href="$p/products/water-pumps/fshwp60d/" class="text-link">FSHWP60D</a> (192F diesel, 160 m&sup3;/h) for canals, fish ponds, and flood drainage.</li>
      <li><strong>Hillside irrigation, sprinkler mains &amp; rural firefighting (75–105 m head)</strong>: Use cast-iron high-pressure models—<a href="$p/products/water-pumps/wp20i/" class="text-link">WP20I</a> (80 m head), <a href="$p/products/water-pumps/wp30i/" class="text-link">WP30I</a> (105 m head), or <a href="$p/products/water-pumps/wp40i-2/" class="text-link">WP40I-2</a> (75 m head, 110 m&sup3;/h)—available with gasoline or diesel engines.</li>
    </ul>
    <p>Compare every specification side-by-side on the <a href="$p/products/water-pumps/#pump-compare" class="text-link">Water Pump Model Comparison Table</a>, or browse the complete <a href="$p/products/water-pumps/" class="text-link">2–6 Inch Gasoline &amp; Diesel Water Pumps</a> range.</p>
"@
    } elseif ($g.path -eq '/guides/ey20-engine-replacement') {
      $gTitle = 'Robin EY20 Replacement Engine (183cc 5HP) Guide | FUJIHENG'
      $gH1    = 'Robin EY20 Replacement Engine: Shaft, Mounting & Spec Checklist'
      $gDesc  = 'Drop-in Robin Subaru EY20 (183cc / 5HP) replacement guide: verify PTO shaft diameter, keyway, base bolt pattern, and gasoline vs. EY20K kerosene options.'
      $gExtra = @"
    <h2>Key Dimensions to Verify Before Ordering an EY20 Replacement Engine</h2>
    <p>The classic <strong>Robin Subaru EY20</strong> is a 5.0 HP side-valve (L-head) air-cooled engine widely used on plate compactors, tamping rammers, water pumps, concrete vibrators, and generators. Because equipment frames vary by market, always confirm four physical measurements before placing a container or OEM order:</p>
    <table class="spec-sheet" style="margin:24px 0;">
      <thead><tr><th>Checkpoint</th><th>Standard EY20 Reference</th><th>What to Confirm on Your Drawing</th></tr></thead>
      <tbody>
        <tr><td><strong>Displacement &amp; Rated Output</strong></td><td>183 cc (EY20) / 169–183 cc class, 5.0 HP @ 3600–4000 RPM</td><td>Continuous torque vs. max RPM for compactor clutch engagement</td></tr>
        <tr><td><strong>PTO Shaft Type &amp; Diameter</strong></td><td>20.0 mm straight keyed (S-shaft) or 19.05 mm (3/4&quot; Q-shaft) / Tapered</td><td>Shaft length, keyway width (5 mm / 4.78 mm), and internal thread (M8 / 5/16-24)</td></tr>
        <tr><td><strong>Base Mounting Bolt Pattern</strong></td><td>162 mm &times; 76 mm (4-bolt slotted base)</td><td>Match engine bed holes and PTO centerline height (~106 mm)</td></tr>
        <tr><td><strong>Fuel System Option</strong></td><td>Gasoline (EY20D) or Dual-Fuel Kerosene/Gasoline (EY20K)</td><td>Confirm dual-chamber tank if supplying agricultural kerosene markets</td></tr>
      </tbody>
    </table>
    <h2>Direct FUJIHENG EY20-Class Replacement Models</h2>
    <ul>
      <li><strong><a href="$p/products/engines/fsh20-a/" class="text-link">FSH20-A (5.0 HP Robin EY20 Gasoline Replacement)</a></strong>: Side-valve air-cooled gasoline engine with cast-iron cylinder liner, heavy recoil starter, and multiple PTO shaft options for pumps, compactors, and tillers.</li>
      <li><strong><a href="$p/products/engines/fsh20-ak/" class="text-link">FSH20-AK (183cc 4.3 HP Robin EY20K Kerosene/Dual-Fuel Engine)</a></strong>: Purpose-built for agricultural pumps and rural markets requiring kerosene operation.</li>
      <li><strong>OHV Alternative</strong>: Need higher fuel efficiency with Honda GX160 mounting? Compare our <a href="$p/products/engines/fsh160/" class="text-link">FSH160 (163cc 5.5 HP OHV)</a> or browse all <a href="$p/products/engines/gasoline/" class="text-link">Gasoline Engines</a>.</li>
    </ul>
"@
    } elseif ($g.path -eq '/guides/how-to-choose-a-diesel-generator') {
      $gTitle = '60Hz & 50Hz Standby Diesel Generator Exporter & Sizing Guide | FUJIHENG'
      $gH1    = 'How to Choose a 60Hz / 50Hz Standby Diesel Generator (5 to 1,000 kW)'
      $gDesc  = 'Factory exporter sizing guide for 60Hz Americas & 50Hz Europe standby diesel gensets: starting surge kW, silent canopy dB(A), ATS, and 40HQ loading.'
      $gExtra = @"
    <h2>60Hz Americas vs. 50Hz Europe Standby Diesel Generator Specification</h2>
    <p>As a direct <strong>60Hz and 50Hz diesel generator exporter</strong> in Yancheng, China (ISO 9001, CE, SGS), FUJIHENG configures every generating set to your destination grid before 0%–110% dynamic load-bank testing:</p>
    <table class="spec-sheet" style="margin:24px 0;">
      <thead><tr><th>Power Tier</th><th>Target Application</th><th>Frequency &amp; Voltage</th><th>FUJIHENG Recommended Series</th></tr></thead>
      <tbody>
        <tr><td><strong>5 – 10 kW Single-Cylinder Silent</strong></td><td>Residential backup, small shops, farms, telecom shelters</td><td>60Hz (110/220V, 120/240V) or 50Hz (230/400V)</td><td><a href="$p/products/generators/fsh6500ds/" class="text-link">FSH6500DS</a> · <a href="$p/products/generators/fsh7500ds/" class="text-link">FSH7500DS</a> · <a href="$p/products/generators/fsh8500ds/" class="text-link">FSH8500DS</a> · <a href="$p/products/generators/fsh11000ds/" class="text-link">FSH11000DS</a></td></tr>
        <tr><td><strong>12 – 18 kW Twin-Cylinder Silent</strong></td><td>Commercial clinics, cold rooms, construction site offices</td><td>60Hz / 50Hz · Single or 3-Phase · ATS Ready</td><td><a href="$p/products/generators/fsh20000s/" class="text-link">FSH20000S (2V95 Twin-Cylinder)</a></td></tr>
        <tr><td><strong>20 – 1,000 kW Water-Cooled Industrial</strong></td><td>Factories, hospitals, mining, prime &amp; standby plants</td><td>60Hz / 50Hz · Silent Canopy or ISO Container</td><td><a href="$p/high-power-generators/" class="text-link">High-Power Industrial Generators (20–1,000 kW)</a></td></tr>
      </tbody>
    </table>
    <h2>3-Step Standby Genset Sizing Formula</h2>
    <ol>
      <li><strong>Sum continuous running loads (kW)</strong>: Lighting, servers, freezers, and resistive heaters (1.0&times; factor).</li>
      <li><strong>Multiply inductive motor loads by 2.5&times;–3.0&times;</strong>: Submersible pumps, air compressors, and HVAC chillers draw high locked-rotor starting current.</li>
      <li><strong>Apply 20% altitude / ambient derating</strong>: For Latin American highland cities (Bogota, Quito, Mexico City, La Paz) above 1,500 m, oversize standby rating by 15%–20%.</li>
    </ol>
    <p>Explore all <a href="$p/products/generators/diesel/" class="text-link">Diesel Generators</a>, review our <a href="$p/applications/standby-and-site-power/" class="text-link">Standby &amp; Site Power Solutions</a>, or read the <a href="$p/news/silent-diesel-generator-60hz-latin-america-50hz-europe-checklist/" class="text-link">60Hz/50Hz Factory Export Checklist</a>.</p>
"@
    } elseif ($g.path -eq '/guides/gx160-vs-186f') {
      $gTitle = 'GX160 (163cc 5.5HP) vs 186F (418cc Diesel) Guide | FUJIHENG'
      $gH1    = 'GX160 (163cc) vs 186F (418cc Diesel): Specs, HP & Mounting Differences'
      $gDesc  = 'Compare Honda GX160-class 163cc (5.5 HP) gasoline engines against Yanmar 186FA-class 418cc (10 HP) diesel engines: torque, weight, fuel burn, and PTO fit.'
      $gExtra = @"
    <h2>163cc to HP &amp; GX160 vs. 186FA Engineering Comparison</h2>
    <p>A <strong>163cc OHV gasoline engine equals 5.5 HP (4.1 kW) at 3,600 RPM</strong> (Honda GX160 class), whereas a <strong>186FA air-cooled diesel engine</strong> displaces <strong>418cc and delivers 10.0 HP (6.6 kW)</strong> with far higher low-end torque and lower fuel consumption for heavy continuous duty.</p>
    <table class="spec-sheet" style="margin:24px 0;">
      <thead><tr><th>Parameter</th><th>GX160-Class (<a href="$p/products/engines/fsh160/" class="text-link">FSH160</a>)</th><th>186FA-Class (<a href="$p/products/engines/fsh186fa/" class="text-link">FSH186FA</a>)</th></tr></thead>
      <tbody>
        <tr><td><strong>Fuel &amp; Architecture</strong></td><td>4-Stroke OHV Gasoline</td><td>4-Stroke Direct-Injection Air-Cooled Diesel</td></tr>
        <tr><td><strong>Displacement &amp; Horsepower</strong></td><td>163 cc · 5.5 HP (4.1 kW)</td><td>418 cc · 10.0 HP (6.6 kW)</td></tr>
        <tr><td><strong>Dry Weight</strong></td><td>~15 kg (lightweight portable frames)</td><td>~48–52 kg (heavy-duty welded frames)</td></tr>
        <tr><td><strong>Best Applications</strong></td><td>2&quot;–3&quot; pumps, plate compactors, pressure washers, 2–3 kW gensets</td><td>5–6.5 kW silent diesel gensets, 105m high-pressure pumps, 135cm tillers</td></tr>
      </tbody>
    </table>
    <p>Need a mid-range diesel between 163cc and 418cc? Check our 296cc 5 HP <a href="$p/products/engines/fsh178f/" class="text-link">FSH178F</a>, or water-cooled <a href="$p/products/engines/zh1100/" class="text-link">ZH1100 (16 HP)</a> and <a href="$p/products/engines/zh1115/" class="text-link">ZH1115 (24 HP)</a> agricultural diesel engines.</p>
"@
    } elseif ($g.path -eq '/guides/how-to-choose-a-5-5-hp-engine') {
      $gTitle = '163cc to 5.5 HP Gasoline Engine OEM Spec Guide (GX160 Class) | FUJIHENG'
      $gH1    = '5.5 HP (163cc) Petrol Engine for OEM Equipment: Specification Guide'
      $gDesc  = '163cc equals 5.5 HP (4.1 kW @ 3600 RPM). Complete OEM specification checklist for Honda GX160-class engines: PTO shafts, mounting pattern, oil alert, and loading.'
      $gExtra = @"
    <h2>163cc to HP Conversion &amp; Key OEM Spec Items</h2>
    <p>In industrial small engines, <strong>163cc converts to 5.5 HP (4.1 kW) max output at 3,600 RPM</strong> (4.8 HP net continuous). When sourcing a GX160-class engine like the <a href="$p/products/engines/fsh160/" class="text-link">FUJIHENG FSH160</a> for pumps, compactors, or tillers, specify these five items on your PO:</p>
    <ul>
      <li><strong>PTO Shaft</strong>: 19.05 mm (3/4&quot;) Q-shaft, 20.0 mm S-shaft, threaded pump shaft (5/8-18 UNF), or 2:1 reduction gearbox.</li>
      <li><strong>Air Cleaner</strong>: Dual-element paper/foam for generators vs. heavy oil-bath cyclone filter for dusty agricultural tillers and concrete cutters.</li>
      <li><strong>Starting &amp; Safety</strong>: Recoil start or 12V electric start + low-oil shutdown sensor (standard on export units).</li>
      <li><strong>Higher Power Upgrade</strong>: Same 162&times;76 mm mounting footprint steps up cleanly to 6.5 HP (<a href="$p/products/engines/fsh200/" class="text-link">FSH200 196cc</a>) or 7.5 HP (<a href="$p/products/engines/fsh210/" class="text-link">FSH210 212cc</a>).</li>
    </ul>
"@
    } elseif ($g.path -eq '/guides/water-pump-total-head-vs-flow-rate') {
      $gTitle = 'Water Pump Total Head vs Flow Rate Calculator & Duty Point Guide | FUJIHENG'
      $gH1    = 'Water Pump Total Head vs Flow Rate: How to Calculate Your Duty Point'
      $gDesc  = 'Why a pump cannot hit max head and max flow simultaneously. Calculate Total Dynamic Head (TDH) and choose between transfer pumps and 105m high-pressure diesel pumps.'
      $gExtra = @"
    <h2>Total Dynamic Head (TDH) Formula</h2>
    <p><strong>TDH = Vertical Suction Lift + Vertical Discharge Elevation + Hose Friction Loss + Nozzle Pressure</strong>. Never size a pump using maximum shut-off head alone—at maximum head, flow drops to zero. Target your operating duty point at 50%–75% of the pump's max head curve.</p>
    <ul>
      <li><strong>Low-Head High-Flow Transfer (&lt;25 m TDH)</strong>: <a href="$p/products/water-pumps/fshwp30/" class="text-link">FSHWP30 (3&quot;, 60 m&sup3;/h)</a> and <a href="$p/products/water-pumps/fshwp40d/" class="text-link">FSHWP40D (4&quot; Diesel, 80 m&sup3;/h)</a>.</li>
      <li><strong>High-Head Pressure &amp; Hillside Spraying (50–105 m TDH)</strong>: <a href="$p/products/water-pumps/wp20i/" class="text-link">WP20I</a>, <a href="$p/products/water-pumps/wp30i/" class="text-link">WP30I (105 m head)</a>, and <a href="$p/products/water-pumps/wp40i-2/" class="text-link">WP40I-2</a>.</li>
    </ul>
    <p>Also read: <a href="$p/guides/how-to-choose-a-water-pump-size/" class="text-link">2, 3, 4 &amp; 6 Inch Water Pump Sizing Chart</a>.</p>
"@
    } elseif ($g.path -eq '/guides/lpg-vs-natural-gas-vs-gasoline-generators') {
      if ($L.code -eq 'es') {
        $gTitle = 'Generadores GLP (LPG) vs. Gas Natural (NG) y Gasolina | FUJIHENG'
        $gH1    = 'GLP (Propano) vs. Gas Natural (NG) vs. Gasolina: Guía Tri-Combustible'
        $gDesc  = 'Compare potencia, almacenamiento y costo entre GLP (LPG), Gas Natural (NG) y gasolina en generadores tri-combustible 50/60 Hz de 1.2 a 20 kVA.'
      } elseif ($L.code -eq 'pt') {
        $gTitle = 'Geradores GLP (LPG) vs. Gás Natural (NG) e Gasolina | FUJIHENG'
        $gH1    = 'GLP (Propano) vs. Gás Natural (NG) vs. Gasolina: Guia Tri-Combustível'
        $gDesc  = 'Compare potência, armazenagem e custo entre GLP (LPG), Gás Natural (NG) e gasolina em geradores tri-combustível 50/60 Hz de 1.2 a 20 kVA.'
      } else {
        $gTitle = 'LPG vs. Natural Gas (NG) vs. Gasoline Generators | FUJIHENG'
        $gH1    = 'LPG (Propane) vs. Natural Gas (NG) vs. Gasoline Generators: Tri-Fuel Guide'
        $gDesc  = 'Compare LPG, Natural Gas (NG), and Gasoline output, storage, fuel cost, and 50/60 Hz Tri-Fuel generator configurations across 1.2–20 kVA models.'
      }
      $gExtra = @"
    <h2>Quick Answer: Which Fuel Should Importers Specify on Tri-Fuel Generators?</h2>
    <p>A <strong>Tri-Fuel generator</strong> runs on <strong>Gasoline, LPG (bottled propane), or Natural Gas (piped NG)</strong> through a factory-fitted multi-fuel carburetor and regulator. For export distributors across North America, Latin America, and residential backup markets, stocking Tri-Fuel units solves all three customer fuel preferences with a single SKU. Browse all <a href="$p/products/generators/gasoline/" class="text-link">Gasoline &amp; Tri-Fuel (LPG / NG) Generators</a> or calculate your required kVA with our <a href="$p/generator-sizing-calculator/" class="text-link">50/60 Hz Generator Sizing Calculator</a>.</p>
    <table class="spec-sheet" style="margin:24px 0;">
      <thead><tr><th>Fuel Type</th><th>Relative Rated Output</th><th>Storage &amp; Shelf Life</th><th>Best Regional &amp; Buyer Fit</th></tr></thead>
      <tbody>
        <tr><td><strong>Gasoline (Petrol)</strong></td><td>100% (Full nameplate kVA)</td><td>3–6 months (requires stabilizer)</td><td>Jobsites, mobile tools, max peak starting surge</td></tr>
        <tr><td><strong>LPG (Propane Cylinders)</strong></td><td>~90–95% of gasoline output</td><td>Indefinite in sealed cylinders; clean burn</td><td>Storm backup across Americas &amp; LatAm, RV/off-grid, rural homes</td></tr>
        <tr><td><strong>Natural Gas (Piped NG)</strong></td><td>~80–85% of gasoline output</td><td>Unlimited via municipal pipeline (no refilling)</td><td>Urban residential &amp; small-business standby backup</td></tr>
      </tbody>
    </table>
    <h2>FUJIHENG Tri-Fuel (Gasoline / LPG / NG) Models (50 / 60 Hz)</h2>
    <ul>
      <li><strong>Quiet Tri-Fuel Inverter Series (58–66 dB @ 7 m, 1.2–9.5 kVA)</strong>: <a href="$p/products/generators/fsh1500i/" class="text-link">FSH1500i</a> (1.5 kVA), <a href="$p/products/generators/fsh2000i/" class="text-link">FSH2000i</a> (2.5 kVA), <a href="$p/products/generators/fsh3000i/" class="text-link">FSH3000i</a> (3.5 kVA), <a href="$p/products/generators/fsh5500ie/" class="text-link">FSH5500iE</a> (6.0 kVA), and <a href="$p/products/generators/fsh9000ie/" class="text-link">FSH9000iE</a> (9.5 kVA)—pure sine wave for electronics and residential standby.</li>
      <li><strong>Tri-Fuel AVR Open-Frame Series (0.8–20 kVA)</strong>: Single-cylinder <a href="$p/products/generators/fsh2500/" class="text-link">FSH2500</a>, <a href="$p/products/generators/fsh3500/" class="text-link">FSH3500</a>, <a href="$p/products/generators/fsh6500/" class="text-link">FSH6500</a>, <a href="$p/products/generators/fsh8500/" class="text-link">FSH8500</a>, <a href="$p/products/generators/fsh10000/" class="text-link">FSH10000</a> and V-Twin <a href="$p/products/generators/fsh12000/" class="text-link">FSH12000</a>–<a href="$p/products/generators/fsh20000/" class="text-link">FSH20000</a>.</li>
      <li><strong>Need Continuous Heavy Commercial Duty?</strong> Compare our <a href="$p/products/generators/diesel/" class="text-link">Open &amp; Silent Diesel Generators (1.8–18 kW)</a> or see <a href="$p/markets/tri-fuel-lpg-ng-generators-north-america/" class="text-link">Tri-Fuel Generators for North America</a>.</li>
    </ul>
"@
    } elseif ($g.path -eq '/guides/high-altitude-generator-engine-sizing') {
      if ($L.code -eq 'es') {
        $gTitle = 'Guía de Generadores en Altura (1,000–4,000 m) | FUJIHENG'
        $gH1    = 'Cálculo de Pérdida de Potencia por Altitud en Generadores y Motores'
        $gDesc  = 'Calcule la pérdida de potencia por altitud (~3% cada 300 m) para generadores diésel y gasolina en Ciudad de México, Bogotá, Quito y zonas andinas.'
      } elseif ($L.code -eq 'pt') {
        $gTitle = 'Guia de Geradores em Altitude (1.000–4.000 m) | FUJIHENG'
        $gH1    = 'Cálculo de Perda de Potência por Altitude em Geradores e Motores'
        $gDesc  = 'Calcule a redução de potência por altitude (~3% a cada 300 m) para geradores a gasolina e diesel e escolha a potência correta.'
      } else {
        $gTitle = 'High-Altitude Generator & Engine Sizing Guide | FUJIHENG'
        $gH1    = 'High-Altitude Generator & Engine Derating Guide (1,000–4,000 m)'
        $gDesc  = 'Calculate altitude power loss (~3% per 300 m) for gasoline and diesel generators in Mexico City, Bogotá, Quito, and highland export markets.'
      }
      $gExtra = @"
    <h2>Quick Answer: How Much Power Do Generators Lose at High Altitude?</h2>
    <p>Naturally aspirated gasoline and diesel engines lose approximately <strong>3% to 3.5% of rated output for every 300 m (1,000 ft) above sea level</strong> due to lower oxygen density. At <strong>2,250 m (Mexico City)</strong> a generator delivers roughly <strong>76–78%</strong> of sea-level rating; at <strong>2,640 m (Bogotá)</strong> or <strong>2,850 m (Quito)</strong> output drops to <strong>70–74%</strong>. Always upsize your model or run our <a href="$p/generator-sizing-calculator/" class="text-link">Interactive Altitude-Corrected Sizing Calculator</a> before ordering.</p>
    <table class="spec-sheet" style="margin:24px 0;">
      <thead><tr><th>Elevation</th><th>Representative Markets</th><th>Approx. Derating</th><th>Real Output on a 6.5 kW Set</th><th>Recommended Step-Up Models</th></tr></thead>
      <tbody>
        <tr><td><strong>0 – 500 m</strong></td><td>Coastal LatAm, US Gulf, Europe</td><td>0% – 3%</td><td>6.3 – 6.5 kW</td><td><a href="$p/products/generators/fsh8500ds/" class="text-link">FSH8500DS</a> / <a href="$p/products/generators/fsh6500/" class="text-link">FSH6500</a></td></tr>
        <tr><td><strong>1,500 m (5,000 ft)</strong></td><td>Medellín, Guadalajara, Denver</td><td>~15%</td><td>~5.5 kW</td><td><a href="$p/products/generators/fsh10000ds/" class="text-link">FSH10000DS</a> / <a href="$p/products/generators/fsh8500/" class="text-link">FSH8500</a></td></tr>
        <tr><td><strong>2,250 – 2,650 m</strong></td><td>Mexico City, Bogotá, Toluca</td><td>~22% – 27%</td><td>~4.7 – 5.0 kW</td><td><a href="$p/products/generators/fsh11000ds/" class="text-link">FSH11000DS</a> / <a href="$p/products/generators/fsh12000s/" class="text-link">FSH12000S (V-Twin)</a></td></tr>
        <tr><td><strong>2,850 – 3,650 m</strong></td><td>Quito, Cusco, La Paz</td><td>~29% – 36%</td><td>~4.1 – 4.6 kW</td><td><a href="$p/products/generators/fsh15000s/" class="text-link">FSH15000S</a> / <a href="$p/products/generators/fsh20000s/" class="text-link">FSH20000S</a> or <a href="$p/high-power-generators/" class="text-link">Turbocharged 20+ kW</a></td></tr>
      </tbody>
    </table>
    <h2>3 Factory Adjustments to Specify on Highland Orders</h2>
    <ol>
      <li><strong>Upsize Rated kW/kVA by 25%–35%</strong> so continuous load stays below 80% of altitude-corrected output.</li>
      <li><strong>High-Altitude Carburetor Jetting (Gasoline / LPG)</strong>: Request leaner main jets for engines operating above 1,500 m to prevent carbon fouling and hard starting.</li>
      <li><strong>Turbocharged Diesel Above 2,500 m for Commercial Loads</strong>: Above 20 kW, our <a href="$p/high-power-generators/" class="text-link">Water-Cooled Turbocharged Diesel Gensets (20–1,000 kW)</a> retain significantly more power at high elevation. See also <a href="$p/markets/60hz-generators-latin-america/" class="text-link">60Hz Generators for Latin America</a>.</li>
    </ol>
"@
    } elseif ($g.path -eq '/guides/generator-fuel-consumption-and-noise-chart') {
      if ($L.code -eq 'es') {
        $gTitle = 'Nivel de Ruido (dB) y Autonomía en Generadores 1.2–18 kW | FUJIHENG'
        $gH1    = 'Tabla de Ruido (dB), Tanque y Autonomía de Generadores (1.2 kVA – 18 kW)'
        $gDesc  = 'Compare niveles de ruido reales a 7 m (58–80 dB), capacidad de tanque y autonomía en generadores inverter, abiertos y diésel silenciosos.'
      } elseif ($L.code -eq 'pt') {
        $gTitle = 'Tabela de Ruído (dB) e Autonomia de Geradores 1.2–18 kW | FUJIHENG'
        $gH1    = 'Tabela de Ruído (dB), Tanque e Autonomia de Geradores (1.2 kVA – 18 kW)'
        $gDesc  = 'Compare níveis reais de ruído a 7 m (58–80 dB), capacidade de tanque e autonomia entre geradores inverter, abertos e diesel silenciosos.'
      } else {
        $gTitle = 'Generator Noise (dB) & Fuel Runtime Chart (1.2–18 kW) | FUJIHENG'
        $gH1    = 'Generator Noise Levels (dB), Tank Capacity & Runtime Reference Chart'
        $gDesc  = 'Compare real 7m noise ratings (58–80 dB), fuel tanks, and continuous runtime across inverter, open-frame, and silent diesel generators.'
      }
      $gExtra = @"
    <h2>Verified Noise Levels (7 m) &amp; Fuel Tank Comparison</h2>
    <p>Every 3 dB increase roughly doubles perceived acoustic energy. Comparing verified 7-meter noise ratings and tank capacities across FUJIHENG's <a href="$p/products/generators/" class="text-link">31 Generator Models</a> helps distributors match residential, commercial, and construction buyers accurately:</p>
    <table class="spec-sheet" style="margin:24px 0;">
      <thead><tr><th>Model &amp; Type</th><th>Rated / Max Output</th><th>Noise @ 7 m</th><th>Fuel Tank</th><th>Typical Continuous Runtime</th></tr></thead>
      <tbody>
        <tr><td><a href="$p/products/generators/fsh1500i/" class="text-link"><strong>FSH1500i</strong></a> (Tri-Fuel Inverter)</td><td>1.2 / 1.5 kVA</td><td><strong>58 dB(A)</strong></td><td>2.5 L</td><td>~4–6 h (eco throttle)</td></tr>
        <tr><td><a href="$p/products/generators/fsh3000i/" class="text-link"><strong>FSH3000i</strong></a> (Tri-Fuel Inverter)</td><td>3.0 / 3.5 kVA</td><td><strong>63 dB(A)</strong></td><td>4.0 L</td><td>~5–7 h (eco throttle)</td></tr>
        <tr><td><a href="$p/products/generators/fsh5500ie/" class="text-link"><strong>FSH5500iE</strong></a> (Tri-Fuel Inverter)</td><td>5.5 / 6.0 kVA</td><td><strong>64 dB(A)</strong></td><td>15 L</td><td>~8–10 h</td></tr>
        <tr><td><a href="$p/products/generators/fsh9000ie/" class="text-link"><strong>FSH9000iE</strong></a> (Tri-Fuel Inverter)</td><td>9.0 / 9.5 kVA</td><td><strong>66 dB(A)</strong></td><td>26 L</td><td>~9–11 h</td></tr>
        <tr><td><a href="$p/products/generators/fsh6500/" class="text-link"><strong>FSH6500</strong></a> (Gasoline / Tri-Fuel AVR)</td><td>5.0–5.5 / 6.5 kVA</td><td>Open Frame</td><td>25 L</td><td>~9–11 h</td></tr>
        <tr><td><a href="$p/products/generators/fsh2000d-e/" class="text-link"><strong>FSH2000D/E</strong></a> (Open Diesel)</td><td>1.8–2.0 / 2.2 kW</td><td>77 dB(A)</td><td>12.5 L</td><td><strong>12–14 h</strong> (catalog spec)</td></tr>
        <tr><td><a href="$p/products/generators/fsh6500d-e/" class="text-link"><strong>FSH6500D/E</strong></a> (Open Diesel)</td><td>4.6–5.0 / 5.5 kW</td><td>77 dB(A)</td><td>12.5 L</td><td>~7–9 h</td></tr>
        <tr><td><a href="$p/products/generators/fsh6500ds/" class="text-link"><strong>FSH6500DS</strong></a> (Silent Diesel)</td><td>4.6–5.0 / 5.5 kW</td><td><strong>72 dB(A)</strong></td><td>15–16 L</td><td>~8–10 h</td></tr>
        <tr><td><a href="$p/products/generators/fsh11000ds/" class="text-link"><strong>FSH11000DS</strong></a> (Silent Diesel)</td><td>9.0–9.5 / 10.5 kW</td><td><strong>72 dB(A)</strong></td><td>25 L</td><td>~9–11 h</td></tr>
        <tr><td><a href="$p/products/generators/fsh20000s/" class="text-link"><strong>FSH20000S</strong></a> (V-Twin Silent Diesel)</td><td>16–17 / 18.0 kW</td><td>Silent Canopy</td><td>27 L</td><td>~7–8 h (commercial standby)</td></tr>
      </tbody>
    </table>
    <p>Need help narrowing down by noise, fuel, and kW? Use our <a href="$p/generator-sizing-calculator/" class="text-link">Interactive 50/60 Hz Generator Sizing Calculator</a> or read <a href="$p/guides/silent-vs-open-frame-diesel-generators/" class="text-link">Silent vs. Open-Frame Diesel Generators</a>.</p>
"@
    } elseif ($g.path -eq '/guides/silent-vs-open-frame-diesel-generators') {
      if ($L.code -eq 'es') {
        $gTitle = 'Generadores Diésel Silenciosos vs. Abiertos (20GP) | FUJIHENG'
        $gH1    = 'Generadores Diésel Silenciosos vs. Marco Abierto: Ruido, Peso y Carga 20GP'
        $gDesc  = 'Compare generadores diésel cabinados 72 dB y abiertos 77–80 dB (1.8–18 kW): peso neto, unidades por contenedor 20GP y aplicaciones comerciales.'
      } elseif ($L.code -eq 'pt') {
        $gTitle = 'Geradores Diesel Silenciosos vs. Abertos (20GP) | FUJIHENG'
        $gH1    = 'Geradores Diesel Silenciosos vs. Abertos: Ruído, Peso e Carga 20GP'
        $gDesc  = 'Compare geradores diesel cabinados 72 dB e abertos 77–80 dB (1.8–18 kW): peso líquido, quantidade por contêiner 20GP e uso comercial.'
      } else {
        $gTitle = 'Silent vs. Open-Frame Diesel Generators: 20GP Guide | FUJIHENG'
        $gH1    = 'Silent vs. Open-Frame Diesel Generators: Noise, Weight & 20GP Loading'
        $gDesc  = 'Compare 72 dB silent canopy diesel sets against 77–80 dB open-frame sets: power output (1.8–18 kW), net weight, 20GP container qty, and B2B buyer fit.'
      }
      $gExtra = @"
    <h2>Side-by-Side Comparison for Importers &amp; Distributors</h2>
    <p>Both open-frame and silent canopy air-cooled diesel generators share the same core 170F–1100F / 2V88–2V95 direct-injection engines and 50/60 Hz copper-wound alternators. Your choice comes down to noise requirements, weather protection, and freight economics per 20GP container. Explore all 16 models on our <a href="$p/products/generators/diesel/" class="text-link">Diesel Generators Catalog</a>.</p>
    <table class="spec-sheet" style="margin:24px 0;">
      <thead><tr><th>Parameter</th><th>Open-Frame Diesel (FSH2000D/E – FSH10000D/E)</th><th>Silent Canopy Diesel (FSH6500DS – FSH20000S)</th></tr></thead>
      <tbody>
        <tr><td><strong>Power Range</strong></td><td>1.8 – 7.5 kW rated (up to 8.0 kW max)</td><td>4.6 – 17.0 kW rated (up to 18.0 kW max, V-Twin)</td></tr>
        <tr><td><strong>Noise Level @ 7 m</strong></td><td>77 – 80 dB(A)</td><td><strong>72 dB(A)</strong> (acoustic foam canopy + enclosed muffler)</td></tr>
        <tr><td><strong>Net Weight (5 kW Class)</strong></td><td>95 kg (<a href="$p/products/generators/fsh6500d-e/" class="text-link">FSH6500D/E</a>)</td><td>165 kg (<a href="$p/products/generators/fsh6500ds/" class="text-link">FSH6500DS</a>)</td></tr>
        <tr><td><strong>20GP Container Loading</strong></td><td><strong>96 – 132 units / 20GP</strong> (lower ocean freight per unit)</td><td><strong>66 – 72 units / 20GP</strong> (higher retail margin per unit)</td></tr>
        <tr><td><strong>Weather &amp; Site Durability</strong></td><td>Easy service access; best under shelter or on open jobsites</td><td>Rain-resistant steel canopy with wheels; ready for homes, shops &amp; telecom</td></tr>
        <tr><td><strong>Flagship Models</strong></td><td><a href="$p/products/generators/fsh3500d-e/" class="text-link">FSH3500D/E</a> · <a href="$p/products/generators/fsh6500d-e/" class="text-link">FSH6500D/E</a> · <a href="$p/products/generators/fsh8500d-e/" class="text-link">FSH8500D/E</a> · <a href="$p/products/generators/fsh10000d-e/" class="text-link">FSH10000D/E</a></td><td><a href="$p/products/generators/fsh6500ds/" class="text-link">FSH6500DS</a> · <a href="$p/products/generators/fsh8500ds/" class="text-link">FSH8500DS</a> · <a href="$p/products/generators/fsh11000ds/" class="text-link">FSH11000DS</a> · <a href="$p/products/generators/fsh12000s/" class="text-link">FSH12000S</a> · <a href="$p/products/generators/fsh20000s/" class="text-link">FSH20000S</a></td></tr>
      </tbody>
    </table>
    <h2>Mixed-Container Strategy for Dealers</h2>
    <p>Most regional importers mix <strong>60% silent canopies</strong> (for retail shops, villas, clinics, and backup power) with <strong>40% open-frame diesel &amp; welder-generators</strong> (<a href="$p/products/generators/fsh6500dew/" class="text-link">FSH6500D(E)W</a> / <a href="$p/products/generators/fsh7500dew/" class="text-link">FSH7500D(E)W</a>) in a single 20GP or 40HQ container. Test your mix using our <a href="$p/generator-sizing-calculator/" class="text-link">50/60 Hz Generator Sizing &amp; Loading Calculator</a> or see <a href="$p/markets/50hz-generators-europe-africa/" class="text-link">50Hz Generators for Europe &amp; Africa</a>.</p>
"@
    } elseif ($g.path -eq '/guides/power-tiller-vs-walking-tractor') {
      if ($L.code -eq 'es') {
        $gTitle = 'Motocultor (5–13 HP) vs. Tractor de Dos Ruedas 18HP | FUJIHENG'
        $gH1    = 'Motocultor Rotativo (5–13 HP) vs. Tractor de Dos Ruedas Diésel 18HP: Cómo Elegir'
        $gDesc  = 'Compare motocultores de 100–135 cm (75–125 kg) frente al tractor de dos ruedas FSH-18L 18HP ZS1105 (6F+2R, rotavator 600 mm) según suelo y finca.'
      } elseif ($L.code -eq 'pt') {
        $gTitle = 'Motocultivador (5–13 HP) vs. Microtrator Diesel 18HP | FUJIHENG'
        $gH1    = 'Motocultivador (5–13 HP) vs. Microtrator Diesel 18HP: Como Escolher'
        $gDesc  = 'Compare motocultivadores de 100–135 cm (75–125 kg) e o microtrator diesel FSH-18L 18HP ZS1105 (6F+2R, enxada 600 mm) por tipo de solo e área.'
      } else {
        $gTitle = 'Power Tiller vs. 18HP Diesel Walking Tractor Guide | FUJIHENG'
        $gH1    = 'Rotary Power Tiller (5–13 HP) vs. 18HP Diesel Walking Tractor: How to Choose'
        $gDesc  = 'Compare mid-tine rotary power tillers (100–135 cm, 75–125 kg) against the 18HP ZS1105 walking tractor (600 mm rotavator, 6F+2R gears) by soil and farm size.'
      }
      $gExtra = @"
    <h2>Quick Answer: Which Tillage Machine Fits Your Market?</h2>
    <p>Choose a <strong>5–13 HP mid-tine rotary power tiller</strong> (<a href="$p/products/agricultural-machinery/wg4-0-100fq-zc/" class="text-link">WG4.0</a> through <a href="$p/products/agricultural-machinery/wg7-5-135fc-zc/" class="text-link">WG7.5-135FC-ZC</a>) for nimble orchard, greenhouse, and small-to-medium vegetable plots where wide 100–135 cm (39&quot;–53&quot;) passes and high 40HQ container density (144–280 units) matter most. Step up to the <strong>18HP water-cooled diesel walking tractor</strong> (<a href="$p/products/agricultural-machinery/fsh-18l/" class="text-link">FSH-18L</a>) when farmers need heavy deep rototilling in hard soil plus dual-purpose traction for trailers, plows, and multi-hectare fieldwork.</p>
    <table class="spec-sheet" style="margin:24px 0;">
      <thead><tr><th>Feature</th><th>WG Rotary Power Tillers (8 Models)</th><th>FSH-18L Diesel Walking Tractor</th></tr></thead>
      <tbody>
        <tr><td><strong>Engine &amp; Cooling</strong></td><td>5–13 HP Air-Cooled Gasoline (FSH210–390) or Diesel (173F–192F)</td><td><strong>ZS1105 17–18 HP Water-Cooled Horizontal Diesel</strong> (0.996 L)</td></tr>
        <tr><td><strong>Working Width &amp; Blades</strong></td><td>100 / 105 / 135 cm (39&quot; / 41&quot; / 53&quot;) · 24–40 dryland blades</td><td>600 mm (24&quot;) rear rotavator · 18 blades (188/300 rpm)</td></tr>
        <tr><td><strong>Transmission &amp; Gears</strong></td><td>Chain-belt or full gear · 2 Forward + 1 Reverse</td><td><strong>6 Forward (1.4–15.3 km/h) + 2 Reverse (1.1/3.8 km/h)</strong></td></tr>
        <tr><td><strong>Operating Weight</strong></td><td>75 – 125 kg (easy handling between orchard rows)</td><td>363 kg (base) / 468 kg (with rotavator) / <strong>508 kg working</strong></td></tr>
        <tr><td><strong>Tire Size &amp; Clearance</strong></td><td>4.00-8, 5.00-12, or 6.00-12</td><td>6.00-12 lug tires · adjustable wheel track 580–800 mm · 185 mm clearance</td></tr>
        <tr><td><strong>Best Applications</strong></td><td>Vegetable beds, orchards, nurseries, terraces, 40HQ dealer stock (144–280 pcs)</td><td>Hard farmland renovation, deep tilling, trailer transport &amp; heavy plowing</td></tr>
      </tbody>
    </table>
    <h2>Recommended FUJIHENG Models by Farm Duty</h2>
    <ul>
      <li><strong>Lightweight Orchard &amp; Vegetable Cultivation (7–9 HP Gasoline)</strong>: <a href="$p/products/agricultural-machinery/wg4-0-95fq-d/" class="text-link">WG4.0-95FQ-D</a> (75 kg, 280/40HQ), <a href="$p/products/agricultural-machinery/wg4-0-100fq-zc/" class="text-link">WG4.0-100FQ-ZC</a> (full gear), and <a href="$p/products/agricultural-machinery/wg4-5-105fq-zc/" class="text-link">WG4.5-105FQ-ZC</a> (9 HP, 105 cm).</li>
      <li><strong>Heavy Commercial Diesel Rotary Tilling (5–13 HP Air-Cooled Diesel)</strong>: <a href="$p/products/agricultural-machinery/wg4-0-100fc-zc/" class="text-link">WG4.0-100FC-ZC</a> (173F), <a href="$p/products/agricultural-machinery/wg4-5-105fc-zc/" class="text-link">WG4.5-105FC-ZC</a> (178F), <a href="$p/products/agricultural-machinery/wg6-5-135fc-zc/" class="text-link">WG6.5-135FC-ZC</a> (186FA 10 HP, 135 cm), and <a href="$p/products/agricultural-machinery/wg7-5-135fc-zc/" class="text-link">WG7.5-135FC-ZC</a> (192F 13 HP, 6.00-12 tires).</li>
      <li><strong>Dual-Purpose Heavy Farming &amp; Hauling (18 HP Water-Cooled Diesel)</strong>: <a href="$p/products/agricultural-machinery/fsh-18l/" class="text-link">FSH-18L 18HP Walking Tractor</a> with ZS1105 engine and 600 mm rotavator.</li>
    </ul>
    <p>Also consider the <a href="$p/products/agricultural-machinery/fshmt-370/" class="text-link">FSHMT-370 Multi-Function Two-Wheel Tractor</a> (6.5–13 HP, all-gear 3F+3R, 990 rpm PTO, 180° rotating handlebar, 120 kg) when buyers need one power unit for tilling plus PTO-driven implements. Compare all 10 models side-by-side on our <a href="$p/products/agricultural-machinery/" class="text-link">5–18 HP Power Tillers &amp; Diesel Walking Tractors</a> catalog page.</p>
"@
    } elseif ($g.path -eq '/guides/tamping-rammer-vs-plate-compactor') {
      if ($L.code -eq 'es') {
        $gTitle = 'Apisonadora (Bailarina) vs. Plancha Compactadora | FUJIHENG'
        $gH1    = 'Apisonadora vs. Plancha Compactadora (10–50 kN): Guía por Tipo de Suelo'
        $gDesc  = 'Elija entre apisonadora RM80 (88 kg, arcilla y zanjas) o planchas compactadoras de 10 a 50 kN (grava, arena y asfalto) con carga 20GP.'
      } elseif ($L.code -eq 'pt') {
        $gTitle = 'Compactador de Percussão vs. Placa Vibratória | FUJIHENG'
        $gH1    = 'Compactador de Percussão vs. Placa Vibratória (10–50 kN): Guia de Solo'
        $gDesc  = 'Escolha entre o compactador RM80 (88 kg, argila e valas) e placas vibratórias de 10 a 50 kN (brita, areia e asfalto) com carga 20GP.'
      } else {
        $gTitle = 'Tamping Rammer vs. Plate Compactor (Soil & kN Guide) | FUJIHENG'
        $gH1    = 'Tamping Rammer vs. Plate Compactor: Soil Type, Impact Force & 20GP Guide'
        $gDesc  = 'Choose between an 88 kg tamping rammer (RM80) and 10–50 kN forward or reversible plate compactors by soil cohesion, trench width, and 20GP loading.'
      }
      $gExtra = @"
    <h2>Quick Answer: Match Compaction Machine to Soil Type</h2>
    <p>Choosing the wrong compaction tool wastes fuel and fails density tests. The rule on every jobsite is simple: <strong>use a Tamping Rammer (Jumping Jack) for cohesive clay soils and narrow trenches</strong>, and <strong>use a Vibratory Plate Compactor for granular sand, crushed gravel sub-bases, pavers, and asphalt</strong>. Compare all 12 FUJIHENG jobsite models on our <a href="$p/products/construction-machinery/" class="text-link">Plate Compactors, Tamping Rammers &amp; Concrete Equipment</a> page.</p>
    <table class="spec-sheet" style="margin:24px 0;">
      <thead><tr><th>Compaction Class</th><th>Best Soil / Surface</th><th>Impact Force (kN · lbf)</th><th>Weight &amp; 20GP Qty</th><th>FUJIHENG Models</th></tr></thead>
      <tbody>
        <tr><td><strong>Tamping Rammer (Jumping Jack)</strong></td><td>Cohesive clay, silt, narrow utility trenches &amp; pipe backfills</td><td>~10 kN (1,000 kg / 2,200 lbf) · 450–650 BPM</td><td>88 kg (194 lbs)</td><td><a href="$p/products/construction-machinery/rm80/" class="text-link">RM80</a> (GX160 / EY20 / EH12)</td></tr>
        <tr><td><strong>Forward Plate Compactor (Light–Med)</strong></td><td>Granular sand, gravel, patio pavers, light asphalt patching</td><td>10 – 20 kN (2,250 – 4,500 lbf) · 5,600 VPM</td><td>60 – 97 kg · <strong>108 pcs / 20GP</strong></td><td><a href="$p/products/construction-machinery/fshc-60/" class="text-link">FSHC-60</a> · <a href="$p/products/construction-machinery/fshc-90/" class="text-link">FSHC-90</a> · <a href="$p/products/construction-machinery/fshc-90t/" class="text-link">FSHC-90T (Water Tank)</a> · <a href="$p/products/construction-machinery/fshc-100/" class="text-link">FSHC-100</a></td></tr>
        <tr><td><strong>Reversible / Bidirectional Plate (Heavy)</strong></td><td>Deep road sub-bases, heavy foundations, large trenches without turning</td><td><strong>35 – 50 kN (7,870 – 11,240 lbf)</strong> · 3,600–3,840 VPM</td><td>160 – 305 kg · <strong>55 – 60 pcs / 20GP</strong></td><td><a href="$p/products/construction-machinery/fshc-160/" class="text-link">FSHC-160 (35 kN)</a> · <a href="$p/products/construction-machinery/fshc-330/" class="text-link">FSHC-330 (50 kN)</a></td></tr>
      </tbody>
    </table>
    <h2>3 Centrifugal Force Tiers for Plate Compactor Buyers</h2>
    <ul>
      <li><strong>Light-Duty (2,250–2,920 lbf / 10–13 kN)</strong>: Pavers, sand, patios &amp; hot-mix asphalt patching — <a href="$p/products/construction-machinery/fshc-60/" class="text-link">FSHC-60</a> (60 kg), <a href="$p/products/construction-machinery/fshc-90/" class="text-link">FSHC-90</a> (85 kg), and <a href="$p/products/construction-machinery/fshc-90t/" class="text-link">FSHC-90T with Asphalt Water Tank</a> (108 pcs/20GP).</li>
      <li><strong>Medium-Duty (4,500 lbf / 20 kN)</strong>: Driveways, gravel sub-bases &amp; deeper granular compaction — <a href="$p/products/construction-machinery/fshc-100/" class="text-link">FSHC-100</a> (97 kg, 610&times;460 mm plate, 108 pcs/20GP).</li>
      <li><strong>Heavy-Duty Reversible (7,870–11,240 lbf / 35–50 kN)</strong>: Deep commercial trenches &amp; road sub-bases without turning — <a href="$p/products/construction-machinery/fshc-160/" class="text-link">FSHC-160</a> (35 kN, 60 pcs/20GP) &amp; <a href="$p/products/construction-machinery/fshc-330/" class="text-link">FSHC-330</a> (50 kN, 55 pcs/20GP).</li>
    </ul>
    <h2>Complete Concrete Slab, Accessories &amp; Private-Label Fleet</h2>
    <ul>
      <li><strong>Asphalt &amp; Paver Accessories</strong>: Specify <a href="$p/products/construction-machinery/fshc-90t/" class="text-link">FSHC-90T</a> with a gravity-fed water tank (Mikasa MVC88-class duty) plus optional rubber paver pads, transport wheel kits, or engine-less OEM frames for hardware chains and rental fleets.</li>
      <li><strong>Slab Finishing &amp; Sawing</strong>: Pair compaction fleets with our <a href="$p/products/construction-machinery/fshs60/" class="text-link">FSHS60</a> / <a href="$p/products/construction-machinery/fshs100/" class="text-link">FSHS100</a> power trowels, <a href="$p/products/construction-machinery/fshct400/" class="text-link">FSHCT400</a> / <a href="$p/products/construction-machinery/fshct500/" class="text-link">FSHCT500</a> road cutters (35 L water tank, 36 pcs/20GP), and <a href="$p/products/construction-machinery/fshv-series/" class="text-link">FSHV-SERIES</a> concrete vibrators.</li>
    </ul>
"@
    } elseif ($g.path -eq '/guides/commercial-pressure-washer-psi-gpm-guide') {
      if ($L.code -eq 'es') {
        $gTitle = 'Guía Hidrolavadoras Comerciales: PSI, GPM y Diésel | FUJIHENG'
        $gH1    = 'Hidrolavadoras Comerciales Gasolina vs. Diésel: Guía de PSI, GPM y Bar'
        $gDesc  = 'Compare hidrolavadoras de 2,200–3,600 PSI (165–248 bar) y 2.25–4.81 GPM, unidades de limpieza (PSI × GPM) y fumigadoras agrícolas de 13–40 L/min.'
      } elseif ($L.code -eq 'pt') {
        $gTitle = 'Guia Lavadoras Comerciais: PSI, GPM, Bar e Diesel | FUJIHENG'
        $gH1    = 'Lavadoras de Alta Pressão Gasolina vs. Diesel: Guia de PSI, GPM e Bar'
        $gDesc  = 'Compare lavadoras de 2.200–3.600 PSI (165–248 bar) e 2,25–4,81 GPM, unidades de limpeza (PSI × GPM) e pulverizadores agrícolas de 13–40 L/min.'
      } else {
        $gTitle = 'Commercial Pressure Washer PSI, GPM & Diesel Guide | FUJIHENG'
        $gH1    = 'Commercial Gas vs. Diesel Pressure Washers: PSI, GPM & Bar Sizing Guide'
        $gDesc  = 'Compare 2,200–3,600 PSI (165–248 bar) and 2.25–4.81 GPM commercial gas & diesel pressure washers, Cleaning Units (PSI × GPM), and orchard power sprayers.'
      }
      $gExtra = @"
    <h2>Quick Answer: Size by Cleaning Units (PSI &times; GPM), Not PSI Alone</h2>
    <p>When buyers compare commercial pressure washers, <strong>PSI (or bar)</strong> measures the stripping force that breaks oil, mud, or flaking paint loose, while <strong>GPM (or L/h)</strong> measures the rinsing volume that flushes debris away. Commercial contractors evaluate true cleaning speed using <strong>Cleaning Units (CU = PSI &times; GPM)</strong>. Compare all 6 verified units on our <a href="$p/products/garden-machinery/" class="text-link">Commercial Pressure Washers &amp; Power Sprayers</a> catalog page.</p>
    <table class="spec-sheet" style="margin:24px 0;">
      <thead><tr><th>Model</th><th>Pressure (bar · PSI)</th><th>Flow (L/h · L/min · GPM)</th><th>Cleaning Units</th><th>Engine &amp; Weight</th><th>Best Duty Class</th></tr></thead>
      <tbody>
        <tr><td><a href="$p/products/garden-machinery/fshw220/" class="text-link"><strong>FSHW220</strong></a></td><td>165 bar (2,200 PSI)</td><td>510 L/h · 8.5 L/min (2.25 GPM)</td><td>~4,950 CU</td><td>FSH200 / FSH20-A (6.5 HP Gas) · 30 kg</td><td>Light commercial, vehicles, patios, shop yards</td></tr>
        <tr><td><a href="$p/products/garden-machinery/fshw270/" class="text-link"><strong>FSHW270</strong></a></td><td>186 bar (2,700 PSI)</td><td>756 L/h · 12.6 L/min (3.33 GPM)</td><td>~8,990 CU</td><td>FSH200 / FSH20-A / FSH173F (6.5 HP Gas/Diesel) · 48 kg</td><td>Mid-duty contractors, farm tools, driveways</td></tr>
        <tr><td><a href="$p/products/garden-machinery/fshw360b/" class="text-link"><strong>FSHW360B</strong></a></td><td><strong>248 bar (3,600 PSI)</strong></td><td><strong>1,092 L/h · 18.2 L/min (4.81 GPM)</strong></td><td><strong>~17,300 CU</strong></td><td>FSH390 (13 HP Gas) · 82 kg</td><td>Heavy commercial concrete, trucks &amp; rental fleets</td></tr>
        <tr><td><a href="$p/products/garden-machinery/fshw360d/" class="text-link"><strong>FSHW360D</strong></a></td><td><strong>248 bar (3,600 PSI)</strong></td><td><strong>1,092 L/h · 18.2 L/min (4.81 GPM)</strong></td><td><strong>~17,300 CU</strong></td><td><strong>FSH186FE (10 HP Diesel)</strong> · 97 kg</td><td>Continuous multi-shift mining, farm &amp; heavy fleet wash</td></tr>
      </tbody>
    </table>
    <h2>Gasoline (FSHW360B) vs. Diesel (FSHW360D) at 3,600 PSI / 4.81 GPM</h2>
    <ul>
      <li><strong>Choose <a href="$p/products/garden-machinery/fshw360b/" class="text-link">FSHW360B (13 HP Gasoline)</a></strong> when operators load and unload machines daily across jobsites (82 kg vs. 97 kg), require lower initial purchase cost, and run standard gasoline alongside GX390-class generators or concrete cutters.</li>
      <li><strong>Choose <a href="$p/products/garden-machinery/fshw360d/" class="text-link">FSHW360D (10 HP Diesel)</a></strong> when washing fleets on quarries, farms, ports, or industrial yards that standardize on diesel fuel, need longer continuous daily hours, and prefer electric key-start on the proven <a href="$p/products/engines/fsh186fa/" class="text-link">186F-class diesel platform</a>.</li>
      <li><strong>Mid-Duty Fuel Flexibility</strong>: <a href="$p/products/garden-machinery/fshw270/" class="text-link">FSHW270</a> (2,700 PSI / 3.33 GPM, 48 kg) ships with either 6.5 HP gasoline (FSH200 / FSH20-A) or FSH173F diesel, giving distributors a compact diesel wash option below 50 kg.</li>
    </ul>
    <h2>Pressure Washer vs. Agricultural Power Sprayer (FSHS22A &amp; FSHS30A-D)</h2>
    <p>Importers serving agricultural regions often stock both product types in the same container, because their pressure and flow envelopes serve completely different tasks:</p>
    <ul>
      <li><strong>High-Pressure Washers (165–248 bar / 2,200–3,600 PSI)</strong>: Concentrated high-velocity jets for hard surfaces (concrete, machinery, livestock pens, vehicle undercarriages).</li>
      <li><strong>Agricultural Power Sprayers (10–40 bar / 145–580 PSI)</strong>: Gentle, high-volume atomized spraying across tall fruit trees, vineyards, and crop rows without damaging foliage—<a href="$p/products/garden-machinery/fshs22a/" class="text-link">FSHS22A</a> (13–22 L/min / 3.4–5.8 GPM, 28 kg) for compact orchards, and <a href="$p/products/garden-machinery/fshs30a-d/" class="text-link">FSHS30A-D</a> (30–40 L/min / 7.9–10.6 GPM, 40 kg) for high-flow plantations. Both run on 5.0–5.5 HP gasoline (FSH20-A / FSH160) or FSH173F diesel engines.</li>
    </ul>
"@
    } elseif ($g.path -eq '/guides/oem-engine-pto-shaft-and-mounting-guide') {
      if ($L.code -eq 'es') {
        $gTitle = 'Guía de Ejes PTO en Motores OEM: Chaveta y Cónico | FUJIHENG'
        $gH1    = 'Guía de Ejes PTO y Montaje en Motores OEM (Chaveta, Cónico, Roscado y Reductor)'
        $gDesc  = 'Elija el eje PTO correcto (recto con chaveta Q/S, cónico V/T, roscado P o reductor 2:1/6:1) y base compatible GX160–GX390, EY20 y diésel 173F–192F.'
      } elseif ($L.code -eq 'pt') {
        $gTitle = 'Guia de Eixo PTO em Motores OEM: Chaveta e Cônico | FUJIHENG'
        $gH1    = 'Guia de Eixo PTO e Fixação em Motores OEM (Chaveta, Cônico, Roscado e Redutor)'
        $gDesc  = 'Escolha o eixo PTO certo (chavetado Q/S, cônico V/T, roscado P ou redutor 2:1/6:1) e base compatível GX160–GX390, EY20 e diesel 173F–192F para OEM.'
      } else {
        $gTitle = 'OEM Engine PTO Shaft Guide: Keyed, Tapered & Gear | FUJIHENG'
        $gH1    = 'OEM Engine PTO Shaft & Mounting Guide: Keyed, Tapered, Threaded & Reduction'
        $gDesc  = 'Match horizontal engine PTO shafts (Q/S keyed, V/T tapered, P threaded, 2:1/6:1 reduction), CCW rotation, and GX/EY20/186F mounting footprints for OEM.'
      }
      $gExtra = @"
    <h2>Quick Answer: 4 Measurements Every OEM Buyer Must Confirm Before Ordering</h2>
    <p>Matching horsepower alone will not guarantee a drop-in fit. Before ordering replacement engines or private-label OEM containers, verify four mechanical parameters: <strong>(1) PTO shaft geometry &amp; diameter</strong>, <strong>(2) crankshaft stick-out length &amp; keyway</strong>, <strong>(3) PTO rotation direction (counterclockwise / CCW facing the shaft)</strong>, and <strong>(4) base mounting bolt circle &amp; muffler clearance</strong>. Browse all 32 factory-direct models on our <a href="$p/products/engines/" class="text-link">Gasoline, Diesel &amp; V-Twin OEM Engines</a> catalog.</p>
    <table class="spec-sheet" style="margin:24px 0;">
      <thead><tr><th>Shaft Type</th><th>Common Code</th><th>Standard Dimensions</th><th>Target Equipment</th><th>FUJIHENG Engine Series</th></tr></thead>
      <tbody>
        <tr><td><strong>Straight Keyed (General Purpose)</strong></td><td>Q / S Type</td><td>3/4&quot; (19.05 mm) · 20 mm · 1&quot; (25.4 mm)</td><td>Centrifugal pumps, pressure washers, plate compactors, concrete saws, trowels</td><td><a href="$p/products/engines/fsh160/" class="text-link">FSH160</a> (163 cc) · <a href="$p/products/engines/fsh200/" class="text-link">FSH200</a> (196 cc) · <a href="$p/products/engines/fsh390/" class="text-link">FSH390</a> (389 cc) · <a href="$p/products/engines/fsh173f/" class="text-link">FSH173F</a>–<a href="$p/products/engines/fsh1105f/" class="text-link">FSH1105F</a></td></tr>
        <tr><td><strong>Tapered Generator Shaft</strong></td><td>V / T Type</td><td>1:5 or 1:10 taper w/ center tie-bolt thread</td><td>50/60 Hz AVR generators (2–18 kW) &amp; diesel welder-generators</td><td><a href="$p/products/engines/fsh200/" class="text-link">FSH200</a>–<a href="$p/products/engines/fsh460/" class="text-link">FSH460</a> · <a href="$p/products/engines/fsh2v78/" class="text-link">FSH2V78</a>–<a href="$p/products/engines/fsh2v95/" class="text-link">FSH2V95</a> · <a href="$p/products/engines/fsh186fa/" class="text-link">FSH186F</a>–<a href="$p/products/engines/fsh192f/" class="text-link">FSH192F</a></td></tr>
        <tr><td><strong>Threaded Direct-Drive Shaft</strong></td><td>P Type</td><td>External UNF / metric thread</td><td>Direct-mount 2&quot;–3&quot; water pumps &amp; high-pressure pumps</td><td><a href="$p/products/engines/fsh160/" class="text-link">FSH160</a> · <a href="$p/products/engines/fsh200/" class="text-link">FSH200</a> · <a href="$p/products/engines/fsh20-a/" class="text-link">FSH20-A</a> · <a href="$p/products/engines/fsh20-ak/" class="text-link">FSH20-AK (Kerosene)</a></td></tr>
        <tr><td><strong>Gear-Reduction Output</strong></td><td>R / L Type</td><td>2:1 wet clutch (1,800 rpm) or 6:1 gear (600 rpm)</td><td>Power tillers, concrete mixers, winches, slow-speed conveyors</td><td><a href="$p/products/engines/fsh160/" class="text-link">FSH160</a> · <a href="$p/products/engines/fsh200/" class="text-link">FSH200</a> · <a href="$p/products/engines/fsh270/" class="text-link">FSH270</a> · <a href="$p/products/engines/fsh390/" class="text-link">FSH390</a></td></tr>
        <tr><td><strong>Horizontal Flywheel Belt Drive</strong></td><td>ZH Series</td><td>Multi-groove V-belt pulley @ 2,200 rpm</td><td>Walking tractors, large irrigation pumps, grain mills</td><td><a href="$p/products/engines/zh1100/" class="text-link">ZH1100 (16 HP)</a> – <a href="$p/products/engines/zh1138/" class="text-link">ZH1138 (36 HP)</a></td></tr>
      </tbody>
    </table>
    <h2>Matching Engine Families by Displacement &amp; 20GP Loading</h2>
    <ul>
      <li><strong>Small-Frame Gasoline &amp; Kerosene (163–212 cc · 16–18 kg)</strong>: <a href="$p/products/engines/fsh160/" class="text-link">FSH160</a> (5.5 HP / 4.1 kW), <a href="$p/products/engines/fsh200/" class="text-link">FSH200</a> (6.5 HP), <a href="$p/products/engines/fsh210/" class="text-link">FSH210</a> (7.5 HP), <a href="$p/products/engines/fsh20-a/" class="text-link">FSH20-A</a> (Robin EY20-class), and <a href="$p/products/engines/fsh20-ak/" class="text-link">FSH20-AK</a> (183 cc kerosene, 450 pcs/20GP).</li>
      <li><strong>Big-Block Single &amp; V-Twin Gasoline (270–999 cc · 27–57 kg)</strong>: <a href="$p/products/engines/fsh270/" class="text-link">FSH270</a>–<a href="$p/products/engines/fsh460/" class="text-link">FSH460</a> (9–18 HP) and electric-start V-Twins <a href="$p/products/engines/fsh2v78/" class="text-link">FSH2V78</a>–<a href="$p/products/engines/fsh2v90/" class="text-link">FSH2V90</a> (12–24 kW max).</li>
      <li><strong>Air-Cooled Single &amp; V-Twin Diesel (247–1,247 cc · 28–90 kg)</strong>: <a href="$p/products/engines/fsh173f/" class="text-link">FSH173F</a> (312/20GP), <a href="$p/products/engines/fsh178f/" class="text-link">FSH178F</a> (220/20GP), <a href="$p/products/engines/fsh186fa/" class="text-link">FSH186F</a>–<a href="$p/products/engines/fsh1105f/" class="text-link">FSH1105F</a> (192/20GP), plus V-Twins <a href="$p/products/engines/fsh2v88/" class="text-link">FSH2V88</a>–<a href="$p/products/engines/fsh2v95/" class="text-link">FSH2V95</a> (12–20 kW max).</li>
      <li><strong>Horizontal Water-Cooled Diesel (0.903–1.798 L · 156–260 kg net)</strong>: <a href="$p/products/engines/zh1100/" class="text-link">ZH1100</a>–<a href="$p/products/engines/zh1138/" class="text-link">ZH1138</a> (16–36 HP at 2,200 rpm) with evaporative, water-pump, or radiator cooling.</li>
    </ul>
    <p>Also read our dedicated comparison guides: <a href="$p/guides/ey20-engine-replacement/" class="text-link">Robin EY20 Replacement Guide</a>, <a href="$p/guides/gx160-vs-186f/" class="text-link">GX160 (163 cc) vs. 186F Diesel</a>, and <a href="$p/guides/how-to-choose-a-5-5-hp-engine/" class="text-link">How to Choose a 5.5 HP OEM Engine</a>.</p>
"@
    } elseif ($g.path -eq '/guides/seawater-alkaline-diesel-chemical-pump-guide') {
      if ($L.code -eq 'es') {
        $gTitle = 'Bomba Química para Agua de Mar, Alcalina y Diésel | FUJIHENG'
        $gH1    = 'Cómo Elegir y Usar una Bomba Química para Agua de Mar, Agua Alcalina y Diésel'
        $gDesc  = 'Guía de bombas anticorrosivas FSHTB-50/80 para agua de mar, soluciones alcalinas, fertilizantes y diésel: materiales, sellos, lavado y seguridad.'
      } elseif ($L.code -eq 'pt') {
        $gTitle = 'Bomba Química para Água do Mar, Alcalina e Diesel | FUJIHENG'
        $gH1    = 'Como Escolher e Operar Bombas Químicas para Água do Mar, Água Alcalina e Diesel'
        $gDesc  = 'Guia de bombas anticorrosivas FSHTB-50/80 para água do mar, água alcalina, fertilizantes e diesel: materiais, selos e vedações, lavagem e segurança.'
      } else {
        $gTitle = 'Seawater, Alkaline & Diesel Chemical Pump Selection | FUJIHENG'
        $gH1    = 'How to Choose & Operate a Corrosion-Resistant Pump for Seawater, Alkaline Water & Diesel'
        $gDesc  = 'Choose eco-plastic chemical pumps (FSHTB-50/80) over aluminum for seawater, alkaline water & diesel transfer—plus seal selection, flushing & safety rules.'
      }
      $gExtra = @"
    <h2>Quick Answer: Why Standard Aluminum Pumps Fail on Corrosive Fluids</h2>
    <p>Standard die-cast aluminum transfer pumps (<a href="$p/products/water-pumps/fshwp20/" class="text-link">FSHWP20</a>–<a href="$p/products/water-pumps/fshwp60d/" class="text-link">FSHWP60D</a>) and cast-iron high-pressure pumps (<a href="$p/products/water-pumps/wp20i/" class="text-link">WP20I</a>–<a href="$p/products/water-pumps/wp40i-2/" class="text-link">WP40I-2</a>) are designed for clean fresh water. Pumping <strong>seawater, brine, alkaline solutions, liquid fertilizers, or corrosive fluids</strong> through bare aluminum causes rapid pitting corrosion, seized impellers, and premature mechanical seal leaks. Switch to an <strong>eco-friendly corrosion-resistant engineering plastic chemical pump</strong> (<a href="$p/products/water-pumps/fshtb-50/" class="text-link">FSHTB-50</a> 2&quot; or <a href="$p/products/water-pumps/fshtb-80/" class="text-link">FSHTB-80</a> 3&quot;) matched with the correct elastomer seal for your exact liquid.</p>

    <h2>1. Fluid Compatibility Matrix: Pump Housing &amp; Seal Selection</h2>
    <p>Before selecting a pump for coastal, agricultural, industrial, or fuel-yard duty, verify both the <strong>pump volute material</strong> and the <strong>internal mechanical seal / O-ring elastomer</strong> against the target medium:</p>
    <div style="overflow-x:auto;">
      <table class="spec-sheet" style="margin:24px 0;">
        <thead>
          <tr>
            <th>Liquid / Medium</th>
            <th>Standard Aluminum (FSHWP)</th>
            <th>Cast-Iron (WP)</th>
            <th>Eco-Plastic Chemical (FSHTB-50/80)</th>
            <th>Seal / Safety Requirement</th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td><strong>Seawater / Brine / Aquaculture</strong></td>
            <td>Not recommended (rapid salt pitting)</td>
            <td>Short life without flush (rusting)</td>
            <td><strong>Recommended</strong> (corrosion-free plastic)</td>
            <td>Flush 2–3 min with fresh water after every use to prevent salt crystals.</td>
          </tr>
          <tr>
            <td><strong>Alkaline Water &amp; Liquid Fertilizers (UAN / NPK)</strong></td>
            <td>Avoid (alkali attacks aluminum rapidly)</td>
            <td>Limited (depends on pH)</td>
            <td><strong>Recommended</strong> (chemical-resistant body)</td>
            <td>Confirm <strong>EPDM</strong> O-ring/seal compatibility with liquid pH &amp; concentration.</td>
          </tr>
          <tr>
            <td><strong>Diesel Fuel &amp; Light Oils</strong></td>
            <td>Verify seal (standard NBR may swell)</td>
            <td>Confirm seal elastomer</td>
            <td><strong>Suitable w/ Viton/FKM seal</strong></td>
            <td>Confirm hydrocarbon-rated elastomer (<strong>Viton/FKM</strong>), outdoor ventilation &amp; spill tray.</td>
          </tr>
          <tr>
            <td><strong>Gasoline, Solvents (&lt;55&deg;C Flashpoint) &amp; Hot Strong Acids</strong></td>
            <td><strong>Prohibited</strong></td>
            <td><strong>Prohibited</strong></td>
            <td><strong>Prohibited</strong></td>
            <td>Explosion/fire or plastic-softening hazard. Use ATEX/EX-rated or PTFE industrial pumps.</td>
          </tr>
        </tbody>
      </table>
    </div>

    <h2>2. FUJIHENG Corrosion-Resistant Chemical Pumps: FSHTB-50 vs. FSHTB-80</h2>
    <p>Both <a href="$p/products/water-pumps/fshtb-50/" class="text-link">FSHTB-50</a> and <a href="$p/products/water-pumps/fshtb-80/" class="text-link">FSHTB-80</a> combine a glossy, eco-friendly corrosion-resistant engineering plastic volute with proven 7.0 HP gasoline or air-cooled diesel power—offering lightweight portability and high container density (330 units per 20FT):</p>
    <div style="overflow-x:auto;">
      <table class="spec-sheet" style="margin:24px 0;">
        <thead>
          <tr>
            <th>Specification</th>
            <th><a href="$p/products/water-pumps/fshtb-50/" class="text-link">FSHTB-50 (2&quot;)</a></th>
            <th><a href="$p/products/water-pumps/fshtb-80/" class="text-link">FSHTB-80 (3&quot;)</a></th>
          </tr>
        </thead>
        <tbody>
          <tr><td><strong>Pump Body Material</strong></td><td>Eco-friendly corrosion-resistant engineering plastic</td><td>Eco-friendly corrosion-resistant engineering plastic</td></tr>
          <tr><td><strong>Suction &times; Delivery</strong></td><td>50 &times; 50 mm (2&quot; &times; 2&quot;)</td><td>80 &times; 80 mm (3&quot; &times; 3&quot;)</td></tr>
          <tr><td><strong>Max Delivery Volume</strong></td><td>45 m&sup3;/h (198 GPM)</td><td><strong>65 m&sup3;/h (286 GPM)</strong></td></tr>
          <tr><td><strong>Total Head / Suction</strong></td><td><strong>37 m (121 ft)</strong> / 8 m (26 ft)</td><td>30 m (98 ft) / 8 m (26 ft)</td></tr>
          <tr><td><strong>Engine Options (7.0 HP)</strong></td><td>FSH210 Gasoline / FSH178F Diesel</td><td>FSH210 Gasoline / FSH178F Diesel</td></tr>
          <tr><td><strong>Fuel Tank &amp; Start</strong></td><td>3.8 L · Manual / Electric start</td><td>3.8 L · Manual / Electric start</td></tr>
          <tr><td><strong>Packing / Net Weight</strong></td><td>515 &times; 375 &times; 415 mm · 29 kg</td><td>515 &times; 375 &times; 415 mm · 32 kg</td></tr>
          <tr><td><strong>20FT Container Qty</strong></td><td>330 Units</td><td>330 Units</td></tr>
        </tbody>
      </table>
    </div>

    <h2>3. Four Key Selection Rules Before Ordering</h2>
    <ol>
      <li><strong>Match the Wetted Body to the Fluid:</strong> Choose eco-plastic <a href="$p/products/water-pumps/fshtb-50/" class="text-link">FSHTB-50</a> / <a href="$p/products/water-pumps/fshtb-80/" class="text-link">FSHTB-80</a> whenever chloride ions (seawater), alkaline pH (washing solutions, liquid fertilizers), or mild chemical agents contact the pump housing.</li>
      <li><strong>Confirm Elastomer Seals &amp; O-Rings at RFQ:</strong> Never assume one seal works for every fluid. <strong>EPDM</strong> excels with alkaline water, diluted acids, and fertilizers, while <strong>Viton (FKM)</strong> is required for diesel fuel, kerosene, and light petroleum oils. Always state the exact liquid name and concentration when ordering.</li>
      <li><strong>Account for Specific Gravity &amp; Temperature Limits:</strong> Keep transferred liquids at or below <strong>50–60&deg;C</strong> to protect thermoplastic housing strength. Concentrated brines and liquid fertilizers (specific gravity &gt; 1.1) draw more shaft horsepower and slightly reduce max flow compared with fresh water.</li>
      <li><strong>Choose Gasoline (FSH210) vs. Diesel (FSH178F):</strong> Choose the lighter 7.0 HP gasoline engine (<a href="$p/products/engines/fsh210/" class="text-link">FSH210</a>) for intermittent marine, farm, or emergency transfer. Choose the 7.0 HP diesel engine (<a href="$p/products/engines/fsh178f/" class="text-link">FSH178F</a>) for continuous multi-shift operation or marine docks, farms, and fuel yards that already standardize on diesel.</li>
    </ol>

    <h2>4. Seven Essential Operating &amp; Safety Precautions</h2>
    <ul>
      <li><strong>1. Never Run Dry — Always Prime First:</strong> Fill the pump casing completely with clean liquid (or compatible carrier water) through the top priming cap before starting the engine. Dry running overheats and cracks the mechanical seal in under 60 seconds.</li>
      <li><strong>2. Flush With Clean Fresh Water After Every Shift:</strong> When pumping seawater, alkaline water, or fertilizers, run <strong>2–3 minutes of clean fresh water</strong> through the pump immediately after finishing, then open the bottom drain plug to empty the volute. This prevents salt crystallization, chemical residue hardening, and seal seizure during storage.</li>
      <li><strong>3. Use Chemical-Resistant Hoses, Strainers &amp; Clamps:</strong> Pair the pump with reinforced non-collapsible suction hose, a bottom strainer basket (to block shells, sand, and debris), and stainless-steel or chemical-resistant plastic couplings—keeping vertical suction lift within <strong>8 m (26 ft)</strong> and all suction joints airtight.</li>
      <li><strong>4. Strict Fire Safety for Diesel &amp; Light Oils:</strong> Operate engine-driven pumps <strong>outdoors with full ventilation</strong>, keep exhaust mufflers clear of spilled oil, ground transfer lines where static may build, and keep a fire extinguisher on hand. <strong>Never use a standard engine-driven pump for gasoline, ethanol, or low-flashpoint solvents (&lt;55&deg;C).</strong></li>
      <li><strong>5. Respect Temperature &amp; Solid-Handling Limits:</strong> Avoid pumping hot corrosive chemicals above 50–60&deg;C, abrasive sand/gravel slurries, or concentrated oxidizing acids that exceed eco-plastic chemical resistance.</li>
      <li><strong>6. Coastal Salt-Spray Protection for Engine &amp; Frame:</strong> Wipe down the black steel roll-cage frame, fasteners, recoil starter bolts, and optional electric-start battery terminals with a dry cloth and light anti-rust spray after coastal or dockside shifts.</li>
      <li><strong>7. Share Fluid Details Before Container Ordering:</strong> Include fluid name, concentration/pH, liquid temperature, target flow (m&sup3;/h or GPM), total head (m or ft), and preferred engine fuel (gasoline or diesel) so FUJIHENG engineers can verify seal compatibility before production.</li>
    </ul>
    <p>Compare all 17 water, high-pressure fire, and chemical pumps on our <a href="$p/products/water-pumps/" class="text-link">1.5–6 Inch Water, Fire &amp; Chemical Pumps</a> catalog page, or test your flow and head directly in the <a href="$p/water-pump-sizing-calculator/" class="text-link">Water Pump Sizing Calculator</a>.</p>
"@
    } else {
      $gTitle = 'Buying from a Chinese Engine Manufacturer: 7-Point Audit Checklist | FUJIHENG'
      $gH1    = 'How to Qualify a Chinese Engine & Generator Factory: 7-Point Checklist'
      $gDesc  = 'Due-diligence checklist for OEM buyers importing engines and generators from China: ISO 9001/SGS audits, 100% load-bank test logs, PTO CAD drawings, and spare parts.'
      $gExtra = @"
    <h2>7 Essential Verification Points Before Ordering a Container</h2>
    <ol>
      <li><strong>Verified Direct Factory Entity</strong>: Confirm business license, export history, and third-party <a href="$p/certifications/" class="text-link">ISO 9001, CE &amp; SGS certificates</a>.</li>
      <li><strong>100% Dyno &amp; Load-Bank Testing</strong>: Request video or serialized logs proving 0%–110% generator load testing and engine break-in runs.</li>
      <li><strong>Dimensional CAD Drawings</strong>: Lock PTO shaft, flange bolt circle, and muffler clearance on signed PDF/CAD sheets before tooling.</li>
      <li><strong>2% Free Wear-Parts &amp; 5-Year Supply</strong>: Ensure gaskets, AVRs, injectors, recoil starters, and carbon brushes ship in every container.</li>
    </ol>
    <p>Learn more <a href="$p/about/" class="text-link">About FUJIHENG Factory (Est. 2011)</a> or explore our <a href="$p/customization/" class="text-link">Private-Label OEM Program</a>.</p>
"@
    }
    $isPumpGuide = ($g.path -like '*water-pump*' -or $g.path -like '*chemical-pump*')
    $gCalloutHtml = if ($isPumpGuide) {
      @"
    <div class="article-callout">
      <strong>Water, Fire &amp; Chemical Pump Sizing Checklist</strong>
      <p style="margin:8px 0 0;">Send your target fluid (fresh water, seawater, alkaline liquid, or diesel), required total head (m), flow rate (m&sup3;/h or GPM), pipe size (1.5&quot;–6&quot;), fuel preference, and destination port to get matched model &amp; seal recommendations plus 20FT/40HQ loading figures.</p>
    </div>
    <h2>Explore Matching Pumps ($cntPump Active Models)</h2>
    <p>Review exact flow, head, suction lift, weight, material, and 20FT container loading across all $cntPump FUJIHENG gasoline and diesel water, high-pressure fire, and chemical pumps.</p>
    <div style="display:flex;gap:14px;flex-wrap:wrap;margin-top:24px;">
      <a href="$p/water-pump-sizing-calculator/" class="pill-btn pill-dark">Open Pump Sizing Calculator ›</a>
      <a href="$p/products/water-pumps/" class="pill-btn pill-outline-dark">Browse 1.5–6 Inch Pumps ($cntPump Models)</a>
      <button class="pill-btn pill-outline-dark add-quote" data-id="PUMP-SIZING-RFQ" data-name="Pump Sizing &amp; Quote: $(HtmlEsc $gH1)" data-spec="Fluid, Head, Flow, Fuel &amp; Destination Port">Request Pump Sizing Quote</button>
    </div>
"@
    } else {
      @"
    <div class="article-callout">
      <strong>Direct OEM Verification Tip</strong>
      <p style="margin:8px 0 0;">Before finalizing container orders, confirm destination grid standard (60Hz Americas vs. 50Hz Europe), PTO shaft dimensions, and 2% spare parts allocation with our Yancheng engineering desk.</p>
    </div>
    <h2>Recommended Next Steps</h2>
    <p>Compare exact displacement, rated output, weight, and 20GP/40HQ loading figures directly in our catalog or request dimensional CAD drawings.</p>
    <div style="display:flex;gap:14px;flex-wrap:wrap;margin-top:24px;">
      <a href="$p/products/" class="pill-btn pill-dark">Browse Full Catalog ($($products.Count) Models)</a>
      <button class="pill-btn pill-outline-dark add-quote" data-id="GUIDE-RFQ" data-name="Engineering Consultation: $(HtmlEsc $gH1)" data-spec="Technical Specs & Quotation">Ask an Export Engineer</button>
    </div>
"@
    }
    $gBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / <a href="$p/guides/">$($L.nav.guides)</a></div>
    <h1>$(HtmlEsc $gH1)</h1>
    <p>$(HtmlEsc $gDesc)</p>
  </section>
  <article class="article-wrap">
    $gExtra
    $gCalloutHtml
  </article>
"@
    $gLd = New-InnerSchema $L 'TechArticle' $g.path $gH1 $gDesc @(@{n=$L.nav.home;u='/'},@{n=$L.nav.guides;u='/guides/'},@{n=$gH1;u=$g.path}) '/assets/images/mfg-dyno.jpg'
    Write-DistFile "$p$($g.path)/index.html" (Render-Layout $L $g.path $gTitle $gDesc $gBody $gLd '' '/assets/images/mfg-dyno.jpg')
    $totalFiles++
    if ($L.code -eq 'en') { Add-SitemapUrl $g.path }
  }

  # 5B. INTERACTIVE 50/60 HZ GENERATOR SIZING & 20GP CONTAINER CALCULATOR (/generator-sizing-calculator/)
  $calcTitle = if ($L.code -eq 'es') { 'Calculadora de Generadores 50/60 Hz y Altitud | FUJIHENG' } elseif ($L.code -eq 'pt') { 'Calculadora de Geradores 50/60 Hz e Altitude | FUJIHENG' } else { '50/60 Hz Generator Sizing & 20GP Loading Calculator | FUJIHENG' }
  $calcH1    = if ($L.code -eq 'es') { 'Calculadora de Potencia de Generadores (50/60 Hz, Combustible y Altitud)' } elseif ($L.code -eq 'pt') { 'Calculadora de Potência de Geradores (50/60 Hz, Combustível e Altitude)' } else { '50/60 Hz Generator Sizing & 20GP Container Calculator' }
  $calcDesc  = if ($L.code -eq 'es') { 'Calcule la potencia kW/kVA recomendada según frecuencia (50/60 Hz), combustible (Gasolina, GLP/LPG, NG, Diésel) y altitud. Encuentre modelos FUJIHENG y carga 20GP.' } elseif ($L.code -eq 'pt') { 'Calcule a potência kW/kVA recomendada por frequência (50/60 Hz), combustível (Gasolina, GLP/LPG, NG, Diesel) e altitude. Veja modelos FUJIHENG e carga 20GP.' } else { 'Calculate required generator kW/kVA by 50/60 Hz grid, fuel (Gasoline, LPG, NG, Diesel), enclosure & elevation. Match real FUJIHENG models with 20GP loading.' }
  $calcBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / <a href="$p/products/generators/">$($L.nav.gen)</a> / Calculator</div>
    <h1>$(HtmlEsc $calcH1)</h1>
    <p>$(HtmlEsc $calcDesc)</p>
  </section>
  <section class="pdp-section" style="max-width:1160px;margin:0 auto;padding:24px 24px 64px;">
    <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(320px,1fr));gap:24px;align-items:start;">
      <div style="background:#ffffff;border:1px solid #e5e7eb;border-radius:12px;padding:24px;">
        <h2 style="font-size:19px;margin-bottom:16px;">1. Enter Your Site &amp; Grid Parameters</h2>
        <div style="display:grid;gap:14px;">
          <div>
            <label for="calcHz" style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Target Grid Frequency &amp; Market</label>
            <select id="calcHz" style="width:100%;padding:10px 12px;border:1px solid #d1d5db;border-radius:8px;font-size:14px;">
              <option value="60Hz (110/120/240V · Americas)">60 Hz — Americas (110/120V, 120/240V, 220/380V)</option>
              <option value="50Hz (220/230/400V · Europe/Africa/Asia)">50 Hz — Europe / Africa / Asia (220/230/240V, 230/400V)</option>
            </select>
          </div>
          <div>
            <label for="calcFuel" style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Fuel Preference</label>
            <select id="calcFuel" style="width:100%;padding:10px 12px;border:1px solid #d1d5db;border-radius:8px;font-size:14px;">
              <option value="all">All Fuels (Gasoline / LPG / NG / Diesel)</option>
              <option value="trifuel">Tri-Fuel — Gasoline / LPG (Propane) / Natural Gas (NG)</option>
              <option value="diesel">Diesel — Heavy Continuous Duty</option>
            </select>
          </div>
          <div>
            <label for="calcType" style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Enclosure / Type</label>
            <select id="calcType" style="width:100%;padding:10px 12px;border:1px solid #d1d5db;border-radius:8px;font-size:14px;">
              <option value="any">Any Type</option>
              <option value="inverter">Ultra-Quiet Tri-Fuel Inverter (58–66 dB)</option>
              <option value="silent">Silent Canopy Diesel (72 dB)</option>
              <option value="open">Open-Frame AVR / Diesel (High 20GP Loading)</option>
              <option value="welder">Diesel Welder-Generator (180–200A DC)</option>
            </select>
          </div>
          <div>
            <label for="calcLoad" style="display:flex;justify-content:space-between;font-size:13px;font-weight:600;margin-bottom:5px;"><span>Required Running Load (kW / kVA)</span><strong id="calcLoadVal" style="color:#0070d5;">5.0 kW</strong></label>
            <input type="range" id="calcLoad" min="1" max="18" step="0.5" value="5" style="width:100%;">
            <div style="display:flex;justify-content:space-between;font-size:11.5px;color:#6b7280;"><span>1 kW (Portable)</span><span>6 kW (Home/Shop)</span><span>18 kW (V-Twin / 20+ kW)</span></div>
          </div>
          <div>
            <label for="calcAlt" style="display:flex;justify-content:space-between;font-size:13px;font-weight:600;margin-bottom:5px;"><span>Site Elevation / Altitude (meters)</span><strong id="calcAltVal" style="color:#0070d5;">0 m (Sea Level)</strong></label>
            <input type="range" id="calcAlt" min="0" max="3600" step="300" value="0" style="width:100%;">
            <div style="display:flex;justify-content:space-between;font-size:11.5px;color:#6b7280;"><span>0 m</span><span>1,500 m</span><span>2,400 m (CDMX/Bogotá)</span><span>3,600 m (La Paz)</span></div>
          </div>
        </div>
      </div>

      <div style="background:#f7f8fa;border:1px solid #e5e7eb;border-radius:12px;padding:24px;">
        <h2 style="font-size:19px;margin-bottom:12px;">2. Recommended Output &amp; Matching Models</h2>
        <div id="calcSummary" style="background:#ffffff;border:1px solid #dbeafe;border-radius:10px;padding:14px 16px;margin-bottom:16px;font-size:13.5px;line-height:1.6;"></div>
        <div id="calcResults" style="display:grid;gap:12px;"></div>
        <div style="margin-top:18px;display:flex;gap:10px;flex-wrap:wrap;">
          <a href="$p/products/generators/" class="pill-btn pill-outline-dark">View All 31 Generators</a>
          <a href="$p/high-power-generators/" class="pill-btn pill-outline-dark">Need 20–1,000 kW Industrial?</a>
        </div>
      </div>
    </div>
  </section>
  <script>
  (function(){
    var prefix = '$p';
    var MODELS = [
      {sku:'FSH1500i', path:'/products/generators/fsh1500i/', fuel:'trifuel', type:'inverter', rated:1.2, max:1.5, unit:'kVA', noise:'58 dB', wt:'11.5 kg', c20:'High', fuelLabel:'Gasoline / LPG / NG'},
      {sku:'FSH2000i', path:'/products/generators/fsh2000i/', fuel:'trifuel', type:'inverter', rated:2.2, max:2.5, unit:'kVA', noise:'62 dB', wt:'18.5 kg', c20:'High', fuelLabel:'Gasoline / LPG / NG'},
      {sku:'FSH3000i', path:'/products/generators/fsh3000i/', fuel:'trifuel', type:'inverter', rated:3.0, max:3.5, unit:'kVA', noise:'63 dB', wt:'21.5 kg', c20:'High', fuelLabel:'Gasoline / LPG / NG'},
      {sku:'FSH5500iE', path:'/products/generators/fsh5500ie/', fuel:'trifuel', type:'inverter', rated:5.5, max:6.0, unit:'kVA', noise:'64 dB', wt:'52 kg', c20:'On request', fuelLabel:'Gasoline / LPG / NG'},
      {sku:'FSH9000iE', path:'/products/generators/fsh9000ie/', fuel:'trifuel', type:'inverter', rated:9.0, max:9.5, unit:'kVA', noise:'66 dB', wt:'110 kg', c20:'On request', fuelLabel:'Gasoline / LPG / NG'},
      {sku:'FSH2500', path:'/products/generators/fsh2500/', fuel:'trifuel', type:'open', rated:2.2, max:2.5, unit:'kVA', noise:'Open AVR', wt:'42 kg', c20:'225 pcs / 20GP', fuelLabel:'Gasoline / LPG / NG'},
      {sku:'FSH3500', path:'/products/generators/fsh3500/', fuel:'trifuel', type:'open', rated:3.0, max:3.5, unit:'kVA', noise:'Open AVR', wt:'51 kg', c20:'225 pcs / 20GP', fuelLabel:'Gasoline / LPG / NG'},
      {sku:'FSH6500', path:'/products/generators/fsh6500/', fuel:'trifuel', type:'open', rated:5.5, max:6.5, unit:'kVA', noise:'Open AVR', wt:'85 kg', c20:'128 pcs / 20GP', fuelLabel:'Gasoline / LPG / NG'},
      {sku:'FSH8500', path:'/products/generators/fsh8500/', fuel:'trifuel', type:'open', rated:7.5, max:8.5, unit:'kVA', noise:'Open AVR', wt:'105 kg', c20:'128 pcs / 20GP', fuelLabel:'Gasoline / LPG / NG'},
      {sku:'FSH10000', path:'/products/generators/fsh10000/', fuel:'trifuel', type:'open', rated:8.5, max:9.0, unit:'kVA', noise:'Open AVR', wt:'115 kg', c20:'128 pcs / 20GP', fuelLabel:'Gasoline / LPG / NG'},
      {sku:'FSH12000', path:'/products/generators/fsh12000/', fuel:'trifuel', type:'open', rated:12.0, max:12.5, unit:'kVA', noise:'Open V-Twin', wt:'164 kg', c20:'On request', fuelLabel:'Gasoline / LPG / NG'},
      {sku:'FSH15000', path:'/products/generators/fsh15000/', fuel:'trifuel', type:'open', rated:16.0, max:16.5, unit:'kVA', noise:'Open V-Twin', wt:'217 kg', c20:'On request', fuelLabel:'Gasoline / LPG / NG'},
      {sku:'FSH20000', path:'/products/generators/fsh20000/', fuel:'trifuel', type:'open', rated:20.0, max:21.0, unit:'kVA', noise:'Open V-Twin', wt:'246 kg', c20:'On request', fuelLabel:'Gasoline / LPG / NG'},
      {sku:'FSH2000D/E', path:'/products/generators/fsh2000d-e/', fuel:'diesel', type:'open', rated:2.0, max:2.2, unit:'kW', noise:'77 dB', wt:'58 kg', c20:'132 pcs / 20GP', fuelLabel:'Diesel (170F)'},
      {sku:'FSH3500D/E', path:'/products/generators/fsh3500d-e/', fuel:'diesel', type:'open', rated:3.0, max:3.3, unit:'kW', noise:'77 dB', wt:'74 kg', c20:'132 pcs / 20GP', fuelLabel:'Diesel (178F)'},
      {sku:'FSH6500D/E', path:'/products/generators/fsh6500d-e/', fuel:'diesel', type:'open', rated:5.0, max:5.5, unit:'kW', noise:'77 dB', wt:'95 kg', c20:'96 pcs / 20GP', fuelLabel:'Diesel (186FA)'},
      {sku:'FSH8500D/E', path:'/products/generators/fsh8500d-e/', fuel:'diesel', type:'open', rated:6.5, max:7.0, unit:'kW', noise:'77 dB', wt:'105 kg', c20:'96 pcs / 20GP', fuelLabel:'Diesel (192F)'},
      {sku:'FSH10000D/E', path:'/products/generators/fsh10000d-e/', fuel:'diesel', type:'open', rated:7.5, max:8.0, unit:'kW', noise:'80 dB', wt:'105 kg', c20:'110 pcs / 20GP', fuelLabel:'Diesel (195F)'},
      {sku:'FSH6500DS', path:'/products/generators/fsh6500ds/', fuel:'diesel', type:'silent', rated:5.0, max:5.5, unit:'kW', noise:'72 dB', wt:'165 kg', c20:'72 pcs / 20GP', fuelLabel:'Silent Diesel (186FE)'},
      {sku:'FSH7500DS', path:'/products/generators/fsh7500ds/', fuel:'diesel', type:'silent', rated:5.5, max:6.0, unit:'kW', noise:'72 dB', wt:'170 kg', c20:'72 pcs / 20GP', fuelLabel:'Silent Diesel (188FE)'},
      {sku:'FSH8500DS', path:'/products/generators/fsh8500ds/', fuel:'diesel', type:'silent', rated:6.5, max:7.0, unit:'kW', noise:'72 dB', wt:'185 kg', c20:'72 pcs / 20GP', fuelLabel:'Silent Diesel (192FA)'},
      {sku:'FSH10000DS', path:'/products/generators/fsh10000ds/', fuel:'diesel', type:'silent', rated:7.5, max:8.5, unit:'kW', noise:'72 dB', wt:'220 kg', c20:'66 pcs / 20GP', fuelLabel:'Silent Diesel (195FE)'},
      {sku:'FSH11000DS', path:'/products/generators/fsh11000ds/', fuel:'diesel', type:'silent', rated:9.5, max:10.5, unit:'kW', noise:'72 dB', wt:'240 kg', c20:'66 pcs / 20GP', fuelLabel:'Silent Diesel (1100FE)'},
      {sku:'FSH12000S', path:'/products/generators/fsh12000s/', fuel:'diesel', type:'silent', rated:11.0, max:11.5, unit:'kW', noise:'Silent V-Twin', wt:'300 kg', c20:'On request', fuelLabel:'V-Twin Silent Diesel (2V88)'},
      {sku:'FSH15000S', path:'/products/generators/fsh15000s/', fuel:'diesel', type:'silent', rated:12.0, max:12.5, unit:'kW', noise:'Silent V-Twin', wt:'340 kg', c20:'On request', fuelLabel:'V-Twin Silent Diesel (2V92)'},
      {sku:'FSH20000S', path:'/products/generators/fsh20000s/', fuel:'diesel', type:'silent', rated:17.0, max:18.0, unit:'kW', noise:'Silent V-Twin', wt:'360 kg', c20:'On request', fuelLabel:'V-Twin Silent Diesel (2V95)'},
      {sku:'FSH6500D(E)W', path:'/products/generators/fsh6500dew/', fuel:'diesel', type:'welder', rated:5.0, max:5.5, unit:'kW + 180A', noise:'77 dB', wt:'125 kg', c20:'96 Open / 72 Silent', fuelLabel:'Diesel Welder (188FE)'},
      {sku:'FSH7500D(E)W', path:'/products/generators/fsh7500dew/', fuel:'diesel', type:'welder', rated:6.5, max:7.0, unit:'kW + 200A', noise:'77 dB', wt:'135 kg', c20:'96 Open / 72 Silent', fuelLabel:'Diesel Welder (192FE)'}
    ];
    function updateCalc(){
      var hz = document.getElementById('calcHz').value;
      var fuel = document.getElementById('calcFuel').value;
      var type = document.getElementById('calcType').value;
      var load = parseFloat(document.getElementById('calcLoad').value);
      var alt = parseInt(document.getElementById('calcAlt').value, 10);
      document.getElementById('calcLoadVal').textContent = load.toFixed(1) + ' kW';
      document.getElementById('calcAltVal').textContent = alt === 0 ? '0 m (Sea Level)' : alt + ' m';
      var deratePct = alt <= 300 ? 0 : Math.min(38, Math.round((alt / 300) * 3.2));
      var effectiveFactor = Math.max(0.62, 1 - deratePct / 100);
      var reqRated = (load * 1.2) / effectiveFactor;
      document.getElementById('calcSummary').innerHTML =
        '<strong>Target Continuous Load:</strong> ' + load.toFixed(1) + ' kW + 20% headroom' +
        (deratePct > 0 ? ' · <strong>Altitude Derating (' + alt + ' m):</strong> -' + deratePct + '%' : ' · <strong>Altitude Derating:</strong> 0%') +
        '<br><strong>Recommended Sea-Level Rated Output:</strong> <span style="color:#0070d5;font-weight:700;">' + reqRated.toFixed(1) + ' kW / kVA</span> (' + hz + ')';
      var pool = MODELS.filter(function(m){
        if (fuel !== 'all' && m.fuel !== fuel) return false;
        if (type !== 'any' && m.type !== type) return false;
        return true;
      });
      if (!pool.length) pool = MODELS.slice();
      var matches = pool.filter(function(m){ return m.rated >= reqRated * 0.92; }).sort(function(a,b){ return a.rated - b.rated; }).slice(0, 4);
      var box = document.getElementById('calcResults');
      if (!matches.length) {
        box.innerHTML = '<div style="background:#fff;border:1px solid #e5e7eb;border-radius:10px;padding:16px;"><strong>Required sea-level rating (' + reqRated.toFixed(1) + ' kW) exceeds 18 kW portable/V-Twin sets.</strong><p style="font-size:13.5px;color:#525252;margin:8px 0 12px;">Step up to our turbocharged water-cooled 20–1,000 kW industrial diesel generators (superior high-altitude retention).</p><a href="' + prefix + '/high-power-generators/" class="pill-btn pill-dark">Explore 20–1,000 kW Industrial Series ›</a></div>';
        return;
      }
      box.innerHTML = matches.map(function(m){
        var specTxt = hz + ' | ' + m.fuelLabel + ' | Load ' + load.toFixed(1) + 'kW @ ' + alt + 'm';
        return '<div style="background:#fff;border:1px solid #e5e7eb;border-radius:10px;padding:14px 16px;display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap;">' +
          '<div><a href="' + prefix + m.path + '" style="font-size:16px;font-weight:700;color:#111;text-decoration:none;">' + m.sku + '</a> <span style="font-size:12px;color:#0070d5;background:#eff6ff;padding:2px 8px;border-radius:99px;font-weight:600;">' + m.rated + ' / ' + m.max + ' ' + m.unit + '</span>' +
          '<div style="font-size:12.5px;color:#525252;margin-top:4px;">' + m.fuelLabel + ' · ' + m.noise + ' · ' + m.wt + ' · 20GP: ' + m.c20 + '</div></div>' +
          '<div style="display:flex;gap:8px;align-items:center;"><a href="' + prefix + m.path + '" class="text-link" style="font-size:13px;">Specs ›</a>' +
          '<button type="button" class="pill-btn pill-dark add-quote" style="padding:7px 14px;font-size:12.5px;" data-id="' + m.sku + '" data-name="' + m.sku + ' Generator (' + m.rated + ' ' + m.unit + ')" data-spec="' + specTxt + '">+ Quote</button></div></div>';
      }).join('');
    }
    ['calcHz','calcFuel','calcType','calcLoad','calcAlt'].forEach(function(id){
      var el = document.getElementById(id);
      if (el) el.addEventListener('input', updateCalc);
      if (el) el.addEventListener('change', updateCalc);
    });
    updateCalc();
  })();
  </script>
"@
  $calcLd = New-InnerSchema $L 'WebApplication' '/generator-sizing-calculator/' $calcH1 $calcDesc @(@{n=$L.nav.home;u='/'},@{n=$L.nav.gen;u='/products/generators/'},@{n='Sizing Calculator';u='/generator-sizing-calculator/'}) '/assets/images/hero-generator-2560.jpg'
  Write-DistFile "$p/generator-sizing-calculator/index.html" (Render-Layout $L '/generator-sizing-calculator/' $calcTitle $calcDesc $calcBody $calcLd '' '/assets/images/hero-generator-2560.jpg')
  $totalFiles++
  if ($L.code -eq 'en') { Add-SitemapUrl '/generator-sizing-calculator/' }

  # 5B2. INTERACTIVE WATER PUMP SIZING & 20FT LOADING CALCULATOR (/water-pump-sizing-calculator/)
  $wpCalcTitle = if ($L.code -eq 'es') { 'Calculadora de Motobombas 1.5–6" (Caudal y Altura) | FUJIHENG' } elseif ($L.code -eq 'pt') { 'Calculadora de Motobombas 1.5–6" (Vazão e Altura) | FUJIHENG' } else { '1.5–6 Inch Water Pump Sizing Calculator (GPM & Head) | FUJIHENG' }
  $wpCalcH1    = if ($L.code -eq 'es') { 'Calculadora de Selección de Motobombas (1.5–6", Caudal y Altura)' } elseif ($L.code -eq 'pt') { 'Calculadora de Seleção de Motobombas (1.5–6", Vazão e Altura)' } else { '1.5–6 Inch Water Pump Sizing & 20FT Loading Calculator' }
  $wpCalcDesc  = if ($L.code -eq 'es') { 'Calcule el diámetro (1.5–6") y modelo FUJIHENG ideal según caudal (m³/h o GPM), altura (m/ft), agua de mar, químicos o combustible gasolina/diésel.' } elseif ($L.code -eq 'pt') { 'Calcule a bitola (1.5–6") e o modelo FUJIHENG ideal pela vazão (m³/h ou GPM), altura (m/ft), água do mar, químicos ou combustível gasolina/diesel.' } else { 'Match your flow rate (m³/h & GPM), total head (m & ft), and liquid type to 17 FUJIHENG water, fire & chemical pumps with 20FT loading.' }
  $wpCalcBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / <a href="$p/products/water-pumps/">$($L.nav.pump)</a> / Sizing Calculator</div>
    <h1>$(HtmlEsc $wpCalcH1)</h1>
    <p>$(HtmlEsc $wpCalcDesc)</p>
  </section>
  <section class="pdp-section" style="max-width:1160px;margin:0 auto;padding:24px 24px 64px;">
    <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(320px,1fr));gap:24px;align-items:start;">
      <div style="background:#ffffff;border:1px solid #e5e7eb;border-radius:12px;padding:24px;">
        <h2 style="font-size:19px;margin-bottom:16px;">1. Enter Your Flow, Head &amp; Fuel Conditions</h2>
        <div style="display:grid;gap:14px;">
          <div>
            <label for="wpDuty" style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Application Duty</label>
            <select id="wpDuty" style="width:100%;padding:10px 12px;border:1px solid #d1d5db;border-radius:8px;font-size:14px;">
              <option value="any">Any Application</option>
              <option value="transfer">Flat-Field Irrigation &amp; Water Transfer (Self-Priming)</option>
              <option value="drainage">Flood &amp; Bulk Drainage (4&quot;–6&quot; High Flow)</option>
              <option value="high-pressure">Hillside Spraying, Booster &amp; Firefighting (75–105 m)</option>
              <option value="chemical">Seawater, Chemical &amp; Corrosive Liquids (Eco-Plastic 2&quot;–3&quot;)</option>
            </select>
          </div>
          <div>
            <label for="wpFuel" style="display:block;font-size:13px;font-weight:600;margin-bottom:5px;">Fuel / Engine Preference</label>
            <select id="wpFuel" style="width:100%;padding:10px 12px;border:1px solid #d1d5db;border-radius:8px;font-size:14px;">
              <option value="all">All Fuels (Gasoline &amp; Diesel)</option>
              <option value="gasoline">Gasoline (Lightweight Portable · GX / EY20 Class)</option>
              <option value="diesel">Diesel (Heavy Continuous Duty · 173F–192F)</option>
            </select>
          </div>
          <div>
            <label for="wpFlow" style="display:flex;justify-content:space-between;font-size:13px;font-weight:600;margin-bottom:5px;"><span>Target Max Flow Rate</span><strong id="wpFlowVal" style="color:#0070d5;">60 m&sup3;/h (264 GPM)</strong></label>
            <input type="range" id="wpFlow" min="20" max="160" step="5" value="60" style="width:100%;">
            <div style="display:flex;justify-content:space-between;font-size:11.5px;color:#6b7280;"><span>20 m&sup3;/h (88 GPM)</span><span>80 m&sup3;/h (352 GPM)</span><span>160 m&sup3;/h (704 GPM)</span></div>
          </div>
          <div>
            <label for="wpHead" style="display:flex;justify-content:space-between;font-size:13px;font-weight:600;margin-bottom:5px;"><span>Required Total Dynamic Head (Lift + Friction)</span><strong id="wpHeadVal" style="color:#0070d5;">30 m (98 ft)</strong></label>
            <input type="range" id="wpHead" min="10" max="105" step="5" value="30" style="width:100%;">
            <div style="display:flex;justify-content:space-between;font-size:11.5px;color:#6b7280;"><span>10 m (33 ft)</span><span>45 m (148 ft)</span><span>105 m (344 ft)</span></div>
          </div>
        </div>
      </div>

      <div style="background:#f7f8fa;border:1px solid #e5e7eb;border-radius:12px;padding:24px;">
        <h2 style="font-size:19px;margin-bottom:12px;">2. Recommended Port Size &amp; Matching Pumps</h2>
        <div id="wpSummary" style="background:#ffffff;border:1px solid #dbeafe;border-radius:10px;padding:14px 16px;margin-bottom:16px;font-size:13.5px;line-height:1.6;"></div>
        <div id="wpResults" style="display:grid;gap:12px;"></div>
        <div style="margin-top:18px;display:flex;gap:10px;flex-wrap:wrap;">
          <a href="$p/products/water-pumps/" class="pill-btn pill-outline-dark">Compare All 17 Water Pumps</a>
          <a href="$p/guides/how-to-choose-a-water-pump-size/" class="pill-btn pill-outline-dark">Read Full Sizing Guide</a>
        </div>
      </div>
    </div>
  </section>
  <script>
  (function(){
    var prefix = '$p';
    var PUMPS = [
      {sku:'FSHWP20', path:'/products/water-pumps/fshwp20/', port:'2" (50 mm)', type:'transfer', fuels:['gasoline'], flow:36, head:46, suction:'8 m (26 ft)', engine:'GX160 Gasoline', wt:'26 kg', c20:'330 pcs / 20FT'},
      {sku:'FSHPTG210', path:'/products/water-pumps/fshptg210/', port:'2" (50 mm)', type:'transfer', fuels:['gasoline'], flow:36, head:46, suction:'8 m (26 ft)', engine:'EY20 / FSH20-A Gas', wt:'26 kg', c20:'330 pcs / 20FT'},
      {sku:'FSHWP20D', path:'/products/water-pumps/fshwp20d/', port:'2" (50 mm)', type:'transfer', fuels:['diesel'], flow:36, head:46, suction:'8 m (26 ft)', engine:'173F Diesel', wt:'35 kg', c20:'220 pcs / 20FT'},
      {sku:'FSHWP30', path:'/products/water-pumps/fshwp30/', port:'3" (80 mm)', type:'transfer', fuels:['gasoline'], flow:60, head:32, suction:'8 m (26 ft)', engine:'GX200 Gasoline', wt:'28 kg', c20:'330 pcs / 20FT'},
      {sku:'FSHPTG310', path:'/products/water-pumps/fshptg310/', port:'3" (80 mm)', type:'transfer', fuels:['gasoline'], flow:60, head:32, suction:'8 m (26 ft)', engine:'EY20 / FSH20-A Gas', wt:'28 kg', c20:'330 pcs / 20FT'},
      {sku:'FSHWP30D', path:'/products/water-pumps/fshwp30d/', port:'3" (80 mm)', type:'transfer', fuels:['diesel'], flow:60, head:32, suction:'8 m (26 ft)', engine:'178F Diesel', wt:'52 kg', c20:'176 pcs / 20FT'},
      {sku:'FSHWP40', path:'/products/water-pumps/fshwp40/', port:'4" (100 mm)', type:'drainage', fuels:['gasoline'], flow:80, head:28, suction:'8 m (26 ft)', engine:'GX390 Gasoline', wt:'32 kg', c20:'270 pcs / 20FT'},
      {sku:'FSHWP40D', path:'/products/water-pumps/fshwp40d/', port:'4" (100 mm)', type:'drainage', fuels:['diesel'], flow:80, head:28, suction:'8 m (26 ft)', engine:'186F Diesel (10 HP)', wt:'69 kg', c20:'128 pcs / 20FT'},
      {sku:'FSHWP60D', path:'/products/water-pumps/fshwp60d/', port:'6" (150 mm)', type:'drainage', fuels:['diesel'], flow:160, head:26, suction:'8 m (26 ft)', engine:'192F Diesel', wt:'100 kg', c20:'105 pcs / 20FT'},
      {sku:'FSHP-40', path:'/products/water-pumps/fshp-40/', port:'1.5" (40 mm)', type:'high-pressure', fuels:['gasoline','diesel'], flow:20, head:75, suction:'8 m (26 ft)', engine:'FSH210 7HP Gas / FSH178F 7HP Diesel', wt:'26 kg', c20:'330 pcs / 20FT'},
      {sku:'FSHP-50', path:'/products/water-pumps/fshp-50/', port:'2" × 2"/1.5"', type:'high-pressure', fuels:['gasoline','diesel'], flow:30, head:95, suction:'8 m (26 ft)', engine:'FSH210 7HP Gas / FSH178F 7HP Diesel', wt:'30 kg', c20:'330 pcs / 20FT'},
      {sku:'FSHP-80', path:'/products/water-pumps/fshp-80/', port:'3" (80 mm)', type:'high-pressure', fuels:['gasoline','diesel'], flow:40, head:105, suction:'8 m (26 ft)', engine:'FSH420 15HP Gas / FSH186FA 10HP Diesel', wt:'50 kg', c20:'192 pcs / 20FT'},
      {sku:'WP20I', path:'/products/water-pumps/wp20i/', port:'2" (50 mm)', type:'high-pressure', fuels:['gasoline','diesel'], flow:30, head:80, suction:'Cast-Iron High-Head', engine:'FSH210 Gas / FSH178F Diesel', wt:'31 / 53 kg', c20:'On request'},
      {sku:'WP30I', path:'/products/water-pumps/wp30i/', port:'3" (80 mm)', type:'high-pressure', fuels:['gasoline','diesel'], flow:42, head:105, suction:'Cast-Iron High-Head', engine:'FSH390 Gas / FSH186F Diesel', wt:'55 kg', c20:'On request'},
      {sku:'WP40I-2', path:'/products/water-pumps/wp40i-2/', port:'4" (100 mm)', type:'high-pressure', fuels:['gasoline','diesel'], flow:110, head:75, suction:'Cast-Iron High-Head', engine:'FSH420 Gas / FSH192F Diesel', wt:'58 / 68 kg', c20:'On request'},
      {sku:'FSHTB-50', path:'/products/water-pumps/fshtb-50/', port:'2" (50 mm)', type:'chemical', fuels:['gasoline','diesel'], flow:45, head:37, suction:'Eco-Plastic · 8 m suction', engine:'FSH210 7HP Gas / FSH178F 7HP Diesel', wt:'29 kg', c20:'330 pcs / 20FT'},
      {sku:'FSHTB-80', path:'/products/water-pumps/fshtb-80/', port:'3" (80 mm)', type:'chemical', fuels:['gasoline','diesel'], flow:65, head:30, suction:'Eco-Plastic · 8 m suction', engine:'FSH210 7HP Gas / FSH178F 7HP Diesel', wt:'32 kg', c20:'330 pcs / 20FT'}
    ];
    function updateWp(){
      var duty = document.getElementById('wpDuty').value;
      var fuel = document.getElementById('wpFuel').value;
      var flow = parseInt(document.getElementById('wpFlow').value, 10);
      var head = parseInt(document.getElementById('wpHead').value, 10);
      var gpm = Math.round(flow * 4.40287);
      var ft = Math.round(head * 3.28084);
      document.getElementById('wpFlowVal').textContent = flow + ' m³/h (' + gpm + ' GPM)';
      document.getElementById('wpHeadVal').textContent = head + ' m (' + ft + ' ft)';
      var needHp = (head > 46 || duty === 'high-pressure');
      var recClass = duty === 'chemical' ? 'Corrosion-Resistant Eco-Plastic Chemical Pump (FSHTB 2"–3")' : (needHp ? 'High-Pressure & Firefighting Pump (75–105 m / 246–344 ft)' : (flow >= 75 ? '4" or 6" High-Flow Self-Priming Pump' : (flow >= 45 ? '3" Self-Priming Centrifugal Pump' : '2" Self-Priming Centrifugal Pump')));
      document.getElementById('wpSummary').innerHTML =
        '<strong>Target Duty Point:</strong> ' + flow + ' m&sup3;/h (' + gpm + ' GPM) @ ' + head + ' m (' + ft + ' ft) Total Head<br>' +
        '<strong>Recommended Class:</strong> <span style="color:#0070d5;font-weight:700;">' + recClass + '</span>';

      var pool = PUMPS.filter(function(m){
        if (fuel !== 'all' && m.fuels.indexOf(fuel) === -1) return false;
        if (duty === 'chemical' && m.type !== 'chemical') return false;
        if (duty === 'high-pressure' && m.type !== 'high-pressure') return false;
        if (duty === 'drainage' && m.flow < 75) return false;
        return true;
      });
      if (!pool.length) pool = PUMPS.slice();
      var scored = pool.map(function(m){
        var headOk = m.head >= head;
        var flowOk = m.flow >= flow * 0.85;
        var score = (headOk ? 100 : -Math.abs(head - m.head) * 3) + (flowOk ? 60 : -Math.abs(flow - m.flow)) - Math.abs(m.flow - flow) * 0.35 - Math.abs(m.head - head) * 0.4;
        return {m:m, score:score, headOk:headOk};
      }).sort(function(a,b){ return b.score - a.score; }).slice(0, 4);

      document.getElementById('wpResults').innerHTML = scored.map(function(item){
        var m = item.m;
        var mGpm = Math.round(m.flow * 4.40287);
        var mFt = Math.round(m.head * 3.28084);
        var specTxt = 'Target ' + flow + 'm3/h (' + gpm + 'GPM) @ ' + head + 'm (' + ft + 'ft) | ' + m.engine;
        return '<div style="background:#fff;border:1px solid #e5e7eb;border-radius:10px;padding:14px 16px;display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap;">' +
          '<div><a href="' + prefix + m.path + '" style="font-size:16px;font-weight:700;color:#111;text-decoration:none;">' + m.sku + '</a> ' +
          '<span style="font-size:12px;color:#0070d5;background:#eff6ff;padding:2px 8px;border-radius:99px;font-weight:600;">' + m.port + ' · ' + m.flow + ' m&sup3;/h (' + mGpm + ' GPM) · ' + m.head + ' m (' + mFt + ' ft)</span>' +
          '<div style="font-size:12.5px;color:#525252;margin-top:4px;">' + m.engine + ' · ' + m.suction + ' · ' + m.wt + ' · 20FT: ' + m.c20 + '</div></div>' +
          '<div style="display:flex;gap:8px;align-items:center;"><a href="' + prefix + m.path + '" class="text-link" style="font-size:13px;">Specs ›</a>' +
          '<button type="button" class="pill-btn pill-dark add-quote" style="padding:7px 14px;font-size:12.5px;" data-id="' + m.sku + '" data-name="' + m.sku + ' Water Pump (' + m.port + ')" data-spec="' + specTxt + '">+ Quote</button></div></div>';
      }).join('');
    }
    ['wpDuty','wpFuel','wpFlow','wpHead'].forEach(function(id){
      var el = document.getElementById(id);
      if (el) el.addEventListener('input', updateWp);
      if (el) el.addEventListener('change', updateWp);
    });
    updateWp();
  })();
  </script>
"@
  $wpCalcLd = New-InnerSchema $L 'WebApplication' '/water-pump-sizing-calculator/' $wpCalcH1 $wpCalcDesc @(@{n=$L.nav.home;u='/'},@{n=$L.nav.pump;u='/products/water-pumps/'},@{n='Sizing Calculator';u='/water-pump-sizing-calculator/'}) '/assets/images/hero-pump-2560.jpg'
  Write-DistFile "$p/water-pump-sizing-calculator/index.html" (Render-Layout $L '/water-pump-sizing-calculator/' $wpCalcTitle $wpCalcDesc $wpCalcBody $wpCalcLd '' '/assets/images/hero-pump-2560.jpg')
  $totalFiles++
  if ($L.code -eq 'en') { Add-SitemapUrl '/water-pump-sizing-calculator/' }

  # 5C. 3 REGIONAL EXPORT MARKET LANDING PAGES (60Hz LATAM, 50Hz EUROPE/AFRICA, TRI-FUEL LPG/NG NORTH AMERICA)
  $marketPages = @(
    @{
      path = '/markets/60hz-generators-latin-america'
      title = if ($L.code -eq 'es') { 'Generadores 60Hz para Latinoamérica (Diésel y GLP) | FUJIHENG' } elseif ($L.code -eq 'pt') { 'Geradores 60Hz para América Latina (Diesel e GLP) | FUJIHENG' } else { '60Hz Diesel & Tri-Fuel Generators for Latin America | FUJIHENG' }
      h1    = if ($L.code -eq 'es') { 'Generadores 60 Hz para Latinoamérica: 110/220V, Diésel y Tri-Combustible GLP/GN' } elseif ($L.code -eq 'pt') { 'Geradores 60 Hz para América Latina: 110/220V, Diesel e Tri-Combustível' } else { '60Hz Diesel & Tri-Fuel Generators Built for Latin America' }
      desc  = if ($L.code -eq 'es') { 'Fábrica OEM de generadores 60 Hz (110/120V, 120/240V, 220/380V) para México, Colombia, Perú, Centroamérica y Caribe. Diésel silenciosos, GLP/GN y ajuste de altitud.' } elseif ($L.code -eq 'pt') { 'Fábrica OEM de geradores 60 Hz (110/120V, 120/240V, 220/380V) para América Latina: diesel silenciosos, tri-combustível GLP/GN e contêineres mistos FOB.' } else { 'Direct Chinese factory exporting 60Hz generators (110/120V, 120/240V, 220/380V) to Mexico, Colombia, Peru & Caribbean: silent diesel, LPG/NG tri-fuel & altitude kits.' }
      body  = @"
    <h2>Factory-Built 60 Hz Export Specifications for Latin America</h2>
    <p>Latin American markets (Mexico, Colombia, Peru, Ecuador, Central America, Dominican Republic, and Venezuela) run on <strong>60 Hz grids (110/120V, 127/220V, 120/240V single-phase, and 220/380V or 220/440V three-phase)</strong>, often combined with high-altitude cities above 2,200 m. FUJIHENG configures 60 Hz windings, NEMA/regional sockets, Spanish manuals, and altitude-corrected carburetor jetting directly at our Yancheng factory.</p>
    <ul>
      <li><strong>Silent 60 Hz Diesel Canopies (4.6–18 kW, 72 dB)</strong>: <a href="$p/products/generators/fsh6500ds/" class="text-link">FSH6500DS</a>, <a href="$p/products/generators/fsh8500ds/" class="text-link">FSH8500DS</a>, <a href="$p/products/generators/fsh11000ds/" class="text-link">FSH11000DS</a>, and V-Twin <a href="$p/products/generators/fsh12000s/" class="text-link">FSH12000S</a>–<a href="$p/products/generators/fsh20000s/" class="text-link">FSH20000S</a>.</li>
      <li><strong>Tri-Fuel (Gasoline / LPG / NG) Inverter &amp; AVR Sets</strong>: <a href="$p/products/generators/fsh3000i/" class="text-link">FSH3000i</a>, <a href="$p/products/generators/fsh5500ie/" class="text-link">FSH5500iE</a>, <a href="$p/products/generators/fsh6500/" class="text-link">FSH6500</a>, and <a href="$p/products/generators/fsh10000/" class="text-link">FSH10000</a>.</li>
      <li><strong>High-Altitude &amp; Sizing Tools</strong>: Check our <a href="$p/guides/high-altitude-generator-engine-sizing/" class="text-link">High-Altitude Derating Guide</a> or run the <a href="$p/generator-sizing-calculator/" class="text-link">60 Hz Sizing Calculator</a>.</li>
    </ul>
"@
    },
    @{
      path = '/markets/50hz-generators-europe-africa'
      title = if ($L.code -eq 'es') { 'Generadores 50Hz para Europa y África (230/400V) | FUJIHENG' } elseif ($L.code -eq 'pt') { 'Geradores 50Hz para Europa e África (230/400V) | FUJIHENG' } else { '50Hz Silent & Open Diesel Generators for Europe & Africa | FUJIHENG' }
      h1    = if ($L.code -eq 'es') { 'Generadores Diésel 50 Hz (230V / 400V) para Europa y África' } elseif ($L.code -eq 'pt') { 'Geradores Diesel 50 Hz (230V / 400V) para Europa e África' } else { '50Hz Silent & Open-Frame Diesel Generators for Europe & Africa' }
      desc  = if ($L.code -eq 'es') { 'Exportador OEM de generadores 50 Hz (230V monofásico y 230/400V trifásico): cabinados silenciosos 72 dB (4.6–18 kW), abiertos, motosoldas y 20–1,000 kW.' } elseif ($L.code -eq 'pt') { 'Exportador OEM de geradores 50 Hz (230V monofásico e 230/400V trifásico): silenciosos 72 dB (4.6–18 kW), abertos, motosoldas e industriais 20–1.000 kW.' } else { 'ISO 9001 & CE direct factory exporting 50Hz generators (230V 1-Ph & 230/400V 3-Ph) to Europe & Africa: 72 dB silent diesel (4.6–18 kW), open diesel & 20–1,000 kW.' }
      body  = @"
    <h2>Factory-Built 50 Hz Export Specifications (230V &amp; 230/400V)</h2>
    <p>European, African, and Middle Eastern importers require reliable <strong>50 Hz (3,000 RPM / 1,500 RPM)</strong> alternators wired for <strong>230V single-phase</strong> and <strong>230/400V three-phase</strong> with CE documentation, Schuko/CEE industrial sockets, and 100% load-bank test logs.</p>
    <ul>
      <li><strong>72 dB Silent Diesel Lineup (66–72 Units / 20GP)</strong>: <a href="$p/products/generators/fsh6500ds/" class="text-link">FSH6500DS</a> (4.6 kW), <a href="$p/products/generators/fsh8500ds/" class="text-link">FSH8500DS</a> (6.0 kW), <a href="$p/products/generators/fsh11000ds/" class="text-link">FSH11000DS</a> (9.0 kW), and V-Twin <a href="$p/products/generators/fsh12000s/" class="text-link">FSH12000S</a>–<a href="$p/products/generators/fsh20000s/" class="text-link">FSH20000S</a> (10–17 kW).</li>
      <li><strong>Open-Frame Diesel &amp; Welder Sets (96–132 Units / 20GP)</strong>: <a href="$p/products/generators/fsh2000d-e/" class="text-link">FSH2000D/E</a>–<a href="$p/products/generators/fsh10000d-e/" class="text-link">FSH10000D/E</a> and <a href="$p/products/generators/fsh6500dew/" class="text-link">FSH6500D(E)W</a> / <a href="$p/products/generators/fsh7500dew/" class="text-link">FSH7500D(E)W</a>.</li>
      <li><strong>Prime &amp; Commercial 50 Hz Power (20–1,000 kW)</strong>: Browse <a href="$p/high-power-generators/" class="text-link">Water-Cooled Industrial Gensets</a> or compare <a href="$p/guides/silent-vs-open-frame-diesel-generators/" class="text-link">Silent vs. Open-Frame 20GP Loading</a>.</li>
    </ul>
"@
    },
    @{
      path = '/markets/tri-fuel-lpg-ng-generators-north-america'
      title = if ($L.code -eq 'es') { 'Generadores Tri-Combustible GLP/NG 60Hz (120/240V) | FUJIHENG' } elseif ($L.code -eq 'pt') { 'Geradores Tri-Combustível GLP/NG 60Hz (120/240V) | FUJIHENG' } else { 'Tri-Fuel (Gasoline / LPG / NG) Generators 60Hz | FUJIHENG' }
      h1    = if ($L.code -eq 'es') { 'Generadores Tri-Combustible (Gasolina / GLP / Gas Natural) 60 Hz 120/240V' } elseif ($L.code -eq 'pt') { 'Geradores Tri-Combustível (Gasolina / GLP / Gás Natural) 60 Hz 120/240V' } else { 'Tri-Fuel (Gasoline / LPG / Natural Gas) Generators for 60Hz Markets' }
      desc  = if ($L.code -eq 'es') { 'Fábrica OEM de generadores tri-combustible (Gasolina, GLP/Propano y Gas Natural NG) inverter 1.2–9.5 kVA y AVR 0.8–20 kVA en 60 Hz 120/240V.' } elseif ($L.code -eq 'pt') { 'Fábrica OEM de geradores tri-combustível (Gasolina, GLP/Propano e Gás Natural NG) inverter 1.2–9.5 kVA e AVR 0.8–20 kVA em 60 Hz 120/240V.' } else { 'Direct OEM manufacturer of 60Hz 120/240V Tri-Fuel (Gasoline, LPG Propane & Natural Gas NG) quiet inverter (1.2–9.5 kVA) and AVR open-frame generators (0.8–20 kVA).' }
      body  = @"
    <h2>Clean Multi-Fuel Backup Power for 60 Hz Residential &amp; Distributor Brands</h2>
    <p>North American and Caribbean backup-power buyers increasingly demand <strong>Tri-Fuel capability (Gasoline + LPG Propane + Piped Natural Gas NG)</strong> on <strong>60 Hz 120V / 120–240V</strong> portable inverters and AVR sets. FUJIHENG supplies private-label OEM Tri-Fuel units with factory-calibrated gas regulators, pure sine-wave inverter modules (58–66 dB), and EPA market options.</p>
    <ul>
      <li><strong>Quiet Tri-Fuel Inverter Lineup (58–66 dB)</strong>: <a href="$p/products/generators/fsh1500i/" class="text-link">FSH1500i</a>, <a href="$p/products/generators/fsh2000i/" class="text-link">FSH2000i</a>, <a href="$p/products/generators/fsh3000i/" class="text-link">FSH3000i</a>, <a href="$p/products/generators/fsh5500ie/" class="text-link">FSH5500iE</a>, and <a href="$p/products/generators/fsh9000ie/" class="text-link">FSH9000iE</a>.</li>
      <li><strong>Tri-Fuel AVR Open-Frame Sets (2.5–20 kVA)</strong>: <a href="$p/products/generators/fsh3500/" class="text-link">FSH3500</a>, <a href="$p/products/generators/fsh6500/" class="text-link">FSH6500</a>, <a href="$p/products/generators/fsh8500/" class="text-link">FSH8500</a>, <a href="$p/products/generators/fsh10000/" class="text-link">FSH10000</a>, and V-Twin <a href="$p/products/generators/fsh12000/" class="text-link">FSH12000</a>–<a href="$p/products/generators/fsh20000/" class="text-link">FSH20000</a>.</li>
      <li><strong>Fuel Comparison &amp; Sizing</strong>: Read our <a href="$p/guides/lpg-vs-natural-gas-vs-gasoline-generators/" class="text-link">LPG vs. NG vs. Gasoline Guide</a> or run the <a href="$p/generator-sizing-calculator/" class="text-link">50/60 Hz Sizing Calculator</a>.</li>
    </ul>
"@
    }
  )
  foreach ($mp in $marketPages) {
    $mpBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / <a href="$p/products/generators/">$($L.nav.gen)</a> / $(HtmlEsc $mp.h1)</div>
    <h1>$(HtmlEsc $mp.h1)</h1>
    <p>$(HtmlEsc $mp.desc)</p>
    <div class="hero-actions" style="margin-top:20px;">
      <a href="$p/products/generators/" class="pill-btn pill-dark">Browse All 31 Generators</a>
      <a href="$p/generator-sizing-calculator/" class="pill-btn pill-outline-dark">Open Sizing Calculator</a>
      <button class="pill-btn pill-outline-dark add-quote" data-id="MARKET-RFQ" data-name="$(HtmlEsc $mp.h1)" data-spec="Regional Voltage, Hz &amp; 20GP Quote">Request Regional FOB Quote</button>
    </div>
  </section>
  <article class="article-wrap">
    $($mp.body)
    <div class="dl-bar" style="margin-top:32px;">
      <div>
        <strong style="font-size:16px;display:block;margin-bottom:4px;">Need Regional Voltage, Socket &amp; Mixed 20GP Pricing?</strong>
        <span style="font-size:13px;color:#525252;">Yancheng Fujiheng export engineers reply within 24 hours with datasheets &amp; FOB quotes.</span>
      </div>
      <button class="pill-btn pill-dark add-quote" data-id="MARKET-PACK" data-name="$(HtmlEsc $mp.h1) Quote Pack" data-spec="PDF Datasheets + 20GP Loading + FOB Pricing">Request Quote Pack</button>
    </div>
  </article>
"@
    $mpLd = New-InnerSchema $L 'CollectionPage' $mp.path $mp.h1 $mp.desc @(@{n=$L.nav.home;u='/'},@{n=$L.nav.gen;u='/products/generators/'},@{n=$mp.h1;u=$mp.path}) '/assets/images/hero-generator-2560.jpg'
    Write-DistFile "$p$($mp.path)/index.html" (Render-Layout $L $mp.path $mp.title $mp.desc $mpBody $mpLd '' '/assets/images/hero-generator-2560.jpg')
    $totalFiles++
    if ($L.code -eq 'en') { Add-SitemapUrl $mp.path }
  }

  # 6. 4 APPLICATIONS + CORE TRUST PAGES (about, certifications, high-power-generators)
  foreach ($a in $apps) {
    $appOgImg = if ($a.path -match 'irrigation') { '/assets/images/ind-irrigation.jpg' } elseif ($a.path -match 'road|concrete') { '/assets/images/ind-construction.jpg' } elseif ($a.path -match 'farm') { '/assets/images/hero-tiller-2560.jpg' } else { '/assets/images/ind-standby.jpg' }
    $appExtraHtml = if ($a.path -match 'irrigation') {
      @"
    <h2>Operating Requirements for Agricultural Irrigation &amp; Rural Firefighting</h2>
    <p>Field irrigation, hillside orchard spraying, and emergency rural firefighting demand continuous-duty pumping under silty water conditions, long hose friction losses, and remote locations without reliable grid electricity. Selecting the correct pump volute material (die-cast aluminum for high-volume flat-field transfer vs. heavy cast-iron high-pressure volutes for 65m to 105m vertical lift heads) prevents cavitation, mechanical seal burnout, and premature impeller wear.</p>
    <h2>Recommended FUJIHENG Water Pump &amp; Engine Configurations</h2>
    <p>Our Yancheng factory supplies complete engine-driven water pump sets paired with Honda GX-class gasoline engines (<a href="$p/products/engines/fsh160/" class="text-link">FSH160</a> / <a href="$p/products/engines/fsh200/" class="text-link">FSH200</a>) and Yanmar 186FA-class air-cooled diesel engines (<a href="$p/products/engines/fsh186fa/" class="text-link">FSH186FA</a>):</p>
    <ul>
      <li><strong>2-Inch to 4-Inch Self-Priming Aluminum Transfer Pumps</strong>: <a href="$p/products/water-pumps/fshwp30/" class="text-link">FSHWP30</a>, <a href="$p/products/water-pumps/fshwp40/" class="text-link">FSHWP40</a>, and diesel <a href="$p/products/water-pumps/fshwp40d/" class="text-link">FSHWP40D</a> deliver 30 to 96 m³/h flow with 28-32 m head for farmland drainage, flood relief, and tank transfer.</li>
      <li><strong>High-Pressure Cast-Iron Diesel Pumps (Up to 105m Head / 1.2 MPa)</strong>: <a href="$p/products/water-pumps/wp20i/" class="text-link">WP20I</a>, <a href="$p/products/water-pumps/wp30i/" class="text-link">WP30I</a>, and <a href="$p/products/water-pumps/wp40i-2/" class="text-link">WP40I-2</a> feature 12V electric start, heavy tubular roll cages, and Camlock/Storz couplings for forest firefighting and mountain drip-irrigation mains.</li>
      <li><strong>6-Inch High-Volume Diesel Dewatering</strong>: <a href="$p/products/water-pumps/fshwp60d/" class="text-link">FSHWP60D</a> engineered for municipal drainage and large agricultural canals.</li>
    </ul>
    <h2>Export Packaging, Mixed Containers &amp; 5-Year Spare Parts</h2>
    <p>All pumps are hydro-tested before crating and shipped with spare mechanical seals, strainers, hose clamps, and trilingual EN/ES/PT manuals. Distributors can consolidate water pumps alongside engines and generators in mixed 20GP or 40HQ containers FOB Shanghai or Ningbo with a 15-25 day standard lead time. See our full <a href="$p/products/water-pumps/" class="text-link">12 Water Pump Models</a> or review our <a href="$p/news/high-pressure-diesel-firefighting-irrigation-pump-105m-head-guide/" class="text-link">105m High-Pressure Pump Selection Guide</a>.</p>
"@
    } elseif ($a.path -match 'road|concrete') {
      @"
    <h2>Jobsite Durability Requirements for Road Compaction &amp; Concrete Finishing</h2>
    <p>Municipal road maintenance, utility trench backfilling, paving preparation, and commercial slab finishing subject light construction machinery to extreme high-frequency shock, silica dust, and continuous multi-shift rental abuse. Rental fleets and contractors across Latin America, North America, and Europe prioritize vibration-isolated guide handles, sealed oil-bath eccentric exciters, dual-element cyclone air filtration, and rapid spare-parts availability.</p>
    <h2>Recommended FUJIHENG Construction Equipment Lineup</h2>
    <p>Built on standardized Honda GX160/GX390 and Robin EY20-class power plants, our <a href="$p/products/construction-machinery/" class="text-link">12 Construction Machinery Models</a> minimize fleet maintenance complexity:</p>
    <ul>
      <li><strong>Heavy-Duty Tamping Rammers</strong>: <a href="$p/products/construction-machinery/rm80/" class="text-link">RM80</a> delivers 1,000 kg impact force at 650-700 blows/min with reinforced German-style polyurethane bellows for cohesive clay and trench compaction.</li>
      <li><strong>Forward &amp; Reversible Vibratory Plate Compactors</strong>: <a href="$p/products/construction-machinery/fshc-60/" class="text-link">FSHC-60</a>, <a href="$p/products/construction-machinery/fshc-90/" class="text-link">FSHC-90</a>, <a href="$p/products/construction-machinery/fshc-90t/" class="text-link">FSHC-90T</a>, <a href="$p/products/construction-machinery/fshc-100/" class="text-link">FSHC-100</a>, <a href="$p/products/construction-machinery/fshc-160/" class="text-link">FSHC-160</a>, and <a href="$p/products/construction-machinery/fshc-330/" class="text-link">FSHC-330</a> cover 60 kg asphalt patching up to 330 kg heavy hydraulic reversible base-course compaction.</li>
      <li><strong>Concrete Cutters &amp; Power Trowels</strong>: <a href="$p/products/construction-machinery/fshct400/" class="text-link">FSHCT400</a> / <a href="$p/products/construction-machinery/fshct500/" class="text-link">FSHCT500</a> walk-behind saws and <a href="$p/products/construction-machinery/fshs100/" class="text-link">FSHS100</a> power trowels powered by <a href="$p/products/engines/fsh390/" class="text-link">FSH390</a> 13 HP engines.</li>
    </ul>
    <h2>OEM Fleet Branding &amp; Mixed Container Consolidation</h2>
    <p>We support custom rental-fleet powder-coat colors (safety yellow, orange, blue), laser-etched serial plates, and 2% wear-part kits (V-belts, shock mounts, clutch shoes, bellows) packed inside mixed 20GP/40HQ shipments. Explore our <a href="$p/customization/" class="text-link">OEM Customization Program</a> and <a href="$p/certifications/" class="text-link">ISO 9001 &amp; SGS Quality Testing</a>.</p>
"@
    } elseif ($a.path -match 'farm') {
      @"
    <h2>Compact Mechanization for Orchards, Greenhouses &amp; Terraced Farmland</h2>
    <p>While 200+ HP tractors dominate open-plain estates, millions of hectares of orchards, vineyards, vegetable greenhouses, tea plantations, and sloped mountain farms rely on agile, high-torque rotary power tillers and compact diesel engines. Key engineering requirements include full gear-driven cast-iron transmission boxes (eliminating belt slippage in wet clay), oil-bath air cleaners for dusty soil, adjustable 100-135 cm rotary blade assemblies, and multi-implement compatibility (furrow plows, ridgers, paddy wheels).</p>
    <h2>Recommended FUJIHENG Agricultural Tillers &amp; Diesel Engines</h2>
    <p>Our <a href="$p/products/agricultural-machinery/" class="text-link">8 Agricultural Power Tiller Models</a> combine low fuel consumption with rugged gearbox longevity:</p>
    <ul>
      <li><strong>Direct-Injection Diesel Power Tillers (100-135 cm Width)</strong>: <a href="$p/products/agricultural-machinery/wg4-0-100fc-zc/" class="text-link">WG4.0-100FC-ZC</a>, <a href="$p/products/agricultural-machinery/wg4-5-105fc-zc/" class="text-link">WG4.5-105FC-ZC</a>, <a href="$p/products/agricultural-machinery/wg6-5-135fc-zc/" class="text-link">WG6.5-135FC-ZC</a>, and flagship <a href="$p/products/agricultural-machinery/wg7-5-135fc-zc/" class="text-link">WG7.5-135FC-ZC</a> powered by FSH173F-FSH192F diesel engines with 32-40 rotary blades and electric start options.</li>
      <li><strong>Gasoline OHV Rotary Cultivators</strong>: <a href="$p/products/agricultural-machinery/wg4-0-95fq-d/" class="text-link">WG4.0-95FQ-D</a>, <a href="$p/products/agricultural-machinery/wg4-0-100fq-zc/" class="text-link">WG4.0-100FQ-ZC</a>, <a href="$p/products/agricultural-machinery/wg4-5-105fq-zc/" class="text-link">WG4.5-105FQ-ZC</a>, and <a href="$p/products/agricultural-machinery/wg6-5-135fq-zc/" class="text-link">WG6.5-135FQ-ZC</a> for lightweight orchard and nursery tillage.</li>
      <li><strong>High-Pressure Orchard Sprayers &amp; Washers</strong>: Pair with our <a href="$p/products/garden-machinery/" class="text-link">Garden &amp; Power Sprayer Series</a> for complete agricultural dealer portfolios.</li>
    </ul>
    <h2>Container Loading &amp; Regional Dealer Support</h2>
    <p>Knocked-down steel-framed export cartons optimize 40HQ loading (up to 144 units of WG6.5-135FC-ZC per 40HQ) with EN/ES/PT assembly manuals and 5-year gearbox, clutch, and tine spare-parts continuity. Read our <a href="$p/news/xinjiang-beidou-large-tractors-precision-farming-2026/" class="text-link">Smart Agriculture Mechanization Report</a>.</p>
"@
    } else {
      @"
    <h2>60Hz Americas vs. 50Hz Europe Standby Power Engineering</h2>
    <p>Commercial facilities, telecom towers, hospitals, cold-chain warehouses, farms, and residential backup buyers require uninterrupted power configured accurately for local grid standards before factory dispatch. Latin American and North American buyers (Mexico, Colombia, Peru, Ecuador, Brazil, USA, Canada) specify 60Hz (110/220V, 120/240V, or 127/220V) with NEMA/twist-lock panels, while European, UK, and Chilean/Argentine grids require 50Hz (230/400V) with Schuko/CEE sockets and CE compliance.</p>
    <h2>Recommended FUJIHENG Generator &amp; Welder Portfolios</h2>
    <p>Spanning 1.2 kW portable inverters up to 1,000 kW industrial containerized gensets, our <a href="$p/products/generators/" class="text-link">31 Generator &amp; Welder Models</a> cover every commercial tier:</p>
    <ul>
      <li><strong>Pure Sine Wave Tri-Fuel Inverter Generators</strong>: <a href="$p/products/generators/fsh3000i/" class="text-link">FSH3000i</a>, <a href="$p/products/generators/fsh5500ie/" class="text-link">FSH5500iE</a>, and <a href="$p/products/generators/fsh9000ie/" class="text-link">FSH9000iE</a> run on Gasoline, LPG, or Natural Gas with low-THD output safe for servers, medical equipment, and inverter air conditioners.</li>
      <li><strong>68-72 dB(A) Silent Diesel Generators (ATS Ready)</strong>: <a href="$p/products/generators/fsh6500ds/" class="text-link">FSH6500DS</a>, <a href="$p/products/generators/fsh7500ds/" class="text-link">FSH7500DS</a>, <a href="$p/products/generators/fsh8500ds/" class="text-link">FSH8500DS</a>, and <a href="$p/products/generators/fsh11000ds/" class="text-link">FSH11000DS</a> feature 100% pure copper AVR alternators, digital controllers, and acoustic powder-coated canopies (up to 72 units per 40HQ).</li>
      <li><strong>Diesel Welder-Generators &amp; High-Power 20-1,000 kW Sets</strong>: <a href="$p/products/generators/fsh6500dew/" class="text-link">FSH6500DW</a> / <a href="$p/products/generators/fsh7500dew/" class="text-link">FSH7500DW</a> (180-200A field welding) and our <a href="$p/high-power-generators/" class="text-link">20-1,000 kW Water-Cooled Industrial Gensets</a>.</li>
    </ul>
    <h2>100% PLC Dynamic Load-Bank Verification</h2>
    <p>Every generator set completes 0% to 110% overload testing at our Yancheng factory prior to export crating, backed by ISO 9001, CE, SGS verification and a 5-year spare-parts guarantee. Review our <a href="$p/news/silent-diesel-generator-60hz-latin-america-50hz-europe-checklist/" class="text-link">60Hz/50Hz Generator Export Checklist</a> or <a href="$p/guides/" class="text-link">Engineering Buying Guides</a>.</p>
"@
    }
    $aBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / $($L.nav.apps)</div>
    <h1>$(HtmlEsc (Localize-Text $a.h1 $L.code))</h1>
    <p>$(HtmlEsc (Localize-Text $a.description $L.code))</p>
  </section>
  <article class="article-wrap">
    <div style="border-radius:12px;overflow:hidden;margin-bottom:28px;box-shadow:0 12px 32px rgba(0,0,0,0.06);">
      <img src="$appOgImg" alt="$(HtmlEsc $a.h1)" style="width:100%;max-height:420px;object-fit:cover;display:block;">
    </div>
    $appExtraHtml
    <div style="display:flex;gap:14px;flex-wrap:wrap;margin-top:28px;">
      <a href="$p/products/" class="pill-btn pill-dark">$($L.ui.allProducts) ($($products.Count))</a>
      <button class="pill-btn pill-fsh add-quote" data-id="APP-RFQ" data-name="Application Solution: $(HtmlEsc $a.h1)" data-spec="60Hz / 50Hz Configuration">$($L.hero.quote)</button>
      <a href="/assets/Fujiheng-2026-Catalog.pdf" download="Fujiheng-2026-Catalog.pdf" class="pill-btn pill-outline-dark">2026 PDF Catalog ↓</a>
    </div>
  </article>
"@
    $aLd = New-InnerSchema $L 'WebPage' $a.path $a.h1 $a.description @(@{n=$L.nav.home;u='/'},@{n=$L.nav.apps;u='/#industries'},@{n=$a.h1;u=$a.path}) $appOgImg
    Write-DistFile "$p$($a.path)/index.html" (Render-Layout $L $a.path $a.title $a.description $aBody $aLd '' $appOgImg)
    $totalFiles++
    if ($L.code -eq 'en') { Add-SitemapUrl $a.path }
  }

  # 6B. RICH COMPANY & QUALITY PAGES (/about, /certifications, /high-power-generators)
  $abH1  = if ($L.code -eq 'es') { 'Sobre Yancheng Fujiheng Power Machinery' } elseif ($L.code -eq 'pt') { 'Sobre a Yancheng Fujiheng Power Machinery' } else { 'Yancheng Fujiheng Power Machinery Co., Ltd.' }
  $abSub = if ($L.code -eq 'es') { 'Fabricante chino certificado ISO 9001 y SGS desde 2011. Motores, generadores, motobombas y maquinaria de exportación.' } elseif ($L.code -eq 'pt') { 'Fabricante chinês certificado ISO 9001 e SGS desde 2011. Motores, geradores, motobombas e máquinas de exportação.' } else { 'ISO 9001 & SGS verified OEM power machinery manufacturer in Yancheng, China since 2011 — engineered for global distributors and equipment builders.' }
  $aboutBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / $($L.nav.aboutCo)</div>
    <h1>$abH1</h1>
    <p>$abSub</p>
  </section>
  <section class="pdp-section" style="padding-top:32px;">
    <div style="border-radius:14px;overflow:hidden;margin-bottom:44px;box-shadow:0 16px 40px rgba(0,0,0,0.06);">
      <img src="/assets/images/factory-exterior.jpg" alt="Yancheng Fujiheng Power Machinery Factory Building in Yancheng, Jiangsu, China" style="width:100%;max-height:460px;object-fit:cover;display:block;">
    </div>
    <div class="logistics-grid" style="margin-bottom:48px;">
      <div class="log-box"><small>Established</small><strong>2011 · Yancheng</strong></div>
      <div class="log-box"><small>Export Lineup</small><strong>$($products.Count) Core Models</strong></div>
      <div class="log-box"><small>Grid Coverage</small><strong>60Hz Americas · 50Hz EU</strong></div>
      <div class="log-box"><small>After-Sales</small><strong>5-Year Spare Parts</strong></div>
    </div>
    <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:40px;margin-bottom:48px;line-height:1.8;color:#404040;font-size:15px;">
      <div>
        <h2 style="font-size:24px;color:#111;margin-bottom:14px;">Who We Are — EXPERT AT POWER</h2>
        <p style="margin-bottom:14px;">Founded in 2011 in $($cfg.address.street), $($cfg.address.city), $($cfg.address.region) Province, <strong>Yancheng Fujiheng Power Machinery Co., Ltd. (FUJIHENG / FSH)</strong> specializes in the engineering, assembly, and global export of small-to-industrial power machinery.</p>
        <p>Located near Shanghai and Ningbo deep-water seaports, our factory supplies regional importers, rental fleets, agricultural dealers, and OEM equipment builders across Latin America, North America, Europe, Southeast Asia, and Africa.</p>
      </div>
      <div>
        <h2 style="font-size:24px;color:#111;margin-bottom:14px;">Six Integrated Manufacturing Lines</h2>
        <table class="spec-sheet">
          <tbody>
            <tr><th>Engines</th><td>5.0–36 HP Honda GX, Robin EY20, Yanmar 173F–1105F &amp; V-Twin / ZH water-cooled diesel</td></tr>
            <tr><th>Generators</th><td>1.2–1,000 kW tri-fuel inverter, open-frame AVR, silent diesel &amp; welder-generators</td></tr>
            <tr><th>Water Pumps</th><td>2&quot;–6&quot; gasoline, diesel &amp; cast-iron high-pressure irrigation pumps (up to 105 m head)</td></tr>
            <tr><th>Equipment</th><td>Construction rammers &amp; compactors, gear-driven tillers, 3,600 PSI pressure washers</td></tr>
          </tbody>
        </table>
      </div>
    </div>
    <h2 style="font-size:24px;color:#111;margin-bottom:18px;">Factory Partnership Workflow</h2>
    <div class="logistics-grid" style="margin-bottom:44px;">
      <div class="log-box"><small>01 · Engineering</small><strong>CAD &amp; Shaft Match</strong></div>
      <div class="log-box"><small>02 · Configuration</small><strong>60Hz/50Hz &amp; OEM Color</strong></div>
      <div class="log-box"><small>03 · Verification</small><strong>100% Load-Bank QC</strong></div>
      <div class="log-box"><small>04 · Dispatch</small><strong>15–25 Days FOB</strong></div>
    </div>
    <div class="dl-bar">
      <div>
        <strong style="font-size:16px;display:block;margin-bottom:4px;">Visit Our Yancheng Factory or Request a Corporate Profile PDF</strong>
        <span style="font-size:13px;color:#525252;">$($cfg.address.street), $($cfg.address.city), $($cfg.address.region), China · $($cfg.email)</span>
      </div>
      <div style="display:flex;gap:12px;flex-wrap:wrap;">
        <a href="$p/products/" class="pill-btn pill-dark">Browse $($products.Count) Models</a>
        <a href="$p/contact" class="pill-btn pill-outline-dark">$($L.nav.contact)</a>
      </div>
    </div>
  </section>
"@
  $aboutLd = New-InnerSchema $L 'AboutPage' '/about' $abH1 $abSub @(@{n=$L.nav.home;u='/'},@{n=$L.nav.aboutCo;u='/about'}) '/assets/images/factory-exterior.jpg'
  Write-DistFile "$p/about/index.html" (Render-Layout $L '/about' 'About Yancheng Fujiheng Power Machinery (FSH) | Est. 2011' 'ISO 9001 & SGS verified Chinese manufacturer (est. 2011) of gasoline & diesel engines, 60Hz/50Hz generators, water pumps, construction and agricultural machinery.' $aboutBody $aboutLd 'Yancheng Fujiheng Power Machinery, FSH power machinery factory China, OEM engine generator manufacturer Yancheng, ISO 9001 SGS verified factory' '/assets/images/factory-exterior.jpg')
  $totalFiles++
  if ($L.code -eq 'en') { Add-SitemapUrl '/about' }

  $certH1  = if ($L.code -eq 'es') { 'Fabricación, Control de Calidad y Certificaciones' } elseif ($L.code -eq 'pt') { 'Fabricação, Controle de Qualidade e Certificações' } else { 'Manufacturing, Quality Control & Certifications' }
  $certSub = if ($L.code -eq 'es') { 'Gestión ISO 9001, fábrica auditada por SGS, cumplimiento CE y pruebas dinámicas al 100% antes del embarque.' } elseif ($L.code -eq 'pt') { 'Gestão ISO 9001, fábrica auditada pela SGS, conformidade CE e testes dinâmicos de carga 100% antes do embarque.' } else { 'Every Fujiheng engine and generator set undergoes 5-stage factory inspection and 100% dynamic load-bank testing before export packaging.' }
  $certBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / $($L.nav.mfg)</div>
    <h1>$certH1</h1>
    <p>$certSub</p>
  </section>
  <section class="pdp-section" style="padding-top:32px;">
    <div style="border-radius:14px;overflow:hidden;margin-bottom:44px;box-shadow:0 16px 40px rgba(0,0,0,0.06);">
      <img src="/assets/images/mfg-line.jpg" alt="Fujiheng Automated Engine Assembly Line and Digital Workstation Control" style="width:100%;max-height:480px;object-fit:cover;display:block;">
    </div>
    <div class="logistics-grid" style="margin-bottom:52px;">
      <div class="log-box"><small>Quality System</small><strong>ISO 9001 Certified</strong></div>
      <div class="log-box"><small>Factory Audit</small><strong>SGS Verified</strong></div>
      <div class="log-box"><small>Market Compliance</small><strong>CE · EPA · Euro V</strong></div>
      <div class="log-box"><small>Pre-Shipment Test</small><strong>100% Load-Bank QC</strong></div>
    </div>
    <h2 style="font-size:24px;color:#111;margin-bottom:20px;">Automated Production &amp; Testing Facility</h2>
    <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(310px,1fr));gap:20px;margin-bottom:56px;">
      <figure class="log-box" style="padding:0;overflow:hidden;text-align:left;">
        <img src="/assets/images/mfg-robot.jpg" alt="Kawasaki 6-Axis Industrial Robot Automated Engine Assembly" style="width:100%;height:230px;object-fit:cover;display:block;">
        <figcaption style="padding:18px 20px;">
          <small style="display:block;color:#0070d5;font-weight:600;margin-bottom:4px;">01 · ROBOTIC AUTOMATION</small>
          <strong style="display:block;font-size:16px;color:#111;margin-bottom:4px;">Kawasaki 6-Axis Robotic Assembly</strong>
          <span style="font-size:13px;color:#595959;line-height:1.5;">Automated precision fastening and sealant application eliminating manual assembly variance.</span>
        </figcaption>
      </figure>
      <figure class="log-box" style="padding:0;overflow:hidden;text-align:left;">
        <img src="/assets/images/mfg-torque.jpg" alt="Multi-Spindle Servo Torque Tightening Station" style="width:100%;height:230px;object-fit:cover;display:block;">
        <figcaption style="padding:18px 20px;">
          <small style="display:block;color:#0070d5;font-weight:600;margin-bottom:4px;">02 · TORQUE PRECISION</small>
          <strong style="display:block;font-size:16px;color:#111;margin-bottom:4px;">Multi-Spindle Servo Torque Station</strong>
          <span style="font-size:13px;color:#595959;line-height:1.5;">Synchronized digital torque control on every cylinder head and crankcase block for leak-free durability.</span>
        </figcaption>
      </figure>
      <figure class="log-box" style="padding:0;overflow:hidden;text-align:left;">
        <img src="/assets/images/mfg-leaktest.jpg" alt="Automated Pneumatic Airtightness and Leak-Testing Rig" style="width:100%;height:230px;object-fit:cover;display:block;">
        <figcaption style="padding:18px 20px;">
          <small style="display:block;color:#0070d5;font-weight:600;margin-bottom:4px;">03 · AIRTIGHTNESS TEST</small>
          <strong style="display:block;font-size:16px;color:#111;margin-bottom:4px;">Automated Pneumatic Leak-Test Rig</strong>
          <span style="font-size:13px;color:#595959;line-height:1.5;">Multi-axis pneumatic sealing probes pressure-test 100% of crankcases to eliminate oil and compression leaks.</span>
        </figcaption>
      </figure>
      <figure class="log-box" style="padding:0;overflow:hidden;text-align:left;">
        <img src="/assets/images/mfg-assembly.jpg" alt="In-Line Digital Workstation Inspection OP 24" style="width:100%;height:230px;object-fit:cover;display:block;">
        <figcaption style="padding:18px 20px;">
          <small style="display:block;color:#0070d5;font-weight:600;margin-bottom:4px;">04 · IN-LINE QUALITY CONTROL</small>
          <strong style="display:block;font-size:16px;color:#111;margin-bottom:4px;">Station-by-Station Digital Traceability</strong>
          <span style="font-size:13px;color:#595959;line-height:1.5;">Each engine block is tracked across dedicated OP inspection stations with real-time digital verification.</span>
        </figcaption>
      </figure>
      <figure class="log-box" style="padding:0;overflow:hidden;text-align:left;">
        <img src="/assets/images/mfg-dyno.jpg" alt="Acoustic Computerized Engine Dynamometer Testing Lab" style="width:100%;height:230px;object-fit:cover;display:block;">
        <figcaption style="padding:18px 20px;">
          <small style="display:block;color:#0070d5;font-weight:600;margin-bottom:4px;">05 · 100% BENCH TESTING</small>
          <strong style="display:block;font-size:16px;color:#111;margin-bottom:4px;">Computerized PLC Dynamometer Lab</strong>
          <span style="font-size:13px;color:#595959;line-height:1.5;">Soundproof automated test bays verify ignition, RPM stability, output power, and emissions before packing.</span>
        </figcaption>
      </figure>
      <figure class="log-box" style="padding:0;overflow:hidden;text-align:left;">
        <img src="/assets/images/mfg-workshop.jpg" alt="Fujiheng 5S Lean Assembly Workshop Line B-2" style="width:100%;height:230px;object-fit:cover;display:block;">
        <figcaption style="padding:18px 20px;">
          <small style="display:block;color:#0070d5;font-weight:600;margin-bottom:4px;">06 · 5S LEAN WORKSHOP</small>
          <strong style="display:block;font-size:16px;color:#111;margin-bottom:4px;">High-Capacity Parallel Assembly Lines</strong>
          <span style="font-size:13px;color:#595959;line-height:1.5;">Clean 5S epoxy-floor workshop engineered for rapid 15–25 day FOB container turnaround at scale.</span>
        </figcaption>
      </figure>
    </div>
    <h2 style="font-size:24px;color:#111;margin-bottom:18px;">5-Stage Factory Inspection Protocol</h2>
    <table class="spec-sheet" style="margin-bottom:44px;">
      <tbody>
        <tr><th>Stage 1 · Incoming IQC</th><td>Micrometer &amp; hardness inspection on crankshafts, camshafts, cylinder blocks, copper alternator windings, and AVR control boards.</td></tr>
        <tr><th>Stage 2 · Engine Run-In</th><td>Cold-start &amp; hot-start ignition check, oil pressure &amp; governor stability test, and carburetor / injector calibration for sea-level or high-altitude duty.</td></tr>
        <tr><th>Stage 3 · Electrical Safety</th><td>Dielectric Hi-Pot test, insulation resistance verification, ground continuity, and exact 60Hz (110/220V, 127/220V) or 50Hz (230/400V) frequency calibration.</td></tr>
        <tr><th>Stage 4 · 0%–110% Load Bank</th><td>100% of generator sets run under stepped load testing (0%, 25%, 50%, 75%, 100% rated, and 110% overload) verifying voltage stability, thermal rise, and acoustic dB(A) canopy levels.</td></tr>
        <tr><th>Stage 5 · Export Packing QC</th><td>Serial-number traceability, accessory &amp; manual verification (EN/ES/PT), reinforced honeycomb/plywood crating, and container loading supervision photos.</td></tr>
      </tbody>
    </table>
    <div class="dl-bar">
      <div>
        <strong style="font-size:16px;display:block;margin-bottom:4px;">Need ISO 9001, CE Certificates &amp; Sample Load-Test Reports?</strong>
        <span style="font-size:13px;color:#525252;">Downloadable compliance documentation sent directly for customs clearance and tender bids.</span>
      </div>
      <div style="display:flex;gap:12px;flex-wrap:wrap;">
        <button class="pill-btn pill-dark add-quote" data-id="CERT-PACK" data-name="ISO 9001 / CE / SGS Certification Pack" data-spec="Compliance Certificates & Test Reports">Request Certification Pack</button>
        <a href="$p/contact" class="pill-btn pill-outline-dark">$($L.nav.contact)</a>
      </div>
    </div>
  </section>
"@
  $certLd = New-InnerSchema $L 'WebPage' '/certifications' 'Manufacturing, Quality Control & CE / ISO / SGS Certifications' 'ISO 9001 quality management, SGS factory verification, CE / EPA / Euro V compliance, and 100% dynamic load-bank testing at Yancheng Fujiheng Power Machinery.' @(@{n=$L.nav.home;u='/'},@{n=$L.nav.mfg;u='/certifications'}) '/assets/images/mfg-line.jpg'
  Write-DistFile "$p/certifications/index.html" (Render-Layout $L '/certifications' 'Manufacturing, Quality Control & CE / ISO / SGS Certifications | FUJIHENG' 'ISO 9001 quality management, SGS factory verification, CE / EPA / Euro V compliance, and 100% dynamic load-bank testing at Yancheng Fujiheng Power Machinery.' $certBody $certLd 'ISO 9001 generator factory China, SGS verified engine manufacturer, CE certified diesel generator, load bank tested genset supplier' '/assets/images/mfg-line.jpg')
  $totalFiles++
  if ($L.code -eq 'en') { Add-SitemapUrl '/certifications' }

  $hpBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / <a href="$p/products/generators">$($L.nav.gen)</a> / 20–1,000 kW</div>
    <h1>High-Power Industrial Generators (20–1,000 kW)</h1>
    <p>Water-cooled prime and standby diesel generating sets in open-frame, super-silent canopy, and containerized configurations for commercial, telecom, mining, and industrial power.</p>
  </section>
  <section class="pdp-section" style="padding-top:32px;">
    <div style="border-radius:14px;overflow:hidden;margin-bottom:44px;box-shadow:0 16px 40px rgba(0,0,0,0.06);">
      <img src="/assets/images/ind-standby.jpg" alt="Fujiheng Industrial Silent Diesel Generator Set" style="width:100%;max-height:440px;object-fit:cover;display:block;">
    </div>
    <div class="logistics-grid" style="margin-bottom:44px;">
      <div class="log-box"><small>Power Range</small><strong>20 – 1,000 kW</strong></div>
      <div class="log-box"><small>Controllers</small><strong>DeepSea · SmartGen</strong></div>
      <div class="log-box"><small>Enclosures</small><strong>Silent · Container</strong></div>
      <div class="log-box"><small>Automation</small><strong>ATS · Synchronization</strong></div>
    </div>
    <table class="spec-sheet" style="margin-bottom:44px;">
      <tbody>
        <tr><th>20 – 50 kW Commercial</th><td>4-cylinder water-cooled diesel, 68–72 dB(A) @ 7m silent canopy, ideal for supermarkets, telecom towers, and commercial buildings.</td></tr>
        <tr><th>60 – 200 kW Industrial</th><td>Turbocharged 4/6-cylinder diesel with brushless Stamford/Leroy-Somer-class alternator, integrated 8–12 hr base fuel tank, and ATS cabinet option.</td></tr>
        <tr><th>250 – 500 kW Heavy Duty</th><td>Continuous prime power for factories, hospitals, agricultural processing plants, and quarry/mining sites with remote SCADA monitoring.</td></tr>
        <tr><th>600 – 1,000 kW Prime Plant</th><td>20ft / 40ft ISO containerized weatherproof &amp; acoustic power stations with parallel multi-unit synchronization panels.</td></tr>
      </tbody>
    </table>
    <div class="dl-bar">
      <div>
        <strong style="font-size:16px;display:block;margin-bottom:4px;">Request Project Sizing, Datasheet &amp; FOB Quote (20–1,000 kW)</strong>
        <span style="font-size:13px;color:#525252;">Specify target kVA/kW, voltage (60Hz/50Hz), and prime vs. standby duty.</span>
      </div>
      <button class="pill-btn pill-dark add-quote" data-id="FSH-DG-PROJECT" data-name="Industrial Diesel Generator (20–1,000 kW)" data-spec="Water-Cooled · Silent / Container · ATS">Request Project Quote</button>
    </div>
  </section>
"@
  $hpLd = New-InnerSchema $L 'Service' '/high-power-generators' '60Hz & 50Hz Industrial Diesel Generator Exporter (20-1,000 kW)' 'Direct China 60Hz & 50Hz standby and prime diesel generator exporter: 20 kW to 1,000 kW water-cooled silent canopy and containerized gensets with ATS.' @(@{n=$L.nav.home;u='/'},@{n=$L.ui.ft.highPow;u='/high-power-generators'}) '/assets/images/ind-standby.jpg'
  Write-DistFile "$p/high-power-generators/index.html" (Render-Layout $L '/high-power-generators' '60Hz & 50Hz Industrial Diesel Generator Exporter (20-1,000 kW) | FUJIHENG' 'Direct China 60Hz & 50Hz standby and prime diesel generator exporter: 20 kW to 1,000 kW water-cooled silent canopy and containerized gensets with ATS.' $hpBody $hpLd '60Hz diesel generator exporter, 50Hz diesel generator exporter, industrial diesel generator 20kW 1000kW, standby genset China OEM' '/assets/images/ind-standby.jpg')
  $totalFiles++
  if ($L.code -eq 'en') { Add-SitemapUrl '/high-power-generators' }

  # 7. DEDICATED OEM CUSTOMIZATION PAGE (/customization)
  $custH1 = if ($L.code -eq 'es') { 'Personalización OEM y Marca Privada' } elseif ($L.code -eq 'pt') { 'Personalização OEM e Marca Própria' } else { 'OEM & Private-Label Customization' }
  $custSub = if ($L.code -eq 'es') { 'Configuración de fábrica para distribuidores y fabricantes OEM en América Latina, Norteamérica y Europa.' } elseif ($L.code -eq 'pt') { 'Configuração de fábrica para distribuidores e montadoras OEM na América Latina, América do Norte e Europa.' } else { 'Direct Yancheng factory configuration for regional distributors, rental fleets, and equipment OEMs across Latin America, North America, and Europe.' }
  $custBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / $($L.nav.custom)</div>
    <h1>$custH1</h1>
    <p>$custSub</p>
  </section>
  <section class="pdp-section" style="padding-top:48px;">
    <div class="logistics-grid" style="margin-bottom:48px;">
      <div class="log-box"><small>PTO Shaft Options</small><strong>Keyed · Tapered · Threaded</strong></div>
      <div class="log-box"><small>Grid &amp; Fuel Config</small><strong>60Hz / 50Hz · Tri-Fuel</strong></div>
      <div class="log-box"><small>Private Label</small><strong>Color · Decal · Carton</strong></div>
      <div class="log-box"><small>Container Loading</small><strong>Mixed-SKU 20GP / 40HQ</strong></div>
    </div>
    <table class="spec-sheet">
      <tbody>
        <tr><th>Brand &amp; Visual Identity</th><td>Custom powder-coated canopy/tank colors, laser-etched or aluminum CE/OEM nameplates, recoil starter badges, and full-color retail export cartons.</td></tr>
        <tr><th>Engine Shaft &amp; Mounting</th><td>Direct drop-in mounting footprints for Honda GX160–GX460, Robin EY20, Yanmar L48–L100 (173F–195F), and Jiangdong ZH series; straight keyed, tapered generator, threaded pump, and 2:1 reduction shafts.</td></tr>
        <tr><th>Regional Electrical &amp; Fuel</th><td>Factory-wired 110/220V &amp; 127/220V 60Hz (Americas), 230/400V 50Hz (Europe), NEMA / Schuko / IEC sockets, ATS port readiness, tri-fuel Gasoline/LPG/NG carburetors, and high-altitude jet kits.</td></tr>
        <tr><th>Documentation &amp; Compliance</th><td>Trilingual EN / ES / PT operator manuals, exploded spare-parts diagrams, CE declarations, ISO 9001 &amp; SGS inspection reports, and 5-year spare-parts continuity.</td></tr>
      </tbody>
    </table>
    <div class="dl-bar" style="margin-top:40px;">
      <div>
        <strong style="font-size:16px;display:block;margin-bottom:4px;">Start Your OEM Project or Request CAD Mounting Drawings</strong>
        <span style="font-size:13px;color:#525252;">Direct response from Yancheng Fujiheng export engineers within 24 hours.</span>
      </div>
      <div style="display:flex;gap:12px;flex-wrap:wrap;">
        <button class="pill-btn pill-dark add-quote" data-id="OEM-CUSTOM" data-name="OEM Private-Label Customization" data-spec="Color · PTO · 60Hz/50Hz · Mixed Container">$($L.hero.quote)</button>
        <a href="$p/contact" class="pill-btn pill-outline-dark">$($L.nav.contact)</a>
      </div>
    </div>
  </section>
"@
  $custLd = New-InnerSchema $L 'Service' '/customization' 'OEM & Private-Label Power Machinery Customization' 'Factory OEM customization for Honda GX & Yanmar-class engines, 60Hz/50Hz tri-fuel generators, custom colors, PTO shafts, and mixed-SKU 20GP/40HQ containers.' @(@{n=$L.nav.home;u='/'},@{n=$L.nav.custom;u='/customization'}) '/assets/images/ind-oem.jpg'
  Write-DistFile "$p/customization/index.html" (Render-Layout $L '/customization' 'OEM & Private-Label Power Machinery Customization | FUJIHENG' 'Factory OEM customization for Honda GX & Yanmar-class engines, 60Hz/50Hz tri-fuel generators, custom colors, PTO shafts, and mixed-SKU 20GP/40HQ containers.' $custBody $custLd 'OEM power machinery China, private label generator manufacturer, custom PTO shaft gasoline engine, 60Hz 50Hz OEM generator factory, mixed container wholesale' '/assets/images/ind-oem.jpg')
  $totalFiles++
  if ($L.code -eq 'en') { Add-SitemapUrl '/customization' }

  # 8. DEDICATED DIRECT FACTORY CONTACT & RFQ PAGE (/contact)
  $ctH1 = if ($L.code -eq 'es') { 'Contacto Directo de Fábrica y Cotización' } elseif ($L.code -eq 'pt') { 'Contato Direto de Fábrica e Orçamento' } else { 'Direct Factory Contact & Export RFQ' }
  $ctSub = if ($L.code -eq 'es') { 'Comuníquese directamente con el equipo de exportación de Yancheng Fujiheng en inglés, español o portugués.' } elseif ($L.code -eq 'pt') { 'Fale diretamente com a equipe de exportação da Yancheng Fujiheng em inglês, espanhol ou português.' } else { 'Connect directly with Yancheng Fujiheng export engineers for FOB pricing, CAD drawings, and mixed-container quotations within 24 hours.' }
  $ctBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / $($L.nav.contact)</div>
    <h1>$ctH1</h1>
    <p>$ctSub</p>
  </section>
  <section class="pdp-section" style="padding-top:48px;">
    <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:40px;align-items:start;">
      <div>
        <h2 style="font-size:24px;margin-bottom:18px;">$($cfg.legalName)</h2>
        <table class="spec-sheet">
          <tbody>
            <tr><th>Export Email</th><td><a href="mailto:$($cfg.email)" style="color:#0070d5;font-weight:600;">$($cfg.email)</a></td></tr>
            <tr><th>WhatsApp / Mobile</th><td><a href="https://wa.me/$($cfg.whatsapp)" target="_blank" rel="noopener" style="color:#0070d5;font-weight:600;">$($cfg.phoneE164)</a></td></tr>
            <tr><th>Factory Tel</th><td>$($cfg.officePhone)</td></tr>
            <tr><th>Factory Address</th><td>$($cfg.address.street), $($cfg.address.city), $($cfg.address.region), China</td></tr>
            <tr><th>Export Ports</th><td>FOB Shanghai / Ningbo (15–25 Days Lead Time)</td></tr>
            <tr><th>Languages</th><td>English · Español · Português · 中文</td></tr>
          </tbody>
        </table>
      </div>
      <div style="background:#f5f5f7;padding:32px;border-radius:12px;">
        <h3 style="font-size:20px;font-weight:600;margin-bottom:16px;">$($L.ui.quoteTitle)</h3>
        <form class="drawer-form" id="contactPageForm" onsubmit="(async(e)=>{e.preventDefault();const f=e.target;const b=f.querySelector('button[type=submit]');b.disabled=true;try{const r=await fetch('/api/inquiry',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({name:f.name.value,company:f.company.value,email:f.email.value,market:f.market.value,message:f.message.value,website:f.website.value,items:window.FSH_CART?window.FSH_CART.get():[]})});if(r.ok){f.reset();alert('Thank you! Your factory inquiry has been sent. Our export team will reply within 24 hours.');}else{window.open('https://wa.me/$($cfg.whatsapp)','_blank');}}catch{window.open('https://wa.me/$($cfg.whatsapp)','_blank');}finally{b.disabled=false;}})(event)">
          <input type="text" name="website" class="hp-field" tabindex="-1" autocomplete="off">
          <input type="text" name="name" placeholder="$($L.ui.dr.name)" required>
          <input type="text" name="company" placeholder="$($L.ui.dr.company)" required>
          <input type="email" name="email" placeholder="$($L.ui.dr.email)" required>
          <select name="market">
            <option>Latin America (60Hz / 50Hz)</option>
            <option>North America (US / Canada · 60Hz)</option>
            <option>Europe (EU / UK · 50Hz)</option>
            <option>Other Export Market</option>
          </select>
          <textarea name="message" rows="4" placeholder="$($L.ui.dr.msg)" required></textarea>
          <button type="submit" class="pill-btn pill-dark" style="width:100%;">$($L.ui.submitRfq)</button>
          <a href="https://wa.me/$($cfg.whatsapp)" target="_blank" rel="noopener" style="text-align:center;font-size:13px;color:#0070d5;margin-top:6px;">$($L.ui.waChat)</a>
        </form>
      </div>
    </div>
  </section>
"@
  $ctLd = New-InnerSchema $L 'ContactPage' '/contact' $ctH1 $ctSub @(@{n=$L.nav.home;u='/'},@{n=$L.nav.contact;u='/contact'}) '/assets/images/factory-exterior.jpg'
  Write-DistFile "$p/contact/index.html" (Render-Layout $L '/contact' 'Contact Yancheng Fujiheng Power Machinery | Direct Factory RFQ' 'Contact Yancheng Fujiheng Power Machinery Co., Ltd. for wholesale pricing, OEM engine and generator quotations, CAD drawings, and 20GP/40HQ export inquiries.' $ctBody $ctLd 'contact Fujiheng power machinery, Yancheng generator factory contact, China gasoline engine OEM supplier RFQ, wholesale diesel generator quote' '/assets/images/factory-exterior.jpg')
  $totalFiles++
  if ($L.code -eq 'en') { Add-SitemapUrl '/contact' }

  # 9. INDUSTRY NEWS INDEX (/news/) + ALL NEWS ARTICLES (/news/<slug>)
  if ($newsList.Count -gt 0) {
    $newsCards = ($newsList | ForEach-Object {
      @"
      <article class="editorial-card" style="padding:0;overflow:hidden;display:flex;flex-direction:column;">
        <a href="$p/news/$($_.slug)" style="display:block;height:210px;overflow:hidden;"><img src="$($_.image)" alt="$(HtmlEsc $_.title)" style="width:100%;height:100%;object-fit:cover;display:block;"></a>
        <div style="padding:24px;flex:1;display:flex;flex-direction:column;justify-content:space-between;">
          <div>
            <div class="editorial-num">$($_.category.ToUpper()) · $($_.date)</div>
            <h3 style="margin-bottom:10px;"><a href="$p/news/$($_.slug)">$(HtmlEsc $_.title)</a></h3>
            <p style="margin-bottom:16px;">$(HtmlEsc $_.description)</p>
          </div>
          <a href="$p/news/$($_.slug)" class="text-link">Read Article ›</a>
        </div>
      </article>
"@
    }) -join "`n"

    $newsH1 = if ($L.code -eq 'es') { 'Noticias de la Industria y Maquinaria' } elseif ($L.code -eq 'pt') { 'Notícias da Indústria e Máquinas' } else { 'Industry News & Power Machinery Insights' }
    $newsIdxBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / $($L.nav.news)</div>
    <h1>$newsH1</h1>
    <p>Global portable power trends, Honda-class generator engineering updates, and China smart agricultural mechanization reports.</p>
  </section>
  <section class="editorial-section"><div class="container-narrow"><h2 class="sr-only">$newsH1</h2><div class="editorial-grid">$newsCards</div></div></section>
"@
    $newsIdxLd = New-InnerSchema $L 'CollectionPage' '/news/' $newsH1 'Latest industry news covering Honda inverter generator trends, tri-fuel backup power, and Xinjiang large-scale BeiDou intelligent tractor mechanization.' @(@{n=$L.nav.home;u='/'},@{n=$L.nav.news;u='/news/'}) '/assets/images/mfg-dyno.jpg'
    Write-DistFile "$p/news/index.html" (Render-Layout $L '/news/' 'Industry News — Generators, Tractors & Power Machinery | FUJIHENG' 'Latest industry news covering Honda inverter generator trends, tri-fuel backup power, and Xinjiang large-scale BeiDou intelligent tractor mechanization.' $newsIdxBody $newsIdxLd 'Honda generator news, Xinjiang large tractor news, power machinery industry insights, BeiDou smart agriculture China, inverter generator market trends' '/assets/images/mfg-dyno.jpg')
    $totalFiles++
    if ($L.code -eq 'en') { Add-SitemapUrl '/news/' }

    foreach ($n in $newsList) {
      $nPath = "/news/$($n.slug)/"
      $pHtml = ($n.paragraphs | ForEach-Object { "<p>$(HtmlEsc $_)</p>" }) -join "`n    "
      $wc = (($n.paragraphs -join ' ') -split '\s+' | Where-Object { $_ }).Count
      $newsLd = @"
{
  "@context": "https://schema.org",
  "@graph": [
    {
      "@type": "BreadcrumbList",
      "itemListElement": [
        {"@type":"ListItem","position":1,"name":"$(JsonEsc $L.nav.home)","item":"$($cfg.domain)$(if($p){"$p/"}else{'/'})"},
        {"@type":"ListItem","position":2,"name":"$(JsonEsc $L.nav.news)","item":"$($cfg.domain)$p/news/"},
        {"@type":"ListItem","position":3,"name":"$(JsonEsc $n.title)","item":"$($cfg.domain)$p$nPath"}
      ]
    },
    {
      "@type": "NewsArticle",
      "headline": "$(JsonEsc $n.title)",
      "description": "$(JsonEsc $n.description)",
      "image": "$($cfg.domain)$($n.image)",
      "datePublished": "$($n.date)",
      "dateModified": "$($n.date)",
      "wordCount": $wc,
      "author": {
        "@type": "Person",
        "name": "Noah Sun",
        "jobTitle": "Export Sales Manager",
        "worksFor": {"@id": "$($cfg.domain)/#organization"}
      },
      "publisher": {"@id": "$($cfg.domain)/#organization"}
    }
  ]
}
"@
      $nBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / <a href="$p/news/">$($L.nav.news)</a> / $(HtmlEsc $n.category)</div>
    <div class="pdp-kicker" style="margin-bottom:10px;">$(HtmlEsc $n.category.ToUpper()) · $($n.date) · By Noah Sun</div>
    <h1 style="max-width:900px;margin:0 auto 14px;">$(HtmlEsc $n.title)</h1>
    <p>$(HtmlEsc $n.description)</p>
  </section>
  <article class="article-wrap" style="padding-top:24px;">
    <div style="border-radius:14px;overflow:hidden;margin-bottom:32px;box-shadow:0 14px 36px rgba(0,0,0,0.06);">
      <img src="$($n.image)" alt="$(HtmlEsc $n.title)" style="width:100%;max-height:440px;object-fit:cover;display:block;">
    </div>
    <h2 class="sr-only">Article Overview</h2>
    $pHtml
    <div class="dl-bar" style="margin-top:36px;background:linear-gradient(180deg,#f3faff 0%,#eaf5ff 100%);border:1px solid rgba(3,153,240,0.16);">
      <div>
        <strong style="font-size:16px;display:block;margin-bottom:4px;">Related FUJIHENG OEM Solutions</strong>
        <span style="font-size:13px;color:#525252;">Direct Yancheng factory supply · ISO 9001 &amp; CE · Mixed 20GP/40HQ export.</span>
      </div>
      <div style="display:flex;gap:12px;flex-wrap:wrap;">
        <a href="$p$(Norm-Path $n.relatedLink)" class="pill-btn pill-fsh">$(HtmlEsc $n.relatedLabel)</a>
        <a href="$p/news/" class="pill-btn pill-outline-dark">All News ›</a>
      </div>
    </div>
  </article>
"@
      Write-DistFile "$p$nPath`index.html" (Render-Layout $L $nPath "$($n.title) | FUJIHENG" $n.description $nBody $newsLd '' $n.image)
      $totalFiles++
      if ($L.code -eq 'en') { Add-SitemapUrl $nPath $n.date }
    }
  }

  # 10. TRUST & LEGAL PAGES (/privacy-policy/ and /terms/)
  $privBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / Privacy Policy</div>
    <h1>Privacy Policy &amp; Cookie Notice</h1>
    <p>How $($cfg.legalName) collects, processes, and protects B2B inquiry and analytics data.</p>
  </section>
  <article class="article-wrap">
    <h2>1. Information We Collect</h2>
    <p>When you submit a factory quotation request (RFQ), catalog request, or contact inquiry on fujihengpower.com, we collect only the business contact details you voluntarily provide (name, company, business email, destination market, selected SKU models, and message).</p>
    <h2>2. How We Use Your Inquiry Data</h2>
    <p>Your details are used solely by our Yancheng export engineering team to prepare FOB quotations, CAD dimensional drawings, container loading calculations, and after-sales spare parts support. We never sell or rent your contact details to third parties.</p>
    <h2>3. Cookies &amp; Analytics</h2>
    <p>We use Google Analytics 4 with regional Consent Mode v2 (strictly respecting EEA/UK/CH privacy defaults) to understand product demand and improve website speed. Local browser storage is used only to retain your quotation cart items between pages.</p>
    <h2>4. Data Requests &amp; Contact</h2>
    <p>To request deletion or correction of your B2B inquiry records, email <a href="mailto:$($cfg.email)" class="text-link">$($cfg.email)</a> or contact us at $($cfg.address.street), $($cfg.address.city), $($cfg.address.region), China.</p>
  </article>
"@
  $privLd = New-InnerSchema $L 'WebPage' '/privacy-policy/' 'Privacy Policy' 'Privacy Policy and Cookie Notice for Yancheng Fujiheng Power Machinery Co., Ltd.' @(@{n=$L.nav.home;u='/'},@{n='Privacy Policy';u='/privacy-policy/'})
  Write-DistFile "$p/privacy-policy/index.html" (Render-Layout $L '/privacy-policy/' 'Privacy Policy & Cookie Notice | FUJIHENG' 'Privacy Policy and Cookie Notice for Yancheng Fujiheng Power Machinery Co., Ltd. covering B2B RFQ data handling and regional analytics.' $privBody $privLd)
  $totalFiles++
  if ($L.code -eq 'en') { Add-SitemapUrl '/privacy-policy/' }

  $termsBody = @"
  <section class="page-hero">
    <div class="breadcrumb"><a href="$($p)/">$($L.nav.home)</a> / Terms of Use</div>
    <h1>Terms of Use &amp; Export Disclaimer</h1>
    <p>General terms governing website technical specifications, OEM quotations, and export trade with $($cfg.legalName).</p>
  </section>
  <article class="article-wrap">
    <h2>1. Technical Specifications &amp; OEM Drawings</h2>
    <p>All engine displacement, rated output, weight, and 20GP/40HQ loading specifications listed on fujihengpower.com are provided for B2B reference. Final binding specifications, voltage/frequency settings (60Hz/50Hz), and PTO shaft dimensions are confirmed in writing on your signed Proforma Invoice (PI) and CAD drawing approval.</p>
    <h2>2. Quotations, MOQ &amp; Trade Terms</h2>
    <p>All factory quotations are issued FOB Shanghai / Ningbo (or CIF/EXW upon request) subject to order volume and validity period stated on the quotation sheet. Standard production lead time is 15-25 days after deposit confirmation.</p>
    <h2>3. Intellectual Property &amp; Compatibility References</h2>
    <p>FUJIHENG and FSH are registered trademarks of $($cfg.legalName). References to Honda GX, Yanmar, or Robin engine classes are strictly for dimensional and mounting footprint compatibility guidance.</p>
    <h2>4. Warranty &amp; Spare Parts</h2>
    <p>Export machinery is backed by factory quality assurance (100% dynamic load-bank testing) and 5-year spare parts supply continuity in accordance with individual distributor agreements.</p>
  </article>
"@
  $termsLd = New-InnerSchema $L 'WebPage' '/terms/' 'Terms of Use' 'Terms of Use and B2B export disclaimer for Yancheng Fujiheng Power Machinery Co., Ltd.' @(@{n=$L.nav.home;u='/'},@{n='Terms of Use';u='/terms/'})
  Write-DistFile "$p/terms/index.html" (Render-Layout $L '/terms/' 'Terms of Use & Export Disclaimer | FUJIHENG' 'Terms of Use, technical specification notice, and B2B export trade terms for Yancheng Fujiheng Power Machinery Co., Ltd.' $termsBody $termsLd)
  $totalFiles++
  if ($L.code -eq 'en') { Add-SitemapUrl '/terms/' }
}

# REAL 404 PAGE (Disables Cloudflare Pages SPA fallback so invalid URLs return true HTTP 404!)
Write-DistFile '404.html' @"
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <meta name="robots" content="noindex, follow">
  <link rel="icon" href="/favicon.ico" sizes="any">
  <link rel="icon" type="image/png" href="/favicon.png">
  <title>404 Page Not Found | FUJIHENG</title>
  <link rel="stylesheet" href="/assets/styles.css?v=20270101a">
</head>
<body style="padding-top:0;background:#ffffff;display:flex;align-items:center;justify-content:center;min-height:100vh;">
  <main style="max-width:560px;padding:40px 24px;text-align:center;">
    <a href="/" style="display:inline-flex;align-items:center;gap:10px;margin-bottom:28px;font-weight:700;letter-spacing:0.14em;color:#111;">
      <img src="/assets/images/fsh-logo.jpg" alt="FSH FUJIHENG Logo" style="height:36px;width:auto;">
      <span>FUJIHENG</span>
    </a>
    <div style="font-size:64px;font-weight:700;color:#0399F0;line-height:1;margin-bottom:12px;">404</div>
    <h1 style="font-size:26px;font-weight:600;margin-bottom:12px;color:#111;">Page Not Found</h1>
    <p style="font-size:15px;color:#525252;line-height:1.6;margin-bottom:28px;">The page or product model you requested could not be found. Browse our $($products.Count) active export models or return to the homepage.</p>
    <div style="display:flex;gap:12px;justify-content:center;flex-wrap:wrap;">
      <a href="/" class="pill-btn pill-fsh">Back to Home</a>
      <a href="/products/" class="pill-btn pill-outline-dark">All Products ($($products.Count))</a>
      <a href="/contact/" class="pill-btn pill-outline-dark">Contact Factory</a>
    </div>
  </main>
</body>
</html>
"@

# ==================== CLOUDFLARE PAGES CONFIG (_headers, _redirects, robots.txt, sitemap.xml) ====================
Write-DistFile '_headers' @"
/*
  X-Content-Type-Options: nosniff
  X-Frame-Options: SAMEORIGIN
  Referrer-Policy: strict-origin-when-cross-origin
  Strict-Transport-Security: max-age=31536000; includeSubDomains; preload
  Cache-Control: public, max-age=0, must-revalidate

/assets/images/*
  Cache-Control: public, max-age=31536000, immutable

/assets/*.css
  Cache-Control: public, max-age=3600, s-maxage=86400, stale-while-revalidate=604800

/assets/*.js
  Cache-Control: public, max-age=3600, s-maxage=86400, stale-while-revalidate=604800
"@

Write-DistFile '_redirects' @"
http://www.fujihengpower.com/* https://fujihengpower.com/:splat 301!
https://www.fujihengpower.com/* https://fujihengpower.com/:splat 301!
http://fujihengpower.com/* https://fujihengpower.com/:splat 301!
# Legal & core legacy pages
/legal/privacy /privacy-policy/ 301
/legal/privacy/ /privacy-policy/ 301
/privacy /privacy-policy/ 301
/privacy/ /privacy-policy/ 301
/privacy-policy.html /privacy-policy/ 301
/legal/terms /terms/ 301
/legal/terms/ /terms/ 301
/aboutus.html /about/ 301
/download.html /products/ 301
/index/alphabet-D.html /products/ 301
/how-to-choose-diesel-generator-for-construction-sites.html /guides/how-to-choose-a-diesel-generator/ 301
# Legacy nested product URLs -> canonical SKU pages
/products/engines/diesel/:sku /products/engines/:sku/ 301
/products/engines/gasoline/:sku /products/engines/:sku/ 301
/products/generators/diesel/:sku /products/generators/:sku/ 301
/products/generators/gasoline/:sku /products/generators/:sku/ 301
/es/products/water-pumps/fshwp60 /es/products/water-pumps/ 301
/es/products/water-pumps/fshwp60/ /es/products/water-pumps/ 301
# Legacy old-site .html product & category URLs
/Gasoline-Engine-pl61115977.html /products/engines/gasoline/ 301
/Gasoline-Engine-EY20-pd783067988.html /products/engines/gasoline/ 301
/Gasoline-Engine-pd701766098.html /products/engines/gasoline/ 301
/Honda-Gasoline-Engine-Gx390-13hp-pd505741358.html /products/engines/fsh390/ 301
/Air-Cooled-Single-Cylinder-4-Stroke-Diesel-Engine-10HP-for-Agricultural-Machinery-186F-pd132069438.html /products/engines/fsh186fa/ 301
/products/ey20.html /products/engines/gasoline/ 301
/products/small-engine.html /products/engines/ 301
/products/power-engine.html /products/engines/ 301
/products/Fujiheng-Power.html /products/ 301
/Diesel-Generator-KDE6500E-KDE7500E-KDE8500E-pd542741358.html /products/generators/diesel/ 301
/Silent-Diesel-Generator-Set-5kW-10kW-pd563741358.html /products/generators/diesel/ 301
/Sllent-Diesel-Generator-Set-pd734566098.html /products/generators/diesel/ 301
/products/Diesel-Generator-Set.html /products/generators/diesel/ 301
/products/KIPOR-GENERATOR.html /products/generators/diesel/ 301
/products/5kw-generator.html /products/generators/ 301
/5kW-15kW-Portable-Gasoline-Generator-pd799176988.html /products/generators/gasoline/ 301
/Inverter-Power-Gasoline-Generator-pd747329188.html /products/generators/gasoline/ 301
/Inverter-Power-Gasoline-Generator-pd788995188.html /products/generators/gasoline/ 301
/Inverter-Power-Gasoline-Generator-Silent-pd788995188.html /products/generators/gasoline/ 301
/Honda-8000-Watt-Generator-Power-Electric-Gasoline-Generators-220v-5kW-6-5kW-7500W-8500-Petrol-Silent-Gasoline-Generator-for-Home-pd505641358.html /products/generators/gasoline/ 301
/Water-Pump-pl69115977.html /products/water-pumps/ 301
/HIGH-PRESSURE-WATER-PUMP-pd766295188.html /products/water-pumps/ 301
/3-Inch-Diesel-High-Pressure-Water-Pump-pd579641358.html /products/water-pumps/ 301
/High-Pressure-Fire-Fighting-Pump-pd131415538.html /products/water-pumps/ 301
/Portable-High-Pressure-Gasoline-Fire-Fighting-Water-Pump-pd524641358.html /products/water-pumps/ 301
/Gasoline-High-Pressure-Water-Pump-pd182415538.html /products/water-pumps/ 301
/Gasoline-Chemical-Pump-pd192415538.html /products/water-pumps/ 301
/products/fire-Water-Pump.html /products/water-pumps/ 301
/products/koshin-pump.html /products/water-pumps/ 301
/products/Diesel-Water-Pump.html /products/water-pumps/ 301
/products/honda-water-pump.html /products/water-pumps/ 301
/products/wheeled-fire-pump-portable-firefighting-pump-water-pump.html /products/water-pumps/ 301
/Concrete-Saw-Road-Cutter-FSHCT500-pd711995188.html /products/construction-machinery/ 301
/products/Concrete-Saw.html /products/construction-machinery/ 301
/10HP-Multi-function-Mini-Power-Tiller-Cultivator-Diesel-Rotary-Tiller-pd737329188.html /products/agricultural-machinery/ 301
/Hand-Tractor-Orchard-Farming-Walking-Tractor-Farmland-Renovation-Diesel-Tractor-Durable-Agricultural-Hand-Tractor-pd727329188.html /products/agricultural-machinery/ 301
/products/Rotavator-Walking-Tractor-Weeding.html /products/agricultural-machinery/ 301
/products/Tiller-Weeder.html /products/agricultural-machinery/ 301
/products/Walking-Tractor.html /products/agricultural-machinery/ 301
/Power-Sprayer-pd750566098.html /products/garden-machinery/ 301
/High-Pressure-Washer-pd719598988.html /products/garden-machinery/ 301
/products/Car-Washer.html /products/garden-machinery/ 301
/products/Farm-Garden.html /products/garden-machinery/ 301
"@

Write-DistFile 'robots.txt' @"
# FUJIHENG / FSH Power Machinery — Welcome Search Engines & AI Crawlers
User-agent: *
Allow: /
Disallow: /admin

# Traditional Search Engines
User-agent: Googlebot
Allow: /
User-agent: Bingbot
Allow: /
User-agent: Applebot
Allow: /
User-agent: DuckDuckBot
Allow: /

# OpenAI (ChatGPT Search & Discovery)
User-agent: OAI-SearchBot
Allow: /
User-agent: ChatGPT-User
Allow: /
User-agent: GPTBot
Allow: /

# Anthropic (Claude)
User-agent: Claude-SearchBot
Allow: /
User-agent: Claude-User
Allow: /
User-agent: ClaudeBot
Allow: /
User-agent: anthropic-ai
Allow: /

# Google AI (Gemini, AI Overviews, Vertex)
User-agent: Google-Extended
Allow: /
User-agent: Google-CloudVertexBot
Allow: /

# Perplexity, Apple, Amazon, Mistral, Grok, DuckAssist
User-agent: PerplexityBot
Allow: /
User-agent: Perplexity-User
Allow: /
User-agent: Applebot-Extended
Allow: /
User-agent: Amazonbot
Allow: /
User-agent: Amzn-SearchBot
Allow: /
User-agent: MistralAI-Index
Allow: /
User-agent: MistralAI-User
Allow: /
User-agent: GrokBot-LinkPreview
Allow: /
User-agent: DuckAssistBot
Allow: /

Sitemap: $($cfg.domain)/sitemap.xml
Sitemap: $($cfg.domain)/image-sitemap.xml
# AI Machine-Readable Index: $($cfg.domain)/llms.txt
"@

# GEO Standard: /llms.txt for AI Search Engines (ChatGPT, Perplexity, Claude, Google AI Overviews)
$llmsNewsLines = ($newsList | Sort-Object date -Descending | ForEach-Object { "- [$($_.title)]($($cfg.domain)/news/$($_.slug)/) ($($_.date))" }) -join "`n"
Write-DistFile 'llms.txt' @"
# Yancheng Fujiheng Power Machinery Co., Ltd. (FUJIHENG / FSH)

> ISO 9001 & SGS verified Chinese OEM manufacturer and exporter of compact power machinery, established in 2011 in Yancheng, Jiangsu, China. Slogan: EXPERT AT POWER.

## Core Verified Facts
- **Official Website**: $($cfg.domain)/
- **2026 PDF Catalog**: $($cfg.domain)/assets/Fujiheng-2026-Catalog.pdf ($($products.Count) export models)
- **Export Markets**: Latin America (60Hz/50Hz), North America (60Hz), Europe (50Hz), Africa (50Hz), Middle East, Southeast Asia
- **Languages**: English (/), Spanish (/es/), Portuguese (/pt/)
- **Active Catalog**: $($products.Count) export models across 6 product families
- **Multi-Fuel Generator Support**: 4 fuel types — Gasoline, LPG (Propane), Natural Gas (NG) via Tri-Fuel carburetors/regulators (1.2–9.5 kVA inverter & 0.8–20 kVA AVR), and Diesel (1.8–18 kW air-cooled + 20–1,000 kW water-cooled)
- **50 / 60 Hz & Voltage Configurations**: 60 Hz Americas (110/120V, 120/240V, 220/380V) & 50 Hz Europe/Africa/Asia (220/230/240V single-phase, 230/400V three-phase)
- **High-Altitude Derating Rule**: Naturally aspirated gasoline and diesel generators lose roughly 3%–3.5% output per 300 m (1,000 ft) above sea level (~22%–26% loss at 2,200–2,600 m in Mexico City, Bogotá, or Quito); FUJIHENG configures altitude jets and recommends upsizing kW rating for highland Latin America orders
- **Container Loading Benchmarks (20GP)**: Up to 750 FSH160 engines · 330 2"/3" gasoline water pumps (FSHWP20/FSHWP30) · 128–176 3"/4" diesel pumps · 96–132 open-frame diesel generators · 66–72 silent diesel generators (FSH6500DS–FSH11000DS) · 108 plate compactors
- **Quality & Testing**: 100% PLC dynamic load-bank testing (0% to 110% overload), Kawasaki robotic assembly, ISO 9001, SGS Verified Factory, CE, EPA / Euro V options
- **Logistics & MOQ**: Mixed-SKU 20GP & 40HQ containers, 15-25 days lead time FOB Shanghai / Ningbo, 5-year spare parts guarantee
- **Export Contact**: $($cfg.email) | WhatsApp / Mobile: $($cfg.phoneE164) | Office Tel: $($cfg.officePhone)

## 6 Product Families ($($products.Count) Active Models)
- [Engines Series ($cntEng models)]($($cfg.domain)/products/engines/): 4.3–36 HP OEM horizontal-shaft engines across 5 families — Honda GX-class OHV gasoline (FSH160 163cc 5.5HP/4.1kW through FSH460 18HP), Robin EY20/EY20K gas & kerosene (FSH20-A, FSH20-AK), V-Twin electric-start gasoline (FSH2V78–FSH2V90, up to 24 kW), Yanmar-class air-cooled single & V-Twin diesel (FSH173F–FSH1105F, FSH2V88–FSH2V95), and horizontal water-cooled ZH diesel (ZH1100–ZH1138, 16–36 HP) with keyed, tapered, threaded, or gear-reduction PTO shafts.
- [Gasoline, LPG, NG & Diesel Generators ($cntGen models)]($($cfg.domain)/products/generators/): Tri-fuel (Gas/LPG/NG) inverter sets (FSH1500i–FSH9000iE, 1.2–9.5 kVA, 58–66 dB), AVR open-frame sets (0.8–20 kVA), open-frame diesel (1.8–8.0 kW), 72 dB silent single-cylinder & V-twin diesel (FSH6500DS–FSH20000S, 4.6–18 kW), 180–200A diesel welder-generators (FSH6500D(E)W, FSH7500D(E)W), plus [20–1,000 kW Industrial Water-Cooled Gensets]($($cfg.domain)/high-power-generators/).
- [1.5–6 Inch Gasoline & Diesel Water, Fire & Chemical Pumps ($cntPump models)]($($cfg.domain)/products/water-pumps/): 2" to 6" self-priming aluminum transfer pumps (36–160 m³/h, 8 m suction: FSHWP20–FSHWP60D, FSHPTG210/310), portable high-pressure firefighting & irrigation pumps (FSHP-40 1.5" 75m/20 m³/h, FSHP-50 2" 95m/30 m³/h, FSHP-80 3" 105m/40 m³/h, ceramic carbon seal), cast-iron high-pressure pumps up to 105 m lift head (WP20I 80m, WP30I 105m, WP40I-2 75m/110 m³/h), and corrosion-resistant eco-plastic chemical/seawater/oil pumps (FSHTB-50 2" 45 m³/h / 37m, FSHTB-80 3" 65 m³/h / 30m).
- [Construction Machinery ($cntCon models)]($($cfg.domain)/products/construction-machinery/): Tamping rammers (RM80, 1,000 kg impact force), forward & bidirectional vibratory plate compactors (FSHC-60, FSHC-90, FSHC-90T, FSHC-100, FSHC-160, FSHC-330), power trowels, concrete cutters, and concrete vibrators.
- [Agricultural Machinery ($cntAgr models)]($($cfg.domain)/products/agricultural-machinery/): 5–13 HP full gear-driven gasoline & diesel rotary power tillers (WG4.0 to WG7.5-135FC-ZC), FSHMT-370 multi-function two-wheel tractor (6.5/7/9/13 HP gas or diesel, all-gear 3F+3R, 990 rpm PTO, 180-degree rotating handlebar, 120 kg), and 18 HP ZS1105 water-cooled diesel walking tractor with 600mm 18-blade rotavator (FSH-18L).
- [Garden Machinery ($cntGar models)]($($cfg.domain)/products/garden-machinery/): 165–248 bar (2,200–3,600 PSI, 2.25–4.81 GPM, up to ~17,300 Cleaning Units) commercial gas & diesel pressure washers (FSHW220, FSHW270, FSHW360B, FSHW360D) and 13–40 L/min orchard agricultural power sprayers (FSHS22A, FSHS30A-D).

## Interactive Tools & Regional Export Pages
- [Interactive 50/60 Hz Generator Sizing & 20GP Loading Calculator]($($cfg.domain)/generator-sizing-calculator/)
- [Interactive 1.5–6 Inch Water, Fire & Chemical Pump Sizing Calculator]($($cfg.domain)/water-pump-sizing-calculator/)
- [60Hz Diesel & Tri-Fuel Generators for Latin America]($($cfg.domain)/markets/60hz-generators-latin-america/)
- [50Hz Silent & Open-Frame Diesel Generators for Europe & Africa]($($cfg.domain)/markets/50hz-generators-europe-africa/)
- [Tri-Fuel (Gasoline / LPG / NG) Generators for North America]($($cfg.domain)/markets/tri-fuel-lpg-ng-generators-north-america/)

## Key Engineering & Buyer Guides
- [All Engineering & Buying Guides]($($cfg.domain)/guides/)
- [How to Choose a Water Pump Size (2–6 Inch)]($($cfg.domain)/guides/how-to-choose-a-water-pump-size/)
- [LPG vs. Natural Gas (NG) vs. Gasoline Tri-Fuel Generator Guide]($($cfg.domain)/guides/lpg-vs-natural-gas-vs-gasoline-generators/)
- [High-Altitude Generator & Engine Derating Guide]($($cfg.domain)/guides/high-altitude-generator-engine-sizing/)
- [Generator Noise (dB) & Runtime Chart (1.2 kVA – 18 kW)]($($cfg.domain)/guides/generator-fuel-consumption-and-noise-chart/)
- [Silent vs. Open-Frame Diesel Generators & 20GP Loading]($($cfg.domain)/guides/silent-vs-open-frame-diesel-generators/)
- [Rotary Power Tiller (5–13 HP) vs. 18HP Diesel Walking Tractor Guide]($($cfg.domain)/guides/power-tiller-vs-walking-tractor/)
- [Tamping Rammer vs. Plate Compactor (Soil & kN Guide)]($($cfg.domain)/guides/tamping-rammer-vs-plate-compactor/)
- [Commercial Gas vs. Diesel Pressure Washers (PSI, GPM & Bar Guide)]($($cfg.domain)/guides/commercial-pressure-washer-psi-gpm-guide/)
- [OEM Engine PTO Shaft & Mounting Guide (Keyed, Tapered, Threaded & Reduction)]($($cfg.domain)/guides/oem-engine-pto-shaft-and-mounting-guide/)
- [Seawater, Alkaline Water & Diesel Chemical Pump Selection & Safety Guide]($($cfg.domain)/guides/seawater-alkaline-diesel-chemical-pump-guide/)
- [OEM Customization & Private Label]($($cfg.domain)/customization/)
- [Manufacturing, Automated Lines & Certifications]($($cfg.domain)/certifications/)
- [Direct Factory RFQ & Contact]($($cfg.domain)/contact/)

## Latest Industry News & Export Briefings
$llmsNewsLines
"@

# Dedicated Image Sitemap (/image-sitemap.xml) for Google Images product discovery
$imgSitemapEntries = [System.Collections.Generic.List[string]]::new()
$imgSitemapEntries.Add(@"
  <url>
    <loc>$($cfg.domain)/</loc>
    <image:image>
      <image:loc>$($cfg.domain)/assets/images/hero-rammer-2560.jpg</image:loc>
      <image:title>FUJIHENG RM80 Tamping Rammer &amp; Construction Compaction Equipment</image:title>
    </image:image>
    <image:image>
      <image:loc>$($cfg.domain)/assets/images/hero-generator-2560.jpg</image:loc>
      <image:title>FUJIHENG 50/60 Hz Silent Diesel &amp; Tri-Fuel Generators</image:title>
    </image:image>
    <image:image>
      <image:loc>$($cfg.domain)/assets/images/hero-pump-2560.jpg</image:loc>
      <image:title>FUJIHENG 2-6 Inch Gasoline &amp; Diesel High-Pressure Water Pumps</image:title>
    </image:image>
    <image:image>
      <image:loc>$($cfg.domain)/assets/images/hero-tiller-2560.jpg</image:loc>
      <image:title>FUJIHENG Agricultural Power Tillers &amp; 18HP Walking Tractors</image:title>
    </image:image>
  </url>
"@)
foreach ($prod in $products) {
  $catSlug = ($prod.path -split '/')[2]
  $imgRel  = Get-ProductImage $prod $catSlug
  $imgAbs  = if ($imgRel -match '^https?://') { $imgRel } else { "$($cfg.domain)$imgRel" }
  $pageLoc = "$($cfg.domain)$(Norm-Path $prod.path)"
  $sku     = if ($prod.product.sku) { "$($prod.product.sku)" } else { "$($prod.h1)" }
  $imgTit  = HtmlEsc (($prod.title -split '\|')[0].Trim())
  $imgCap  = HtmlEsc "$sku — FUJIHENG OEM $($prod.product.category) (Direct Factory Export)"
  $imgSitemapEntries.Add(@"
  <url>
    <loc>$pageLoc</loc>
    <image:image>
      <image:loc>$imgAbs</image:loc>
      <image:title>$imgTit</image:title>
      <image:caption>$imgCap</image:caption>
    </image:image>
  </url>
"@)
}
$imageSitemapXml = @"
<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"
        xmlns:image="http://www.google.com/schemas/sitemap-image/1.1">
$($imgSitemapEntries -join "`n")
</urlset>
"@
Write-DistFile 'image-sitemap.xml' $imageSitemapXml

$sitemapXml = @"
<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"
        xmlns:xhtml="http://www.w3.org/1999/xhtml">
$($sitemapEntries -join "`n")
</urlset>
"@
Write-DistFile 'sitemap.xml' $sitemapXml

Write-Output "BUILD COMPLETE!"
Write-Output "Total HTML pages generated (EN + ES + PT): $totalFiles"
Write-Output "Sitemap canonical URL clusters (each x3 languages): $($sitemapEntries.Count)"
Write-Output "Image sitemap entries: $($imgSitemapEntries.Count)"
Write-Output "Output directory: $dist"
