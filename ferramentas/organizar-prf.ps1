<#
  Meu Espaço · organiza os PDFs do Estratégia que você baixou para a pasta que o app reconhece.

  1. No Estratégia (logado), baixe os PDFs de UM curso. Eles vão para Downloads.
  2. No PowerShell, na pasta onde está este arquivo, rode primeiro só para conferir:
       powershell -ExecutionPolicy Bypass -File .\organizar-prf.ps1 -Curso ctb
  3. Se a lista estiver certa, rode de novo com -Aplicar para mover:
       powershell -ExecutionPolicy Bypass -File .\organizar-prf.ps1 -Curso ctb -Aplicar

  Cursos: ctb (Código de Trânsito), contran (Trânsito e CONTRAN), passo (Passo Estratégico de Português).
  Só considera PDFs de Downloads alterados nas últimas -Horas (padrão 3). Não apaga nada e não usa internet.
  Destino: Área de Trabalho\PRF-Offline\<pasta do curso>\, com o número da aula entre colchetes no nome,
  que é como o Meu Espaço identifica cada PDF em Material › Conectar pasta.
#>
param(
  [Parameter(Mandatory = $true)][ValidateSet('ctb', 'contran', 'passo')][string]$Curso,
  [string]$Origem = (Join-Path $HOME 'Downloads'),
  [int]$Horas = 3,
  [switch]$Aplicar
)
$ErrorActionPreference = 'Stop'

$pastas = @{ ctb = 'codigo-de-transito'; contran = 'transito-contran'; passo = 'passo-portugues' }
# número da aula -> número da aula no Meu Espaço
$aulas = @{
  ctb = @{ '00'=3861010; '01'=3861011; '02'=3861012; '03'=3861013; '04'=3861014; '05'=3861015; '06'=3861016; '07'=3861017; '08'=3861018; '09'=3861019; '10'=3861020 }
  contran = @{ '00'=2081854; '01'=2081855; '02'=2081856; '03'=2081857; '04'=2081858; '05'=2081859; '06'=2081860; '07'=2081861; '08'=2081862; '09'=2081871; '10'=2081872; '11'=2081873; '12'=2081874; '13'=2081875; '14'=2081876; '15'=2081877; '16'=2081878; '17'=2081879; '18'=2081880; '19'=2081881; '20'=2081882 }
  passo = @{ '01'=3636723; '02'=3636724; '03'=3636725; '04'=3636726; '05'=3636728; '06'=3636729; '07'=3636730; '08'=3636731; '09'=3636733; '10'=3636734; '11'=3636735 }
}
# materiais sem número de aula: reconhecidos por palavra no nome do arquivo (testadas antes do número)
$especiais = @{
  ctb = @( @('b[oô]nus.*(quest|prova)|(quest|prova).*b[oô]nus', 3861039, 'bonus-questoes-prf'),
           @('resum', 3861040, 'bonus-resumao-contran') )
  contran = @( @('1020', 3847440, 'extra-resolucao-1020'),
               @('\b882\b', 3720829, 'extra-resolucao-882'),
               @('esquemat|aula\D{0,3}0?1\s*-?\s*b\b', 2221524, 'aula-01b-ctb-esquematizado') )
  passo = @( @('simulado\D{0,3}0?1\b', 3636727, 'simulado-01'),
             @('simulado\D{0,3}0?2\b', 3636732, 'simulado-02'),
             @('simulado\D{0,3}0?3\b', 3636736, 'simulado-03') )
}

if (-not (Test-Path -LiteralPath $Origem)) { Write-Host "Não encontrei a pasta $Origem." -ForegroundColor Red; exit 1 }
$destino = Join-Path (Join-Path ([Environment]::GetFolderPath('Desktop')) 'PRF-Offline') $pastas[$Curso]
$limite = (Get-Date).AddHours(-$Horas)
$pdfs = @(Get-ChildItem -LiteralPath $Origem -Filter '*.pdf' -File | Where-Object { $_.LastWriteTime -ge $limite })
if ($pdfs.Count -eq 0) { Write-Host "Nenhum PDF baixado nas últimas $Horas horas em $Origem." -ForegroundColor Yellow; exit 0 }

$plano = @()
foreach ($f in $pdfs) {
  $nome = $f.BaseName.ToLowerInvariant()
  $id = $null; $rotulo = $null
  foreach ($e in $especiais[$Curso]) { if ($nome -match $e[0]) { $id = $e[1]; $rotulo = $e[2]; break } }
  if (-not $id -and $nome -match 'aula\D{0,3}(\d{1,2})') {
    $n = '{0:D2}' -f [int]$Matches[1]
    if ($aulas[$Curso].ContainsKey($n)) { $id = $aulas[$Curso][$n]; $rotulo = "aula-$n" }
  }
  if ($id) { $plano += [pscustomobject]@{ Arquivo = $f.Name; Novo = "$rotulo [$id].pdf"; Caminho = $f.FullName } }
  else { $plano += [pscustomobject]@{ Arquivo = $f.Name; Novo = '(não reconhecido: fica em Downloads)'; Caminho = $null } }
}

$plano | Format-Table Arquivo, Novo -AutoSize -Wrap
$ok = @($plano | Where-Object { $_.Caminho })
$repetidos = @($ok | Group-Object Novo | Where-Object { $_.Count -gt 1 })
if ($repetidos.Count -gt 0) {
  Write-Host 'Dois arquivos caíram na mesma aula. Apague o repetido em Downloads e rode de novo:' -ForegroundColor Red
  $repetidos | ForEach-Object { Write-Host "  $($_.Name)" }
  exit 1
}
if (-not $Aplicar) {
  Write-Host "$($ok.Count) de $($plano.Count) PDFs reconhecidos. Nada foi movido." -ForegroundColor Cyan
  Write-Host "Se estiver certo, rode de novo com -Aplicar. Destino: $destino"
  exit 0
}
New-Item -ItemType Directory -Force -Path $destino | Out-Null
$movidos = 0
foreach ($p in $ok) {
  $alvo = Join-Path $destino $p.Novo
  if (Test-Path -LiteralPath $alvo) { Write-Host "Já existe, mantive o anterior: $($p.Novo)" -ForegroundColor Yellow; continue }
  Move-Item -LiteralPath $p.Caminho -Destination $alvo
  $movidos++
}
Write-Host "$movidos PDFs movidos para $destino." -ForegroundColor Green
Write-Host 'Agora abra o Meu Espaço e use Material › Conectar pasta, escolhendo a pasta PRF-Offline.'
