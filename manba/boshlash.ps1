# Xotira - Android telefon <-> kompyuter: rasm va videolar
$script:Version = '5.2'
# SAQLASH : istalgan Android -> <Disk>\<Telefon nomi>\  (bitta papka, nomi sanadan boshlanadi: eskilari tepada)
# YOZISH  : kompyuterdagi papka/fayllar -> telefon galereyasi (DCIM\<albom>), eskisidan yangisiga, sanasi bilan
# Telefon USB orqali "Fayl uzatish" (MTP) rejimida ulanadi. Aloqa uzilsa - kutadi va o'zi davom ettiradi.

$XDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
foreach ($a in 'WindowsBase', 'PresentationCore', 'PresentationFramework') { [void][Reflection.Assembly]::LoadWithPartialName($a) }
$script:sp = [hashtable]::Synchronized(@{ Ready = $false; Out = $true; Kill = $false; T0 = 0; Min = 1260; Anim = [Windows.SystemParameters]::ClientAreaAnimation; Err = '' })
trap {
    $m = "$_`r`n$($_.InvocationInfo.PositionMessage)"
    $sp.Kill = $true
    try { [IO.File]::WriteAllText((Join-Path $XDir 'Xotira_xato.txt'), $m) } catch {}
    try { [void][Windows.MessageBox]::Show("Ошибка / Xato:`n`n$m", 'Xotira') } catch {}
    [Environment]::Exit(1)
}
# Bitta nusxada ishlaydi: ochiq bo'lsa - o'sha oynani ko'rsatadi. Yangilangach qayta ochilsa - eskisi yopilishini kutadi
$script:mutex = New-Object System.Threading.Mutex($false, 'XotiraDastur'); $own = $false
try { $own = $script:mutex.WaitOne($(if ($env:XOTIRA_QAYTA) { 6000 } else { 0 })) } catch { $own = $true }
if (-not $own) {
    $p = @(Get-Process powershell -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $PID -and $_.MainWindowTitle -eq 'Xotira' })
    if ($p.Count) { try { [void](New-Object -ComObject WScript.Shell).AppActivate($p[0].Id); Add-Type -Namespace N -Name W -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c); [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);'; $h = $p[0].MainWindowHandle; if ([N.W]::IsIconic($h)) { [void][N.W]::ShowWindow($h, 9) }; [void][N.W]::SetForegroundWindow($h) } catch {} }
    exit 0
}
$script:nop = [Action]{}
$dispatcher = [Windows.Threading.Dispatcher]::CurrentDispatcher
function Pump { $dispatcher.Invoke($script:nop, [Windows.Threading.DispatcherPriority]::Background) }

# Yonma-yon ish: alohida oqimda bajariladi
function Start-Side([string]$code, [hashtable]$vars, [bool]$sta) {
    $r = [Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace([Management.Automation.Runspaces.InitialSessionState]::CreateDefault2())
    if ($sta) { $r.ApartmentState = 'STA' }
    $r.ThreadOptions = 'ReuseThread'; $r.Open()
    foreach ($k in $vars.Keys) { $r.SessionStateProxy.SetVariable($k, $vars[$k]) }
    $p = [Management.Automation.PowerShell]::Create(); $p.Runspace = $r; [void]$p.AddScript($code)
    return @{ Ps = $p; Run = $p.BeginInvoke() }
}

# Kirish animatsiyasi o'z oqimida ketadi, shuning uchun dastur yuklanayotganda ham qotmaydi
$SplashXaml = @'
##zastavka.xaml##
'@
try {
    $sp.Out = $false
    $script:spRun = Start-Side @'
try {
    # Yashirin ishga tushganda Windows birinchi oynani ko'rsatmaydi - shuning uchun avval bo'sh oyna
    $z = [Windows.Window]::new(); $z.WindowStyle = 'None'; $z.ShowInTaskbar = $false; $z.Width = 1; $z.Height = 1; $z.Left = -9999; $z.Top = -9999; $z.ShowActivated = $false; $z.Show(); $z.Close()
    $w = [Windows.Markup.XamlReader]::Parse($xaml)
    $end = { $t.Stop(); $w.Close(); [Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown() }
    $out = $w.Resources['out']; $out.Add_Completed($end)
    $t = [Windows.Threading.DispatcherTimer]::new(); $t.Interval = [TimeSpan]::FromMilliseconds(20)
    $t.Add_Tick({
        if ($sp.Kill) { & $end; return }
        if ($sp.Ready -and -not $sp.Out -and [Environment]::TickCount - $sp.T0 -ge $sp.Min) { $sp.Out = $true; if ($sp.Anim) { $out.Begin($w) } else { & $end } }
    })
    $w.Add_ContentRendered({ $sp.T0 = [Environment]::TickCount; if ($sp.Anim) { $w.Resources['in'].Begin($w) }; $t.Start() })
    if (-not $sp.Anim) {   # Windows'da animatsiya o'chirilgan: tayyor belgi turadi
        $sp.Min = 0; $w.FindName('ic').Opacity = 1; $s = $w.FindName('icS'); $s.ScaleX = 1; $s.ScaleY = 1; $w.FindName('arr').Opacity = 1; $w.FindName('arS').ScaleX = 1; $w.FindName('arS').ScaleY = 1; $w.FindName('arT').Y = 0; $w.FindName('sunT').Y = 0
    }
    $w.Show(); [Windows.Threading.Dispatcher]::Run()
} catch { $sp.Err = "$_" }
$sp.Out = $true
'@ @{ sp = $sp; xaml = $SplashXaml } $true
} catch { $sp.Err = "$_"; $sp.Out = $true }

$engine = @'
##kod##
'@
# Modul xotirada yig'iladi (diskdagi imzosiz dll'ni Windows himoyasi bloklaydi) va yonma-yon oqimda, kutdirmaslik uchun
$script:eng = Start-Side 'Add-Type -TypeDefinition $code -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml -IgnoreWarnings' @{ code = $engine } $false
function Wait-Engine {
    [void]$script:eng.Ps.EndInvoke($script:eng.Run)
    if ($script:eng.Ps.HadErrors) { throw [string]($script:eng.Ps.Streams.Error | Select-Object -First 1) }
    $script:eng.Ps.Runspace.CloseAsync()
}
