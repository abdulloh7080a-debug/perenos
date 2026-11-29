# Xotira - Android rasm va video menejeri
# IMPORT : Android telefon -> D:\<Telefon nomi>\<yyyy-MM-dd>\  (sana bo'yicha, eskilari tepada)
# EKSPORT: kompyuter -> Android telefon
# Telefon USB orqali "Fayl uzatish" (MTP) rejimida ulanadi. Apple qurilmalari ro'yxatga kirmaydi.

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# Ishga tushishda xato bo'lsa - ko'rsatish va faylga yozish (oyna jim yopilib qolmasin)
$script:errLog = Join-Path $(if ($PSScriptRoot) { $PSScriptRoot } else { $env:TEMP }) 'Xotira_xato.txt'
trap {
    $m = "$_`r`n$($_.InvocationInfo.PositionMessage)"
    try { [IO.File]::WriteAllText($script:errLog, $m) } catch {}
    Write-Host $m -ForegroundColor Red
    try { [void][System.Windows.Forms.MessageBox]::Show("Ошибка / Xato:`n`n$m", "Xotira") } catch {}
    exit 1
}

# Qora konsol oynasini dastur ochilgandan keyin yashirish
try {
    Add-Type -Namespace Native -Name Win -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
'@
} catch {}
function Hide-Console { try { [void][Native.Win]::ShowWindow([Native.Win]::GetConsoleWindow(), 0) } catch {} }

$PhotoExt  = @('.jpg','.jpeg','.jfif','.png','.heic','.heif','.gif','.webp','.bmp','.tif','.tiff','.avif',
               '.dng','.raw','.arw','.cr2','.nef','.orf','.rw2')
$VideoExt  = @('.mp4','.mov','.3gp','.3gpp','.3g2','.mkv','.avi','.webm','.m4v','.ts','.mts','.m2ts',
               '.wmv','.flv','.mpg','.mpeg')
$SkipNames = @('.thumbnails','cache','.cache','.kochirish_tmp')   # faqat kichik nusxalar va kesh
$FLAGS     = 4 + 16 + 512 + 1024
$AppleRx   = 'iPhone|iPad|iPod|Apple'

$shell  = New-Object -ComObject Shell.Application
$pcPath = $shell.NameSpace(17).Self.Path
$script:stop       = $false
$script:busy       = $false
$script:expDst     = $null
$script:lastFolder = $null
$script:phones     = @()
$script:seen       = @{}
$script:cfgDir     = if ($PSScriptRoot) { $PSScriptRoot } else { $env:APPDATA }
$script:cfgPath    = Join-Path $script:cfgDir 'Xotira.lang'
$script:lang       = 'ru'
try { if (([string](Get-Content -LiteralPath $script:cfgPath -ErrorAction Stop | Select-Object -First 1)).Trim() -eq 'uz') { $script:lang = 'uz' } } catch {}

# Matn tanlash: L "ruscha" "o'zbekcha"
function L([string]$ru, [string]$uz) { if ($script:lang -eq 'uz') { return $uz }; return $ru }
$script:warned     = @{}

# ================= yordamchi funksiyalar =================

function Pump { [System.Windows.Forms.Application]::DoEvents() }

function Sleep-Pump([int]$ms) {
    $end = (Get-Date).AddMilliseconds($ms)
    while ((Get-Date) -lt $end) { Pump; Start-Sleep -Milliseconds 30 }
}

function Msg([string]$t) { [void][System.Windows.Forms.MessageBox]::Show($form, $t, "Xotira") }

function Log([string]$t) {
    $txtLog.AppendText(("[{0}] {1}`r`n" -f (Get-Date -Format 'HH:mm:ss'), $t))
    Pump
}

function Clean-Name([string]$n) {
    foreach ($c in [IO.Path]::GetInvalidFileNameChars()) { $n = $n.Replace([string]$c, '_') }
    return $n.Trim().TrimEnd('.')
}

function Get-RealName($item) {
    $n = $null
    try { $n = $item.ExtendedProperty("System.FileName") } catch {}
    if (-not $n) { $n = $item.Name }
    return [string]$n
}

function Get-Size($item) {
    $s = $null
    try { $s = $item.ExtendedProperty("System.Size") } catch {}
    if (-not $s) { try { $s = $item.Size } catch {} }
    if (-not $s) { return [int64]0 }
    return [int64]$s
}

function Get-Exts([bool]$p, [bool]$v) {
    $e = @()
    if ($p) { $e += $PhotoExt }
    if ($v) { $e += $VideoExt }
    return $e
}

function Get-Chain($folder) {
    $parts = New-Object System.Collections.ArrayList
    $f = $folder
    for ($i = 0; $i -lt 40 -and $f; $i++) {
        $sp = ''
        try { $sp = $f.Self.Path } catch {}
        if ($sp -eq $pcPath) { break }
        [void]$parts.Insert(0, [string]$f.Title)
        try { $f = $f.ParentFolder } catch { $f = $null }
    }
    return ,$parts
}

function Get-UniquePath([string]$dir, [string]$name) {
    $p = Join-Path $dir $name
    if (-not (Test-Path -LiteralPath $p)) { return $p }
    $b = [IO.Path]::GetFileNameWithoutExtension($name)
    $e = [IO.Path]::GetExtension($name)
    for ($n = 1; ; $n++) {
        $p = Join-Path $dir "$b ($n)$e"
        if (-not (Test-Path -LiteralPath $p)) { return $p }
    }
}

# Kompyuterga ulangan barcha telefonlar (Apple'dan tashqari)
function Get-Phones {
    $r = @()
    foreach ($x in @($shell.NameSpace(17).Items())) {
        if (-not $x.IsFolder -or $x.IsFileSystem) { continue }
        if ($x.Name -match $AppleRx) { continue }
        $r += $x
    }
    return ,$r
}

# Kontakt (.vcf) va SMS/qo'ng'iroqlar zaxirasi (SMS Backup & Restore: sms-*.xml, calls-*.xml)
$script:wantExtra = $false
$ExtraDirName = 'Контакты и SMS'
$ICloudVcf    = 'Контакты_для_iCloud.vcf'

function Get-ExtraKind([string]$name, [string]$rel) {
    $n = $name.ToLower()
    if ($n.EndsWith('.vcf')) { return 'contacts' }
    if ($n.EndsWith('.xml') -and ($n -match '^(sms|calls)-' -or $rel -match 'SMSBackupRestore')) { return 'sms' }
    return $null
}

# QUOTED-PRINTABLE matnni ochish (=D0=90 -> A)
function Decode-QP([string]$v, [string]$charset) {
    $bytes = New-Object System.Collections.Generic.List[byte]
    for ($i = 0; $i -lt $v.Length; $i++) {
        $c = $v[$i]
        if ($c -eq '=' -and ($i + 2) -lt $v.Length -and $v.Substring($i + 1, 2) -match '^[0-9A-Fa-f]{2}$') {
            $bytes.Add([Convert]::ToByte($v.Substring($i + 1, 2), 16)); $i += 2
        } else {
            foreach ($b in [Text.Encoding]::UTF8.GetBytes([string]$c)) { $bytes.Add($b) }
        }
    }
    $enc = [Text.Encoding]::UTF8
    if ($charset) { try { $enc = [Text.Encoding]::GetEncoding($charset) } catch {} }
    return $enc.GetString($bytes.ToArray())
}

