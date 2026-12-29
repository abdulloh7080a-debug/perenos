$PhotoExt  = @('.jpg','.jpeg','.jfif','.png','.heic','.heif','.gif','.webp','.bmp','.tif','.tiff','.avif',
               '.dng','.raw','.arw','.cr2','.nef','.orf','.rw2')
$VideoExt  = @('.mp4','.mov','.3gp','.3gpp','.3g2','.mkv','.avi','.webm','.m4v','.ts','.mts','.m2ts',
               '.wmv','.flv','.mpg','.mpeg')
$SkipNames = @('.thumbnails','cache','.cache','.trash','.kochirish_tmp','.xotira_tmp')
$script:stop = $false; $script:pause = $false; $script:busy = $false; $script:closing = $false
$script:lastFolder = $null
$script:ids = @(); $script:ph = $null; $script:storages = @(); $script:asked = @{}
$script:srcList = @()
$script:job = ''; $script:want = ''
# Matn tanlash: L "ruscha" "o'zbekcha"
function L([string]$ru, [string]$uz) { if ($script:lang -eq 'uz') { return $uz }; return $ru }
# ================= yordamchi funksiyalar =================


function Sleep-Pump([int]$ms) {
    $fr = New-Object Windows.Threading.DispatcherFrame
    $tm = New-Object Windows.Threading.DispatcherTimer([Windows.Threading.DispatcherPriority]::Normal); $tm.Interval = [TimeSpan]::FromMilliseconds([math]::Max(1, $ms)); $tm.Tag = $fr
    $tm.Add_Tick({ param($s, $e) $s.Stop(); $s.Tag.Continue = $false })
    $tm.Start(); [Windows.Threading.Dispatcher]::PushFrame($fr)
}

function Fmt-Size([double]$b) {
    if ($b -ge 1GB) { return ('{0:N2} ' -f ($b / 1GB)) + (L 'ГБ' 'GB') }
    if ($b -ge 1MB) { return ('{0:N1} ' -f ($b / 1MB)) + (L 'МБ' 'MB') }
    return ('{0:N0} ' -f [math]::Ceiling($b / 1KB)) + (L 'КБ' 'KB')
}

function Clean-Name([string]$n) {
    foreach ($c in [IO.Path]::GetInvalidFileNameChars()) { $n = $n.Replace([string]$c, '_') }
    return $n.Trim().TrimEnd('.')
}

function Get-Exts([bool]$p, [bool]$v) {
    $e = @()
    if ($p) { $e += $PhotoExt }
    if ($v) { $e += $VideoExt }
    return $e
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

# ---- xizmat fayli (nima nusxalangani) rasm papkasida emas, alohida turadi ----
$script:stateDir = Join-Path $(if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { $env:TEMP }) 'Xotira'
$DayRx = '^\d{4}-\d{2}-\d{2}$'

function Get-ManifestPath([string]$base) {
    return (Join-Path $script:stateDir ((Clean-Name $base) + '.txt'))
}

function Get-PartPath([string]$target) {
    $dir = [IO.Path]::GetDirectoryName($target)
    $name = [IO.Path]::GetFileName($target)
    return (Join-Path $dir ('.' + $name + '.xotira-part'))
}

function Clear-PartFiles([string]$dir) {
    if (-not $dir -or -not (Test-Path -LiteralPath $dir)) { return }
    foreach ($f in @(Get-ChildItem -LiteralPath $dir -Force -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -like '*.xotira-part' })) {
        try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop } catch { Log (L "Не удалось удалить недописанный файл: $($f.FullName)" "Chala fayl o‘chirilmadi: $($f.FullName)") }
    }
}

function Complete-Part([string]$part, [string]$target, [long]$expect) {
    if (-not (Test-Path -LiteralPath $part)) { throw (L 'Недописанный файл не найден' 'Chala fayl topilmadi') }
    $got = [long](Get-Item -LiteralPath $part -Force).Length
    if ($expect -ge 0 -and $got -ne $expect) {
        Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
        throw (L "Размер копии не совпал ($got вместо $expect)" "Nusxa hajmi mos kelmadi ($got / $expect)")
    }
    Move-Item -LiteralPath $part -Destination $target -ErrorAction Stop
}

function Get-PhoneMapPath { return (Join-Path $script:stateDir 'telefonlar.json') }

function Read-PhoneMap {
    $map = @{}
    $p = Get-PhoneMapPath
    try {
        if (Test-Path -LiteralPath $p) {
            $j = [IO.File]::ReadAllText($p) | ConvertFrom-Json
            foreach ($x in @($j)) {
                if ($x -and $x.id) { $map[[string]$x.id] = [string]$x.folder }
            }
        }
    } catch { Log (L "Не удалось прочитать список телефонов: $_" "Telefonlar ro‘yxati o‘qilmadi: $_") }
    return $map
}

function Save-PhoneMap($map) {
    try {
        New-Item -ItemType Directory -Force -Path $script:stateDir | Out-Null
        $rows = @()
        foreach ($k in @($map.Keys)) { $rows += [pscustomobject]@{ id = [string]$k; folder = [string]$map[$k] } }
        [IO.File]::WriteAllText((Get-PhoneMapPath), ($rows | ConvertTo-Json), (New-Object System.Text.UTF8Encoding($false)))
    } catch { Log (L "Не удалось сохранить список телефонов: $_" "Telefonlar ro‘yxati saqlanmadi: $_") }
}

