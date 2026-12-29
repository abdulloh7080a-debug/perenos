# ================= SOZLAMALAR =================
$script:stateDir = Join-Path $env:LOCALAPPDATA 'Xotira'
$script:cfgFile = Join-Path $script:stateDir 'sozlama.json'
$script:S = @{ Lang = 'ru'; Theme = 'auto'; Folder = $(if (Test-Path 'D:\') { 'D:\' } else { Join-Path $env:USERPROFILE 'Pictures' }); Photo = $true; Video = $true; Extra = $true; AddDate = $true; Ask = $true; OpenAfter = $false; Sound = $true; Album = 'Xotira'; Last = ''; LastName = ''; LastDate = ''; LastCount = 0 }
try { if (([string](Get-Content -LiteralPath (Join-Path $XDir 'Xotira.lang') -ErrorAction Stop | Select-Object -First 1)).Trim() -eq 'uz') { $script:S.Lang = 'uz' } } catch {}
try { $j = [IO.File]::ReadAllText($script:cfgFile) | ConvertFrom-Json; foreach ($p in $j.PSObject.Properties) { if ($script:S.ContainsKey($p.Name)) { $script:S[$p.Name] = $p.Value } } } catch {}
$script:lang = $script:S.Lang
function Save-Settings { try { New-Item -ItemType Directory -Force -Path $script:stateDir | Out-Null; [IO.File]::WriteAllText($script:cfgFile, ($script:S | ConvertTo-Json)) } catch {} }

# ================= OYNA =================
function Is-Dark {
    if ($script:S.Theme -eq 'dark') { return $true }; if ($script:S.Theme -eq 'light') { return $false }
    try { return ((Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction Stop).AppsUseLightTheme -eq 0) } catch { return $false }
}
##ranglar.ps1##
$PicExt = '.jpg', '.jpeg', '.png', '.bmp', '.gif', '.webp', '.heic', '.heif'
$pOp = [Windows.UIElement]::OpacityProperty; $pX = [Windows.Media.TranslateTransform]::XProperty; $pY = [Windows.Media.TranslateTransform]::YProperty
$pSX = [Windows.Media.ScaleTransform]::ScaleXProperty; $pSY = [Windows.Media.ScaleTransform]::ScaleYProperty; $pDash = [Windows.Shapes.Shape]::StrokeDashOffsetProperty

function Br([string]$name) { return [Windows.Media.BrushConverter]::new().ConvertFromString($script:C[$name]) }
function Vis($el, [bool]$on) { $el.Visibility = if ($on) { 'Visible' } else { 'Collapsed' } }
function Msg([string]$t) { [void](Ask-Dialog 'Xotira' $t @(,@((L 'Понятно' 'Tushunarli'), 'AlBold')) 0) }

# ---------- chapdagi telefon: ekranida nima ko'rinadi va kabel qanday turadi ----------
# ekran: Lock (qulf) / Ask (ruxsat so'rovi) / Grid (galereya) / Photo (surat) / Done ; kabel: off / on / down (kompyuterga) / up (telefonga)
function Set-Phone([string]$scr, [string]$plug) {
    $hook = ($script:pPlug -eq 'off' -and $plug -ne 'off'); if ($hook) { $script:hookT = [Environment]::TickCount }
    $wait = [math]::Max(0, [math]::Min(200, 200 - [math]::Abs([Environment]::TickCount - $script:hookT)))   # avval kabel kiradi, keyin ekran yonadi
    if ($script:pPlug -ne $plug) {
        $was = $script:pPlug; $script:pPlug = $plug; $cur = $plugT.Y; $go = ($plug -eq 'down' -or $plug -eq 'up')
        if ($plug -eq 'off') { if ($was) { [XMove]::Spring($plugT, $pY, $cur, 34, .45, .8, 0) } else { $plugT.Y = 34 } }
        elseif ($hook) {
            [XMove]::Spring($plugT, $pY, $cur + $plugB.Y, 0, .32, .6, 0); [XMove]::Shake($phBody, 130)
            [XMove]::Zoom($zap, .3, .7, 1, 120); $zap.Opacity = 0; [XMove]::Keys($zap, $pOp, [double[]](0, 0, 120, 0, 150, .9, 620, 0), $false)
        } else { $plugT.BeginAnimation($pY, $null); $plugT.Y = 0 }
        $flowP.BeginAnimation($pDash, $null); Vis $flowP $go
        if ($go) { [XMove]::Keys($flowP, $pDash, [double[]](0, 0, 1260, $(if ($plug -eq 'down') { -10.5 } else { 10.5 })), $true) }
    }
    if ($script:pScr -ne $scr) {
        $script:pScr = $scr
        [XMove]::Screen(@($scLock, $scAsk, $scGrid, $scPhoto, $scDone), [array]::IndexOf(@('Lock', 'Ask', 'Grid', 'Photo', 'Done'), $scr), $wait, 280)
        if ($scr -eq 'Grid') { [XMove]::Pop($phMini, 320, $wait) }
        if ($scr -eq 'Ask') { [XMove]::Keys($askBtn, $pOp, [double[]](0, 1, 700, 1, 1050, .45, 1400, 1, 1750, .45, 2100, 1, 4600, 1), $true) } else { $askBtn.BeginAnimation($pOp, $null) }
        if ($scr -eq 'Done') { [XMove]::Zoom($dBox, .3, .48, .56, 60); $dPath.StrokeDashOffset = 0; [XMove]::Go($dPath, $pDash, 9, 0, 380, 260, 'io') }
    }
    Set-Bob
}
# Tiqilmagan kabel "meni ula" deb qimirlaydi: kutish sahifasida doim, bosh sahifada bir necha marta
function Set-Bob([bool]$again = $false) {
    $want = $(if ($script:pPlug -ne 'off') { '' } elseif ($script:page -eq 'Run') { 'loop' } else { 'few' })
    if ($want -eq $script:bob -and -not $again) { return }
    $script:bob = $want
    if (-not $want) { $plugB.BeginAnimation($pY, $null) }
    elseif ($want -eq 'loop') { [XMove]::Keys($plugB, $pY, [double[]](0, 0, 600, 0, 1150, -15, 1700, 0, 2250, -15, 2800, 0, 4400, 0), $true) }
    else { [XMove]::Keys($plugB, $pY, [double[]](0, 0, 900, 0, 1500, -13, 2100, 0, 2700, -13, 3300, 0), $false) }
}
# Matn o'zgarsa - yumshoq almashadi
function Say($tb, [string]$t) { if ($tb.Text -ne $t) { $tb.Text = $t; [XMove]::Go($tb, $pOp, 0, 1, 280, $(if ($script:pPlug -eq 'off') { 0 } else { 140 }), 'out') } }
function Set-Clock {
    $n = Get-Date; $t = $n.ToString('HH:mm')
    if ($phTime.Text -eq $t -and $script:clockSet) { return }
    $script:clockSet = $true; $phTime.Text = $t; $phClock.Text = $t
    try { if ($script:lang -eq 'uz') { $phDate.Text = $n.ToString('dddd, d-MMMM', [Globalization.CultureInfo]::GetCultureInfo('uz-Latn-UZ')).ToLower() } else { $phDate.Text = $n.ToString('dddd, d MMMM', [Globalization.CultureInfo]::GetCultureInfo('ru-RU')) } } catch { $phDate.Text = $n.ToString('dd.MM.yyyy') }
}

function Show-Page([string]$p, [bool]$still = $false) {
    $from = $script:page; $script:page = $p; $rank = @{ Home = 0; Send = 1; Set = 1; Run = 2; Done = 3 }; $page = Get-Variable "pg$p" -ValueOnly
    Vis $brand ($p -eq 'Home'); Vis $bBack ($p -ne 'Home'); $crumb.Opacity = 0; $hair.Opacity = 0
    if ($p -eq 'Set') { $pgSet.ScrollToVerticalOffset(0) }
    if ($still -or $from -eq $p) {
        foreach ($k in 'Home', 'Send', 'Run', 'Done', 'Set') { Vis (Get-Variable "pg$k" -ValueOnly) ($k -eq $p) }
        Vis $phonePane ($p -ne 'Set')
    } else {
        $old = @(Get-Variable "pg$from" -ValueOnly); $new = @($page)
        if ($p -eq 'Set') { $old += $phonePane } elseif ($from -eq 'Set') { $new += $phonePane }
        [XMove]::Swap($old, $new, $(if ($rank[$p] -ge $rank[$from]) { 1 } else { -1 }))
        [XMove]::Go($(if ($p -eq 'Home') { $brand } else { $bBack }), $pOp, 0, 1, 260, 0, 'out')
    }
    if ($p -ne 'Send') { [XPic]::Stop() }
    if ($p -eq 'Home') { $phHead.Text = (L 'Галерея' 'Galereya'); Show-Thumbs $false; Update-DeviceCard }
    elseif ($p -eq 'Send') { $phHead.Text = $(if ($tAlbum.Text) { $tAlbum.Text } else { 'Xotira' }); Show-Thumbs ($phReal.Children.Count -gt 0); Update-DeviceCard
        if ($script:srcFiles.Count -and -not $phReal.Children.Count) { [void]$win.Dispatcher.BeginInvoke([Windows.Threading.DispatcherPriority]::Background, [Action]{ Fill-Thumbs $script:srcFiles }) } }
}

function Go-Back {
    if (Is-Open) { return }
    if ($script:busy) {
        if ($paCopy.Visibility -eq 'Visible') {
            $was = $script:pause; $script:pause = $true
            $a = Ask-Dialog (L 'Остановить копирование?' "Nusxalash to‘xtatilsinmi?") (L 'Всё, что уже скопировано, останется. В следующий раз продолжу с этого места.' 'Nusxalangan fayllar qoladi. Keyingi safar shu joydan davom etadi.') @(@((L 'Продолжить копирование' 'Davom ettirish'), 'AlBold'), @((L 'Остановить' "To‘xtatish"), 'AlRed')) 0
            Set-Pause $was
            if ($a -ne 1) { return }
        }
        $script:stop = $true; $script:goHome = $true
        return
    }
    if ($script:page -eq 'Set' -and $script:prevPage) { Show-Page $script:prevPage } else { Show-Page 'Home' }
}

function Is-Open { return $script:dlgOn }

# Oyna ichidagi savol: tugma raqamini qaytaradi
function Ask-Dialog([string]$title, [string]$text, $buttons, [int]$cancel) {
    while ((Is-Open) -and -not $script:closed) { Sleep-Pump 30 }
    $oT.Text = $title; $oS.Text = $text; $oB.Children.Clear(); $script:dlg = -1; $script:dlgCancel = $cancel
    for ($i = 0; $i -lt $buttons.Count; $i++) {
        $b = New-Object Windows.Controls.Button; $b.Content = $buttons[$i][0]; $b.Style = $win.FindResource($buttons[$i][1]); $r = $(if ($i -eq $buttons.Count - 1) { 16 } else { 0 })
        $b.Tag = New-Object Windows.CornerRadius(0, 0, $r, $r); $b.Uid = [string]$i
        $b.Add_Click({ param($s, $e) $script:dlg = [int]$s.Uid })
        [void]$oB.Children.Add($b)
    }
    $script:dlgOn = $true; [XMove]::Show($ovl); [XMove]::Go($ovl, $pOp, 0, 1, 200, 0, 'out'); [XMove]::Zoom($ovlCard, 1.14, .38, .8, 0)
    [void]$ovl.Focus()
    while ($script:dlg -lt 0 -and -not $script:closed) { Sleep-Pump 30 }
    $script:dlgOn = $false; [XMove]::Hide($ovl, 150)
    return $script:dlg
}

function Update-DeviceCard {
    $on = [bool]($script:ph -and $script:storages.Count); $seen = [bool]($script:ids.Count -or $script:ph)
    if ($on) {
        $m = Get-PhoneTitle; Say $hTitle $m; $nm = [string]$script:ph.Name; Say $hSub $(if ($nm -and $nm -ne $m) { $nm } else { L 'Подключён' 'Ulangan' })
        $savePath = Join-Path $script:S.Folder (Get-SaveFolderName)
        $cSaveS.Text = (L 'В папку ' '') + $savePath + (L '' ' papkasiga')
        $cSaveS.ToolTip = $savePath
        $cSave.ToolTip = $savePath
        if (-not $script:busy) {
            try {
                $cap = $script:ph.Total; $free = $script:ph.Left
                if ($cap -gt 0) { $v = 100 * ($cap - $free) / $cap; if ([math]::Abs($hBar.Value - $v) -gt .05) { [XMove]::Bar($hBar, $v, 1100, 'out') }; $hFree.Text = (L "Занято $(Fmt-Size ($cap - $free)) из $(Fmt-Size $cap)" "$(Fmt-Size $cap) dan $(Fmt-Size ($cap - $free)) band"); Vis $hStore $true } else { Vis $hStore $false }
            } catch { Vis $hStore $false }
        }
    } else {
        Vis $hStore $false
        $cSaveS.Text = (L "На $($script:S.Folder), в папку с именем телефона" "$($script:S.Folder) ga, telefon nomli papkaga")
        $cSaveS.ToolTip = $script:S.Folder
        $cSave.ToolTip = $script:S.Folder
        if ($seen) { Say $hTitle (L 'Нажмите «Разрешить» на телефоне' 'Telefonda «Ruxsat berish» ni bosing'); Say $hSub (L 'Если вопроса на экране нет, откройте шторку и выберите для USB «Передача файлов».' 'Ekranda savol chiqmasa, pardani tushirib, USB uchun «Fayl uzatish» ni tanlang.') }
        else { Say $hTitle (L 'Подключите телефон' 'Telefonni ulang'); Say $hSub (L 'Любой Android: Samsung, Xiaomi, Honor. Вставьте кабель и разблокируйте экран.' 'Istalgan Android: Samsung, Xiaomi, Honor. Kabelni ulang va ekran qulfini oching.') }
    }
    if ($script:page -eq 'Home') { if ($on) { Set-Phone 'Grid' 'on' } elseif ($seen) { Set-Phone 'Ask' 'on' } else { Set-Phone 'Lock' 'off' } }
    elseif ($script:page -eq 'Send') { Set-Phone 'Grid' $(if ($seen) { 'on' } else { 'off' }) }
    elseif ($script:page -eq 'Done') { Set-Phone 'Done' $(if ($seen) { 'on' } else { 'off' }) }
    $rS.Text = if ($script:S.Last -and (Test-Path -LiteralPath $script:S.Last)) { "$($script:S.LastName), $(([string]$script:S.LastDate).Split(' ')[0])" } else { $script:S.Folder }
    $dstT.Text = $script:S.Folder
}

# ---------- jarayon ----------
function Set-Pause([bool]$p) {
    $script:pause = $p; $bPause.Content = if ($p) { L 'Продолжить' 'Davom ettirish' } else { L 'Пауза' 'Pauza' }
    if ($script:busy -and $paCopy.Visibility -eq 'Visible') { Set-Phone 'Photo' $(if ($p) { 'on' } elseif ($script:job -eq 'save') { 'down' } else { 'up' }) }
}

function Show-Wait([string]$title, [string]$hint, [string]$scene) {
    [XDev]::Hold = $false
    if ($scene -eq 'lock' -and $hint) { $title = $hint; $hint = '' }   # telefon ko'rinib turibdi: endi aynan nima qilish kerakligi muhim
    if (-not $hint -and $title -match '^(.+?)\. (.+)$') { $title = $Matches[1]; $hint = $Matches[2] }   # birinchi gap - sarlavha, qolgani - izoh
    $wT.Text = $title; $wS.Text = $hint; $on = ($scene -eq 'on')
    Vis $wSteps (-not $on); Set-Steps (-not $on); Vis $wBar $on; if ($wBar.IsIndeterminate -ne $on) { $wBar.IsIndeterminate = $on }
    Vis $paWait $true; Vis $paCopy $false
    if ($on) { Set-Phone 'Grid' $(if ($script:job -eq 'save') { 'down' } elseif ($script:ids.Count) { 'on' } else { 'off' }) } elseif ($scene -eq 'lock') { Set-Phone 'Ask' 'on' } else { Set-Phone 'Lock' 'off' }
}

# Uch qadam navbat bilan ko'rsatib turiladi: kabel, qulf, ruxsat
function Set-Steps([bool]$on) {
    if ($script:stepsOn -eq $on) { return }; $script:stepsOn = $on; $i = 0
    foreach ($e in $stA, $stB, $stC) {
        $t = New-Object Windows.Media.ScaleTransform; $e.RenderTransform = $t; $a = 700 + 620 * $i++
        if ($on) { $k = [double[]](0, 1, $a, 1, ($a + 190), 1.2, ($a + 460), 1, 5000, 1); [XMove]::Keys($t, $pSX, $k, $true); [XMove]::Keys($t, $pSY, $k, $true) }
    }
}

function Wait-Pause {
    if (-not $script:pause -or $script:stop) { return }
    $script:pWatch.Stop(); $pLeft.Text = (L 'Пауза' 'Pauza')
    while ($script:pause -and -not $script:stop) { Sleep-Pump 100 }
    $script:pWatch.Start()
}

function Start-Progress([string]$title, $items) {
    $script:pAll = [double]0; foreach ($x in $items) { $script:pAll += [double]$x.Size }
    $script:pDone = [double]0; $script:pCopied = [double]0; $script:pTick = [Environment]::TickCount
    $script:pWatch.Reset(); $script:pWatch.Start()
    $pTitle.Text = $title; $pCount.Text = ''; $pSpeed.Text = ''; $pLeft.Text = ''; $pPct.Text = '0%'; $pFile.Text = ''; $prog.BeginAnimation([Windows.Controls.Primitives.RangeBase]::ValueProperty, $null); $prog.Value = 0
    try { $dash = New-Object Windows.Media.DoubleCollection; $dash.Add(0.01); $dash.Add(25.76); $progRing.StrokeDashArray = $dash } catch {}
    $script:rows.Clear(); $script:pRow = $null; $prev.Source = $null; $prevOld.Source = $null
    Pump
}

function Show-Speed([double]$part) {
    $done = $script:pDone + $part; $sec = $script:pWatch.Elapsed.TotalSeconds; $cp = $script:pCopied + $part
    $t = (Fmt-Size $done) + (L ' из ' ' / ') + (Fmt-Size $script:pAll)
    if ($sec -gt 3 -and $cp -gt 0) {
        $rate = $cp / $sec; $left = [math]::Max([double]0, [double]($script:pAll - $done)) / $rate
        $t += ', ' + (Fmt-Size $rate) + (L '/с' '/s')
        $pLeft.Text = if ($left -lt 60) { L 'Осталось меньше минуты' 'Bir daqiqadan kam qoldi' } else { $m = [math]::Ceiling($left / 60); L "Осталось около $m мин" "Taxminan $m daqiqa qoldi" }
    }
    $pSpeed.Text = $t
    if ($script:pAll -gt 0) {
        $r = [math]::Min([double]1, $done / $script:pAll); [XMove]::Bar($prog, 1000 * $r, 240, 'lin'); $pPct.Text = ('{0}%' -f [math]::Floor(100 * $r))
        try {
            $circ = 25.76
            $on = [math]::Max(0.01, $circ * $r)
            $dash = New-Object Windows.Media.DoubleCollection
            $dash.Add([double]$on); $dash.Add([double]($circ - $on + 0.01))
            $progRing.StrokeDashArray = $dash
        } catch {}
    }
}

function Show-Current([int]$i, [int]$n, $it) {
    [XDev]::Hold = $true
    if ($paCopy.Visibility -ne 'Visible') { Vis $paWait $false; $wBar.IsIndeterminate = $false; Vis $paCopy $true; Set-Steps $false; $prog.Tag = 'live'; [XMove]::Go($paCopy, $pOp, 0, 1, 260, 0, 'out'); [XMove]::Rise($paCopy, 22, .45, 1, 0) }
    Set-Phone 'Photo' $(if ($script:job -eq 'save') { 'down' } else { 'up' })
    $pCount.Text = (L "Файл $i из $n" "Fayl $i / $n")
    $pFile.Text = [string]$it.Name
    Show-Speed 0
    if ($script:rows.Count -ge 300) { $script:rows.RemoveAt(0) }
    if ($script:pRow) { $script:pRow.Fresh = '' }
    $r = New-Object XRow; $r.Fresh = 'in'; $r.Name = $it.Name; $r.Rel = $it.Rel; $r.Size = (Fmt-Size $it.Size); $r.Status = (L 'Копирую' 'Ketyapti'); $r.State = 'run'
    if ($PicExt -notcontains [IO.Path]::GetExtension($it.Name).ToLower() -and [math]::Abs([Environment]::TickCount - $script:prevTick) -gt 900) { $script:prevTick = [Environment]::TickCount; [XMove]::Fly($flyL, $null, ($script:job -eq 'send'), 0) }   # video ham kabel bo'ylab ketadi
    $script:rows.Add($r); $script:pRow = $r; if ([XScroll]::Idle -gt 5000) { $lv.ScrollIntoView($r) }   # ro'yxatni qo'lda ko'rayotganda sakramasin
    Pump
}

function Step-File([double]$got, [double]$size) {
    $t = [Environment]::TickCount
    if ([math]::Abs($t - $script:pTick) -ge 200) {
        $script:pTick = $t
        if ($size -gt 0 -and $script:pRow) { $script:pRow.Status = ('{0}%' -f [math]::Min(100, [math]::Floor(100 * $got / $size))) }
        Show-Speed $got
    }
}

function Set-RowState([string]$state, [string]$text) { if ($script:pRow) { $script:pRow.Status = $text; $script:pRow.State = $state; $script:pRow.Fresh = 'pop' } }

function Complete-Current($it, [string]$state) {
    $script:pDone += [double]$it.Size
    if ($state -eq 'ok') { $script:pCopied += [double]$it.Size }
    Set-RowState $state $(switch ($state) { 'ok' { L 'Готово' 'Tayyor' } 'skip' { L 'Уже есть' 'Bor edi' } default { L 'Ошибка' 'Xato' } })
}

# Ketayotgan surat telefon ekranida ko'rinadi: saqlashda ekrandan tortilib kabel bo'ylab ketadi, yozishda kabeldan ekranga chiqadi
function Show-Preview([string]$path) {
    $t = [Environment]::TickCount
    if ([math]::Abs($t - $script:prevTick) -lt 1500 -or $PicExt -notcontains [IO.Path]::GetExtension($path).ToLower()) { return }
    $script:prevTick = $t; [XMove]::Ride($prevOld, $prev, $flyL, $path, ($script:job -eq 'send'))
}
# Tanlangan suratlar telefondagi albomda qanday turishini ko'rsatish
function Show-Thumbs([bool]$real) { Vis $phReal $real; Vis $phMini (-not $real) }
function Fill-Thumbs($files) {
    if ($script:page -ne 'Send') { return }
    Show-Thumbs $false; $p = @($files | Where-Object { $PicExt -contains $_.Extension.ToLower() } | Select-Object -First 40 | ForEach-Object { $_.FullName })
    [XPic]::Fill($phReal, $phMini, [string[]]$p, 18)
}

function Show-Done([string]$title, [string]$sub, $nums, $failed, [string]$tip, [bool]$good) {
    $script:doneShown = $true
    $dT.Text = $title; $dS.Text = $sub; $dTip.Text = $tip; Vis $dTip ([bool]$tip)
    $n1.Text = [string]$nums[0][0]; $l1.Text = $nums[0][1]; $n2.Text = [string]$nums[1][0]; $l2.Text = $nums[1][1]; $n3.Text = [string]$nums[2][0]; $l3.Text = $nums[2][1]
    $c = if ($good) { $script:C['Ok'] } elseif ($failed.Count) { $script:C['Warn'] } else { $script:C['Skip'] }
    $dDot.Fill = [Windows.Media.BrushConverter]::new().ConvertFromString($c)
    $dPath.Data = [Windows.Media.Geometry]::Parse($(if ($good) { 'M4.8,12.8 L9.8,17.6 L19.4,6.8' } elseif ($failed.Count) { 'M12,4.5 V13.5 M12,19 V19.1' } else { 'M8.6,5.5 V18.5 M15.4,5.5 V18.5' }))
    try {
        $dIco.Background = [Windows.Media.BrushConverter]::new().ConvertFromString($c)
        $dIcoT.Text = $(if ($good) { [char]0x2713 } elseif ($failed.Count) { '!' } else { [char]0x2016 })
    } catch {}
    Vis $dErrBox ($failed.Count -gt 0)
    $dErr.Text = (($failed | Select-Object -First 200 | ForEach-Object {
        $why = [string]$_.Why
        if ($why) { "$($_.Rel)\$($_.Name) — $why" } else { "$($_.Rel)\$($_.Name)" }
    }) -join "`n")
    $script:cheer = ($good -and $nums[0][0] -gt 0); Vis $dOpen ($script:job -eq 'save'); Vis $dRetry ($failed.Count -gt 0); Vis $d3u ($script:job -eq 'save' -and [bool]$path3u)
    if ($script:S.Sound -and $good) { try { [Media.SystemSounds]::Asterisk.Play() } catch {} }
}

function Log([string]$t) {
    try {
        New-Item -ItemType Directory -Force -Path $script:stateDir | Out-Null
        $f = Join-Path $script:stateDir 'jurnal.txt'
        if (Test-Path -LiteralPath $f) {
            $len = [long](Get-Item -LiteralPath $f -Force).Length
            if ($len -gt 1MB) {
                $keep = [Math]::Min([long](512KB), $len)
                $fs = [IO.File]::Open($f, 'Open', 'Read', 'ReadWrite')
                try {
                    [void]$fs.Seek(-$keep, 'End')
                    $buf = New-Object byte[] $keep
                    $n = $fs.Read($buf, 0, $buf.Length)
                } finally { $fs.Dispose() }
                $txt = [Text.Encoding]::UTF8.GetString($buf, 0, $n)
                $cut = $txt.IndexOf("`n")
                if ($cut -ge 0 -and $cut + 1 -lt $txt.Length) { $txt = $txt.Substring($cut + 1) }
                [IO.File]::WriteAllText($f, $txt, (New-Object System.Text.UTF8Encoding($false)))
            }
        }
        [IO.File]::AppendAllText($f, ('{0}  {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $t) + "`r`n")
    } catch {}
}

function Set-Busy([bool]$b) {
    $script:busy = $b; $script:stop = $false; Set-Pause $false
    foreach ($x in $bSet, $cmbPhone) { $x.IsEnabled = -not $b }
    if (-not $b) { $script:pWatch.Stop(); [XDev]::Hold = $false; $wBar.IsIndeterminate = $false; $prog.Tag = ''; Set-Steps $false }
}

function Start-Job2([string]$job) {
    if ($script:busy) { return }
    if ($script:linking) { $script:nextJob = $job; return }   # telefon hozir ulanyapti - ulangach boshlanadi
    $script:job = $job; $script:goHome = $false; $script:doneShown = $false
    Vis $paCopy $false; Set-Busy $true
    Start-Progress '' @()
    Show-Wait (L 'Готовлюсь' 'Tayyorlanyapman') '' $(if ($script:storages.Count) { 'on' } else { 'off' })
    Show-Page 'Run'
    $bad = $null
    try { if ($job -eq 'save') { Do-Save } else { Do-Send } } catch { $bad = "$_"; Log "$_ $($_.InvocationInfo.PositionMessage)" }
    Vis $paCopy $false; Set-Busy $false
    if ($job -eq 'send') { $flyL.Children.Clear() }   # hammasi yozib bo'lindi - yo'lda surat qolmasin
    if ($script:closing) { $win.Close(); return }
    if ($script:goHome -or -not $script:doneShown) { Show-Page 'Home' } else {
        Show-Page 'Done'; Set-Phone 'Done' $(if ($script:ph) { 'on' } else { 'off' }); if ($script:cheer) { [XMove]::Party($partyL, 150, 190) }
        if ($job -eq 'save' -and $script:S.OpenAfter) { Open-Folder }
    }
    $script:relook = $true   # telefondagi bo'sh joy o'zgardi
    if ($bad) { [void](Msg (L "Не получилось: $bad" "Bo‘lmadi: $bad")) }
}
function Request-Job([string]$job) { if (-not $script:busy) { [void]$win.Dispatcher.BeginInvoke([Windows.Threading.DispatcherPriority]::Normal, [Action]([scriptblock]::Create("Start-Job2 '$job'"))) } }
function Retry-Failed {
    if ($script:busy) { return }
    if ($script:job -eq 'send') { Request-Job 'send' } else { Request-Job 'save' }
}

function Check-Phones {
    if ($script:busy -or $script:linking) { return }
    $new = Get-PhoneIds; $script:linking = $true
    try {
        if (($new -join '|') -ne ($script:ids -join '|')) {
            foreach ($k in @($script:asked.Keys)) { if ($new -notcontains $k) { $script:asked.Remove($k) } }
            $keep = if ($script:ph -and $new -contains $script:ph.Id) { $script:ph.Id } elseif ($new.Count) { $new[0] } else { '' }
            $script:ids = $new; $script:filling = $true; $script:askT = 0; $script:pick = ''
            $cmbPhone.Items.Clear(); foreach ($i in $new) { [void]$cmbPhone.Items.Add([XDev]::NameOf($i)) }
            if ($new.Count) { $cmbPhone.SelectedIndex = [array]::IndexOf($new, $keep) }
            $script:filling = $false; Vis $cmbPhone ($new.Count -gt 1)
            if (-not $keep) { Close-Phone } elseif (-not $script:ph -or $script:ph.Id -ne $keep) { [void](Connect-Phone $keep) }
            Update-DeviceCard
        }
        elseif ($script:pick) { $i = $script:pick; $script:pick = ''; if (-not $script:ph -or $script:ph.Id -ne $i) { [void](Connect-Phone $i); $script:askT = 0; Update-DeviceCard } }
        elseif ($new.Count -and -not $script:ph) { [void](Connect-Phone $new[[math]::Max(0, $cmbPhone.SelectedIndex)]); Update-DeviceCard }
        elseif ($script:ph -and ($script:storages.Count -eq 0 -or $script:relook)) { $script:relook = $false; $script:storages = Get-StorageList; if ($script:storages.Count) { Update-DeviceCard } }
    } finally { $script:linking = $false }
    if ($script:nextJob) { $j = $script:nextJob; $script:nextJob = ''; Request-Job $j; return }
    if ($script:ph -and $script:storages.Count -and -not $script:asked.ContainsKey($script:ph.Id)) {
        # savol ulanish animatsiyasini to'sib qo'ymasin: avval telefon jonlanadi, keyin so'raladi
        if (-not $script:askT) { $script:askT = [Environment]::TickCount; return }
        if ([math]::Abs([Environment]::TickCount - $script:askT) -lt 500) { return }
        if ($script:page -eq 'Set' -or (Is-Open)) { return }   # sozlamalardan qaytganda so'raladi
        $script:askT = 0; $script:asked[$script:ph.Id] = $true
        if (-not $script:S.Ask -or $script:page -eq 'Send') { return }
        $m = Get-PhoneTitle
        $a = Ask-Dialog (L "$m подключён" "$m ulandi") (L 'Что делаем?' 'Nima qilamiz?') @(@((L 'Сохранить фото на компьютер' 'Rasmlarni kompyuterga saqlash'), 'AlBold'), @((L 'Записать фото на телефон' 'Rasmlarni telefonga yozish'), 'Al'), @((L 'Пока ничего' 'Hozircha hech narsa'), 'Al')) 2
        if ($a -eq 0) { Request-Job 'save' } elseif ($a -eq 1) { Show-Page 'Send' }
    }
}

function Open-Folder {
    $p = if ($script:S.Last -and (Test-Path -LiteralPath $script:S.Last)) { $script:S.Last } else { $script:S.Folder }
    Start-Process explorer.exe ('"' + $p + '"')
}
$path3u = @("$env:ProgramFiles\3uTools9\3uLauncher.exe", "${env:ProgramFiles(x86)}\3uTools9\3uLauncher.exe", 'D:\3uTools9\3uLauncher.exe') | Where-Object { Test-Path -LiteralPath $_ -ErrorAction SilentlyContinue } | Select-Object -First 1
function Open-3u { try { Start-Process $path3u } catch { Msg "$_" } }

function Show-Source {
    $f = $script:srcFiles; $bSend.IsEnabled = ($f.Count -gt 0)
    if ($f.Count) { $srcT.Text = (L "Фото и видео: $($f.Count)" "Rasm va video: $($f.Count)"); $srcS.Text = (Fmt-Size $script:srcSize) + ', ' + $(if ($script:srcList.Count -eq 1) { $script:srcList[0] } else { Split-Path -Parent $script:srcList[0] }) }
    else { $srcT.Text = (L 'Здесь нет фото и видео' "Bu yerda rasm va video yo‘q"); $srcS.Text = (L 'Выберите другую папку.' 'Boshqa papka tanlang.') }
}
function Set-Source($paths) {
    $script:srcList = @($paths)
    $srcT.Text = (L 'Считаю файлы' 'Fayllar sanalmoqda'); $srcS.Text = $script:srcList[0]; Pump
    $f = Get-SourceFiles (Get-Exts $true $true); $sz = [double]0; foreach ($x in $f) { $sz += $x.Length }
    $script:srcFiles = $f; $script:srcSize = $sz
    Show-Source; Fill-Thumbs $f
}

function Pick-Folder([string]$title, [string]$start) {
    $h = (New-Object Windows.Interop.WindowInteropHelper $win).Handle
    try { return [XWin]::PickFolder($h, $title, $start) } catch { Log "$_"; $o = (New-Object -ComObject Shell.Application).BrowseForFolder(0, $title, 0x51); if ($o) { return $o.Self.Path }; return '' }
}

# Til yoki ko'rinish o'zgarsa - oyna yopilmaydi, faqat ichi qayta chiziladi
function Set-Seg($thumb, $btns, [int]$i) {
    [Windows.Controls.Grid]::SetColumn($thumb, $i); $n = 0
    foreach ($b in $btns) { $on = ($n++ -eq $i); $b.FontWeight = $(if ($on) { 'SemiBold' } else { 'Normal' }); [Windows.Automation.AutomationProperties]::SetItemStatus($b, $(if ($on) { L 'выбрано' 'tanlangan' } else { '' })) }
}
function Set-Look([string]$k, [string]$v, $thumb, [int]$i) {
    if ($script:busy -or $script:S[$k] -eq $v) { return }
    $script:S[$k] = $v; $script:lang = $script:S.Lang; Save-Settings; [XMove]::Slide($thumb, $i)
    if ($script:lookT) { $script:lookT.Stop() }
    $script:lookT = New-Object Windows.Threading.DispatcherTimer; $script:lookT.Interval = [TimeSpan]::FromMilliseconds($(if ([XMove]::On) { 230 } else { 1 }))
    $script:lookT.Add_Tick({ $script:lookT.Stop(); if (-not $script:busy) { Rebuild-Window } }); $script:lookT.Start()
}
function Rebuild-Window {
    $p = $script:page; $y = $pgSet.VerticalOffset; $shot = $null; try { $shot = [XMove]::Shot($rootG) } catch { Log "$_" }
    Build-Window; Show-Page $(if ($p -eq 'Done') { 'Home' } else { $p }) $true; Update-DeviceCard
    if ($p -eq 'Set') { $pgSet.UpdateLayout(); $pgSet.ScrollToVerticalOffset($y) }
    [XMove]::Cover($rootG, $shot, 340)
}

# Papkaga yangi versiya qo'yilgan bo'lsa - tepada taklif chiqadi, bosilsa dastur qayta ochiladi
$script:me = Join-Path $XDir 'Xotira.ps1'; $script:meTime = $(try { [IO.File]::GetLastWriteTimeUtc($script:me) } catch { $null })
function Save-RunningBackup {
    try {
        $src = Join-Path $XDir 'Xotira.ps1'
        if (-not (Test-Path -LiteralPath $src)) { return }
        $z = Join-Path $XDir 'zaxira'
        $vz = Join-Path $z ([string]$script:Version)
        New-Item -ItemType Directory -Force -Path $vz | Out-Null
        Copy-Item -LiteralPath $src -Destination (Join-Path $vz 'Xotira.ps1') -Force
        $prev = Join-Path $z 'Xotira.ps1'
        if (-not (Test-Path -LiteralPath $prev)) { Copy-Item -LiteralPath $src -Destination $prev -Force }
    } catch { Log (L "Не удалось сохранить резервную копию: $_" "Zaxira nusxa saqlanmadi: $_") }
}
function Test-UpdateFile([string]$path) {
    try {
        $tok = $null; $err = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tok, [ref]$err)
        if ($err -and $err.Count) {
            Log (L "Обновление пропущено: $($err[0].Message)" "Yangilanish o‘tkazib yuborildi: $($err[0].Message)")
            return $false
        }
        return $true
    } catch {
        Log (L "Обновление пропущено: $_" "Yangilanish o‘tkazib yuborildi: $_")
        return $false
    }
}
function Restart-App {
    if ($script:busy) { return }
    if (-not (Test-UpdateFile $script:me)) { Vis $bUpd $false; $script:newVer = $false; return }
    try {
        $z = Join-Path $XDir 'zaxira'
        New-Item -ItemType Directory -Force -Path $z | Out-Null
        $running = Join-Path (Join-Path $z ([string]$script:Version)) 'Xotira.ps1'
        if (Test-Path -LiteralPath $running) { Copy-Item -LiteralPath $running -Destination (Join-Path $z 'Xotira.ps1') -Force }
        elseif (-not (Test-Path -LiteralPath (Join-Path $z 'Xotira.ps1'))) { Save-RunningBackup }
    } catch { Log (L "Не удалось сохранить резервную копию: $_" "Zaxira nusxa saqlanmadi: $_") }
    $env:XOTIRA_QAYTA = '1'; Start-Process "$env:SystemRoot\System32\wscript.exe" ('"' + (Join-Path $XDir 'Xotira.vbs') + '"')
    $win.Close()
}

# Ish stoli va Pusk menyusiga yorliq (bir marta; foydalanuvchi o'chirsa - qayta qo'yilmaydi)
function Install-Shortcuts {
    $vbs = Join-Path $XDir 'Xotira.vbs'
    if (-not (Test-Path -LiteralPath $vbs)) { return }
    $flag = Join-Path $script:stateDir 'yorliq.txt'
    $mark = 'v6|' + $vbs
    try { if ((Test-Path -LiteralPath $flag) -and [IO.File]::ReadAllText($flag) -eq $mark) { return } } catch {}
    try {
        $w = New-Object -ComObject WScript.Shell
        foreach ($d in @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs'))) {
            $k = $w.CreateShortcut((Join-Path $d 'Xotira.lnk'))
            $k.TargetPath = "$env:SystemRoot\System32\wscript.exe"; $k.Arguments = '"' + $vbs + '"'; $k.WindowStyle = 1
            $k.WorkingDirectory = $XDir; $k.IconLocation = (Join-Path $XDir 'Belgi2.ico') + ',0'; $k.Description = 'Xotira'
            $k.Save()
        }
        # imzosiz exe'ni Windows (Smart App Control) ochmaydi - kerak emas
        foreach ($f in 'Xotira.exe', 'Xotira.ico', 'logo.png', 'Belgi.ico') { Remove-Item -LiteralPath (Join-Path $XDir $f) -Force -ErrorAction SilentlyContinue }   # eski belgi
        New-Item -ItemType Directory -Force -Path $script:stateDir | Out-Null
        [IO.File]::WriteAllText($flag, $mark)
    } catch { Log "yorliq: $_" }
}

# ---------- oynani qurish ----------
$Xaml = @'
##oyna.xaml##
'@

function Build-Window {
    $script:C = if (Is-Dark) { $Dark } else { $Light }
    $x = [regex]::Replace($Xaml, '\[\[(.*?)\|\|(.*?)\]\]', { param($m) if ($script:lang -eq 'uz') { $m.Groups[2].Value } else { $m.Groups[1].Value } })
    $x = [regex]::Replace($x, '@(\w+)@', { param($m) $script:C[$m.Groups[1].Value] })
    $fresh = [Windows.Markup.XamlReader]::Parse($x); $init = -not $script:win
    foreach ($m in [regex]::Matches($Xaml, 'x:Name="(\w+)"')) { $n = $m.Groups[1].Value; $o = $fresh.FindName($n); if ($o) { Set-Variable -Name $n -Value $o -Scope Script } }
    if ($init) { $script:win = $fresh }
    else { $bodyNew = $fresh.Content; $fresh.Content = $null; $win.Content = $null; $win.Resources = $fresh.Resources; $win.Background = $fresh.Background; $win.Foreground = $fresh.Foreground; $win.Content = $bodyNew; if ($win.WindowState -eq 'Maximized') { $rootG.Margin = '7' } }
    $script:pScr = ''; $script:pPlug = ''; $script:bob = ''; $script:stepsOn = $false; $script:dlgOn = $false; $script:closed = $false; $script:clockSet = $false; Set-Clock
    $script:rows = New-Object 'System.Collections.ObjectModel.ObservableCollection[XRow]'; $lv.ItemsSource = $script:rows
    if ($init) {
        try { $win.Icon = [Windows.Media.Imaging.BitmapFrame]::Create((New-Object Uri((Join-Path $XDir 'Belgi2.ico'))), 'None', 'OnLoad') } catch {}
        $wa = [Windows.SystemParameters]::WorkArea; $win.Height = [math]::Min(730, $wa.Height - 16); $win.Width = [math]::Min(1080, $wa.Width - 16)
        [XScroll]::Attach($win); $win.Add_Activated({ if ($script:pPlug -eq 'off' -and $script:page -eq 'Home') { Set-Bob $true } })
    }
    [XMove]::Depth($win, @($dawn, $hillA, $hillB, $hillC), [double[]](-3, 5, 9, 14), $init)

    # sarlavha
    $bClose.Add_Click({ $win.Close() }); $bMin.Add_Click({ $win.WindowState = 'Minimized' })
    $bMax.Add_Click({ $win.WindowState = if ($win.WindowState -eq 'Maximized') { 'Normal' } else { 'Maximized' } })
    $script:maxIcon = { $mx = $win.WindowState -eq 'Maximized'; $rootG.Margin = if ($mx) { '7' } else { '0' }; $bMax.Content.Data = [Windows.Media.Geometry]::Parse($(if ($mx) { 'M0.5,2.5 H7.5 V9.5 H0.5 Z M2.5,2.5 V0.5 H9.5 V7.5 H7.5' } else { 'M0.5,0.5 H9.5 V9.5 H0.5 Z' })) }
    & $script:maxIcon; if ($init) { $win.Add_StateChanged({ & $script:maxIcon }) }
    $bBack.Add_Click({ Go-Back }); $bUpd.Add_Click({ Restart-App }); Vis $bUpd ([bool]$script:newVer)
    $bSet.Add_Click({ [XMove]::Spin($gearV, 90); if ($script:page -ne 'Set') { $script:prevPage = $script:page; Show-Page 'Set' } })
    if ($init) { $win.Add_PreviewKeyDown({ param($s, $e)
        if ($e.Key -eq 'Return' -and (Is-Open) -and [Windows.Input.Keyboard]::FocusedElement -isnot [Windows.Controls.Button]) { $script:dlg = 0; $e.Handled = $true }
        elseif ($e.Key -eq 'Escape') { if (Is-Open) { $script:dlg = $script:dlgCancel } elseif ($script:page -ne 'Home') { Go-Back }; $e.Handled = $true }
        elseif ($e.SystemKey -eq 'Left' -and $script:page -ne 'Home') { Go-Back; $e.Handled = $true } })
    $win.Add_MouseDown({ param($s, $e) if ($e.ChangedButton -eq 'XButton1' -and $script:page -ne 'Home') { Go-Back } }) }

    # sozlamalar
    $pgSet.Add_ScrollChanged({ $y = $pgSet.VerticalOffset; $crumb.Opacity = [math]::Max(0, [math]::Min(1, ($y - 30) / 16)); $hair.Opacity = [math]::Max(0, [math]::Min(1, $y / 14)) })
    Set-Seg $thLang @($sUz, $sRu) $(if ($script:lang -eq 'uz') { 0 } else { 1 }); $sUz.Add_Click({ Set-Look 'Lang' 'uz' $thLang 0 }); $sRu.Add_Click({ Set-Look 'Lang' 'ru' $thLang 1 })
    Set-Seg $thTheme @($tL, $tD, $tA) $(switch ($script:S.Theme) { 'light' { 0 } 'dark' { 1 } default { 2 } })
    $tL.Add_Click({ Set-Look 'Theme' 'light' $thTheme 0 }); $tD.Add_Click({ Set-Look 'Theme' 'dark' $thTheme 1 }); $tA.Add_Click({ Set-Look 'Theme' 'auto' $thTheme 2 })
    $map = @{ kPhoto = 'Photo'; kVideo = 'Video'; kExtra = 'Extra'; kDate = 'AddDate'; kAsk = 'Ask'; kOpen = 'OpenAfter'; kSound = 'Sound' }
    foreach ($k in $map.Keys) { $o = Get-Variable $k -ValueOnly; $o.Uid = $map[$k]; $o.IsChecked = [bool]$script:S[$map[$k]]; $o.Add_Click({ param($s, $e) $script:S[$s.Uid] = [bool]$s.IsChecked; Save-Settings }) }
    $pickDst = { $p = Pick-Folder (L 'Куда сохранять фото' 'Rasmlar qayerga saqlansin') $script:S.Folder; if ($p) { $script:S.Folder = $p; Save-Settings; Update-DeviceCard } }
    $bDst.Add_Click($pickDst); $bFolder.Add_Click($pickDst)
    $bLog.Add_Click({ $f = Join-Path $script:stateDir 'jurnal.txt'; if (Test-Path -LiteralPath $f) { Start-Process notepad.exe ('"' + $f + '"') } else { Request-Msg (L 'Ошибок пока не было.' "Hozircha xato bo‘lmagan.") } })

    # sahifalar
    $cSave.Add_Click({ Request-Job 'save' }); $cSend.Add_Click({ Show-Page 'Send' })
    $bOpen.Add_Click({ Open-Folder }); $dOpen.Add_Click({ Open-Folder }); $dRetry.Add_Click({ Retry-Failed }); $b3u.Add_Click({ Open-3u }); $d3u.Add_Click({ Open-3u }); $dHome.Add_Click({ Show-Page 'Home' })
    if ($path3u) { try { if (-not $script:icon3u) { $script:icon3u = [XWin]::AppIcon($path3u, 64) }; if ($script:icon3u) { $i3u.Source = $script:icon3u; Vis $i3uF $false } } catch {} }
    else { Vis $b3u $false; Vis $sep3u $false; $bOpen.Tag = New-Object Windows.CornerRadius(12) }
    $bDir.Add_Click({ $p = Pick-Folder (L 'Папка с фото и видео' 'Rasm va videolar papkasi') $(if ($script:S.Last) { $script:S.Last } else { $script:S.Folder }); if ($p) { Set-Source @($p) } })
    $bFiles.Add_Click({ $od = New-Object Microsoft.Win32.OpenFileDialog; $od.Multiselect = $true; $od.InitialDirectory = $script:S.Folder
        $od.Filter = (L 'Фото и видео' 'Rasm va video') + '|' + ((($PhotoExt + $VideoExt) | ForEach-Object { "*$_" }) -join ';')
        if ($od.ShowDialog($win)) { Set-Source $od.FileNames } })
    $pgSend.Add_DragEnter({ $drop.BorderBrush = Br 'Btn' }); $pgSend.Add_DragLeave({ $drop.BorderBrush = [Windows.Media.Brushes]::Transparent })
    $pgSend.Add_Drop({ param($s, $e) $drop.BorderBrush = [Windows.Media.Brushes]::Transparent; $f = $e.Data.GetData('FileDrop'); if ($f) { Set-Source $f } })
    $tAlbum.Text = $script:S.Album; $tAlbum.Add_LostFocus({ $script:S.Album = $tAlbum.Text; Save-Settings })
    $tAlbum.Add_TextChanged({ if ($script:page -eq 'Send') { $phHead.Text = $(if ($tAlbum.Text) { $tAlbum.Text } else { 'Xotira' }) } })
    $bSend.Add_Click({ $script:S.Album = $tAlbum.Text; Save-Settings; Request-Job 'send' })
    try { $ver.Text = [string]$script:Version } catch {}
    $bPause.Add_Click({ Set-Pause (-not $script:pause) })
    $bStop.Add_Click({ $script:stop = $true; $pLeft.Text = (L 'Останавливаю' "To‘xtatilmoqda") }); $bCancel.Add_Click({ $script:stop = $true; $script:goHome = $true })
    $cmbPhone.Add_SelectionChanged({ if (-not $script:busy -and -not $script:filling -and $cmbPhone.SelectedIndex -ge 0) { $script:pick = $script:ids[$cmbPhone.SelectedIndex] } })
    if ($script:srcList.Count) { Show-Source }

    if ($init) { $win.Add_Closing({ param($s, $e)
        if ($script:busy) { $e.Cancel = $true; if (-not $script:closing) { [void]$win.Dispatcher.BeginInvoke([Action]{
            $a = Ask-Dialog (L 'Идёт копирование' 'Nusxalash ketyapti') (L 'Остановить и закрыть Xotira? В следующий раз продолжу с этого места.' "To‘xtatib, Xotira yopilsinmi? Keyingi safar shu joydan davom etadi.") @(@((L 'Не закрывать' 'Yopmaslik'), 'AlBold'), @((L 'Остановить и закрыть' "To‘xtatib yopish"), 'AlRed')) 0
            if ($a -eq 1) { $script:closing = $true; $script:stop = $true } }) } }
        else { $script:closed = $true } }) }
}
function Request-Msg([string]$t) { $script:msgT = $t; [void]$win.Dispatcher.BeginInvoke([Action]{ Msg $script:msgT }) }

$script:srcFiles = @(); $script:srcSize = [double]0; $script:asked = @{}; $script:inTick = $false; $script:page = 'Home'; $script:prevPage = ''; $script:prevTick = 0; $script:linking = $false; $script:nextJob = ''; $script:pick = ''; $script:askT = 0; $script:relook = $false; $script:hookT = 0; $script:newVer = $false; $script:pWatch = New-Object Diagnostics.Stopwatch
$timer = New-Object Windows.Threading.DispatcherTimer; $timer.Interval = [TimeSpan]::FromMilliseconds(600)
$timer.Add_Tick({ Set-Clock; if ($script:busy -or $script:inTick) { return }; $script:inTick = $true
    try {
        if (-not $script:newVer -and $script:meTime) {
            $t = [IO.File]::GetLastWriteTimeUtc($script:me)
            if ($t -ne $script:meTime) {
                $script:meTime = $t
                if (Test-UpdateFile $script:me) { $script:newVer = $true; Vis $bUpd $true; [XMove]::Go($bUpd, $pOp, 0, 1, 320, 0, 'out') }
            }
        }
        Check-Phones
    } catch { Log "$_" } finally { $script:inTick = $false } })
Wait-Engine
[XDev]::Watch()
try { [void][XWin]::SetCurrentProcessExplicitAppUserModelID('iLevel.Xotira') } catch {}
$script:win = $null; $script:cheer = $false; [XMove]::On = $sp.Anim
Build-Window
Show-Page 'Home' $true
$rootG.Opacity = 0
# Kirish animatsiyasi tugagach oyna ichi yumshoq ochiladi
function Start-Intro {
    [XMove]::Go($rootG, $pOp, 0, 1, 240, 0, 'out'); [XMove]::Rise($phonePane, 150, .62, .76, 0); [XMove]::Rise($pgHome, 26, .55, 1, 90); [XMove]::Go($pgHome, $pOp, 0, 1, 320, 90, 'out')
    [XMove]::Rise($dawnU, 150, 1.5, 1, 160); [XMove]::Rise($hillAU, 70, 1, 1, 60); [XMove]::Rise($hillBU, 100, .9, 1, 30); [XMove]::Rise($hillCU, 130, .8, 1, 0); Set-Bob $true   # tong otadi
    $timer.Start(); if ($sp.Err) { Log "zastavka: $($sp.Err)" }
    Save-RunningBackup
    if ($script:S.Last) { Clear-PartFiles $script:S.Last }
    [void]$win.Dispatcher.BeginInvoke([Windows.Threading.DispatcherPriority]::ApplicationIdle, [Action]{ Install-Shortcuts })
}
$script:intro = New-Object Windows.Threading.DispatcherTimer; $script:intro.Interval = [TimeSpan]::FromMilliseconds(15)
$script:intro.Add_Tick({ if ($sp.Out) { $script:intro.Stop(); Start-Intro } })
$win.Add_ContentRendered({ $h = (New-Object Windows.Interop.WindowInteropHelper $win).Handle; [void][XWin]::ShowWindow($h, 5); [void][XWin]::SetForegroundWindow($h); [void]$win.Activate(); $sp.Ready = $true; $script:intro.Start() })
[void]$win.ShowDialog()
$timer.Stop(); $sp.Kill = $true; Close-Phone
try { $script:mutex.ReleaseMutex(); $script:mutex.Dispose() } catch {}
[Environment]::Exit(0)
