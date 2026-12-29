# Собирает из файлов папки manba одну программу Xotira.ps1 и открывает её.
#   yigish.bat        собрать и открыть
#   sinov.bat         то же с имитацией телефона: настоящий Android не нужен
#   yigish.bat jim    только собрать
param([string]$tur = '')
$ErrorActionPreference = 'Stop'
$manba = Join-Path $PSScriptRoot 'manba'; $sinov = ($tur -eq 'sinov')
function Oqi([string]$nom) { return ([IO.File]::ReadAllText((Join-Path $manba $nom)) -replace "`r`n", "`n").TrimEnd("`n") }

try {
    # XAML: <!--#имя#--> заменяется куском из belgilar.xaml, <!--#файл.xaml#--> файлом
    $kusok = @{}
    foreach ($x in [regex]::Matches((Oqi 'belgilar.xaml'), '(?s)<!-- #(\w+)#[^\n]*-->\n(.*?)(?=\n<!-- #\w+#|\z)')) { $kusok[$x.Groups[1].Value] = $x.Groups[2].Value.TrimEnd() }
    function Qoy([string]$matn, [string]$qayerda) {
        $r = New-Object Text.StringBuilder; $k = 0
        foreach ($x in [regex]::Matches($matn, '<!--#([\w.]+)#-->')) {
            $n = $x.Groups[1].Value; [void]$r.Append($matn.Substring($k, $x.Index - $k)); $k = $x.Index + $x.Length
            if ($n.EndsWith('.xaml')) { [void]$r.Append((Qoy (Oqi $n) $n)) } elseif ($kusok.ContainsKey($n)) { [void]$r.Append((Qoy $kusok[$n] 'belgilar.xaml')) } else { throw "${qayerda}: нет куска «$n»" }
        }
        return $r.Append($matn.Substring($k)).ToString()
    }
    $ns = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" xmlns:shell="clr-namespace:System.Windows.Shell;assembly=PresentationFramework"'
    function Tekshir([string]$nom, [string]$matn) {
        try { [void][xml]$matn } catch { $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }; throw "${nom}: ошибка разметки. $($e.Message)" }
    }
    foreach ($f in Get-ChildItem -LiteralPath $manba -Filter *.xaml) { $t = Oqi $f.Name; if ($t -notmatch '<Window ') { $t = "<w $ns>$t</w>" }; Tekshir $f.Name $t }
    $oyna = Qoy (Oqi 'oyna.xaml') 'oyna.xaml'; $zastavka = Qoy (Oqi 'zastavka.xaml') 'zastavka.xaml'

    # ranglar.ps1: в обеих темах одни и те же имена; каждый @Цвет@ из разметки должен там быть
    . ([scriptblock]::Create((Oqi 'ranglar.ps1')))
    foreach ($k in $Light.Keys) { if (-not $Dark.ContainsKey($k)) { throw "ranglar.ps1: в тёмной теме нет цвета $k" } }
    foreach ($x in [regex]::Matches($oyna, '@(\w+)@')) { if (-not $Light.ContainsKey($x.Groups[1].Value)) { throw "В ranglar.ps1 нет цвета $($x.Groups[1].Value)" } }

    # C#: строки using собираются наверх, остальное идёт подряд
    $usings = New-Object Collections.ArrayList; $kod = New-Object Collections.ArrayList
    foreach ($f in $(if ($sinov) { '..\sinov\telefon_sinov.cs' } else { 'telefon.cs' }), 'seans.cs', 'sana.cs', 'harakat.cs') {
        foreach ($l in (Oqi $f) -split "`n") { if ($l -match '^using [\w.= ]+;') { if ($usings -notcontains $l) { [void]$usings.Add($l) } } else { [void]$kod.Add($l) } }
    }
    $kod = ($usings -join "`n") + "`n" + ($kod -join "`n")
    foreach ($x in @('oyna.xaml', $oyna), @('zastavka.xaml', $zastavka), @('C#', $kod)) { if ($x[1] -match "(?m)^'@") { throw "$($x[0]): строка не может начинаться с '@" } }

    $matn = (Oqi 'boshlash.ps1').Replace('##zastavka.xaml##', $zastavka).Replace('##kod##', $kod) + "`n`n" + (Oqi 'nusxalash.ps1') + "`n`n" + (Oqi 'oyna.ps1').Replace('##ranglar.ps1##', (Oqi 'ranglar.ps1')).Replace('##oyna.xaml##', $oyna) + "`n"
    if ($sinov) {   # свои настройки и папка, чтобы не задеть установленную программу
        $matn = $matn.Replace("'XotiraDastur'", "'XotiraSinov'").Replace('function Install-Shortcuts {', 'function Install-Shortcuts { return')
        $matn = [regex]::Replace($matn, "(?m)^(\`$script:stateDir = .*) 'Xotira'", '$1 ''XotiraSinov''').Replace("Folder = `$(if (Test-Path 'D:\')", "Folder = `$(if (`$env:XOTIRA_NATIJA) { `$env:XOTIRA_NATIJA } elseif (Test-Path 'D:\')")
    }
    $belgi = $null; $xato = $null; [void][Management.Automation.Language.Parser]::ParseInput($matn, [ref]$belgi, [ref]$xato)
    $nom = Join-Path $PSScriptRoot $(if ($sinov) { 'Xotira_sinov.ps1' } else { 'Xotira.ps1' })
    if ($xato.Count) { [IO.File]::WriteAllText("$nom.xato.txt", $matn); throw "Ошибка PowerShell в строке $($xato[0].Extent.StartLineNumber) файла $nom.xato.txt: $($xato[0].Message)" }
    $win = $false
    try { $win = ([Environment]::OSVersion.Platform -eq 'Win32NT') } catch {}
    if ($win) {
        $id = [guid]::NewGuid().ToString('N')
        $cs = Join-Path $env:TEMP "xotira-cs-$id.txt"
        $ps = Join-Path $env:TEMP "xotira-cs-$id.ps1"
        try {
            [IO.File]::WriteAllText($cs, $kod, (New-Object Text.UTF8Encoding($true)))
            $csEsc = $cs.Replace("'", "''")
            $probe = @"
`$ErrorActionPreference = 'Stop'
`$code = [IO.File]::ReadAllText('$csEsc')
Add-Type -TypeDefinition `$code -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml -IgnoreWarnings
"@
            [IO.File]::WriteAllText($ps, $probe, (New-Object Text.UTF8Encoding($true)))
            $exe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
            if (-not (Test-Path -LiteralPath $exe)) { $exe = 'powershell.exe' }
            $p = Start-Process -FilePath $exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $ps) -Wait -PassThru -WindowStyle Hidden
            if (-not $p -or $p.ExitCode -ne 0) { throw "C#: ошибка компиляции" }
        } finally {
            Remove-Item -LiteralPath $cs, $ps -Force -ErrorAction SilentlyContinue
        }
    } else { Write-Host 'C#: проверка компиляции пропущена (не Windows)' }
    $tmpNom = "$nom.yangi"
    [IO.File]::WriteAllText($tmpNom, $matn, (New-Object Text.UTF8Encoding($true)))   # BOM обязателен: без него PowerShell 5.1 портит кириллицу
    if ([IO.File]::Exists($nom)) {
        $bak = "$nom.oldingi"
        try { [IO.File]::Replace($tmpNom, $nom, $bak) }
        catch { Move-Item -LiteralPath $tmpNom -Destination $nom -Force }
        Remove-Item -LiteralPath $bak -Force -ErrorAction SilentlyContinue
    } else { [IO.File]::Move($tmpNom, $nom) }
    Write-Host "Готово: $nom"
} catch { Write-Host "НЕ СОБРАНО. $($_.Exception.Message)" -ForegroundColor Red; exit 1 }

if ($tur -eq 'jim') { exit 0 }
if ($sinov) {
    $env:XOTIRA_SINOV = Join-Path $PSScriptRoot 'sinov\telefon'; $env:XOTIRA_NATIJA = Join-Path $PSScriptRoot 'sinov\natija'; New-Item -ItemType Directory -Force -Path $env:XOTIRA_NATIJA | Out-Null
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList '-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $nom + '"')
} else { Start-Process wscript.exe ('"' + (Join-Path $PSScriptRoot 'Xotira.vbs') + '"') }