function Get-PhoneMapKey {
    if ($script:ph -and $script:ph.Serial) { return [string]$script:ph.Serial }
    $m = ''; $n = ''
    if ($script:ph) { $m = [string]$script:ph.Model; $n = [string]$script:ph.Name }
    return ($m + '|' + $n)
}

function Short-PhoneSuffix([string]$key) {
    $clean = [regex]::Replace([string]$key, '[^A-Za-z0-9]', '')
    if ($clean.Length -ge 4) { return $clean.Substring($clean.Length - 4) }
    $sha = [Security.Cryptography.SHA1]::Create()
    try {
        $b = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes([string]$key))
        return (([BitConverter]::ToString($b) -replace '-', '').Substring(0, 4).ToLower())
    } finally { $sha.Dispose() }
}

# Папка: серийный номер -> имя в %LOCALAPPDATA%\Xotira. Одинаковое имя и другой номер получают короткий суффикс.
function Get-SaveFolderName {
    $key = Get-PhoneMapKey
    $map = Read-PhoneMap
    if ($map.ContainsKey($key) -and $map[$key]) { return [string]$map[$key] }
    $baseName = Clean-Name $script:ph.Name
    if (-not $baseName) { $baseName = Clean-Name (Get-PhoneTitle) }
    if (-not $baseName) { $baseName = 'Android' }
    $used = @{}
    foreach ($v in @($map.Values)) { if ($v) { $used[([string]$v).ToLower()] = $true } }
    $folder = $baseName
    $taken = $used.ContainsKey($folder.ToLower())
    if (-not $taken) {
        foreach ($k in @($map.Keys)) { if ($k -ne $key -and ([string]$map[$k]).ToLower() -eq $folder.ToLower()) { $taken = $true; break } }
    }
    if ($taken) {
        $suf = Short-PhoneSuffix $key
        $folder = "$baseName ($suf)"
        $n = 2
        while ($used.ContainsKey($folder.ToLower())) { $folder = "$baseName ($suf-$n)"; $n++ }
    }
    $map[$key] = $folder
    Save-PhoneMap $map
    return $folder
}

function Get-PartialStorePath {
    return (Join-Path $script:stateDir ('chala-' + (Clean-Name (Get-PhoneKey)) + '.txt'))
}

function Save-PartialName([string]$name) {
    $p = Get-PartialStorePath
    try {
        New-Item -ItemType Directory -Force -Path $script:stateDir | Out-Null
        if ($name) { [IO.File]::WriteAllText($p, $name, (New-Object System.Text.UTF8Encoding($false))) }
        elseif (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force }
    } catch { Log (L "Не удалось запомнить недописанный файл: $_" "Chala fayl eslab qolinmadi: $_") }
}

function Read-PartialName {
    $p = Get-PartialStorePath
    try { if (Test-Path -LiteralPath $p) { return ([IO.File]::ReadAllText($p)).Trim() } } catch {}
    return $null
}

function New-DoneKey($it) {
    $sid = [string]$it.Store
    if (-not $sid) { $sid = '0' }
    return ('sid:' + $sid + '|' + [string]$it.Key).ToLower()
}

function Old-DoneKey($it) { return (Norm-Key ([string]$it.Key)) }

function Test-DoneKey($it, $ctx) {
    return ($ctx.Done.ContainsKey((New-DoneKey $it)) -or $ctx.Done.ContainsKey((Old-DoneKey $it)))
}

function Add-DoneKey($it, $ctx) {
    $nk = New-DoneKey $it
    [IO.File]::AppendAllText($ctx.Manifest, $nk + "`r`n", (New-Object System.Text.UTF8Encoding($false)))
    $ctx.Done[$nk] = $true
    $ctx.Done[(Old-DoneKey $it)] = $true
}

function Get-BestStorage {
    $best = $null; $bestFree = [double]-1
    foreach ($s in @($script:storages)) {
        $f = [double]0
        try { $script:ph.StartFree($s.Id); Wait-Op $script:ph; $f = [double]$script:ph.PickFree } catch { $f = 0 }
        if ($null -eq $best -or $f -gt $bestFree) { $best = $s; $bestFree = $f }
    }
    if (-not $best -and $script:storages.Count) { $best = $script:storages[0]; $bestFree = [double]$script:ph.Left }
    return @{ St = $best; Free = $bestFree }
}

function Get-ExtraDir([string]$base) { return "$base - $ExtraDirName" }

function Move-Unique([string]$src, [string]$dir, [string]$name) {
    Move-Item -LiteralPath $src -Destination (Get-UniquePath $dir $name) -Force -ErrorAction Stop
}