# Bitta .vcf faylni o'qib, iCloud tushunadigan vCard 3.0 kartochkalarga aylantirish
function Read-VcfCards([string]$path) {
    $text = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
    $raw = $text -replace "`r`n", "`n" -replace "`r", "`n" -split "`n"
    $logical = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $raw.Count; $i++) {
        $l = $raw[$i]
        if ($l -match '^[ \t]' -and $logical.Count -gt 0) { $logical[$logical.Count - 1] += $l.Substring(1); continue }
        if ($l -match '^[^:]*QUOTED-PRINTABLE[^:]*:') {
            while ($l.EndsWith('=') -and $i + 1 -lt $raw.Count) { $i++; $l = $l.Substring(0, $l.Length - 1) + $raw[$i] }
        }
        $logical.Add($l)
    }
    $cards = @()
    $cur = $null
    foreach ($l in $logical) {
        if ($l -match '^BEGIN:VCARD') { $cur = New-Object System.Collections.Generic.List[string]; continue }
        if ($l -match '^END:VCARD') {
            if ($cur -and $cur.Count) { $cards += ,($cur.ToArray()) }
            $cur = $null; continue
        }
        if ($null -eq $cur -or -not $l.Contains(':')) { continue }
        $k = $l.IndexOf(':')
        $head = $l.Substring(0, $k); $val = $l.Substring($k + 1)
        $parts = $head.Split(';')
        $pname = $parts[0].ToUpper()
        if ($pname -match '^(VERSION|PHOTO|LOGO|SOUND|KEY)$' -or $pname -match '^X-ANDROID') { continue }
        $qp = $false; $cs = $null; $params = @()
        foreach ($p in $parts[1..($parts.Count)]) {
            if (-not $p) { continue }
            if ($p -match '^ENCODING=QUOTED-PRINTABLE$' -or $p -eq 'QUOTED-PRINTABLE') { $qp = $true }
            elseif ($p -match '^CHARSET=(.+)$') { $cs = $Matches[1] }
            elseif ($p -notmatch '=') { $params += "TYPE=$p" }
            else { $params += $p }
        }
        if ($qp) { $val = Decode-QP $val $cs }
        $h = if ($params.Count) { $pname + ';' + ($params -join ';') } else { $pname }
        $cur.Add("${h}:$val")
    }
    return ,$cards
}

# Barcha .vcf fayllarni bitta faylga jamlash, takrorlarni olib tashlash
function Build-ICloudVcf([string]$dir) {
    $out = Join-Path $dir $ICloudVcf
    $files = @(Get-ChildItem -LiteralPath $dir -Filter '*.vcf' -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne $ICloudVcf })
    if ($files.Count -eq 0) { return 0 }
    $seen = @{}
    $sb = New-Object System.Text.StringBuilder
    $count = 0
    foreach ($f in $files) {
        try { $cards = Read-VcfCards $f.FullName } catch { Log (L "ОШИБКА чтения контактов: $($f.Name)" "XATO: kontaktlarni o'qib bo'lmadi: $($f.Name)"); continue }
        foreach ($c in $cards) {
            $fn = ($c | Where-Object { $_ -match '^FN[;:]' } | Select-Object -First 1)
            $n  = ($c | Where-Object { $_ -match '^N[;:]' }  | Select-Object -First 1)
            $tels = @($c | Where-Object { $_ -match '^TEL[;:]' } | ForEach-Object { ($_.Substring($_.IndexOf(':') + 1)) -replace '[^\d+]', '' } | Sort-Object)
            $name = if ($fn) { $fn.Substring($fn.IndexOf(':') + 1).Trim() } else { '' }
            if (-not $name -and $n) { $name = (($n.Substring($n.IndexOf(':') + 1).Split(';') | Where-Object { $_ }) -join ' ').Trim() }
            if (-not $name -and $tels.Count) { $name = $tels[0] }
            if (-not $name) { continue }
            $key = $name.ToLower() + '|' + ($tels -join ',')
            if ($seen.ContainsKey($key)) { continue }
            $seen[$key] = $true
            [void]$sb.Append("BEGIN:VCARD`r`nVERSION:3.0`r`n")
            if (-not $n)  { [void]$sb.Append("N:;$name;;;`r`n") }
            if (-not $fn) { [void]$sb.Append("FN:$name`r`n") }
            foreach ($line in $c) { [void]$sb.Append($line + "`r`n") }
            [void]$sb.Append("END:VCARD`r`n")
            $count++
        }
    }
    [IO.File]::WriteAllText($out, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))
    return $count
}

# Papka (yoki butun telefon) ichidagi barcha rasm/videolarni yig'ish
function Collect-Media($root, $exts) {
    $list  = New-Object System.Collections.ArrayList
    $stack = New-Object System.Collections.Stack
    $stack.Push(@($root, ''))
    while ($stack.Count -gt 0) {
        if ($script:stop) { break }
        $pair = $stack.Pop(); $folder = $pair[0]; $rel = $pair[1]
        if (-not $folder) { continue }
        $lblStatus.Text = (L "Сканирование телефона: $rel   (найдено: $($list.Count))" "Telefon tekshirilmoqda: $rel   (topildi: $($list.Count))")
        Pump
        $items = @()
        try { $items = @($folder.Items()) } catch {}
        foreach ($item in $items) {
            $name = Get-RealName $item
            $ext  = [IO.Path]::GetExtension($name).ToLower()
            if ($item.IsFolder -and -not ($exts -contains $ext) -and $ext -ne '.zip') {
                if ($SkipNames -contains $name) { continue }
                $sub = if ($rel) { "$rel\$(Clean-Name $name)" } else { Clean-Name $name }
                $sf = $null
                try { $sf = $item.GetFolder } catch {}
                $stack.Push(@($sf, $sub))
                continue
            }
            $kind = $null
            if ($exts -contains $ext) { $kind = 'media' }
            elseif ($script:wantExtra) { $kind = Get-ExtraKind $name $rel }
            if ($kind) {
                $cn = Clean-Name $name
                $sz = Get-Size $item
                [void]$list.Add([pscustomobject]@{
                    Item = $item; Rel = $rel; Name = $cn; Size = $sz; Key = "$rel\$cn|$sz"; Kind = $kind
                })
            }
        }
    }
    return ,$list
}

function Wait-FsFile([string]$path, [int64]$size) {
    $limit = 60 + [math]::Ceiling($size / 1MB) * 3
    $sw = [Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt $limit) {
        Sleep-Pump 150
        if (Test-Path -LiteralPath $path) {
            try {
                $fs = [IO.File]::Open($path, 'Open', 'Read', 'None')
                $len = $fs.Length; $fs.Close()
                if ($size -le 0 -or $len -ge $size) { return $true }
            } catch {}
        }
    }
    return $false
}

# Fayl nomidan sana: IMG_20240512_143022, IMG-20240512-WA0001, Screenshot_2024-05-12-14-30-22 ...
function Date-FromName([string]$n) {
    $m = [regex]::Match($n, '((?:19|20)\d{2})[-_.]?(0[1-9]|1[0-2])[-_.]?(0[1-9]|[12]\d|3[01])(?:[-_ T.]?([01]\d|2[0-3])[-_.]?([0-5]\d)[-_.]?([0-5]\d))?')
    if (-not $m.Success) { return $null }
    try {
        $h = 0; $mi = 0; $s = 0
        if ($m.Groups[4].Success) { $h = [int]$m.Groups[4].Value; $mi = [int]$m.Groups[5].Value; $s = [int]$m.Groups[6].Value }
        $d = [datetime]::new([int]$m.Groups[1].Value, [int]$m.Groups[2].Value, [int]$m.Groups[3].Value, $h, $mi, $s)
        if ($d -le (Get-Date).AddDays(1)) { return $d }
    } catch {}
    return $null
}

# Rasm/video olingan sana: 1) rasm ichidagi EXIF sana  2) fayl nomidagi sana  3) telefondagi o'zgartirilgan sana
function Get-MediaDate([string]$path, $it) {
    $d = $null
    try {
        $ns = $shell.NameSpace((Split-Path -Parent $path))
        $fi = $ns.ParseName((Split-Path -Leaf $path))
        if ($fi) {
            foreach ($p in @('System.Photo.DateTaken', 'System.Media.DateEncoded')) {
                $v = $fi.ExtendedProperty($p)
                if ($v) { $d = [datetime]$v; break }
            }
        }
        $fi = $null; $ns = $null
    } catch {}
    if ($d -and ($d.Year -lt 1990 -or $d -gt (Get-Date).AddDays(1))) { $d = $null }
    if (-not $d) { $d = Date-FromName $it.Name }
    if (-not $d) {
        try { $v = $it.Item.ModifyDate; if ($v -and ([datetime]$v).Year -ge 1990) { $d = [datetime]$v } } catch {}
    }
    if (-not $d) { $d = (Get-Item -LiteralPath $path).LastWriteTime }
    return $d
}

function Set-Busy([bool]$b) {
    $script:busy = $b
    foreach ($c in @($btnImp, $btnExp, $btnRefresh, $btnImpDst, $btnExpSrc, $btnExpDst, $cmbPhone)) { $c.Enabled = -not $b }
    $btnStop.Enabled = $b
    $script:stop = $false
    if (-not $b) { $lblStatus.Text = (L "Готово. Нажмите кнопку для импорта." "Tayyor. Import uchun tugmani bosing.") ; $prog.Value = 0 }
}

# ================= IMPORT =================

function Import-One($it, $ctx) {
    $tmp = Join-Path $ctx.Stage $it.Name
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    try { $ctx.StageNs.CopyHere($it.Item, $FLAGS) } catch { return $false }
    if (-not (Wait-FsFile $tmp $it.Size)) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue; return $false }

    if ($it.Kind -ne 'media') {
        New-Item -ItemType Directory -Force -Path $ctx.ExtraDir | Out-Null
        $target = Get-UniquePath $ctx.ExtraDir $it.Name
        for ($t = 0; $t -lt 15; $t++) {
            try { Move-Item -LiteralPath $tmp -Destination $target -ErrorAction Stop; break } catch { Sleep-Pump 300 }
        }
        if (-not (Test-Path -LiteralPath $target)) { return $false }
        [IO.File]::AppendAllText($ctx.Manifest, $it.Key + "`r`n", [Text.Encoding]::UTF8)
        $ctx.Done[$it.Key] = $true
        return $true
    }

    $d = Get-MediaDate $tmp $it
    $dayDir = Join-Path $ctx.Base $d.ToString('yyyy-MM-dd')
    New-Item -ItemType Directory -Force -Path $dayDir | Out-Null
    $target = Get-UniquePath $dayDir ($d.ToString('yyyy-MM-dd_HH-mm-ss') + '_' + $it.Name)

    for ($t = 0; $t -lt 15; $t++) {
        try { Move-Item -LiteralPath $tmp -Destination $target -ErrorAction Stop; break } catch { Sleep-Pump 300 }
    }
    if (-not (Test-Path -LiteralPath $target)) { return $false }
    try { $f = Get-Item -LiteralPath $target; $f.CreationTime = $d; $f.LastWriteTime = $d } catch {}

    [IO.File]::AppendAllText($ctx.Manifest, $it.Key + "`r`n", [Text.Encoding]::UTF8)
    $ctx.Done[$it.Key] = $true
    return $true
}

# Natija: 'ok' | 'nostorage' | 'error'
function Do-ImportPhone($dev) {
    $exts = Get-Exts $chkImpPhoto.Checked $chkImpVideo.Checked
    $script:wantExtra = [bool]$chkImpExtra.Checked
    if ($exts.Count -eq 0 -and -not $script:wantExtra) { Msg (L "Отметьте хотя бы одно: 'Фото', 'Видео' или 'Контакты и SMS'." "Kamida bittasini belgilang: 'Rasm', 'Video' yoki 'Kontaktlar va SMS'."); return 'error' }

    $phone = Clean-Name $dev.Name
    $devFolder = $null
    try { $devFolder = $dev.GetFolder } catch {}
    $storages = @()
    if ($devFolder) { try { $storages = @(@($devFolder.Items()) | Where-Object { $_.IsFolder }) } catch {} }
    if ($storages.Count -eq 0) {
        if (-not $script:warned.ContainsKey($phone)) {
            Log (L "$phone подключён, но память не видна. Разблокируйте телефон и выберите режим USB 'Передача файлов' (File transfer)." "$phone ulangan, lekin xotirasi ko'rinmayapti. Telefon qulfini oching va USB rejimida 'Fayl uzatish' (File transfer) ni tanlang.")
            $script:warned[$phone] = $true
        }
        return 'nostorage'
    }

    $root = $txtImpDst.Text.Trim()
    $base = Join-Path $root $phone
    try { New-Item -ItemType Directory -Force -Path $base -ErrorAction Stop | Out-Null }
    catch { Msg (L "Не удалось создать папку:`n$base" "Papkani yaratib bo'lmadi:`n$base"); return 'error' }

    $ctx = @{
        Base     = $base
        Stage    = (Join-Path $base '.kochirish_tmp')
        Manifest = (Join-Path $base '.kochirilganlar.txt')
        ExtraDir = (Join-Path $base $ExtraDirName)
        Done     = @{}
    }
    Remove-Item -LiteralPath $ctx.Stage -Recurse -Force -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Force -Path $ctx.Stage | Out-Null
    try { (Get-Item -LiteralPath $ctx.Stage -Force).Attributes = 'Directory,Hidden' } catch {}
    $ctx.StageNs = $shell.NameSpace($ctx.Stage)
    if (Test-Path -LiteralPath $ctx.Manifest) {
        foreach ($l in [IO.File]::ReadAllLines($ctx.Manifest)) { if ($l) { $ctx.Done[$l] = $true } }
    } else {
        [IO.File]::WriteAllText($ctx.Manifest, '', [Text.Encoding]::UTF8)
        try { (Get-Item -LiteralPath $ctx.Manifest -Force).Attributes = 'Hidden' } catch {}
    }

    Log (L "ИМПОРТ начат: $phone  ->  $base" "IMPORT boshlandi: $phone  ->  $base")
    $list = Collect-Media $devFolder $exts
    if ($script:stop) { Log (L "Остановлено." "To'xtatildi."); return 'ok' }
    $pending = @($list | Where-Object { -not $ctx.Done.ContainsKey($_.Key) })
    $nMedia = @($list | Where-Object { $_.Kind -eq 'media' }).Count
    $nCont  = @($list | Where-Object { $_.Kind -eq 'contacts' }).Count
    $nSms   = @($list | Where-Object { $_.Kind -eq 'sms' }).Count
    Log (L "Всего на телефоне: $nMedia фото/видео.  Новых (ещё не скопировано): $($pending.Count)" "Telefonda jami: $nMedia rasm/video.  Yangilari (hali nusxalanmagan): $($pending.Count)")
    if ($script:wantExtra) {
        Log (L "Файлов контактов (.vcf): $nCont   |   Резервных копий SMS/звонков: $nSms" "Kontakt fayllari (.vcf): $nCont   |   SMS/qo'ng'iroq zaxiralari: $nSms")
        if ($nCont -eq 0) { Log (L "Контакты не найдены. Сохраните их на телефоне: Контакты -> Меню -> Экспорт -> во внутреннюю память." "Kontaktlar topilmadi. Ularni telefonda saqlang: Kontaktlar -> Menyu -> Eksport -> Ichki xotira.") }
        if ($nSms -eq 0)  { Log (L "Резервная копия SMS не найдена. Сделайте её в приложении 'SMS Backup & Restore' (сохранить на телефон)." "SMS zaxirasi topilmadi. Uni 'SMS Backup & Restore' ilovasida yarating (telefonga saqlash).") }
    }

    $ok = 0
    $failed = New-Object System.Collections.ArrayList
    foreach ($pass in 1, 2) {
        $work = if ($pass -eq 1) { $pending } else { @($failed) }
        if ($pass -eq 2) {
            if ($work.Count -eq 0) { break }
            Log (L "Повторная попытка для $($work.Count) нескопированных файлов..." "Nusxalanmagan $($work.Count) ta fayl uchun qayta urinish...")
            $failed = New-Object System.Collections.ArrayList
        }
        $prog.Maximum = [math]::Max(1, $work.Count); $prog.Value = 0
        $i = 0
        foreach ($it in $work) {
            if ($script:stop) { break }
            $i++; $prog.Value = $i
            $lblStatus.Text = "$phone   $i / $($work.Count)    $($it.Name)"; Pump
            if (Import-One $it $ctx) { $ok++ } else { [void]$failed.Add($it) }
        }
        if ($script:stop) { break }
    }

    Remove-Item -LiteralPath $ctx.Stage -Recurse -Force -ErrorAction SilentlyContinue
    foreach ($it in $failed) { Log (L "НЕ СКОПИРОВАНО: $($it.Rel)\$($it.Name)" "NUSXALANMADI: $($it.Rel)\$($it.Name)") }
    $script:lastFolder = $base
    $had = $list.Count - $pending.Count
    $txt = (L "$phone - ИМПОРТ завершён.`n`nНовых скопировано: $ok`nСкопировано ранее: $had`nНе скопировано: $($failed.Count)`n`nПапка: $base" "$phone - IMPORT tugadi.`n`nYangi nusxalandi: $ok`nAvval nusxalangan: $had`nNusxalanmadi: $($failed.Count)`n`nPapka: $base")
    if ($script:wantExtra -and (Test-Path -LiteralPath $ctx.ExtraDir)) {
        $nc = 0
        try { $nc = Build-ICloudVcf $ctx.ExtraDir } catch { Log (L "ОШИБКА объединения контактов: $_" "XATO: kontaktlarni birlashtirib bo'lmadi: $_") }
        if ($nc -gt 0) {
            Log (L "Контакты объединены: $nc шт. -> $ExtraDirName\$ICloudVcf" "Kontaktlar birlashtirildi: $nc ta -> $ExtraDirName\$ICloudVcf")
            $txt += (L "`n`nКонтакты для iPhone: $nc шт.`nФайл: $ExtraDirName\$ICloudVcf`n(загрузите его на iCloud.com -> Контакты -> Импорт vCard)" "`n`niPhone uchun kontaktlar: $nc ta`nFayl: $ExtraDirName\$ICloudVcf`n(uni iCloud.com -> Kontaktlar -> Import vCard orqali yuklang)")
        }
    }
    if ($script:stop) { $txt = (L "Остановлено.`n`n" "To'xtatildi.`n`n") + $txt }
    Log ($txt -replace "`n+", '  |  ')
    Msg $txt
    return 'ok'
}