# Eski ko'rinishdagi telefon papkasini yangilash: sana papkalari ichidagi hamma fayl bitta papkaga chiqadi.
# Hech bir rasm o'chirilmaydi, faqat ko'chiriladi; faqat bo'shab qolgan sana papkasi olib tashlanadi.
function Update-PhoneFolder([string]$base) {
    $moved = 0
    if (-not (Test-Path -LiteralPath $base)) { return 0 }
    New-Item -ItemType Directory -Force -Path $script:stateDir | Out-Null

    $old = Join-Path $base '.kochirilganlar.txt'
    if (Test-Path -LiteralPath $old) {
        $txt = [IO.File]::ReadAllText($old)
        if ($txt -and -not $txt.EndsWith("`n")) { $txt += "`r`n" }
        [IO.File]::AppendAllText((Get-ManifestPath $base), $txt, (New-Object System.Text.UTF8Encoding($false)))
        Remove-Item -LiteralPath $old -Force
    }

    $oldExtra = Join-Path $base $ExtraDirName
    if (Test-Path -LiteralPath $oldExtra) {
        $newExtra = Get-ExtraDir $base
        if (-not (Test-Path -LiteralPath $newExtra)) { Move-Item -LiteralPath $oldExtra -Destination $newExtra }
        else {
            foreach ($f in @(Get-ChildItem -LiteralPath $oldExtra -File -Force)) { Move-Unique $f.FullName $newExtra $f.Name }
            if (@(Get-ChildItem -LiteralPath $oldExtra -Force).Count -eq 0) { Remove-Item -LiteralPath $oldExtra -Force }
        }
    }

    foreach ($d in @(Get-ChildItem -LiteralPath $base -Directory | Where-Object { $_.Name -match $DayRx } | Sort-Object Name)) {
        foreach ($f in @(Get-ChildItem -LiteralPath $d.FullName -File -Force)) {
            if (@('thumbs.db', 'desktop.ini') -contains $f.Name.ToLower()) { Remove-Item -LiteralPath $f.FullName -Force; continue }
            $n = $f.Name
            if ($n -notmatch '^\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}_') { $n = $f.LastWriteTime.ToString('yyyy-MM-dd_HH-mm-ss') + '_' + $n }
            try { Move-Unique $f.FullName $base $n; $moved++ } catch { Log (L "Не удалось переместить: $($f.FullName)" "Ko'chirib bo'lmadi: $($f.FullName)") }
            if ($moved % 25 -eq 0) { $wS.Text = (L "Собираю фото в одну папку: $moved" "Rasmlar bitta papkaga yig'ilmoqda: $moved"); Pump }
        }
        if (@(Get-ChildItem -LiteralPath $d.FullName -Force).Count -eq 0) { Remove-Item -LiteralPath $d.FullName -Force }
    }
    return $moved
}

# ================= telefon =================

function Close-Phone {
    if ($script:ph) { try { $script:ph.Close() } catch {} }
    $script:ph = $null; $script:storages = @()
}

function Get-StorageList {
    $r = @()
    if ($script:ph) { try { $p = $script:ph; $p.StartLook(); Wait-Op $p; $r = @($p.Items) } catch {} }
    return ,$r
}

function Connect-Phone([string]$id) {
    Close-Phone; $p = New-Object XPhone
    if ($script:pPlug -eq 'off' -and $script:page -ne 'Set') { Set-Phone $script:pScr 'on' }   # kabel darrov kiradi, telefon o'qilishini kutmaydi
    try { $p.StartOpen($id); Wait-Op $p; $script:ph = $p; $script:storages = @($p.Items); return $true } catch { $p.Close(); return $false }
}
# Telefon bilan ish yonma-yon oqimda ketadi: tugashini kutamiz, oyna shu paytda jonli turadi. $size berilsa - fayl jarayoni ko'rsatib boriladi
function Wait-Op($p, [double]$size = -1) {
    $t0 = 0
    while ($p.Wait(120)) {
        if ($script:closed) { throw 'closed' }
        if ($size -ge 0) { Step-File $p.Moved $size; if ($script:pause -and -not $script:stop) { $p.Rest = $true; Wait-Pause; $p.Rest = $false } }
        if ($script:stop -and $script:job -eq 'save') {
            $p.Cancel(); if (-not $t0) { $t0 = [Environment]::TickCount }
            elseif ([math]::Abs([Environment]::TickCount - $t0) -gt 8000) { Close-Phone; throw (L 'Телефон не отвечает' 'Telefon javob bermayapti') }
        }
    }
    $p.End()
}

function Is-Apple([string]$n) { return ($n -match 'iPhone|iPad|iPod|Apple') }

function Get-PhoneIds {
    $r = @()
    foreach ($i in [XDev]::Found) { if (-not (Is-Apple ([XDev]::NameOf($i)))) { $r += $i } }
    return ,$r
}