function Run-Import($dev) {
    Set-Busy $true
    $r = 'error'
    try { $r = Do-ImportPhone $dev } catch { Log (L "ОШИБКА: $_" "XATO: $_") } finally { Set-Busy $false }
    return $r
}

# Har 3 soniyada telefonlarni tekshirish; yangi ulangan telefon - avtomatik import
function Check-Phones([bool]$doAuto = $false) {
    if ($script:busy) { return }
    $ph = Get-Phones
    $names = @($ph | ForEach-Object { [string]$_.Name })
    $old = @($script:phones | ForEach-Object { [string]$_.Name })
    $script:phones = $ph
    if (($names -join '|') -ne ($old -join '|')) {
        $sel = [string]$cmbPhone.SelectedItem
        $cmbPhone.Items.Clear()
        foreach ($n in $names) { [void]$cmbPhone.Items.Add($n) }
        if ($names.Count -gt 0) {
            $idx = [array]::IndexOf($names, $sel)
            $cmbPhone.SelectedIndex = [math]::Max(0, $idx)
        }
    }
    foreach ($k in @($script:seen.Keys))   { if ($names -notcontains $k) { $script:seen.Remove($k) } }
    foreach ($k in @($script:warned.Keys)) { if ($names -notcontains $k) { $script:warned.Remove($k) } }

    if ($doAuto -and $chkAuto.Checked) {
        foreach ($p in $ph) {
            $n = [string]$p.Name
            if ($script:seen.ContainsKey($n)) { continue }
            $r = Run-Import $p
            if ($r -ne 'nostorage') { $script:seen[$n] = $true }
            if ($script:busy) { return }
        }
    }
}

# ================= EKSPORT =================

function Refresh-Folder($f) {
    try { $n = $shell.NameSpace($f.Self.Path); if ($n) { return $n } } catch {}
    return $f
}

function Find-Item($f, [string]$name, [bool]$wantFolder) {
    foreach ($x in @($f.Items())) {
        if ([bool]$x.IsFolder -eq $wantFolder -and (Get-RealName $x) -eq $name) { return $x }
    }
    return $null
}

function Wait-InFolder($f, [string]$name, [int64]$size) {
    $limit = 60 + [math]::Ceiling($size / 1MB) * 3
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $n = 0
    while ($sw.Elapsed.TotalSeconds -lt $limit) {
        Sleep-Pump 400
        $n++
        $fr = Refresh-Folder $f
        $x = $null
        try { $x = $fr.ParseName($name) } catch {}
        if (-not $x -and ($n % 5 -eq 0)) { $x = Find-Item $fr $name $false }
        if ($x) {
            $s = Get-Size $x
            if ($size -le 0 -or $s -ge $size) { return $true }
        }
    }
    return $false
}

function Get-DestSub($root, [string]$rel) {
    if (-not $rel) { return $root }
    if ($script:dstCache.ContainsKey($rel)) { return $script:dstCache[$rel] }
    $cur = $root; $acc = ''
    foreach ($part in $rel.Split('\')) {
        $acc = if ($acc) { "$acc\$part" } else { $part }
        if ($script:dstCache.ContainsKey($acc)) { $cur = $script:dstCache[$acc]; continue }
        $x = Find-Item $cur $part $true
        if (-not $x) {
            try { $cur.NewFolder($part) } catch {}
            for ($t = 0; $t -lt 40 -and -not $x; $t++) {
                Sleep-Pump 250
                $x = Find-Item (Refresh-Folder $cur) $part $true
            }
        }
        if (-not $x) { return $null }
        $cur = $x.GetFolder
        $script:dstCache[$acc] = $cur
    }
    return $cur
}

function Get-NameMap([string]$rel, $f) {
    if (-not $script:nameCache.ContainsKey($rel)) {
        $m = @{}
        foreach ($x in @($f.Items())) {
            if (-not $x.IsFolder) { $m[(Get-RealName $x).ToLower()] = Get-Size $x }
        }
        $script:nameCache[$rel] = $m
    }
    return $script:nameCache[$rel]
}

function Do-Export {
    $srcPath = $txtExpSrc.Text.Trim()
    if (-not $srcPath -or -not (Test-Path -LiteralPath $srcPath)) { Msg (L "Папка на компьютере не найдена (шаг 1)." "Kompyuterdagi papka topilmadi (1-qadam)."); return }
    if (-not $script:expDst) { Msg (L "Выберите папку на телефоне (шаг 2: 'Выбрать...')." "Telefondagi papkani tanlang (2-qadam: 'Tanlash...')."); return }

    $chain = Get-Chain $script:expDst
    if (($chain -join ' ') -match $AppleRx) {
        Msg (L "Программа не работает с устройствами Apple.`nЧтобы перенести на iPhone: Apple Devices / iTunes -> Фото -> Синхронизация, или iCloud для Windows." "Dastur Apple qurilmalari bilan ishlamaydi.`niPhone'ga o'tkazish uchun: Apple Devices / iTunes -> Rasmlar -> Sinxronlash yoki Windows uchun iCloud.")
        return
    }
    $isFs = $false
    try { $isFs = [bool]$script:expDst.Self.IsFileSystem } catch {}
    if (-not $isFs -and $chain.Count -lt 2) {
        Msg (L "Выберите не сам телефон, а папку внутри него.`nНапример: Internal storage \ DCIM" "Telefonning o'zini emas, ichidagi papkani tanlang.`nMasalan: Internal storage \ DCIM")
        return
    }
    $exts = Get-Exts $chkExpPhoto.Checked $chkExpVideo.Checked
    if ($exts.Count -eq 0) { Msg (L "Отметьте хотя бы одно: 'Фото' или 'Видео'." "Kamida bittasini belgilang: 'Rasm' yoki 'Video'."); return }

    Set-Busy $true
    try {
        $full = (Resolve-Path -LiteralPath $srcPath).ProviderPath
        $srcFolder = $shell.NameSpace($full)
        $script:dstCache  = @{}
        $script:nameCache = @{}

        Log (L "ЭКСПОРТ: $full  ->  $($chain -join ' \ ')" "EKSPORT: $full  ->  $($chain -join ' \ ')")
        $script:wantExtra = $false
        $list = Collect-Media $srcFolder $exts
        Log (L "Найдено на компьютере: $($list.Count) файлов" "Kompyuterda topildi: $($list.Count) ta fayl")
        $prog.Maximum = [math]::Max(1, $list.Count); $prog.Value = 0
        $ok = 0; $skip = 0; $err = 0; $i = 0

        foreach ($it in $list) {
            if ($script:stop) { Log (L "Остановлено." "To'xtatildi."); break }
            $i++; $prog.Value = $i
            $lblStatus.Text = "$i / $($list.Count)    $($it.Name)"; Pump

            $rel = if ($chkExpKeep.Checked) { $it.Rel } else { '' }
            $df = Get-DestSub $script:expDst $rel
            if (-not $df) { $err++; Log (L "ОШИБКА: не удалось создать папку на телефоне: $rel" "XATO: telefonda papka yaratib bo'lmadi: $rel"); continue }

            $names = Get-NameMap $rel $df
            $k = $it.Name.ToLower()
            if ($names.ContainsKey($k)) { $skip++; continue }

            $df.CopyHere($it.Item, $FLAGS)
            if (Wait-InFolder $df $it.Name $it.Size) { $names[$k] = $it.Size; $ok++ }
            else { $err++; Log (L "ОШИБКА: $($it.Name)" "XATO: $($it.Name)") }
        }
        Log (L "ЭКСПОРТ завершён.  Скопировано: $ok  |  Уже было на телефоне: $skip  |  Ошибок: $err" "EKSPORT tugadi.  Nusxalandi: $ok  |  Telefonda bor edi: $skip  |  Xatolar: $err")
        Msg (L "ЭКСПОРТ завершён.`n`nСкопировано: $ok`nУже было на телефоне: $skip`nОшибок: $err" "EKSPORT tugadi.`n`nNusxalandi: $ok`nTelefonda bor edi: $skip`nXatolar: $err")
    } catch {
        Log (L "ОШИБКА: $_" "XATO: $_")
    } finally {
        Set-Busy $false
    }
}

# ================= oyna (zamonaviy dizayn) =================

function RGB([int]$r, [int]$g, [int]$b) { return [System.Drawing.Color]::FromArgb($r, $g, $b) }
$C_Blue    = RGB 22 119 255
$C_BlueDk  = RGB 12 84 200
$C_Navy    = RGB 15 52 120
$C_Green   = RGB 24 166 110
$C_Orange  = RGB 245 140 40
$C_Side    = RGB 243 246 251
$C_Card    = RGB 255 255 255
$C_Line    = RGB 225 230 238
$C_Text    = RGB 30 41 59
$C_Muted   = RGB 110 120 135

function F([float]$size, [string]$style = 'Regular', [string]$name = 'Segoe UI') {
    return New-Object System.Drawing.Font($name, $size, [System.Drawing.FontStyle]$style)
}
$IconFont = 'Segoe MDL2 Assets'

function New-Ctl([string]$type, [int]$x, [int]$y, [int]$w, [int]$h, [string]$text) {
    $c = New-Object "System.Windows.Forms.$type"
    $c.Location = New-Object System.Drawing.Point($x, $y)
    $c.Size     = New-Object System.Drawing.Size($w, $h)
    if ($text) { $c.Text = $text }
    return $c
}

function New-FlatBtn([int]$x, [int]$y, [int]$w, [int]$h, [string]$text, $back, $fore) {
    $b = New-Ctl Button $x $y $w $h $text
    $b.FlatStyle = 'Flat'
    $b.FlatAppearance.BorderSize = 0
    $b.BackColor = $back
    $b.ForeColor = $fore
    $b.Cursor = 'Hand'
    return $b
}

function RoundRect([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

# Katta rangli plitka (ikonka + sarlavha + izoh)
function New-Tile([int]$x, [int]$y, [int]$w, [int]$h, $color, [int]$glyph, [string]$title, [string]$sub, [scriptblock]$action) {
    $p = New-Ctl Panel $x $y $w $h ""
    $p.BackColor = $color
    $p.Cursor = 'Hand'
    $ic = New-Ctl Label 18 16 60 50 ([string][char]$glyph); $ic.Font = F 30 'Regular' $IconFont
    $t  = New-Ctl Label 18 ($h - 66) ($w - 30) 30 $title;  $t.Font = F 14 'Bold'
    $s  = New-Ctl Label 18 ($h - 36) ($w - 30) 24 $sub;    $s.Font = F 9.5
    foreach ($c in @($ic, $t, $s)) { $c.ForeColor = [System.Drawing.Color]::White; $c.BackColor = [System.Drawing.Color]::Transparent; $c.Cursor = 'Hand' }
    $p.Controls.AddRange(@($ic, $t, $s))
    $base = $color
    $light = [System.Drawing.Color]::FromArgb([math]::Min(255, $base.R + 18), [math]::Min(255, $base.G + 18), [math]::Min(255, $base.B + 18))
    foreach ($c in @($p, $ic, $t, $s)) {
        $c.Add_Click($action)
        $c.Add_MouseEnter({ $p.BackColor = $light }.GetNewClosure())
        $c.Add_MouseLeave({ $p.BackColor = $base }.GetNewClosure())
    }
    return $p
}

$defaultRoot = if (Test-Path 'D:\') { 'D:\' } else { Join-Path $env:USERPROFILE 'Pictures' }
$script:devState = 'none'

$form = New-Object System.Windows.Forms.Form
$form.Text = "Xotira"
$form.ClientSize = New-Object System.Drawing.Size(1040, 680)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
$form.WindowState = 'Normal'
$form.ShowInTaskbar = $true
$form.BackColor = $C_Card
$form.Font = F 10

# ---------- yuqori panel ----------
$header = New-Ctl Panel 0 0 1040 64 ""; $header.BackColor = $C_Blue
$logo   = New-Ctl Label 18 12 44 40 ([string][char]0xE8EA); $logo.Font = F 24 'Regular' $IconFont; $logo.ForeColor = 'White'
$title  = New-Ctl Label 62 10 300 28 "Xotira";              $title.Font = F 15 'Bold'; $title.ForeColor = 'White'
$sub    = New-Ctl Label 64 38 320 20 (L "Менеджер фото и видео для Android" "Android uchun rasm va video menejeri"); $sub.Font = F 9; $sub.ForeColor = RGB 210 228 255
$header.Controls.AddRange(@($logo, $title, $sub))
$btnLang = New-FlatBtn 500 16 92 32 (L "O'zbekcha" "Русский") $C_BlueDk ([System.Drawing.Color]::White)
$btnLang.Font = F 9.5 'Bold'; $btnLang.FlatAppearance.MouseOverBackColor = $C_Navy
$header.Controls.Add($btnLang)

$navNames = @((L "Главная" "Bosh sahifa"), (L "Импорт" "Import"), (L "Экспорт" "Eksport"))
$navBtns = @()
for ($n = 0; $n -lt 3; $n++) {
    $b = New-FlatBtn (600 + $n * 145) 0 145 64 $navNames[$n] $C_Blue ([System.Drawing.Color]::White)
    $b.Font = F 11 'Bold'
    $b.FlatAppearance.MouseOverBackColor = $C_BlueDk
    $b.Tag = $n
    $header.Controls.Add($b)
    $navBtns += $b
}

# ---------- chap panel: qurilma kartasi ----------
$side = New-Ctl Panel 0 64 280 616 ""; $side.BackColor = $C_Side

$phonePic = New-Ctl Panel 90 22 100 180 ""; $phonePic.BackColor = $C_Side
$phonePic.Add_Paint({
    param($s, $e)
    $g = $e.Graphics
    $g.SmoothingMode = 'AntiAlias'
    $body = RoundRect 4 2 90 172 16
    $g.FillPath((New-Object System.Drawing.SolidBrush (RGB 40 48 62)), $body)
    $screenColor = switch ($script:devState) { 'ok' { $C_Blue } 'wait' { $C_Orange } default { RGB 150 160 175 } }
    $scr = RoundRect 10 16 78 144 8
    $g.FillPath((New-Object System.Drawing.SolidBrush $screenColor), $scr)
    $g.FillEllipse((New-Object System.Drawing.SolidBrush (RGB 90 100 115)), 44, 6, 7, 7)
    $glyph = switch ($script:devState) { 'ok' { [char]0xE73E } 'wait' { [char]0xE7BA } default { [char]0xE8EA } }
    $fnt = F 22 'Regular' $IconFont
    $sz = $g.MeasureString([string]$glyph, $fnt)
    $g.DrawString([string]$glyph, $fnt, [System.Drawing.Brushes]::White, (49 - $sz.Width / 2), (88 - $sz.Height / 2))
})

$lblDevName  = New-Ctl Label 10 212 260 30 (L "Телефон не подключён" "Telefon ulanmagan"); $lblDevName.Font = F 14 'Bold'; $lblDevName.ForeColor = $C_Text; $lblDevName.TextAlign = 'MiddleCenter'
$lblPhones   = New-Ctl Label 10 244 260 22 (L "Поиск..." "Qidirilmoqda...");  $lblPhones.ForeColor = $C_Muted; $lblPhones.TextAlign = 'MiddleCenter'
$devInfo     = New-Ctl Panel 15 276 250 74 ""; $devInfo.BackColor = $C_Card
$lblDevInfo  = New-Ctl Label 10 8 232 60 (L "Подключите по USB-кабелю" "USB kabel orqali ulang"); $lblDevInfo.Font = F 9; $lblDevInfo.ForeColor = $C_Text
$devInfo.Controls.Add($lblDevInfo)
$lblPick     = New-Ctl Label 15 362 250 20 (L "Подключённые телефоны:" "Ulangan telefonlar:"); $lblPick.ForeColor = $C_Muted; $lblPick.Font = F 9
$cmbPhone    = New-Ctl ComboBox 15 384 250 28 ""; $cmbPhone.DropDownStyle = 'DropDownList'
$btnRefresh  = New-FlatBtn 15 420 250 36 ("  " + [char]0x21BB + (L "  Обновить" "  Yangilash")) $C_Card $C_Blue
$btnRefresh.FlatAppearance.BorderSize = 1; $btnRefresh.FlatAppearance.BorderColor = $C_Blue
$chkAuto     = New-Ctl CheckBox 15 468 250 40 (L "Начинать автоматически при запуске" "Dastur ochilganda avtomatik boshlash"); $chkAuto.Checked = $true; $chkAuto.ForeColor = $C_Text
$lblTip      = New-Ctl Label 15 520 250 80 ((L "Как подключить:`n1) Подключите USB-кабель`n2) Разблокируйте телефон`n3) Выберите 'Передача файлов'" "Qanday ulash:`n1) USB kabelni ulang`n2) Telefon qulfini oching`n3) 'Fayl uzatish' ni tanlang"))
$lblTip.Font = F 9; $lblTip.ForeColor = $C_Muted
$side.Controls.AddRange(@($phonePic, $lblDevName, $lblPhones, $devInfo, $lblPick, $cmbPhone, $btnRefresh, $chkAuto, $lblTip))

# ---------- o'ng qism: sahifalar ----------
$pages = @()
for ($n = 0; $n -lt 3; $n++) {
    $pg = New-Ctl Panel 300 80 720 300 ""; $pg.BackColor = $C_Card; $pg.Visible = ($n -eq 0)
    $pages += $pg
}

# Bosh sahifa
$hTitle = New-Ctl Label 0 0 720 30 (L "Что делаем?" "Nima qilamiz?"); $hTitle.Font = F 14 'Bold'; $hTitle.ForeColor = $C_Text
$tileImp = New-Tile 0   40 225 170 $C_Blue   0xE896 (L "Импорт" "Import")        (L "Телефон -> Компьютер" "Telefon -> Kompyuter")    { if (-not $script:busy) { Start-ManualImport } }
$tileExp = New-Tile 247 40 225 170 $C_Green  0xE898 (L "Экспорт" "Eksport")       (L "Компьютер -> Телефон" "Kompyuter -> Telefon")    { if (-not $script:busy) { Show-Page 2 } }
$tileDir = New-Tile 494 40 225 170 $C_Orange 0xE838 (L "Открыть папку" "Papkani ochish") (L "Сохранённые фото/видео" "Saqlangan rasm/video") { Open-Folder }
$lblHomeDest = New-Ctl Label 0 226 720 24 ""; $lblHomeDest.ForeColor = $C_Muted
$lblHomeHint = New-Ctl Label 0 252 720 44 (L "Фото раскладываются по папкам с датами: старые вверху, новые внизу. Уже скопированные файлы повторно не копируются." "Rasmlar sana papkalariga joylanadi: eskilari tepada, yangilari pastda. Nusxalangan fayllar qayta nusxalanmaydi.")
$lblHomeHint.ForeColor = $C_Muted; $lblHomeHint.Font = F 9
$pages[0].Controls.AddRange(@($hTitle, $tileImp, $tileExp, $tileDir, $lblHomeDest, $lblHomeHint))

# Import sahifasi
$iTitle = New-Ctl Label 0 0 720 30 (L "Импорт: телефон -> компьютер" "Import: telefon -> kompyuter"); $iTitle.Font = F 14 'Bold'; $iTitle.ForeColor = $C_Text
$lbl2      = New-Ctl Label 0 44 720 22 (L "Куда сохранять (внутри будет создана папка с именем телефона):" "Qayerga saqlash (ichida telefon nomi bilan papka ochiladi):"); $lbl2.ForeColor = $C_Muted
$txtImpDst = New-Ctl TextBox 0 70 560 28 $defaultRoot; $txtImpDst.Font = F 11
$btnImpDst = New-FlatBtn 570 68 150 32 (L "Выбрать..." "Tanlash...") $C_Side $C_Text
$chkImpPhoto = New-Ctl CheckBox 0 116 130 26 (L "Фото" "Rasm");  $chkImpPhoto.Checked = $true
$chkImpVideo = New-Ctl CheckBox 140 116 130 26 (L "Видео" "Video"); $chkImpVideo.Checked = $true
$chkImpExtra = New-Ctl CheckBox 280 116 440 26 (L "Контакты и SMS (файлы .vcf и копии SMS Backup)" "Kontaktlar va SMS (.vcf fayllar va SMS Backup zaxiralari)"); $chkImpExtra.Checked = $true
$lblImpEx = New-Ctl Label 0 150 720 40 ((L "Результат:  D:\Имя телефона\2024-05-12\2024-05-12_14-30-22_IMG_1234.jpg`n" "Natija:  D:\Telefon nomi\2024-05-12\2024-05-12_14-30-22_IMG_1234.jpg`n") +
                                         (L "                  D:\Имя телефона\Контакты и SMS\Контакты_для_iCloud.vcf" "              D:\Telefon nomi\Контакты и SMS\Контакты_для_iCloud.vcf"))
$lblImpEx.ForeColor = $C_Muted; $lblImpEx.Font = F 9
$lnkHelp = New-Object System.Windows.Forms.LinkLabel
$lnkHelp.Location = New-Object System.Drawing.Point(0, 192); $lnkHelp.Size = New-Object System.Drawing.Size(720, 22)
$lnkHelp.Text = (L "Как сохранить контакты и SMS на телефоне перед импортом?" "Importdan oldin telefonda kontakt va SMS'ni qanday saqlash kerak?")
$lnkHelp.Add_LinkClicked({
    Msg (L ("КОНТАКТЫ:`n" +
         "Приложение 'Контакты' -> Меню (три точки) -> Управление контактами -> Импорт/экспорт -> Экспорт -> Внутренняя память.`n" +
         "Появится файл .vcf - Xotira найдёт его сам.`n`n" +
         "SMS И ЗВОНКИ:`n" +
         "Установите из Play Маркет приложение 'SMS Backup & Restore' -> Создать резервную копию -> отметьте SMS и звонки -> Сохранить на телефон.`n`n" +
         "Потом подключите телефон и нажмите 'Импорт'.`n`n" +
         "НА iPhone:`n" +
         "Контакты: откройте iCloud.com -> Контакты -> 'Импорт vCard' -> выберите файл Контакты_для_iCloud.vcf.`n" +
         "SMS и звонки на iPhone перенести с компьютера нельзя - они сохраняются на компьютере как резервная копия.`n`n" +
         "Делайте это только с согласия владельца телефона.") `
           ("KONTAKTLAR:`n" +
         "'Kontaktlar' ilovasi -> Menyu (uch nuqta) -> Kontaktlarni boshqarish -> Import/eksport -> Eksport -> Ichki xotira.`n" +
         "Telefonda .vcf fayl paydo bo'ladi - Xotira uni o'zi topadi.`n`n" +
         "SMS VA QO'NG'IROQLAR:`n" +
         "Play Market'dan 'SMS Backup & Restore' ilovasini o'rnating -> Zaxira yaratish -> SMS va qo'ng'iroqlarni belgilang -> Telefonga saqlash.`n`n" +
         "Keyin telefonni ulang va 'Import' ni bosing.`n`n" +
         "iPhone'GA:`n" +
         "Kontaktlar: iCloud.com ni oching -> Kontaktlar -> 'Import vCard' -> Контакты_для_iCloud.vcf faylini tanlang.`n" +
         "SMS va qo'ng'iroqlarni kompyuterdan iPhone'ga o'tkazib bo'lmaydi - ular kompyuterda zaxira bo'lib qoladi.`n`n" +
         "Buni faqat telefon egasining roziligi bilan qiling."))
})
$btnImp = New-FlatBtn 0 220 720 58 ([string][char]0x2193 + (L "   НАЧАТЬ ИМПОРТ" "   IMPORTNI BOSHLASH")) $C_Blue ([System.Drawing.Color]::White)
$btnImp.Font = F 14 'Bold'; $btnImp.FlatAppearance.MouseOverBackColor = $C_BlueDk
$pages[1].Controls.AddRange(@($iTitle, $lbl2, $txtImpDst, $btnImpDst, $chkImpPhoto, $chkImpVideo, $chkImpExtra, $lblImpEx, $lnkHelp, $btnImp))

# Eksport sahifasi
$eTitle = New-Ctl Label 0 0 720 30 (L "Экспорт: компьютер -> телефон" "Eksport: kompyuter -> telefon"); $eTitle.Font = F 14 'Bold'; $eTitle.ForeColor = $C_Text
$lbl3      = New-Ctl Label 0 40 720 22 (L "1. Папка на компьютере:" "1. Kompyuterdagi papka:"); $lbl3.ForeColor = $C_Muted
$txtExpSrc = New-Ctl TextBox 0 64 560 28 $defaultRoot; $txtExpSrc.Font = F 11
$btnExpSrc = New-FlatBtn 570 62 150 32 (L "Выбрать..." "Tanlash...") $C_Side $C_Text
$lbl4      = New-Ctl Label 0 104 720 22 (L "2. Папка на телефоне (например Internal storage \ DCIM):" "2. Telefondagi papka (masalan Internal storage \ DCIM):"); $lbl4.ForeColor = $C_Muted
$txtExpDst = New-Ctl TextBox 0 128 560 28 ""; $txtExpDst.ReadOnly = $true; $txtExpDst.Font = F 11
$btnExpDst = New-FlatBtn 570 126 150 32 (L "Выбрать..." "Tanlash...") $C_Side $C_Text
$chkExpPhoto = New-Ctl CheckBox 0 172 130 26 (L "Фото" "Rasm");  $chkExpPhoto.Checked = $true
$chkExpVideo = New-Ctl CheckBox 140 172 130 26 (L "Видео" "Video"); $chkExpVideo.Checked = $true
$chkExpKeep  = New-Ctl CheckBox 280 172 320 26 (L "Сохранять структуру папок" "Papkalar tuzilishini saqlash")
$btnExp = New-FlatBtn 0 220 720 58 ([string][char]0x2191 + (L "   НАЧАТЬ ЭКСПОРТ" "   EKSPORTNI BOSHLASH")) $C_Green ([System.Drawing.Color]::White)
$btnExp.Font = F 14 'Bold'; $btnExp.FlatAppearance.MouseOverBackColor = RGB 16 140 92
$pages[2].Controls.AddRange(@($eTitle, $lbl3, $txtExpSrc, $btnExpSrc, $lbl4, $txtExpDst, $btnExpDst, $chkExpPhoto, $chkExpVideo, $chkExpKeep, $btnExp))

# ---------- pastki karta: jarayon va yozuvlar ----------
$sep = New-Ctl Panel 300 392 720 1 ""; $sep.BackColor = $C_Line
$lblStatus = New-Ctl Label 300 402 720 24 (L "Готово." "Tayyor."); $lblStatus.ForeColor = $C_Text; $lblStatus.Font = F 10 'Bold'
$prog      = New-Ctl ProgressBar 300 430 720 16 ""
$txtLog    = New-Ctl TextBox 300 456 720 166 ""
$txtLog.Multiline = $true; $txtLog.ScrollBars = 'Vertical'; $txtLog.ReadOnly = $true
$txtLog.BorderStyle = 'FixedSingle'; $txtLog.BackColor = $C_Side; $txtLog.ForeColor = $C_Text
$txtLog.Font = New-Object System.Drawing.Font('Consolas', 9)
$btnStop = New-FlatBtn 300 632 170 36 (L "Остановить" "To'xtatish") (RGB 235 87 87) ([System.Drawing.Color]::White); $btnStop.Enabled = $false
$btnOpen = New-FlatBtn 480 632 200 36 (L "Открыть папку" "Papkani ochish") $C_Side $C_Text

$form.Controls.AddRange(@($header, $side) + $pages + @($sep, $lblStatus, $prog, $txtLog, $btnStop, $btnOpen))

# ---------- funksiyalar ----------
function Show-Page([int]$n) {
    for ($k = 0; $k -lt 3; $k++) {
        $pages[$k].Visible = ($k -eq $n)
        $navBtns[$k].BackColor = if ($k -eq $n) { $C_Navy } else { $C_Blue }
    }
}

function Get-StorageInfo($dev) {
    $lines = @()
    try {
        foreach ($s in @($dev.GetFolder.Items())) {
            if (-not $s.IsFolder) { continue }
            $cap = $null; $free = $null
            try { $cap = $s.ExtendedProperty('System.Capacity'); $free = $s.ExtendedProperty('System.FreeSpace') } catch {}
            if ($cap) { $lines += ((L "{0}:  {1:N0} GB  (свободно {2:N0} GB)" "{0}:  {1:N0} GB  (bo'sh {2:N0} GB)") -f $s.Name, ([double]$cap / 1GB), ([double]$free / 1GB)) }
            else { $lines += [string]$s.Name }
        }
    } catch {}
    return ,$lines
}

function Update-DeviceCard {
    $i = $cmbPhone.SelectedIndex
    if ($i -ge 0 -and $i -lt $script:phones.Count) {
        $p = $script:phones[$i]
        $name = [string]$p.Name
        $lblDevName.Text = $name
        $info = Get-StorageInfo $p
        if ($info.Count -gt 0) {
            $script:devState = 'ok'
            $lblPhones.Text = [string][char]0x25CF + (L " Подключён" " Ulangan"); $lblPhones.ForeColor = $C_Green
            $lblDevInfo.Text = ($info -join "`n")
        } else {
            $script:devState = 'wait'
            $lblPhones.Text = [string][char]0x25CF + (L " 'Передача файлов' не включена" " 'Fayl uzatish' yoqilmagan"); $lblPhones.ForeColor = $C_Orange
            $lblDevInfo.Text = (L "Разблокируйте телефон и выберите режим USB 'Передача файлов' (File transfer)." "Telefon qulfini oching va USB rejimida 'Fayl uzatish' (File transfer) ni tanlang.")
        }
        $lblHomeDest.Text = (L "Сохраняется:  " "Saqlanadi:  ") + (Join-Path $txtImpDst.Text (Clean-Name $name)) + (L "\<дата>\" "\<sana>\")
    } else {
        $script:devState = 'none'
        $lblDevName.Text = (L "Телефон не подключён" "Telefon ulanmagan")
        $lblPhones.Text = (L "Ожидание..." "Kutilmoqda..."); $lblPhones.ForeColor = $C_Muted
        $lblDevInfo.Text = (L "Подключите Android-телефон по USB-кабелю. Устройства Apple не отображаются." "Android telefonni USB kabel orqali ulang. Apple qurilmalari ko'rsatilmaydi.")
        $lblHomeDest.Text = (L "Сохраняется:  " "Saqlanadi:  ") + (Join-Path $txtImpDst.Text (L "<Имя телефона>" "<Telefon nomi>")) + (L "\<дата>\" "\<sana>\")
    }
    $phonePic.Invalidate()
}

function Start-ManualImport {
    $i = $cmbPhone.SelectedIndex
    if ($i -lt 0 -or $i -ge $script:phones.Count) {
        Msg (L "Телефон не найден.`n`n1) Подключите USB-кабель`n2) Разблокируйте телефон`n3) Выберите режим USB 'Передача файлов' (File transfer)`n4) Нажмите 'Обновить'" "Telefon topilmadi.`n`n1) USB kabelni ulang`n2) Telefon qulfini oching`n3) USB rejimida 'Fayl uzatish' (File transfer) ni tanlang`n4) 'Yangilash' ni bosing")
        return
    }
    $p = $script:phones[$i]
    $script:warned.Remove([string]$p.Name)
    $r = Run-Import $p
    if ($r -eq 'nostorage') { Msg (L "Память телефона не видна.`nРазблокируйте телефон и выберите режим USB 'Передача файлов'." "Telefon xotirasi ko'rinmayapti.`nTelefon qulfini oching va USB rejimida 'Fayl uzatish' ni tanlang.") }
    else { $script:seen[[string]$p.Name] = $true }
}

function Open-Folder {
    $p = if ($script:lastFolder -and (Test-Path -LiteralPath $script:lastFolder)) { $script:lastFolder } else { $txtImpDst.Text }
    if (Test-Path -LiteralPath $p) { Start-Process explorer.exe $p } else { Msg (L "Папки пока нет: $p" "Papka hali yo'q: $p") }
}

# ---------- tugmalar ----------
foreach ($b in $navBtns) { $b.Add_Click({ param($s, $e) Show-Page ([int]$s.Tag) }) }
$cmbPhone.Add_SelectedIndexChanged({ if (-not $script:busy) { Update-DeviceCard } })
$txtImpDst.Add_TextChanged({ Update-DeviceCard })
$btnRefresh.Add_Click({ $script:phones = @(); Check-Phones; Update-DeviceCard })
$btnImpDst.Add_Click({
    $fb = New-Object System.Windows.Forms.FolderBrowserDialog
    $fb.SelectedPath = $txtImpDst.Text
    if ($fb.ShowDialog($form) -eq 'OK') { $txtImpDst.Text = $fb.SelectedPath }
})
$btnImp.Add_Click({ Start-ManualImport })
$btnExpSrc.Add_Click({
    $fb = New-Object System.Windows.Forms.FolderBrowserDialog
    $fb.SelectedPath = $txtExpSrc.Text
    if ($fb.ShowDialog($form) -eq 'OK') { $txtExpSrc.Text = $fb.SelectedPath }
})
$btnExpDst.Add_Click({
    $f = $shell.BrowseForFolder(0, (L "Выберите папку на телефоне (например Internal storage \ DCIM):" "Telefondagi papkani tanlang (masalan Internal storage \ DCIM):"), 0, 17)
    if ($f) { $script:expDst = $f; $txtExpDst.Text = ((Get-Chain $f) -join ' \ ') }
})
$btnExp.Add_Click({ Do-Export })
$btnLang.Add_Click({
    if ($script:busy) { Msg (L "Дождитесь окончания копирования." "Nusxalash tugashini kuting."); return }
    $new = if ($script:lang -eq 'uz') { 'ru' } else { 'uz' }
    try { [IO.File]::WriteAllText($script:cfgPath, $new) } catch {}
    $me = if ($PSCommandPath) { $PSCommandPath } else { $MyInvocation.MyCommand.Path }
    Start-Process powershell -ArgumentList @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $me + '"'))
    $form.Close()
})
$btnStop.Add_Click({ $script:stop = $true; $lblStatus.Text = (L "Остановка (ожидание завершения текущего файла)..." "To'xtatilmoqda (joriy fayl tugashi kutilmoqda)...") })
$btnOpen.Add_Click({ Open-Folder })

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 3000
$timer.Add_Tick({
    if ($script:busy) { return }
    $before = ($script:phones | ForEach-Object { [string]$_.Name }) -join '|'
    Check-Phones
    $after = ($script:phones | ForEach-Object { [string]$_.Name }) -join '|'
    if ($before -ne $after -or $script:devState -eq 'wait') { Update-DeviceCard }
})
$form.Add_Shown({
    $form.WindowState = 'Normal'
    $form.TopMost = $true; $form.Activate(); $form.TopMost = $false
    Hide-Console
    Show-Page 0
    Update-DeviceCard
    Check-Phones
    Update-DeviceCard
    Check-Phones $true
    Update-DeviceCard
    $timer.Start()
})
$form.Add_FormClosing({ $script:stop = $true; $timer.Stop() })

try {
    [void]$form.ShowDialog()
} catch {
    [void][System.Windows.Forms.MessageBox]::Show((L "Ошибка: $_" "Xato: $_"), "Xotira")
}