# Samsung kodi -> hammaga tanish nomi
$Galaxy = @{ G950 = 'S8'; G955 = 'S8+'; G960 = 'S9'; G965 = 'S9+'; G970 = 'S10e'; G973 = 'S10'; G975 = 'S10+'; G977 = 'S10 5G'; G980 = 'S20'; G981 = 'S20'; G985 = 'S20+'; G986 = 'S20+'; G988 = 'S20 Ultra'; G780 = 'S20 FE'; G781 = 'S20 FE'; G991 = 'S21'; G996 = 'S21+'; G998 = 'S21 Ultra'; G990 = 'S21 FE'; S901 = 'S22'; S906 = 'S22+'; S908 = 'S22 Ultra'; S911 = 'S23'; S916 = 'S23+'; S918 = 'S23 Ultra'; S711 = 'S23 FE'; S921 = 'S24'; S926 = 'S24+'; S928 = 'S24 Ultra'; S721 = 'S24 FE'; S931 = 'S25'; S936 = 'S25+'; S938 = 'S25 Ultra'; S937 = 'S25 Edge'; N970 = 'Note10'; N975 = 'Note10+'; N980 = 'Note20'; N981 = 'Note20'; N985 = 'Note20 Ultra'; N986 = 'Note20 Ultra'; F926 = 'Z Fold3'; F936 = 'Z Fold4'; F946 = 'Z Fold5'; F956 = 'Z Fold6'; F966 = 'Z Fold7'; F711 = 'Z Flip3'; F721 = 'Z Flip4'; F731 = 'Z Flip5'; F741 = 'Z Flip6'; F766 = 'Z Flip7'; A025 = 'A02s'; A035 = 'A03'; A037 = 'A03s'; A045 = 'A04'; A047 = 'A04s'; A055 = 'A05'; A057 = 'A05s'; A065 = 'A06'; A105 = 'A10'; A107 = 'A10s'; A115 = 'A11'; A125 = 'A12'; A127 = 'A12'; A135 = 'A13'; A136 = 'A13'; A137 = 'A13'; A145 = 'A14'; A146 = 'A14'; A155 = 'A15'; A156 = 'A15'; A165 = 'A16'; A166 = 'A16'; A205 = 'A20'; A207 = 'A20s'; A217 = 'A21s'; A225 = 'A22'; A226 = 'A22'; A235 = 'A23'; A236 = 'A23'; A245 = 'A24'; A256 = 'A25'; A266 = 'A26'; A305 = 'A30'; A307 = 'A30s'; A315 = 'A31'; A325 = 'A32'; A326 = 'A32'; A336 = 'A33'; A346 = 'A34'; A356 = 'A35'; A366 = 'A36'; A505 = 'A50'; A507 = 'A50s'; A515 = 'A51'; A516 = 'A51'; A525 = 'A52'; A526 = 'A52'; A528 = 'A52s'; A536 = 'A53'; A546 = 'A54'; A556 = 'A55'; A566 = 'A56'; A705 = 'A70'; A715 = 'A71'; A716 = 'A71'; A725 = 'A72'; A736 = 'A73' }
# Modeli va nomi: "samsung SM-G970N"
function Get-PhoneTitle {
    $m = ([string]$script:ph.Model).Trim(); $k = ([string]$script:ph.Maker).Trim()
    if (-not $m) { return $script:ph.Name }
    if ($m -match '^SM-([A-Z]\d{3})' -and $Galaxy.ContainsKey($Matches[1])) { return 'Galaxy ' + $Galaxy[$Matches[1]] }
    if ($k) { $k = $k.Substring(0, 1).ToUpper() + $k.Substring(1) }
    if ($k -and -not $m.ToLower().StartsWith($k.ToLower())) { return "$k $m" }
    return $m
}

# Papka ichini o'qish (oyna qotib qolmasdan)
function Read-Folder([string]$id) {
    $p = $script:ph; $p.StartList($id); Wait-Op $p
    return ,$p.Items
}

# Telefon ulanib, xotirasi ochilguncha kutadi. $key bo'lsa - faqat o'sha telefonni. $false = foydalanuvchi to'xtatdi
function Get-PhoneKey { if ($script:ph.Serial) { return $script:ph.Serial }; return ($script:ph.Name + '|' + $script:ph.Model) }

function Wait-Phone([string]$key, [string]$why) {
    $script:pWatch.Stop()
    while (-not $script:stop) {
        $hint = ''; $sc = 'off'
        foreach ($i in (Get-PhoneIds)) {
            $sc = 'lock'
            if (-not $script:ph -or $script:ph.Id -ne $i) { if (-not (Connect-Phone $i)) { continue } }
            else { $script:storages = Get-StorageList }
            if ($key -and (Get-PhoneKey) -ne $key) { $hint = (L "Это другой телефон. Подключите тот, с которого начали." "Bu boshqa telefon. Boshlagan telefoningizni ulang."); Close-Phone; continue }
            if ($script:storages.Count -gt 0) {
                $script:ids = Get-PhoneIds; $script:asked[$script:ph.Id] = $true
                Update-DeviceCard; $script:pWatch.Start()
                return $true
            }
            $hint = (L "Телефон вижу. Разблокируйте его и нажмите «Разрешить»." "Telefon ko'rindi. Qulfini oching va «Ruxsat berish» ni bosing.")
        }
        Show-Wait $why $hint $sc
        Sleep-Pump 700
    }
    return $false
}

function Test-Alive {
    if (-not $script:ph) { return $false }
    [XDev]::Hold = $false; $t0 = [XDev]::Turn; $n0 = 0
    while ([XDev]::Turn -lt $t0 + 2 -and $n0 -lt 100 -and -not $script:closed) { Sleep-Pump 30; $n0++ }
    if ((Get-PhoneIds) -notcontains $script:ph.Id) { return $false }
    return ((Get-StorageList).Count -gt 0)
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

# Telefondagi barcha rasm/videolarni yig'ish
function Collect-Media($exts) {
    $list  = New-Object System.Collections.ArrayList
    $stack = New-Object System.Collections.Stack
    foreach ($s in $script:storages) { $stack.Push(@($s.Id, [string](Clean-Name $s.Name), [string]$s.Id)) }
    while ($stack.Count -gt 0) {
        Wait-Pause
        if ($script:stop) { break }
        $pair = $stack.Pop(); $rel = $pair[1]; $store = $pair[2]
        Show-Wait (L "Ищу фото и видео" "Rasm va videolar qidirilmoqda") ((L "Найдено: $($list.Count)" "Topildi: $($list.Count)") + "`n$rel") 'on'
        $nx = 0
        foreach ($x in (Read-Folder $pair[0])) {
            if (++$nx % 150 -eq 0) { Pump }
            if (-not $x.Name) { continue }
            $cn = Clean-Name $x.Name
            if ($x.IsFolder) {
                if ($SkipNames -notcontains $x.Name) { $stack.Push(@($x.Id, "$rel\$cn", $store)) }
                continue
            }
            $ext = [IO.Path]::GetExtension($x.Name).ToLower()
            $kind = $null
            if ($exts -contains $ext) { $kind = 'media' }
            elseif ($script:wantExtra) { $kind = Get-ExtraKind $x.Name $rel }
            if ($kind) {
                [void]$list.Add([pscustomobject]@{ Id = $x.Id; Rel = $rel; Name = $cn; Size = $x.Size; Date = $x.Date; Key = "$rel\$cn|$($x.Size)"; Kind = $kind; Store = $store })
            }
        }
    }
    return ,$list
}

# Xotira nomi (Phone / Internal storage) o'zgarishi mumkin - kalitda hisobga olinmaydi
function Norm-Key([string]$k) { $i = $k.IndexOf('\'); if ($i -gt 0) { return $k.Substring($i + 1).ToLower() }; return $k.ToLower() }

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

# Rasm/video olingan sana: 1) fayl ichidagi  2) nomidagi  3) $fallback (o'zgartirilgan vaqt)
function Get-MediaDate([string]$path, [string]$name, [datetime]$fallback) {
    $d = [datetime]::MinValue
    $ext = [IO.Path]::GetExtension($name).ToLower()
    if ($VideoExt -contains $ext) {
        try {
            $fi = $(if (-not $script:shell) { $script:shell = New-Object -ComObject Shell.Application }; $script:shell).NameSpace((Split-Path -Parent $path)).ParseName((Split-Path -Leaf $path))
            $v = $fi.ExtendedProperty('System.Media.DateEncoded')
            if ($v) { $d = ([datetime]$v); if ($d.Kind -eq 'Utc') { $d = $d.ToLocalTime() } }
        } catch {}
    } else { try { $d = [XExif]::Find($path) } catch {} }
    if ($d.Year -ge 1990 -and $d -le (Get-Date).AddDays(1)) { return $d }
    $n = Date-FromName $name
    if ($n) {
        if ($n.TimeOfDay.Ticks -eq 0 -and $fallback.Date -eq $n.Date) { return $fallback }
        return $n
    }
    if ($fallback.Year -ge 1990) { return $fallback }
    return (Get-Item -LiteralPath $path -Force).LastWriteTime
}

# ================= TELEFON -> KOMPYUTER =================

function Save-One($it, $ctx) {
    if (Test-DoneKey $it $ctx) { return $true }
    $tmp = Join-Path $ctx.Stage 'fayl.tmp'
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    $p = $script:ph; $p.StartRead($it.Id, $tmp); Wait-Op $p $it.Size; $got = $p.Moved
    if ($p.Cut) { return $false }
    if ($it.Size -gt 0 -and $it.Size -lt 4294967295 -and $got -ne $it.Size) { return $false }

    if ($it.Kind -ne 'media') {
        New-Item -ItemType Directory -Force -Path $ctx.ExtraDir | Out-Null
        $target = Get-UniquePath $ctx.ExtraDir $it.Name
        $part = Get-PartPath $target
        Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
        Move-Item -LiteralPath $tmp -Destination $part -ErrorAction Stop
        Complete-Part $part $target ([long]$got)
    } else {
        $real = Join-Path $ctx.Stage ('fayl' + [IO.Path]::GetExtension($it.Name))
        Remove-Item -LiteralPath $real -Force -ErrorAction SilentlyContinue
        Move-Item -LiteralPath $tmp -Destination $real -ErrorAction Stop
        $d = Get-MediaDate $real $it.Name $it.Date
        $target = Get-UniquePath $ctx.Base ($d.ToString('yyyy-MM-dd_HH-mm-ss') + '_' + $it.Name)
        $part = Get-PartPath $target
        Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
        $done = $false
        if ($ctx.AddDate) {
            # sanasi yo'q rasm (WhatsApp, skrinshot): nusxaga sana yoziladi - iPhone galereyasida ham tartib saqlanadi
            $skip = 0; $pre = $null
            try { $pre = [XExif]::Prefix($real, $d, [ref]$skip) } catch {}
            if ($pre) {
                try {
                    [XExif]::Copy($real, $part, $pre, $skip)
                    $expect = [long]$pre.Length + [long](Get-Item -LiteralPath $real -Force).Length - [long]$skip
                    Complete-Part $part $target $expect
                    Remove-Item -LiteralPath $real -Force
                    $done = $true
                } catch {
                    Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
                    throw
                }
            }
        }
        if (-not $done) {
            $expect = [long](Get-Item -LiteralPath $real -Force).Length
            Move-Item -LiteralPath $real -Destination $part -ErrorAction Stop
            Complete-Part $part $target $expect
        }
        $script:lastSaved = $target
        try { $f = Get-Item -LiteralPath $target -Force; $f.CreationTime = $d; $f.LastWriteTime = $d } catch {}
    }
    Add-DoneKey $it $ctx
    return $true
}

function Do-Save {
    $exts = Get-Exts $script:S.Photo $script:S.Video
    $script:wantExtra = [bool]$script:S.Extra
    if ($exts.Count -eq 0 -and -not $script:wantExtra) { Msg (L "В настройках выключены и фото, и видео, и контакты. Включите хотя бы одно." "Sozlamalarda rasm, video va kontaktlar o'chirilgan. Kamida bittasini yoqing."); return }
    if (-not (Wait-Phone '' (L "Жду телефон" "Telefon kutilmoqda"))) { return }

    $key = Get-PhoneKey; $title = Get-PhoneTitle
    $phone = Get-SaveFolderName
    $root = $script:S.Folder
    $base = Join-Path $root $phone
    try { New-Item -ItemType Directory -Force -Path $base -ErrorAction Stop | Out-Null }
    catch { Msg (L "Не удалось создать папку:`n$base" "Papkani yaratib bo'lmadi:`n$base"); return }
    $script:lastFolder = $base
    Clear-PartFiles $base
    Clear-PartFiles (Get-ExtraDir $base)
    $ctx = @{ Base = $base; Stage = (Join-Path $root '.xotira_tmp'); Manifest = (Get-ManifestPath $base); ExtraDir = (Get-ExtraDir $base); Done = @{}; AddDate = [bool]$script:S.AddDate }
    Remove-Item -LiteralPath $ctx.Stage -Recurse -Force -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Force -Path $ctx.Stage | Out-Null
    try { (Get-Item -LiteralPath $ctx.Stage -Force).Attributes = 'Directory,Hidden' } catch {}
    $ok = 0; $had = 0; $total = 0; $first = $true; $failed = @()
    try {
        [void](Update-PhoneFolder $base)
        # papka bo'shatilgan bo'lsa - hammasini qaytadan olish
        if (-not (Get-ChildItem -LiteralPath $base -File | Select-Object -First 1) -and -not (Test-Path -LiteralPath $ctx.ExtraDir)) { Remove-Item -LiteralPath $ctx.Manifest -Force -ErrorAction SilentlyContinue }
        if (Test-Path -LiteralPath $ctx.Manifest) {
            foreach ($l in [IO.File]::ReadAllLines($ctx.Manifest)) {
                if (-not $l) { continue }
                if ($l.StartsWith('sid:')) { $ctx.Done[$l.ToLower()] = $true } else { $ctx.Done[(Norm-Key $l)] = $true }
            }
        }

        while (-not $script:stop) {
            $lost = $false; $failed = @()
            Start-Progress (L "Сохраняю с $title" "$title dan saqlanmoqda") @()
            try { $list = Collect-Media $exts } catch { if (Test-Alive) { throw }; $lost = $true }
            if ($script:stop) { break }
            if (-not $lost) {
                $work = @($list | Where-Object { -not (Test-DoneKey $_ $ctx) })
                $total = $list.Count
                if ($first) { $had = $total - $work.Count; $first = $false }
                $need = [double]0; foreach ($x in $work) { $need += $x.Size }
                $free = [double]::MaxValue
                try { $free = [double](New-Object IO.DriveInfo([IO.Path]::GetPathRoot($root))).AvailableFreeSpace } catch {}
                if ($need + 200MB -gt $free) { Msg (L "На диске не хватает места.`nНужно: $(Fmt-Size $need)`nСвободно: $(Fmt-Size $free)" "Diskda joy yetmaydi.`nKerak: $(Fmt-Size $need)`nBo'sh: $(Fmt-Size $free)"); return }
                Start-Progress (L "Сохраняю с $title" "$title dan saqlanmoqda") $work
                $i = 0
                foreach ($it in $work) {
                    Wait-Pause
                    if ($script:stop) { break }
                    $i++; Show-Current $i $work.Count $it
                    $good = $false; $why = ''
                    try { $good = Save-One $it $ctx } catch { $why = [string]$_ }
                    if (-not $good -and -not $script:stop -and $failed.Count -lt 5 -and (Test-Alive)) {
                        if (Test-DoneKey $it $ctx) { $good = $true; $why = '' }
                        else { $why = ''; [XDev]::Hold = $true; try { $good = Save-One $it $ctx } catch { $why = [string]$_ } }
                    }
                    if ($script:stop -and -not $good) { break }
                    if ($good) { $ok++; Complete-Current $it 'ok'; if ($it.Kind -eq 'media') { Show-Preview $script:lastSaved }; continue }
                    Complete-Current $it 'err'
                    if (-not (Test-Alive)) { $lost = $true; break }
                    if (-not $why) { $why = (L 'Не удалось скопировать' 'Nusxalanmadi') }
                    $failed += [pscustomobject]@{ Rel = $it.Rel; Name = $it.Name; Size = $it.Size; Why = $why }
                    Log "$($it.Rel)\$($it.Name): $why"
                }
            }
            if (-not $lost) { break }
            Close-Phone; Update-DeviceCard
            if (-not (Wait-Phone $key (L "Телефон отключился. Подключите его, и копирование продолжится само." "Telefon uzildi. Uni ulang, nusxalash o‘zi davom etadi."))) { break }
        }
    } finally { Remove-Item -LiteralPath $ctx.Stage -Recurse -Force -ErrorAction SilentlyContinue }

    $nc = 0; $tip = ''
    if ($script:wantExtra -and (Test-Path -LiteralPath $ctx.ExtraDir)) { try { $nc = Build-ICloudVcf $ctx.ExtraDir } catch { Log "vcf: $_" } }
    if ($nc -gt 0) { $tip = (L "Контакты для iPhone ($nc): $($ctx.ExtraDir)\$ICloudVcf" "iPhone uchun kontaktlar ($nc): $($ctx.ExtraDir)\$ICloudVcf") }
    elseif ($path3u) { $tip = (L "Для iPhone: 3uTools, раздел «Фото», «Импорт», и выберите эту папку" "iPhone uchun: 3uTools, «Photos», «Import» va shu papkani tanlang") }
    if ($ok) { $script:S.Last = $base; $script:S.LastName = $title; $script:S.LastDate = (Get-Date -Format 'dd.MM.yyyy HH:mm'); $script:S.LastCount = $ok; Save-Settings }
    $good = -not $script:stop -and $failed.Count -eq 0
    $t = if ($script:stop) { L "Остановлено" "To'xtatildi" } elseif ($failed.Count) { L "Сохранено не всё" "Hammasi saqlanmadi" } else { L "Всё сохранено" "Hammasi saqlandi" }
    $s = if ($script:stop) { L "В следующий раз продолжу с этого места" "Keyingi safar shu joydan davom etadi" } else { $base }
    Show-Done $t $s @(@($ok, (L "Сохранено сейчас" "Hozir saqlandi")), @($had, (L "Было раньше" "Avvaldan bor edi")), @($failed.Count, (L "Не удалось" "Bo‘lmadi"))) $failed $tip $good
}

# ================= KOMPYUTER -> TELEFON =================

function Get-SourceFiles($exts) {
    $r = New-Object System.Collections.ArrayList
    foreach ($p in $script:srcList) {
        if (Test-Path -LiteralPath $p -PathType Container) {
            $n = 0
            foreach ($f in (Get-ChildItem -LiteralPath $p -File -Recurse -ErrorAction SilentlyContinue)) { if ($exts -contains $f.Extension.ToLower()) { [void]$r.Add($f) }; if (++$n % 200 -eq 0) { Pump } }
        } elseif (Test-Path -LiteralPath $p) { $f = Get-Item -LiteralPath $p -Force; if ($exts -contains $f.Extension.ToLower()) { [void]$r.Add($f) } }
    }
    return ,$r
}

# Telefonda papkani topish yoki ochish
function Get-PhoneFolder([string]$parent, [string]$name) {
    foreach ($x in (Read-Folder $parent)) { if ($x.IsFolder -and $x.Name -eq $name) { return $x.Id } }
    $p = $script:ph; $p.StartFolder($parent, $name); Wait-Op $p; return $p.Text
}

function Send-One($it, [string]$folder) {
    $src = New-Object XSource($it.Path, $it.Prefix, $it.Skip); $p = $script:ph
    try { $p.StartWrite($folder, $it.Target, $src, $it.Date); Wait-Op $p $src.Length } finally { $src.Dispose() }
}

function Do-Send {
    $exts = Get-Exts $true $true
    Show-Wait (L "Читаю файлы на компьютере" "Kompyuterdagi fayllar o'qilmoqda") '' 'on'; Pump
    $files = Get-SourceFiles $exts
    if ($files.Count -eq 0) { Msg (L "В выбранном нет фото и видео." "Tanlangan joyda rasm va video yo'q."); return }
    $album = Clean-Name $script:S.Album; if (-not $album) { $album = 'Xotira' }

    # sanasi bo'yicha: eskisidan yangisiga
    $list = New-Object System.Collections.ArrayList; $n = 0
    foreach ($f in $files) {
        if ($script:stop) { return }
        $d = Get-MediaDate $f.FullName $f.Name $f.LastWriteTime
        $skip = 0; $pre = $null
        try { $pre = [XExif]::Prefix($f.FullName, $d, [ref]$skip) } catch {}
        $size = [double]$f.Length; if ($pre) { $size += $pre.Length - $skip }
        [void]$list.Add([pscustomobject]@{ Path = $f.FullName; Name = $f.Name; Target = $f.Name; Rel = $f.DirectoryName; Size = $size; Orig = [double]$f.Length; Date = $d; Prefix = $pre; Skip = $skip })
        if (++$n % 10 -eq 0) { Show-Wait (L "Определяю даты съёмки" "Olingan sanalar aniqlanmoqda") (L "$n из $($files.Count)" "$n / $($files.Count)") 'on'; Pump }
    }
    $list = @($list | Sort-Object Date, Name)
    if (-not (Wait-Phone '' (L "Подключите телефон. Файлы готовы: $($list.Count). Запись начнётся сама." "Telefonni ulang. Fayllar tayyor: $($list.Count) ta. Yozish o‘zi boshlanadi."))) { return }

    $key = Get-PhoneKey; $title = Get-PhoneTitle
    $ok = 0; $skipN = 0; $failed = @(); $i = 0; $partial = Read-PartialName; $check = $true
    $need = [double]0; foreach ($x in $list) { $need += $x.Size }
    Start-Progress (L "Записываю на $title" "$title ga yozilmoqda") $list
    while (-not $script:stop) {
        $lost = $false
        try {
            $pick = Get-BestStorage
            $st = $pick.St
            $dcim = Get-PhoneFolder $st.Id 'DCIM'
            $folder = Get-PhoneFolder $dcim $album
            $names = @{}
            foreach ($x in (Read-Folder $folder)) {
                if ($x.IsFolder) { continue }
                if ($partial -and $x.Name -eq $partial) {
                    try { $script:ph.StartRemove($x.Id); Wait-Op $script:ph; $partial = $null; Save-PartialName $null } catch {}
                    continue
                }   # uzilganda chala qolgan o'z faylimiz
                $names[$x.Name.ToLower()] = [double]$x.Size
            }
            if ($i -eq 0) {
                $have = [double]0; foreach ($x in $list) { $s = $names[$x.Name.ToLower()]; if ($null -ne $s -and ($s -eq $x.Size -or $s -eq $x.Orig)) { $have += $x.Size } }
                $free = [double]$pick.Free
                if ($free -gt 0 -and $need - $have + 300MB -gt $free) { Msg (L "На телефоне не хватает места.`nНужно: $(Fmt-Size ($need - $have))`nСвободно: $(Fmt-Size $free)" "Telefonda joy yetmaydi.`nKerak: $(Fmt-Size ($need - $have))`nBo'sh: $(Fmt-Size $free)"); return }
            }
        } catch { if (Test-Alive) { throw }; $lost = $true }

        while (-not $lost -and $i -lt $list.Count) {
            Wait-Pause
            if ($script:stop) { break }
            $it = $list[$i]
            Show-Current ($i + 1) $list.Count $it
            # shu nomli boshqa rasm bo'lsa - "IMG_0001 (1).JPG"; aynan o'zi bo'lsa - o'tkazib yuboriladi
            $b = [IO.Path]::GetFileNameWithoutExtension($it.Name); $e = [IO.Path]::GetExtension($it.Name)
            $it.Target = $it.Name; $same = $false
            for ($k = 1; $names.ContainsKey($it.Target.ToLower()); $k++) {
                $s = $names[$it.Target.ToLower()]
                if ($s -eq $it.Size -or $s -eq $it.Orig) { $same = $true; break }
                $it.Target = "$b ($k)$e"
            }
            if ($same) { $skipN++; $i++; Complete-Current $it 'skip'; continue }
            $why = ''; $partial = $it.Target; Save-PartialName $partial
            Show-Preview $it.Path
            try { Send-One $it $folder } catch { $why = [string]$_ ; if (-not $why) { $why = '?' } }
            if (-not $why) {
                $names[$it.Target.ToLower()] = $it.Size; $partial = $null; Save-PartialName $null
                $ok++; $i++; Complete-Current $it 'ok'
                if ($check) {
                    $check = $false
                    try { foreach ($x in (Read-Folder $folder)) { if ($x.Name -eq $it.Target -and [math]::Abs(($x.Date - $it.Date).TotalHours) -gt 25) { Log (L "Телефон не сохраняет дату файла; порядок держится на дате внутри фото." "Telefon fayl sanasini saqlamaydi; tartib rasm ichidagi sanaga bog'liq.") } } } catch {}
                }
                continue
            }
            if (-not (Test-Alive)) { $lost = $true; Set-RowState 'err' (L 'Прервано' 'Uzildi'); break }
            try {
                foreach ($x in (Read-Folder $folder)) {
                    if ($partial -and $x.Name -eq $partial) { try { $script:ph.StartRemove($x.Id); Wait-Op $script:ph; $partial = $null; Save-PartialName $null } catch {}; break }
                }
            } catch {}
            if (-not $why) { $why = (L 'Не удалось записать' 'Yozilmadi') }
            $failed += [pscustomobject]@{ Rel = $it.Rel; Name = $it.Name; Size = $it.Size; Why = $why }
            $i++; Complete-Current $it 'err'; Log "$($it.Name): $why"
        }
        if (-not $lost) { break }
        Close-Phone; Update-DeviceCard
        if (-not (Wait-Phone $key (L "Телефон отключился на файле $($i + 1). Подключите его, и копирование продолжится само." "Telefon $($i + 1)-faylda uzildi. Uni ulang, nusxalash o‘zi davom etadi."))) { break }
    }
    $good = -not $script:stop -and $failed.Count -eq 0
    $t = if ($script:stop) { L "Остановлено" "To'xtatildi" } elseif ($failed.Count) { L "Записано не всё" "Hammasi yozilmadi" } else { L "Всё записано" "Hammasi yozildi" }
    $s = if ($script:stop) { L "Запустите ещё раз, продолжу с этого места" "Yana boshlasangiz, shu joydan davom etadi" } else { L "Откройте на телефоне Галерею, альбом «$album»" "Telefonda Galereyani oching, «$album» albomi" }
    Show-Done $t $s @(@($ok, (L "Записано" "Yozildi")), @($skipN, (L "Уже было на телефоне" "Telefonda bor edi")), @($failed.Count, (L "Не удалось" "Bo‘lmadi"))) $failed '' $good
}
