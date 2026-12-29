# Xotira - Android telefon <-> kompyuter: rasm va videolar
$script:Version = '5.3'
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
<!-- Заставка при запуске: логотип и его анимация -->
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Xotira..." Width="420" Height="420"
    WindowStyle="None" AllowsTransparency="True" Background="Transparent" ShowInTaskbar="False"
    ShowActivated="False" IsHitTestVisible="False" Topmost="True" WindowStartupLocation="CenterScreen">
  <Window.Resources>
    <Storyboard x:Key="in">
      <DoubleAnimation Storyboard.TargetName="ic" Storyboard.TargetProperty="Opacity" From="0" To="1"
          BeginTime="0:0:0.000" Duration="0:0:0.150"/>
      <DoubleAnimationUsingKeyFrames Storyboard.TargetName="icS" Storyboard.TargetProperty="ScaleX">
        <LinearDoubleKeyFrame KeyTime="0:0:0.000" Value="0.6"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.017" Value="0.6111"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.033" Value="0.6396"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.050" Value="0.6791"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.067" Value="0.7244"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.083" Value="0.7716"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.100" Value="0.8175"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.117" Value="0.8602"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.133" Value="0.8983"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.150" Value="0.9311"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.167" Value="0.9583"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.183" Value="0.98"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.200" Value="0.9968"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.217" Value="1.009"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.233" Value="1.017"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.250" Value="1.022"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.267" Value="1.025"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.283" Value="1.025"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.300" Value="1.024"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.317" Value="1.022"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.333" Value="1.02"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.350" Value="1.017"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.367" Value="1.014"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.383" Value="1.011"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.400" Value="1.008"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.417" Value="1.006"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.433" Value="1.004"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.450" Value="1.002"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.467" Value="1.001"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.483" Value="1"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.500" Value="0.9993"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.517" Value="0.9988"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.533" Value="0.9985"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.550" Value="0.9984"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.567" Value="0.9984"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.584" Value="1"/>
      </DoubleAnimationUsingKeyFrames>
      <DoubleAnimationUsingKeyFrames Storyboard.TargetName="icS" Storyboard.TargetProperty="ScaleY">
        <LinearDoubleKeyFrame KeyTime="0:0:0.000" Value="0.6"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.017" Value="0.6111"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.033" Value="0.6396"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.050" Value="0.6791"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.067" Value="0.7244"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.083" Value="0.7716"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.100" Value="0.8175"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.117" Value="0.8602"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.133" Value="0.8983"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.150" Value="0.9311"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.167" Value="0.9583"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.183" Value="0.98"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.200" Value="0.9968"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.217" Value="1.009"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.233" Value="1.017"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.250" Value="1.022"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.267" Value="1.025"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.283" Value="1.025"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.300" Value="1.024"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.317" Value="1.022"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.333" Value="1.02"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.350" Value="1.017"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.367" Value="1.014"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.383" Value="1.011"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.400" Value="1.008"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.417" Value="1.006"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.433" Value="1.004"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.450" Value="1.002"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.467" Value="1.001"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.483" Value="1"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.500" Value="0.9993"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.517" Value="0.9988"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.533" Value="0.9985"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.550" Value="0.9984"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.567" Value="0.9984"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.584" Value="1"/>
      </DoubleAnimationUsingKeyFrames>
      <DoubleAnimationUsingKeyFrames Storyboard.TargetName="arr" Storyboard.TargetProperty="Opacity">
        <LinearDoubleKeyFrame KeyTime="0:0:0.000" Value="0"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.330" Value="0"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.400" Value="1"/>
      </DoubleAnimationUsingKeyFrames>
      <DoubleAnimationUsingKeyFrames Storyboard.TargetName="arS" Storyboard.TargetProperty="ScaleX">
        <LinearDoubleKeyFrame KeyTime="0:0:0.000" Value="0.34"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.330" Value="0.34"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.347" Value="0.3555"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.363" Value="0.3962"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.380" Value="0.454"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.397" Value="0.5222"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.413" Value="0.5951"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.430" Value="0.6682"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.447" Value="0.7383"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.463" Value="0.8029"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.480" Value="0.8605"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.497" Value="0.9102"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.513" Value="0.9517"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.530" Value="0.9852"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.547" Value="1.011"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.563" Value="1.03"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.580" Value="1.043"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.597" Value="1.051"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.613" Value="1.055"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.630" Value="1.055"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.647" Value="1.053"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.663" Value="1.049"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.680" Value="1.043"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.697" Value="1.037"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.713" Value="1.031"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.730" Value="1.025"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.747" Value="1.02"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.763" Value="1.014"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.780" Value="1.01"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.797" Value="1.006"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.813" Value="1.003"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.830" Value="1"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.847" Value="0.9984"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.863" Value="0.997"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.880" Value="0.9961"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.897" Value="0.9956"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.913" Value="0.9954"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.930" Value="0.9955"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.947" Value="0.9957"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.963" Value="0.9961"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.980" Value="0.9966"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.997" Value="0.9971"/>
        <LinearDoubleKeyFrame KeyTime="0:0:1.014" Value="1"/>
      </DoubleAnimationUsingKeyFrames>
      <DoubleAnimationUsingKeyFrames Storyboard.TargetName="arS" Storyboard.TargetProperty="ScaleY">
        <LinearDoubleKeyFrame KeyTime="0:0:0.000" Value="0.34"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.330" Value="0.34"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.347" Value="0.3555"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.363" Value="0.3962"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.380" Value="0.454"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.397" Value="0.5222"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.413" Value="0.5951"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.430" Value="0.6682"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.447" Value="0.7383"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.463" Value="0.8029"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.480" Value="0.8605"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.497" Value="0.9102"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.513" Value="0.9517"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.530" Value="0.9852"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.547" Value="1.011"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.563" Value="1.03"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.580" Value="1.043"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.597" Value="1.051"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.613" Value="1.055"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.630" Value="1.055"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.647" Value="1.053"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.663" Value="1.049"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.680" Value="1.043"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.697" Value="1.037"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.713" Value="1.031"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.730" Value="1.025"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.747" Value="1.02"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.763" Value="1.014"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.780" Value="1.01"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.797" Value="1.006"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.813" Value="1.003"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.830" Value="1"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.847" Value="0.9984"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.863" Value="0.997"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.880" Value="0.9961"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.897" Value="0.9956"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.913" Value="0.9954"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.930" Value="0.9955"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.947" Value="0.9957"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.963" Value="0.9961"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.980" Value="0.9966"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.997" Value="0.9971"/>
        <LinearDoubleKeyFrame KeyTime="0:0:1.014" Value="1"/>
      </DoubleAnimationUsingKeyFrames>
      <DoubleAnimationUsingKeyFrames Storyboard.TargetName="arT" Storyboard.TargetProperty="Y">
        <LinearDoubleKeyFrame KeyTime="0:0:0.000" Value="-250"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.330" Value="-250"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.347" Value="-244.1"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.363" Value="-228.5"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.380" Value="-206.1"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.397" Value="-179.6"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.413" Value="-151.1"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.430" Value="-122.4"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.447" Value="-94.74"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.463" Value="-69.23"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.480" Value="-46.51"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.497" Value="-26.95"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.513" Value="-10.7"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.530" Value="2.256"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.547" Value="12.11"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.563" Value="19.12"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.580" Value="23.64"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.597" Value="26.04"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.613" Value="26.7"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.630" Value="25.99"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.647" Value="24.28"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.663" Value="21.85"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.680" Value="19"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.697" Value="15.95"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.713" Value="12.89"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.730" Value="9.949"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.747" Value="7.241"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.763" Value="4.833"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.780" Value="2.765"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.797" Value="1.051"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.813" Value="-0.3126"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.830" Value="-1.346"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.847" Value="-2.078"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.863" Value="-2.546"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.880" Value="-2.79"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.897" Value="-2.851"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.913" Value="-2.768"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.930" Value="-2.579"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.947" Value="-2.317"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.963" Value="-2.011"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.980" Value="-1.684"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.997" Value="-1.357"/>
        <LinearDoubleKeyFrame KeyTime="0:0:1.013" Value="-1.045"/>
        <LinearDoubleKeyFrame KeyTime="0:0:1.030" Value="-0.7571"/>
        <LinearDoubleKeyFrame KeyTime="0:0:1.047" Value="0"/>
      </DoubleAnimationUsingKeyFrames>
      <DoubleAnimationUsingKeyFrames Storyboard.TargetName="phT" Storyboard.TargetProperty="Y">
        <LinearDoubleKeyFrame KeyTime="0:0:0.000" Value="0"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.330" Value="0"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.430" Value="-34"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.560" Value="-10"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.700" Value="4"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.820" Value="0"/>
      </DoubleAnimationUsingKeyFrames>
      <DoubleAnimationUsingKeyFrames Storyboard.TargetName="sunT" Storyboard.TargetProperty="Y">
        <LinearDoubleKeyFrame KeyTime="0:0:0" Value="190"/>
        <LinearDoubleKeyFrame KeyTime="0:0:0.640" Value="190"/>
        <SplineDoubleKeyFrame KeyTime="0:0:1.240" Value="0" KeySpline=".23,1,.32,1"/>
      </DoubleAnimationUsingKeyFrames>
      <DoubleAnimationUsingKeyFrames Storyboard.TargetName="bob" Storyboard.TargetProperty="Y" BeginTime="0:0:1.45"
          RepeatBehavior="Forever">
        <EasingDoubleKeyFrame KeyTime="0:0:0" Value="0"/>
        <SplineDoubleKeyFrame KeyTime="0:0:0.36" Value="44" KeySpline=".32,.72,0,1"/>
        <SplineDoubleKeyFrame KeyTime="0:0:0.82" Value="0" KeySpline=".23,1,.32,1"/>
        <LinearDoubleKeyFrame KeyTime="0:0:1.25" Value="0"/>
      </DoubleAnimationUsingKeyFrames>
    </Storyboard>
    <Storyboard x:Key="out">
      <DoubleAnimation Storyboard.TargetName="icS" Storyboard.TargetProperty="ScaleX" To="1.55"
          BeginTime="0:0:0.000" Duration="0:0:0.260">
        <DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseIn"/></DoubleAnimation.EasingFunction>
      </DoubleAnimation>
      <DoubleAnimation Storyboard.TargetName="icS" Storyboard.TargetProperty="ScaleY" To="1.55"
          BeginTime="0:0:0.000" Duration="0:0:0.260">
        <DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseIn"/></DoubleAnimation.EasingFunction>
      </DoubleAnimation>
      <DoubleAnimation Storyboard.TargetName="all" Storyboard.TargetProperty="Opacity" From="1" To="0"
          BeginTime="0:0:0.040" Duration="0:0:0.220">
        <DoubleAnimation.EasingFunction><QuadraticEase EasingMode="EaseIn"/></DoubleAnimation.EasingFunction>
      </DoubleAnimation>
    </Storyboard>
  </Window.Resources>
  <Grid x:Name="all">
    <Viewbox x:Name="ic" Width="176" Height="176" Opacity="0" RenderTransformOrigin=".5,.5">
      <Viewbox.RenderTransform><ScaleTransform x:Name="icS" ScaleX=".6" ScaleY=".6"/></Viewbox.RenderTransform>
      <Canvas Width="1024" Height="1024">
        <Path
            Data="M350.064,0 L673.936,0 C774.735,0 825.135,0 879.388,17.155 C938.623,38.715 985.285,85.377
              1006.845,144.612 C1024,198.865 1024,249.265 1024,350.064 L1024,673.936 C1024,774.735 1024,825.135
              1006.845,879.388 C985.285,938.623 938.623,985.285 879.388,1006.845 C825.135,1024 774.735,1024
              673.936,1024 L350.064,1024 C249.265,1024 198.865,1024 144.612,1006.845 C85.377,985.285 38.715,938.623
              17.155,879.388 C0,825.135 0,774.735 0,673.936 L0,350.064 C0,249.265 0,198.865 17.155,144.612
              C38.715,85.377 85.377,38.715 144.612,17.155 C198.865,0 249.265,0 350.064,0 Z" Fill="#0A5BE6">
          <Path.Effect>
            <DropShadowEffect BlurRadius="150" ShadowDepth="46" Direction="270" Opacity=".42" Color="#001A4D"/>
          </Path.Effect>
        </Path>
        <Canvas Width="1024" Height="1024"
            Clip="M350.064,0 L673.936,0 C774.735,0 825.135,0 879.388,17.155 C938.623,38.715 985.285,85.377
              1006.845,144.612 C1024,198.865 1024,249.265 1024,350.064 L1024,673.936 C1024,774.735 1024,825.135
              1006.845,879.388 C985.285,938.623 938.623,985.285 879.388,1006.845 C825.135,1024 774.735,1024
              673.936,1024 L350.064,1024 C249.265,1024 198.865,1024 144.612,1006.845 C85.377,985.285 38.715,938.623
              17.155,879.388 C0,825.135 0,774.735 0,673.936 L0,350.064 C0,249.265 0,198.865 17.155,144.612
              C38.715,85.377 85.377,38.715 144.612,17.155 C198.865,0 249.265,0 350.064,0 Z">
          <Rectangle Width="1024" Height="1024">
            <Rectangle.Fill>
              <LinearGradientBrush EndPoint="0,1">
                <GradientStop Color="#57B4FF" Offset="0"/>
                <GradientStop Color="#0A5BE6" Offset="1"/>
              </LinearGradientBrush>
            </Rectangle.Fill>
          </Rectangle>
          <Canvas>
            <Canvas.RenderTransform>
              <TransformGroup>
                <ScaleTransform ScaleX="0.925" ScaleY="0.925"/>
                <TranslateTransform X="38.4" Y="20"/>
              </TransformGroup>
            </Canvas.RenderTransform>
            <Canvas>
              <Canvas.RenderTransform><TranslateTransform x:Name="phT" Y="0"/></Canvas.RenderTransform>
              <Rectangle Canvas.Left="306" Canvas.Top="96" Width="412" Height="548" RadiusX="98" RadiusY="98"
                  Fill="White">
                <Rectangle.Effect>
                  <DropShadowEffect BlurRadius="70" ShadowDepth="20" Direction="270" Opacity=".36" Color="#04205E"/>
                </Rectangle.Effect>
              </Rectangle>
              <Canvas>
                <Canvas.Clip><RectangleGeometry Rect="336,126,352,488" RadiusX="70" RadiusY="70"/></Canvas.Clip>
                <Rectangle Canvas.Left="336" Canvas.Top="126" Width="352" Height="488" RadiusX="0" RadiusY="0">
                  <Rectangle.Fill>
                    <LinearGradientBrush EndPoint="0,1">
                      <GradientStop Color="#0E3A4C" Offset="0"/>
                      <GradientStop Color="#1F6E78" Offset="0.5"/>
                      <GradientStop Color="#8CC3A8" Offset="0.85"/>
                      <GradientStop Color="#FAD19B" Offset="1"/>
                    </LinearGradientBrush>
                  </Rectangle.Fill>
                </Rectangle>
                <Path Data="M336,440 C406,388 466,452 546,424 C616,400 646,430 688,404 V614 H336 Z" Fill="#3C8C89"/>
                <Path Data="M336,520 C446,468 546,520 688,470 V614 H336 Z" Fill="#14525C"/>
              </Canvas>
              <Rectangle Canvas.Left="458" Canvas.Top="150" Width="108" Height="28" RadiusX="14" RadiusY="14"
                  Fill="#FFFFFF"/>
            </Canvas>
            <Canvas x:Name="arr" Opacity="0">
              <Canvas.RenderTransform>
                <TransformGroup>
                  <ScaleTransform x:Name="arS" CenterX="512" CenterY="560" ScaleX=".34" ScaleY=".34"/>
                  <TranslateTransform x:Name="arT" Y="-250"/>
                  <TranslateTransform x:Name="bob"/>
                </TransformGroup>
              </Canvas.RenderTransform>
              <Path Data="M386,470 H638 V722 H726 L512,930 L298,722 H386 Z" Fill="White" Stroke="White"
                  StrokeThickness="68" StrokeLineJoin="Round">
                <Path.Effect>
                  <DropShadowEffect BlurRadius="70" ShadowDepth="20" Direction="270" Opacity=".36" Color="#04205E"/>
                </Path.Effect>
              </Path>
              <Canvas Clip="M386,470 H638 V722 H726 L512,930 L298,722 H386 Z">
                <Rectangle Canvas.Left="200" Canvas.Top="440" Width="624" Height="520" RadiusX="0" RadiusY="0">
                  <Rectangle.Fill>
                    <LinearGradientBrush MappingMode="Absolute" StartPoint="0,30" EndPoint="0,360">
                      <GradientStop Color="#FF7350" Offset="0"/>
                      <GradientStop Color="#FFA64D" Offset="0.5"/>
                      <GradientStop Color="#FFD98A" Offset="1"/>
                    </LinearGradientBrush>
                  </Rectangle.Fill>
                </Rectangle>
                <Canvas>
                  <Canvas.RenderTransform><TranslateTransform x:Name="sunT" Y="190"/></Canvas.RenderTransform>
                  <Ellipse Canvas.Left="514" Canvas.Top="528" Width="92" Height="92" Fill="#FFF7E0"/>
                </Canvas>
                <Path Data="M282,800 L386,700 L452,640 L526,712 L578,668 L638,730 L742,800 V960 H282 Z">
                  <Path.Fill>
                    <LinearGradientBrush MappingMode="Absolute" StartPoint="0,640" EndPoint="0,930">
                      <GradientStop Color="#C8405F" Offset="0"/>
                      <GradientStop Color="#8A2A62" Offset="1"/>
                    </LinearGradientBrush>
                  </Path.Fill>
                </Path>
                <Path Data="M282,812 C392,752 482,836 582,786 C642,758 692,790 742,770 V960 H282 Z" Fill="#5E1B50"/>
              </Canvas>
            </Canvas>
          </Canvas>
        </Canvas>
      </Canvas>
    </Viewbox>
  </Grid>
</Window>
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
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using CT = System.Runtime.InteropServices.ComTypes;

public class XItem { public string Id; public string Name; public long Size; public DateTime Date; public bool IsFolder; }

[StructLayout(LayoutKind.Sequential, Pack = 4)]
public struct XKey { public Guid F; public uint P; public XKey(string g, uint p) { F = new Guid(g); P = p; } }

[StructLayout(LayoutKind.Explicit, Size = 24)]
public struct XVar { [FieldOffset(0)] public ushort vt; [FieldOffset(8)] public IntPtr ptr; [FieldOffset(8)] public double dbl; }

[ComImport, Guid("a1567595-4c2f-4574-a6fa-ecef917b9a40"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IXManager {
    [PreserveSig] int GetDevices([In, Out, MarshalAs(UnmanagedType.LPArray)] IntPtr[] ids, ref uint n);
    [PreserveSig] int RefreshDeviceList();
    [PreserveSig] int GetDeviceFriendlyName([MarshalAs(UnmanagedType.LPWStr)] string id, [In, Out, MarshalAs(UnmanagedType.LPArray)] char[] s, ref uint n);
    [PreserveSig] int GetDeviceDescription([MarshalAs(UnmanagedType.LPWStr)] string id, [In, Out, MarshalAs(UnmanagedType.LPArray)] char[] s, ref uint n);
    [PreserveSig] int GetDeviceManufacturer([MarshalAs(UnmanagedType.LPWStr)] string id, [In, Out, MarshalAs(UnmanagedType.LPArray)] char[] s, ref uint n);
}
[ComImport, Guid("625e2df8-6392-4cf0-9ad1-3cfa5f17775c"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IXDevice {
    void Open([MarshalAs(UnmanagedType.LPWStr)] string id, IXValues client);
    void SendCommand(uint flags, IXValues p, out IXValues r);
    void Content(out IXContent c);
    void Capabilities(out IntPtr c);
    void Cancel();
    void Close();
}
[ComImport, Guid("6a96ed84-7c73-4480-9938-bf5af477d426"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IXContent {
    void EnumObjects(uint flags, [MarshalAs(UnmanagedType.LPWStr)] string parent, IXValues filter, out IXEnum e);
    void Properties(out IXProps p);
    void Transfer(out IXResources r);
    void CreateObjectWithPropertiesOnly(IXValues v, [MarshalAs(UnmanagedType.LPWStr)] ref string id);
    void CreateObjectWithPropertiesAndData(IXValues v, out CT.IStream s, ref uint buf, IntPtr cookie);
    void Delete(uint opt, IXVarCol ids, IntPtr results);
}
[ComImport, Guid("10ece955-cf41-4728-bfa0-41eedf1bbf19"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IXEnum { [PreserveSig] int Next(uint n, [In, Out, MarshalAs(UnmanagedType.LPArray)] IntPtr[] ids, ref uint got); }
[ComImport, Guid("7f6d695c-03df-4439-a809-59266beee3a6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IXProps {
    void GetSupportedProperties([MarshalAs(UnmanagedType.LPWStr)] string id, out IXKeys k);
    void GetPropertyAttributes([MarshalAs(UnmanagedType.LPWStr)] string id, ref XKey k, out IXValues v);
    void GetValues([MarshalAs(UnmanagedType.LPWStr)] string id, IXKeys k, out IXValues v);
}
[ComImport, Guid("fd8878ac-d841-4d17-891c-e6829cdb6934"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IXResources {
    void GetSupportedResources([MarshalAs(UnmanagedType.LPWStr)] string id, out IXKeys k);
    void GetResourceAttributes([MarshalAs(UnmanagedType.LPWStr)] string id, ref XKey k, out IXValues v);
    void GetStream([MarshalAs(UnmanagedType.LPWStr)] string id, ref XKey k, uint mode, ref uint buf, out CT.IStream s);
}
[ComImport, Guid("6848f6f2-3155-4f86-b6f5-263eeeab3143"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IXValues {
    [PreserveSig] int GetCount(ref uint n);
    [PreserveSig] int GetAt(uint i, ref XKey k, ref XVar v);
    void SetValue(ref XKey k, ref XVar v);
    [PreserveSig] int GetValue(ref XKey k, out XVar v);
    void SetStringValue(ref XKey k, [MarshalAs(UnmanagedType.LPWStr)] string v);
    [PreserveSig] int GetStringValue(ref XKey k, out IntPtr v);
    void SetUnsignedIntegerValue(ref XKey k, uint v);
    [PreserveSig] int GetUnsignedIntegerValue(ref XKey k, out uint v);
    void SetSignedIntegerValue(ref XKey k, int v);
    [PreserveSig] int GetSignedIntegerValue(ref XKey k, out int v);
    void SetUnsignedLargeIntegerValue(ref XKey k, ulong v);
    [PreserveSig] int GetUnsignedLargeIntegerValue(ref XKey k, out ulong v);
    void SetSignedLargeIntegerValue(ref XKey k, long v);
    [PreserveSig] int GetSignedLargeIntegerValue(ref XKey k, out long v);
    void SetFloatValue(ref XKey k, float v);
    [PreserveSig] int GetFloatValue(ref XKey k, out float v);
    void SetErrorValue(ref XKey k, int v);
    [PreserveSig] int GetErrorValue(ref XKey k, out int v);
    void SetKeyValue(ref XKey k, ref XKey v);
    [PreserveSig] int GetKeyValue(ref XKey k, out XKey v);
    void SetBoolValue(ref XKey k, int v);
    [PreserveSig] int GetBoolValue(ref XKey k, out int v);
    void SetIUnknownValue(ref XKey k, IntPtr v);
    [PreserveSig] int GetIUnknownValue(ref XKey k, out IntPtr v);
    void SetGuidValue(ref XKey k, ref Guid v);
    [PreserveSig] int GetGuidValue(ref XKey k, out Guid v);
}
[ComImport, Guid("dada2357-e0ad-492e-98db-dd61c53ba353"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IXKeys { void GetCount(ref uint n); void GetAt(uint i, ref XKey k); void Add(ref XKey k); }
[ComImport, Guid("89b2e422-4f1b-4316-bcef-a44afea83eb3"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IXVarCol { void GetCount(ref uint n); void GetAt(uint i, ref XVar v); void Add(ref XVar v); }

// Android telefon bilan to'g'ridan-to'g'ri ishlash (Windows Portable Devices)
public class XDev {
    static readonly string O = "ef6b490d-5cd8-437a-affc-da8b60ee4a3c", D = "26d4979a-e643-4626-9e2b-736dc0c92fdc", S = "01a3057a-74d6-4e80-bea7-dc4c212ce50a", C = "204d9f0c-2292-4080-9f42-40664e70f859";
    static readonly Guid CT_FUNC = new Guid("99ed0160-17ff-4c44-9d98-1d7a6f941921"), CT_FOLDER = new Guid("27e2e392-a111-48e0-ab0c-e17705a05f85"),
        CT_IMAGE = new Guid("ef2107d5-a52a-4243-a26b-62d4176d7603"), CT_FILE = new Guid("0085e0a6-8d34-45d7-bc5c-447e59c73d48"), CT_UNSPEC = new Guid("28d8d31e-249c-454e-aabc-34883168e634"),
        FMT_UNSPEC = new Guid("30000000-ae6c-4804-98ba-c57b46965fe7"), FMT_EXIF = new Guid("38010000-ae6c-4804-98ba-c57b46965fe7");
    static XKey K(string g, uint p) { return new XKey(g, p); }
    static object New(string clsid) { return Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid(clsid))); }
    static IXValues NewValues() { return (IXValues)New("0c15d503-d017-47ce-9016-7b3f978721cc"); }
    [ThreadStatic] static IXManager man;
    static IXManager Man { get { if (man == null) man = (IXManager)New("0af10cec-2ecd-4b92-9581-34f6ae0637f3"); return man; } }
    [DllImport("ole32.dll")] static extern int PropVariantClear(ref XVar v);

    // Telefonlarni fonda qidirish (oyna qotmasin)
    static string[] found = new string[0]; static Dictionary<string, string> names = new Dictionary<string, string>();
    static volatile int turn; static volatile bool hold; static System.Threading.Thread watcher;
    public static string LastError = "";
    public static int Turn { get { return turn; } }
    public static bool Hold { get { return hold; } set { hold = value; } }   // nusxalash paytida qidirmaslik
    public static string[] Found { get { return found; } }
    public static string NameOf(string id) { lock (names) { string n; return names.TryGetValue(id, out n) ? n : "Android"; } }
    public static void Watch() {
        if (watcher != null) return;
        watcher = new System.Threading.Thread(delegate() {
            while (true) {
                if (!hold) {
                    try {
                        string[] r = List();
                        foreach (string id in r) { bool has; lock (names) has = names.ContainsKey(id); if (!has) { string n = FriendlyName(id); lock (names) names[id] = n; } }
                        found = r; LastError = "";
                    } catch (Exception e) { LastError = e.Message; }
                    turn++;
                }
                System.Threading.Thread.Sleep(700);
            }
        });
        watcher.IsBackground = true; watcher.Start();
    }

    public static string[] List() {
        List<string> r = new List<string>();
        Man.RefreshDeviceList();
        uint n = 0;
        if (Man.GetDevices(null, ref n) < 0 || n == 0) return r.ToArray();
        IntPtr[] p = new IntPtr[n];
        if (Man.GetDevices(p, ref n) < 0) return r.ToArray();
        for (int i = 0; i < p.Length; i++) {
            if (p[i] == IntPtr.Zero) continue;
            string id = Marshal.PtrToStringUni(p[i]); Marshal.FreeCoTaskMem(p[i]);
            string l = id.ToLowerInvariant();
            if (l.Contains("wpdbusenum") || l.Contains("usbstor") || l.Contains("vid_05ac")) continue;
            r.Add(id);
        }
        return r.ToArray();
    }
    public static string FriendlyName(string id) {
        for (int k = 0; k < 2; k++) {
            uint n = 0;
            if (k == 0) Man.GetDeviceFriendlyName(id, null, ref n); else Man.GetDeviceDescription(id, null, ref n);
            if (n < 2) continue;
            char[] c = new char[n];
            int hr = k == 0 ? Man.GetDeviceFriendlyName(id, c, ref n) : Man.GetDeviceDescription(id, c, ref n);
            string s = new string(c).TrimEnd('\0').Trim();
            if (hr >= 0 && s.Length > 0) return s;
        }
        return "Android";
    }

    IXDevice dev; IXContent con; IXProps props; IXResources res; IXKeys keys; IXEnum en;
    CT.IStream st; byte[] buf; IntPtr cnt = Marshal.AllocHGlobal(8);
    public string Id = "", Name = "", Model = "", Maker = "", Serial = "";

    static string Str(IXValues v, XKey k) {
        IntPtr p;
        if (v.GetStringValue(ref k, out p) < 0 || p == IntPtr.Zero) return "";
        string s = Marshal.PtrToStringUni(p); Marshal.FreeCoTaskMem(p); return s ?? "";
    }
    public void Open(string id) {
        IXValues ci = NewValues();
        XKey k = K(C, 2); ci.SetStringValue(ref k, "Xotira");
        k = K(C, 3); ci.SetUnsignedIntegerValue(ref k, 1);
        k = K(C, 4); ci.SetUnsignedIntegerValue(ref k, 0);
        k = K(C, 5); ci.SetUnsignedIntegerValue(ref k, 0);
        k = K(C, 8); ci.SetUnsignedIntegerValue(ref k, 0x20000);
        dev = (IXDevice)New("f7c0039a-4762-488a-b4b3-760ef9a1ba9b");
        dev.Open(id, ci);
        dev.Content(out con); con.Properties(out props); con.Transfer(out res);
        keys = (IXKeys)New("de2d022d-2480-43be-97f0-d1fa2cf98f4f");
        foreach (uint p in new uint[] { 4, 7, 11, 12, 19 }) { k = K(O, p); keys.Add(ref k); }
        Id = id; Name = NameOf(id);
        IXValues v; props.GetValues("DEVICE", null, out v);
        Maker = Str(v, K(D, 7)); Model = Str(v, K(D, 8)); Serial = Str(v, K(D, 9));
    }
    public void Close() {
        try { if (dev != null) dev.Close(); } catch { }
        foreach (object o in new object[] { st, en, keys, res, props, con, dev }) if (o != null) try { Marshal.ReleaseComObject(o); } catch { }
        st = null; en = null; keys = null; res = null; props = null; con = null; dev = null;
    }
    XItem Info(string id) {
        IXValues v; props.GetValues(id, keys, out v);
        XItem x = new XItem(); x.Id = id;
        Guid t; XKey k = K(O, 7);
        if (v.GetGuidValue(ref k, out t) >= 0) x.IsFolder = (t == CT_FOLDER || t == CT_FUNC);
        x.Name = Str(v, K(O, 12)); if (x.Name == "" || t == CT_FUNC) { string n = Str(v, K(O, 4)); if (n != "") x.Name = n; }
        ulong s; k = K(O, 11); if (v.GetUnsignedLargeIntegerValue(ref k, out s) >= 0) x.Size = (long)s;
        XVar d; k = K(O, 19);
        if (v.GetValue(ref k, out d) >= 0) { if (d.vt == 7 && d.dbl > 1) try { x.Date = DateTime.FromOADate(d.dbl); } catch { } PropVariantClear(ref d); }
        Marshal.ReleaseComObject(v);
        return x;
    }
    public void BeginEnum(string parent) { en = null; con.EnumObjects(0, parent, null, out en); }
    // null = tugadi
    public XItem[] NextBatch(int n) {
        IntPtr[] p = new IntPtr[n]; uint got = 0;
        int hr = en.Next((uint)n, p, ref got);
        if (hr < 0) Marshal.ThrowExceptionForHR(hr);
        if (got == 0) { Marshal.ReleaseComObject(en); en = null; return null; }
        List<string> ids = new List<string>();
        for (int i = 0; i < got; i++) { ids.Add(Marshal.PtrToStringUni(p[i])); Marshal.FreeCoTaskMem(p[i]); }
        List<XItem> r = new List<XItem>();
        foreach (string id in ids) r.Add(Info(id));
        return r.ToArray();
    }
    ulong Num(string id, XKey k) {
        IXValues v; props.GetValues(id, null, out v);
        ulong s; return v.GetUnsignedLargeIntegerValue(ref k, out s) >= 0 ? s : 0;
    }
    public double Capacity(string storage) { return Num(storage, K(S, 4)); }
    public double Free(string storage) { return Num(storage, K(S, 5)); }
    public XItem[] Storages() {
        List<XItem> r = new List<XItem>();
        BeginEnum("DEVICE");
        for (XItem[] b = NextBatch(10); b != null; b = NextBatch(10))
            foreach (XItem x in b) if (x.IsFolder && Capacity(x.Id) > 0) r.Add(x);
        return r.ToArray();
    }
    public string MakeFolder(string parent, string name) {
        IXValues v = NewValues();
        XKey k = K(O, 3); v.SetStringValue(ref k, parent);
        k = K(O, 4); v.SetStringValue(ref k, name);
        k = K(O, 12); v.SetStringValue(ref k, name);
        Guid g = CT_FOLDER; k = K(O, 7); v.SetGuidValue(ref k, ref g);
        string id = ""; con.CreateObjectWithPropertiesOnly(v, ref id); return id;
    }
    public void Remove(string id) {
        IXVarCol c = (IXVarCol)New("08a99e2f-6d6d-4b80-af5a-baf2bcbe4cb9");
        XVar v = new XVar(); v.vt = 31; v.ptr = Marshal.StringToCoTaskMemUni(id);
        try { c.Add(ref v); con.Delete(0, c, IntPtr.Zero); } finally { Marshal.FreeCoTaskMem(v.ptr); }
    }
    static int Chunk(uint opt) { if (opt == 0) opt = 262144; uint c = opt; while (c < 1048576) c += opt; return (int)c; }

    public void OpenRead(string id) {
        uint opt = 0; XKey k = K("e81e79be-34f0-41bf-b53f-f1a06ae87842", 0);
        res.GetStream(id, ref k, 0, ref opt, out st); buf = new byte[Chunk(opt)];
    }
    public int Read(Stream dst) {
        Marshal.WriteInt32(cnt, 0); st.Read(buf, buf.Length, cnt);
        int n = Marshal.ReadInt32(cnt); if (n > 0) dst.Write(buf, 0, n); return n;
    }
    public void EndIO() { if (st != null) { try { Marshal.ReleaseComObject(st); } catch { } st = null; } }

    public void OpenWrite(string parent, string name, long size, DateTime date) {
        string e = Path.GetExtension(name).ToLowerInvariant();
        bool jpg = e == ".jpg" || e == ".jpeg";
        try { Create(parent, name, size, date, jpg ? CT_IMAGE : CT_FILE, jpg ? FMT_EXIF : FMT_UNSPEC); }
        catch (Exception) { Create(parent, name, size, date, CT_UNSPEC, FMT_UNSPEC); }
    }
    void Create(string parent, string name, long size, DateTime date, Guid type, Guid fmt) {
        IXValues v = NewValues();
        XKey k = K(O, 3); v.SetStringValue(ref k, parent);
        k = K(O, 11); v.SetUnsignedLargeIntegerValue(ref k, (ulong)size);
        k = K(O, 12); v.SetStringValue(ref k, name);
        k = K(O, 4); v.SetStringValue(ref k, Path.GetFileNameWithoutExtension(name));
        k = K(O, 7); v.SetGuidValue(ref k, ref type);
        k = K(O, 6); v.SetGuidValue(ref k, ref fmt);
        XVar d = new XVar(); d.vt = 7; d.dbl = date.ToOADate();
        k = K(O, 19); v.SetValue(ref k, ref d); k = K(O, 18); v.SetValue(ref k, ref d);
        uint opt = 0; con.CreateObjectWithPropertiesAndData(v, out st, ref opt, IntPtr.Zero); buf = new byte[Chunk(opt)];
    }
    public int Write(Stream src) {
        int n = 0;
        while (n < buf.Length) { int r = src.Read(buf, n, buf.Length - n); if (r <= 0) break; n += r; }
        if (n > 0) st.Write(buf, n, IntPtr.Zero);
        return n;
    }
    public void Commit() { st.Commit(0); EndIO(); }
}

// Telefon bilan butun ish shu alohida oqimda boradi (COM obyektlar ham shu yerda ochiladi va yopiladi): oyna va animatsiyalar nusxalash paytida ham to'xtamaydi
public class XPhone {
    readonly XDev d = new XDev(); readonly Queue<System.Action> q = new Queue<System.Action>(); readonly object key = new object();
    System.Threading.Thread lane; bool over, cut; volatile bool run, stop, rest; long moved; Exception fail; System.Windows.Threading.DispatcherFrame frame;
    XItem[] items = new XItem[0]; string text = ""; double total, left, pickFree;
    public string Id { get { return d.Id; } } public string Name { get { return d.Name; } } public string Model { get { return d.Model; } } public string Maker { get { return d.Maker; } } public string Serial { get { return d.Serial; } }
    public XItem[] Items { get { return items; } } public string Text { get { return text; } } public double Total { get { return total; } } public double Left { get { return left; } }
    public double PickFree { get { return pickFree; } }
    public double Moved { get { return (double)System.Threading.Interlocked.Read(ref moved); } }
    public bool Cut { get { return cut; } }                      // oxirigacha o'qilmay to'xtatildi
    public bool Rest { get { return rest; } set { rest = value; } }   // pauza: fayl o'rtasida ham ishlaydi
    public void Cancel() { stop = true; }

    void Loop() {
        while (true) {
            System.Action a;
            lock (key) { while (q.Count == 0) { if (over) return; System.Threading.Monitor.Wait(key); } a = q.Dequeue(); }
            try { a(); } catch (Exception e) { fail = e; }
            lock (key) { run = false; if (frame != null) frame.Continue = false; }
        }
    }
    void Begin(System.Action a) {
        lock (key) {
            if (run || over) throw new InvalidOperationException(over ? "Telefon yopilgan" : "Telefon band");
            run = true; stop = false; rest = false; cut = false; fail = null; System.Threading.Interlocked.Exchange(ref moved, 0);
            if (lane == null) { lane = new System.Threading.Thread(Loop); lane.SetApartmentState(System.Threading.ApartmentState.STA); lane.IsBackground = true; lane.Start(); }
            q.Enqueue(a); System.Threading.Monitor.Pulse(key);
        }
    }
    // Ish tugashini kutadi, oyna shu paytda ishlab turadi. true - hali tugamadi (ms o'tdi)
    public bool Wait(int ms) {
        System.Windows.Threading.DispatcherFrame f = new System.Windows.Threading.DispatcherFrame();
        lock (key) { if (!run) return false; frame = f; }
        System.Windows.Threading.DispatcherTimer t = new System.Windows.Threading.DispatcherTimer(System.Windows.Threading.DispatcherPriority.Normal);
        t.Interval = TimeSpan.FromMilliseconds(ms); t.Tick += delegate { t.Stop(); f.Continue = false; }; t.Start();
        System.Windows.Threading.Dispatcher.PushFrame(f); t.Stop();
        lock (key) { if (frame == f) frame = null; return run; }
    }
    public void End() { Exception f = fail; fail = null; if (f != null) throw new Exception(f.Message, f); }

    void Look() { items = d.Storages(); total = left = 0; if (items.Length > 0) { total = d.Capacity(items[0].Id); left = d.Free(items[0].Id); } }
    public void StartOpen(string id) { Begin(delegate { d.Open(id); try { Look(); } catch (Exception) { items = new XItem[0]; } }); }
    public void StartLook() { Begin(delegate { items = new XItem[0]; Look(); }); }
    public void StartFree(string id) { Begin(delegate { pickFree = d.Free(id); }); }
    public void StartList(string id) {
        Begin(delegate {
            items = new XItem[0]; List<XItem> r = new List<XItem>(); d.BeginEnum(id);
            for (XItem[] b = d.NextBatch(40); b != null; b = d.NextBatch(40)) { r.AddRange(b); System.Threading.Interlocked.Add(ref moved, b.Length); if (stop) { cut = true; break; } }
            items = r.ToArray();
        });
    }
    public void StartFolder(string parent, string name) { Begin(delegate { text = ""; text = d.MakeFolder(parent, name); }); }
    public void StartRemove(string id) { Begin(delegate { d.Remove(id); }); }
    bool Go(int n) { if (n <= 0) return false; System.Threading.Interlocked.Add(ref moved, n); while (rest && !stop) System.Threading.Thread.Sleep(40); if (stop) { cut = true; return false; } return true; }
    public void StartRead(string id, string path) {
        Begin(delegate {
            using (FileStream f = new FileStream(path, FileMode.Create, FileAccess.Write, FileShare.Read, 65536)) {
                try { d.OpenRead(id); while (Go(d.Read(f))) { } } finally { d.EndIO(); }
            }
        });
    }
    // Yozish yarim yo'lda uzilmaydi: chala fayl telefonda qolmasin
    public void StartWrite(string parent, string name, Stream src, DateTime date) {
        Begin(delegate { try { d.OpenWrite(parent, name, src.Length, date); while (Go(d.Write(src))) { } if (cut) throw new OperationCanceledException(); d.Commit(); } finally { d.EndIO(); } });
    }
    public void Close() {
        lock (key) {
            if (over) return; over = true; stop = true;
            if (lane == null) return;
            q.Enqueue(delegate { d.Close(); }); System.Threading.Monitor.Pulse(key);
        }
        lane.Join(1500);   // telefon javob bermay qolgan bo'lsa ham oyna qotib qolmaydi
    }
}

// Rasm ichidagi sana: o'qish va (sanasi yo'q nusxalarga) yozish. Rasm sifatiga tegilmaydi.
public static class XExif {
    static readonly Regex Rx = new Regex(@"((?:19|20)\d\d):(0[1-9]|1[0-2]):(0[1-9]|[12]\d|3[01]) ([01]\d|2[0-3]):([0-5]\d):([0-5]\d)");
    static DateTime Scan(byte[] b, int n) {
        DateTime best = DateTime.MinValue;
        foreach (Match m in Rx.Matches(Encoding.GetEncoding(28591).GetString(b, 0, n))) {
            DateTime d;
            try { d = new DateTime(int.Parse(m.Groups[1].Value), int.Parse(m.Groups[2].Value), int.Parse(m.Groups[3].Value), int.Parse(m.Groups[4].Value), int.Parse(m.Groups[5].Value), int.Parse(m.Groups[6].Value)); } catch { continue; }
            if (d.Year < 1990 || d > DateTime.Now.AddDays(1)) continue;
            if (best == DateTime.MinValue || d < best) best = d;
        }
        return best;
    }
    // MinValue = topilmadi
    public static DateTime Find(string path) {
        string e = Path.GetExtension(path).ToLowerInvariant();
        int[] sizes = (e == ".heic" || e == ".heif" || e == ".png" || e == ".avif" || e == ".webp") ? new int[] { 262144, 16777216 } : new int[] { 262144 };
        using (FileStream f = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite)) {
            foreach (int s in sizes) {
                int len = (int)Math.Min((long)s, f.Length); byte[] b = new byte[len]; f.Position = 0;
                int n = 0; while (n < len) { int r = f.Read(b, n, len - n); if (r <= 0) break; n += r; }
                DateTime d = Scan(b, n); if (d != DateTime.MinValue || f.Length <= s) return d;
            }
        }
        return DateTime.MinValue;
    }
    static byte[] Tiff(DateTime d) {
        MemoryStream m = new MemoryStream(); BinaryWriter w = new BinaryWriter(m);
        w.Write(new byte[] { 0x49, 0x49, 0x2A, 0, 8, 0, 0, 0 });
        w.Write((ushort)1); w.Write((ushort)0x8769); w.Write((ushort)4); w.Write((uint)1); w.Write((uint)26); w.Write((uint)0);
        w.Write((ushort)2);
        w.Write((ushort)0x9003); w.Write((ushort)2); w.Write((uint)20); w.Write((uint)56);
        w.Write((ushort)0x9011); w.Write((ushort)2); w.Write((uint)7); w.Write((uint)76);
        w.Write((uint)0);
        w.Write(Encoding.ASCII.GetBytes(d.ToString("yyyy:MM:dd HH:mm:ss", System.Globalization.CultureInfo.InvariantCulture) + "\0"));
        TimeSpan o = TimeZoneInfo.Local.GetUtcOffset(d);
        w.Write(Encoding.ASCII.GetBytes((o < TimeSpan.Zero ? "-" : "+") + o.ToString("hh\\:mm") + "\0"));
        w.Write((byte)0); w.Flush(); return m.ToArray();
    }
    static uint Crc(byte[] b) {
        uint c = 0xFFFFFFFF;
        foreach (byte x in b) { c ^= x; for (int i = 0; i < 8; i++) c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1; }
        return c ^ 0xFFFFFFFF;
    }
    static byte[] BE(uint v) { return new byte[] { (byte)(v >> 24), (byte)(v >> 16), (byte)(v >> 8), (byte)v }; }
    // Fayl boshiga qo'yiladigan baytlar; null = kerak emas. skip - asl fayldan tashlab o'tiladigan baytlar
    public static byte[] Prefix(string path, DateTime d, ref int skip) {
        byte[] h = new byte[262144]; int n = 0;
        using (FileStream f = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite)) { while (n < h.Length) { int r = f.Read(h, n, h.Length - n); if (r <= 0) break; n += r; } }
        if (n < 64) return null;
        string s = Encoding.GetEncoding(28591).GetString(h, 0, n);
        MemoryStream m = new MemoryStream(); byte[] t = Tiff(d);
        if (h[0] == 0xFF && h[1] == 0xD8) {
            if (s.Contains("Exif\0\0")) return null;
            int len = t.Length + 8;
            m.Write(new byte[] { 0xFF, 0xD8, 0xFF, 0xE1, (byte)(len >> 8), (byte)len }, 0, 6);
            m.Write(Encoding.ASCII.GetBytes("Exif\0\0"), 0, 6); m.Write(t, 0, t.Length); skip = 2; return m.ToArray();
        }
        if (h[0] == 0x89 && h[1] == 0x50 && h[2] == 0x4E && h[3] == 0x47) {
            if (s.Contains("eXIf")) return null;
            byte[] c = new byte[t.Length + 4]; Encoding.ASCII.GetBytes("eXIf").CopyTo(c, 0); t.CopyTo(c, 4);
            m.Write(h, 0, 33); m.Write(BE((uint)t.Length), 0, 4); m.Write(c, 0, c.Length); m.Write(BE(Crc(c)), 0, 4); skip = 33; return m.ToArray();
        }
        return null;
    }
    public static void Copy(string src, string dst, byte[] prefix, int skip) {
        using (FileStream i = new FileStream(src, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
        using (FileStream o = new FileStream(dst, FileMode.CreateNew)) { o.Write(prefix, 0, prefix.Length); i.Position = skip; i.CopyTo(o, 1048576); }
    }
}
// Boshiga bayt qo'shilgan fayl oqimi (telefonga yuborish uchun)
public class XSource : Stream {
    FileStream f; byte[] p; int pos;
    public XSource(string path, byte[] prefix, int skip) { f = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite); p = prefix ?? new byte[0]; f.Position = skip; total = p.Length + f.Length - skip; }
    long total;
    public override int Read(byte[] b, int o, int c) { if (pos < p.Length) { int n = Math.Min(c, p.Length - pos); Array.Copy(p, pos, b, o, n); pos += n; return n; } return f.Read(b, o, c); }
    public override long Length { get { return total; } }
    public override bool CanRead { get { return true; } } public override bool CanSeek { get { return false; } } public override bool CanWrite { get { return false; } }
    public override long Position { get { return 0; } set { } } public override void Flush() { }
    public override long Seek(long a, SeekOrigin b) { throw new NotSupportedException(); } public override void SetLength(long v) { } public override void Write(byte[] a, int b, int c) { }
    protected override void Dispose(bool d) { if (d) f.Dispose(); base.Dispose(d); }
}

// Ro'yxatdagi bitta fayl
public class XRow : System.ComponentModel.INotifyPropertyChanged {
    public event System.ComponentModel.PropertyChangedEventHandler PropertyChanged;
    string status, state, fresh;
    public string No { get; set; } public string Name { get; set; } public string Rel { get; set; } public string Size { get; set; }
    public string Status { get { return status; } set { status = value; Up("Status"); } }
    public string State { get { return state; } set { state = value; Up("State"); } }
    public string Fresh { get { return fresh; } set { fresh = value; Up("Fresh"); } }   // 'in' - yangi qator, 'pop' - hozirgina tayyor bo'ldi
    void Up(string n) { if (PropertyChanged != null) PropertyChanged(this, new System.ComponentModel.PropertyChangedEventArgs(n)); }
}
// G'ildirak va sensor panel: qancha surilsa, shuncha siljiydi. WPF esa har bir mayda signalga butun qadam tashlaydi.
public static class XScroll {
    const double LINE = 18; // bitta qator, piksel
    class St { public double To, Tau; public bool On; public TimeSpan Last; }
    static readonly Dictionary<System.Windows.Controls.ScrollViewer, St> all = new Dictionary<System.Windows.Controls.ScrollViewer, St>();
    static int stamp = Environment.TickCount - 100000;
    public static int Idle { get { return Environment.TickCount - stamp; } }  // oxirgi aylantirishdan beri, ms
    public static void Attach(System.Windows.UIElement root) { root.PreviewMouseWheel += Wheel; }
    static System.Windows.DependencyObject Up(System.Windows.DependencyObject d) {
        if (d is System.Windows.Media.Visual || d is System.Windows.Media.Media3D.Visual3D) return System.Windows.Media.VisualTreeHelper.GetParent(d);
        return System.Windows.LogicalTreeHelper.GetParent(d);
    }
    static St Get(System.Windows.Controls.ScrollViewer v) {
        St s; if (!all.TryGetValue(v, out s)) { s = new St(); all[v] = s; v.Unloaded += delegate { Stop(s, v); all.Remove(v); }; }
        return s;
    }
    static void Wheel(object o, System.Windows.Input.MouseWheelEventArgs e) {
        stamp = Environment.TickCount;
        int lines = System.Windows.SystemParameters.WheelScrollLines;
        for (System.Windows.DependencyObject d = e.OriginalSource as System.Windows.DependencyObject; d != null; d = Up(d)) {
            System.Windows.Controls.ScrollViewer v = d as System.Windows.Controls.ScrollViewer;
            if (v == null || v.ScrollableHeight < 1) continue;
            St s = Get(v); if (!s.On) s.To = v.VerticalOffset;
            double dy = -e.Delta / 120.0 * (lines < 0 ? v.ViewportHeight * .9 : Math.Max(1, lines) * LINE);
            double to = Math.Max(0, Math.Min(v.ScrollableHeight, s.To + dy));
            if (Math.Abs(to - s.To) < .01) { if (s.On) { e.Handled = true; return; } continue; }   // chegarada: tashqi ro'yxatga o'tadi
            s.To = to; s.Tau = Math.Abs(e.Delta) >= 120 ? .075 : .03; e.Handled = true;
            if (!System.Windows.SystemParameters.ClientAreaAnimation) { v.ScrollToVerticalOffset(to); return; }
            if (!s.On) { s.On = true; s.Last = TimeSpan.MinValue; act[v] = s; if (act.Count == 1) System.Windows.Media.CompositionTarget.Rendering += Frame; }
            return;
        }
    }
    static readonly Dictionary<System.Windows.Controls.ScrollViewer, St> act = new Dictionary<System.Windows.Controls.ScrollViewer, St>();
    static void Stop(St s, System.Windows.Controls.ScrollViewer v) { s.On = false; if (act.Remove(v) && act.Count == 0) System.Windows.Media.CompositionTarget.Rendering -= Frame; }
    static void Frame(object o, EventArgs e) {
        TimeSpan t = ((System.Windows.Media.RenderingEventArgs)e).RenderingTime;
        foreach (KeyValuePair<System.Windows.Controls.ScrollViewer, St> p in new List<KeyValuePair<System.Windows.Controls.ScrollViewer, St>>(act)) {
            St s = p.Value; if (t == s.Last) continue;
            double dt = s.Last == TimeSpan.MinValue ? .016 : Math.Min(.05, (t - s.Last).TotalSeconds); s.Last = t;
            double at = p.Key.VerticalOffset, left = s.To - at;
            if (Math.Abs(left) < .6) { p.Key.ScrollToVerticalOffset(s.To); Stop(s, p.Key); }
            else p.Key.ScrollToVerticalOffset(at + left * (1 - Math.Exp(-dt / s.Tau)));
        }
    }
}
public static class XWin {
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern uint PrivateExtractIcons(string f, int i, int w, int h, IntPtr[] ic, uint[] id, uint n, uint fl);
    [DllImport("user32.dll")] static extern bool DestroyIcon(IntPtr h);
    // Boshqa dasturning o'z belgisi (3uTools qatori uchun)
    public static System.Windows.Media.ImageSource AppIcon(string file, int px) {
        IntPtr[] h = new IntPtr[1]; uint[] id = new uint[1];
        if (PrivateExtractIcons(file, 0, px, px, h, id, 1, 0) < 1 || h[0] == IntPtr.Zero) return null;
        try { System.Windows.Media.Imaging.BitmapSource s = System.Windows.Interop.Imaging.CreateBitmapSourceFromHIcon(h[0], System.Windows.Int32Rect.Empty, System.Windows.Media.Imaging.BitmapSizeOptions.FromEmptyOptions()); s.Freeze(); return s; }
        finally { DestroyIcon(h[0]); }
    }
    [ComImport, Guid("42f85136-db7e-439c-85f1-e4075d135fc8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IFD {
        [PreserveSig] int Show(IntPtr h); void a1(uint n, IntPtr p); void a2(uint i); void a3(out uint i); void a4(IntPtr p, out uint c); void a5(uint c);
        void SetOptions(uint o); void GetOptions(out uint o); void a6(IntPtr p); void SetFolder(ISI f); void a7(out ISI f); void a8(out ISI f);
        void a9([MarshalAs(UnmanagedType.LPWStr)] string s); void b1(out IntPtr s); void SetTitle([MarshalAs(UnmanagedType.LPWStr)] string s);
        void b2([MarshalAs(UnmanagedType.LPWStr)] string s); void b3([MarshalAs(UnmanagedType.LPWStr)] string s); void GetResult(out ISI r);
    }
    [ComImport, Guid("43826d1e-e718-42ee-bc55-a1e261c37bfe"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface ISI { void a1(IntPtr a, ref Guid b, ref Guid c, out IntPtr d); void a2(out ISI p); void GetDisplayName(uint t, out IntPtr n); }
    [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)] static extern void SHCreateItemFromParsingName(string p, IntPtr b, ref Guid r, out ISI i);
    // Zamonaviy papka tanlash oynasi; bekor qilinsa ""
    public static string PickFolder(IntPtr owner, string title, string start) {
        IFD d = (IFD)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("DC1C5A9C-E88A-4dde-A5A1-60F82A20AEF7")));
        uint o; d.GetOptions(out o); d.SetOptions(o | 0x20 | 0x40); d.SetTitle(title);
        try { Guid g = new Guid("43826d1e-e718-42ee-bc55-a1e261c37bfe"); ISI f; SHCreateItemFromParsingName(start, IntPtr.Zero, ref g, out f); d.SetFolder(f); } catch { }
        if (d.Show(owner) != 0) return "";
        ISI r; d.GetResult(out r); IntPtr n; r.GetDisplayName(0x80058000, out n); string s = Marshal.PtrToStringUni(n); Marshal.FreeCoTaskMem(n); return s;
    }
}
// Harakatlar: prujina, sahifalar almashinuvi, kabel bo'ylab uchadigan suratlar
public static class XMove {
    public static bool On = true;
    static System.Windows.Media.Animation.KeySpline K(string e) {
        if (e == "io") return new System.Windows.Media.Animation.KeySpline(.77, 0, .175, 1);
        if (e == "drawer") return new System.Windows.Media.Animation.KeySpline(.32, .72, 0, 1);
        if (e == "lin") return new System.Windows.Media.Animation.KeySpline(0, 0, 1, 1);
        return new System.Windows.Media.Animation.KeySpline(.23, 1, .32, 1);
    }
    static System.Windows.Media.Animation.KeyTime At(double ms) { return System.Windows.Media.Animation.KeyTime.FromTimeSpan(TimeSpan.FromMilliseconds(ms)); }
    static System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames New(double from, double delay) {
        System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames k = new System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames(); k.FillBehavior = System.Windows.Media.Animation.FillBehavior.Stop;
        k.KeyFrames.Add(new System.Windows.Media.Animation.DiscreteDoubleKeyFrame(from, At(0)));
        if (delay > 0) k.KeyFrames.Add(new System.Windows.Media.Animation.DiscreteDoubleKeyFrame(from, At(delay)));
        return k;
    }
    static void Put(System.Windows.Media.Animation.IAnimatable a, System.Windows.DependencyProperty p, double v, System.Windows.Media.Animation.AnimationTimeline t) { ((System.Windows.DependencyObject)a).SetValue(p, v); a.BeginAnimation(p, On ? t : null); }
    public static void Go(System.Windows.Media.Animation.IAnimatable a, System.Windows.DependencyProperty p, double from, double to, int ms, int delay, string ease) {
        System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames k = New(from, delay); k.KeyFrames.Add(new System.Windows.Media.Animation.SplineDoubleKeyFrame(to, At(delay + ms), K(ease))); Put(a, p, to, k);
    }
    // response - tezlik (soniya), damping - 1 bo'lsa sakramaydi
    public static void Spring(System.Windows.Media.Animation.IAnimatable a, System.Windows.DependencyProperty p, double from, double to, double response, double damping, int delay) {
        System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames k = New(from, delay);
        double w = 2 * Math.PI / response, z = Math.Min(damping, .999), wd = w * Math.Sqrt(1 - z * z), t = 0;
        do { t += 1 / 60.0; k.KeyFrames.Add(new System.Windows.Media.Animation.LinearDoubleKeyFrame(to + (from - to) * Math.Exp(-z * w * t) * (Math.Cos(wd * t) + z * w / wd * Math.Sin(wd * t)), At(delay + t * 1000))); } while (Math.Exp(-z * w * t) > .003 && t < 2.4);
        k.KeyFrames.Add(new System.Windows.Media.Animation.LinearDoubleKeyFrame(to, At(delay + t * 1000 + 17))); Put(a, p, to, k);
    }
    // vaqt/qiymat juftlari: ms0,v0,ms1,v1...; loop bo'lsa to'xtovsiz
    public static void Keys(System.Windows.Media.Animation.IAnimatable a, System.Windows.DependencyProperty p, double[] q, bool loop) {
        System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames k = new System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames(); k.FillBehavior = System.Windows.Media.Animation.FillBehavior.Stop;
        for (int i = 0; i + 1 < q.Length; i += 2) k.KeyFrames.Add(new System.Windows.Media.Animation.SplineDoubleKeyFrame(q[i + 1], At(q[i]), new System.Windows.Media.Animation.KeySpline(.45, 0, .55, 1)));
        if (loop) { k.RepeatBehavior = System.Windows.Media.Animation.RepeatBehavior.Forever; System.Windows.Media.Animation.Timeline.SetDesiredFrameRate(k, 40); }
        a.BeginAnimation(p, On ? k : null);
    }
    static T Tr<T>(System.Windows.UIElement e) where T : System.Windows.Media.Transform, new() {
        T t = e.RenderTransform as T; if (t == null || t.IsFrozen) { t = new T(); e.RenderTransform = t; } return t;
    }
    static readonly System.Windows.DependencyProperty OP = System.Windows.UIElement.OpacityProperty, TX = System.Windows.Media.TranslateTransform.XProperty, TY = System.Windows.Media.TranslateTransform.YProperty,
        SX = System.Windows.Media.ScaleTransform.ScaleXProperty, SY = System.Windows.Media.ScaleTransform.ScaleYProperty, RA = System.Windows.Media.RotateTransform.AngleProperty;
    static void Later(int ms, Action a) { System.Windows.Threading.DispatcherTimer t = new System.Windows.Threading.DispatcherTimer(); t.Interval = TimeSpan.FromMilliseconds(ms); t.Tick += delegate { t.Stop(); a(); }; t.Start(); }

    // --- sahifalar: eskisi chiqib ketayotganda yangisi kiradi; dir 1 - oldinga, -1 - orqaga, 0 - joyida
    static readonly List<System.Windows.FrameworkElement> gone = new List<System.Windows.FrameworkElement>(); static int run;
    static void Finish() { foreach (System.Windows.FrameworkElement e in gone) { e.Visibility = System.Windows.Visibility.Collapsed; e.IsHitTestVisible = true; e.BeginAnimation(OP, null); e.Opacity = 1; System.Windows.Media.TranslateTransform t = Tr<System.Windows.Media.TranslateTransform>(e); t.BeginAnimation(TX, null); t.X = 0; } gone.Clear(); }
    public static void Swap(System.Windows.FrameworkElement[] olds, System.Windows.FrameworkElement[] news, double dir) {
        Finish(); int me = ++run;
        foreach (System.Windows.FrameworkElement e in news) {
            e.Visibility = System.Windows.Visibility.Visible; e.IsHitTestVisible = true;
            if (dir != 0) { Go(e, OP, 0, 1, 280, 30, "out"); Go(Tr<System.Windows.Media.TranslateTransform>(e), TX, 70 * dir, 0, 380, 0, "drawer"); }
        }
        foreach (System.Windows.FrameworkElement e in olds) {
            if (!On || dir == 0) { e.Visibility = System.Windows.Visibility.Collapsed; continue; }
            e.IsHitTestVisible = false; gone.Add(e); Go(e, OP, e.Opacity, 0, 180, 0, "lin"); Go(Tr<System.Windows.Media.TranslateTransform>(e), TX, 0, -46 * dir, 260, 0, "drawer");
        }
        if (gone.Count > 0) Later(190, delegate { if (me == run) Finish(); });
    }
    // --- telefon ekrani: yangisi ustiga chiqib to'liq ko'ringuncha eskisi ostida turadi, qora chaqnash bo'lmaydi
    static int scr;
    public static void Screen(System.Windows.UIElement[] all, int now, int delay, int ms) {
        int me = ++scr; System.Windows.UIElement e = all[now]; double from = e.Visibility == System.Windows.Visibility.Visible && System.Windows.Controls.Panel.GetZIndex(e) > 0 ? e.Opacity : 0;
        for (int i = 0; i < all.Length; i++) System.Windows.Controls.Panel.SetZIndex(all[i], i == now ? 2 : System.Windows.Controls.Panel.GetZIndex(all[i]) > 1 ? 1 : 0);
        e.Visibility = System.Windows.Visibility.Visible; Go(e, OP, from, 1, ms, delay, "out");
        System.Action done = delegate { if (me != scr) return; foreach (System.Windows.UIElement o in all) if (o != e) o.Visibility = System.Windows.Visibility.Collapsed; };
        if (On) Later(delay + ms, done); else done();
    }
    // --- til/ko'rinish almashganda eski surat yangisining ustida so'nadi
    public static System.Windows.Media.ImageSource Shot(System.Windows.FrameworkElement e) {
        if (!On || e.ActualWidth < 1) return null;
        double k = 1; System.Windows.PresentationSource s = System.Windows.PresentationSource.FromVisual(e); if (s != null && s.CompositionTarget != null) k = s.CompositionTarget.TransformToDevice.M11;
        System.Windows.Media.DrawingVisual d = new System.Windows.Media.DrawingVisual(); using (System.Windows.Media.DrawingContext c = d.RenderOpen()) c.DrawRectangle(new System.Windows.Media.VisualBrush(e), null, new System.Windows.Rect(0, 0, e.ActualWidth, e.ActualHeight));
        System.Windows.Media.Imaging.RenderTargetBitmap b = new System.Windows.Media.Imaging.RenderTargetBitmap((int)Math.Ceiling(e.ActualWidth * k), (int)Math.Ceiling(e.ActualHeight * k), 96 * k, 96 * k, System.Windows.Media.PixelFormats.Pbgra32); b.Render(d); b.Freeze(); return b;
    }
    public static void Cover(System.Windows.Controls.Grid root, System.Windows.Media.ImageSource s, int ms) {
        if (s == null) return;
        System.Windows.Controls.Image i = new System.Windows.Controls.Image(); i.Source = s; i.Stretch = System.Windows.Media.Stretch.Fill; i.IsHitTestVisible = false;
        System.Windows.Controls.Grid.SetRowSpan(i, 9); System.Windows.Controls.Panel.SetZIndex(i, 99); root.Children.Add(i); Go(i, OP, 1, 0, ms, 40, "io"); Later(ms + 60, delegate { root.Children.Remove(i); });
    }
    // --- iOS tanlagichi: oq bo'lak yangi joyga sirg'alib o'tadi
    public static void Slide(System.Windows.FrameworkElement thumb, int to) {
        System.Windows.Controls.Grid g = thumb.Parent as System.Windows.Controls.Grid; int n = g.ColumnDefinitions.Count, was = System.Windows.Controls.Grid.GetColumn(thumb);
        System.Windows.Controls.Grid.SetColumn(thumb, to); Spring(Tr<System.Windows.Media.TranslateTransform>(thumb), TX, (was - to) * g.ActualWidth / n, 0, .3, .86, 0);
    }
    // --- oyna ichidagi savol yopilishi
    static readonly Dictionary<System.Windows.FrameworkElement, int> hid = new Dictionary<System.Windows.FrameworkElement, int>();
    public static void Show(System.Windows.FrameworkElement e) { hid[e] = 0; e.BeginAnimation(OP, null); e.Opacity = 1; e.IsHitTestVisible = true; e.Visibility = System.Windows.Visibility.Visible; }
    public static void Hide(System.Windows.FrameworkElement e, int ms) {
        e.IsHitTestVisible = false; if (!On) { e.Visibility = System.Windows.Visibility.Collapsed; return; }
        int id = ++run; hid[e] = id; Go(e, OP, 1, 0, ms, 0, "out"); Later(ms, delegate { if (hid[e] == id) { e.Visibility = System.Windows.Visibility.Collapsed; e.Opacity = 1; } });
    }
    public static void Zoom(System.Windows.UIElement e, double from, double response, double damping, int delay) { System.Windows.Media.ScaleTransform s = Tr<System.Windows.Media.ScaleTransform>(e); Spring(s, SX, from, 1, response, damping, delay); Spring(s, SY, from, 1, response, damping, delay); }
    public static void Rise(System.Windows.UIElement e, double from, double response, double damping, int delay) { Spring(Tr<System.Windows.Media.TranslateTransform>(e), TY, from, 0, response, damping, delay); }
    public static void Spin(System.Windows.UIElement e, double deg) { Spring(Tr<System.Windows.Media.RotateTransform>(e), RA, 0, deg, .5, .7, 0); }
    // Kabel tiqilganda telefon qisqa titraydi
    public static void Shake(System.Windows.UIElement e, int delay) { Keys(Tr<System.Windows.Media.RotateTransform>(e), RA, new double[] { 0, 0, delay, 0, delay + 50, 1.5, delay + 110, -1.3, delay + 170, 1, delay + 230, -.7, delay + 290, .4, delay + 360, 0 }, false); }
    // Galereya suratlari birin-ketin paydo bo'ladi (oraliq borgan sari qisqaradi)
    public static void Pop(System.Windows.Controls.Panel p, int total, int delay) {
        int n = p.Children.Count; for (int i = 0; i < n; i++) { System.Windows.UIElement e = p.Children[i]; e.RenderTransformOrigin = new System.Windows.Point(.47, .47); int d = delay + (int)(total * (1 - Math.Pow(1 - i / (double)Math.Max(1, n), 1.8))); Zoom(e, .55, .4, .68, d); Go(e, OP, 0, 1, 150, d, "out"); }
    }
    public static void Bar(System.Windows.Controls.Primitives.RangeBase b, double v, int ms, string ease) { Go(b, System.Windows.Controls.Primitives.RangeBase.ValueProperty, b.Value, v, ms, 0, ease); }

    // --- suratlar kabel bo'ylab: pastga - kompyuterga, tepaga - telefonga
    static readonly System.Windows.Media.PathGeometry down = Path("M150,430 L150,522 C150,566 148,580 166,606 C182,628 214,640 214,712"), up = Path("M214,712 C214,640 182,628 166,606 C148,580 150,566 150,522 L150,430");
    static System.Windows.Media.PathGeometry Path(string s) { System.Windows.Media.PathGeometry g = System.Windows.Media.PathGeometry.CreateFromGeometry(System.Windows.Media.Geometry.Parse(s)); g.Freeze(); return g; }
    static int flying;
    public static void Fly(System.Windows.Controls.Canvas layer, System.Windows.Media.ImageSource pic, bool toPhone, int delay) {
        if (!On || flying > 3) return; flying++;
        System.Windows.Controls.Border c = new System.Windows.Controls.Border(); c.Width = 46; c.Height = 58; c.CornerRadius = new System.Windows.CornerRadius(7); c.BorderThickness = new System.Windows.Thickness(3); c.BorderBrush = System.Windows.Media.Brushes.White; c.RenderTransformOrigin = new System.Windows.Point(.5, .5); c.IsHitTestVisible = false;
        if (pic != null) { System.Windows.Media.ImageBrush b = new System.Windows.Media.ImageBrush(pic); b.Stretch = System.Windows.Media.Stretch.UniformToFill; c.Background = b; }
        else { // video
            c.Background = new System.Windows.Media.LinearGradientBrush(System.Windows.Media.Color.FromRgb(0x5E, 0x5C, 0xE6), System.Windows.Media.Color.FromRgb(0x2C, 0x2A, 0x8C), 90);
            System.Windows.Shapes.Path t = new System.Windows.Shapes.Path(); t.Data = System.Windows.Media.Geometry.Parse("M0,0 L15,9 L0,18 Z"); t.Fill = System.Windows.Media.Brushes.White; t.HorizontalAlignment = System.Windows.HorizontalAlignment.Center; t.VerticalAlignment = System.Windows.VerticalAlignment.Center; c.Child = t;
        }
        System.Windows.Media.Effects.DropShadowEffect sh = new System.Windows.Media.Effects.DropShadowEffect(); sh.BlurRadius = 10; sh.ShadowDepth = 3; sh.Opacity = .35; sh.Direction = 270; c.Effect = sh;
        System.Windows.Media.RotateTransform r = new System.Windows.Media.RotateTransform(); System.Windows.Media.ScaleTransform z = new System.Windows.Media.ScaleTransform(); System.Windows.Media.TranslateTransform m = new System.Windows.Media.TranslateTransform(-999, -999);
        System.Windows.Media.TransformGroup g = new System.Windows.Media.TransformGroup(); g.Children.Add(z); g.Children.Add(r); g.Children.Add(m); c.RenderTransform = g;
        System.Windows.Controls.Canvas.SetLeft(c, -23); System.Windows.Controls.Canvas.SetTop(c, -29); layer.Children.Add(c);
        System.Windows.Media.Animation.DoubleAnimationUsingPath[] xy = new System.Windows.Media.Animation.DoubleAnimationUsingPath[2];
        for (int i = 0; i < 2; i++) { xy[i] = new System.Windows.Media.Animation.DoubleAnimationUsingPath(); xy[i].PathGeometry = toPhone ? up : down; xy[i].Source = i == 0 ? System.Windows.Media.Animation.PathAnimationSource.X : System.Windows.Media.Animation.PathAnimationSource.Y; xy[i].Duration = TimeSpan.FromMilliseconds(1150); xy[i].BeginTime = TimeSpan.FromMilliseconds(delay); xy[i].AccelerationRatio = toPhone ? .15 : .28; xy[i].DecelerationRatio = toPhone ? .45 : .1; }
        xy[1].Completed += delegate { layer.Children.Remove(c); flying--; };
        m.BeginAnimation(TX, xy[0]); m.BeginAnimation(TY, xy[1]);
        Keys(r, RA, toPhone ? new double[] { 0, -10, delay, -10, delay + 330, -15, delay + 700, -4, delay + 1150, 0 } : new double[] { 0, 0, delay + 330, 0, delay + 720, -15, delay + 1150, -8 }, false);
        double[] q = toPhone ? new double[] { 0, 1, delay + 800, 1, delay + 1150, .8 } : new double[] { 0, .7, delay, .7, delay + 380, 1, delay + 1150, 1 }; Keys(z, SX, q, false); Keys(z, SY, q, false);
    }
    // Ketayotgan surat: fonda ochiladi, tayyor bo'lgach harakat boshlanadi
    public static void Ride(System.Windows.Controls.Image old, System.Windows.Controls.Image now, System.Windows.Controls.Canvas layer, string path, bool toPhone) {
        XPic.Load(path, 480, delegate(System.Windows.Media.Imaging.BitmapSource b) {
            if (!now.IsVisible) return;
            if (toPhone) { Fly(layer, b, true, 0); Photo(old, now, b, true, 880); return; }
            System.Windows.Media.ImageSource o = now.Source; Photo(old, now, b, false, 0); if (o != null) Fly(layer, o, false, 40);
        });
    }
    // Telefon ekranidagi surat: saqlashda pastga (kabelga) tortiladi, yozishda pastdan kiradi
    public static void Photo(System.Windows.Controls.Image old, System.Windows.Controls.Image now, System.Windows.Media.ImageSource s, bool toPhone, int delay) {
        old.Source = now.Source; now.Source = s; double h = now.Height * (toPhone ? -1 : 1);
        if (!On) { old.Source = null; return; }
        Go(Tr<System.Windows.Media.TranslateTransform>(old), TY, 0, h, 460, delay, "drawer"); Go(Tr<System.Windows.Media.TranslateTransform>(now), TY, -h, 0, 460, delay, "drawer");
    }
    // Hammasi tayyor: rangli qog'ozchalar
    public static void Party(System.Windows.Controls.Canvas layer, double x, double y) {
        if (!On) return; string[] col = { "#0A7AFF", "#34C759", "#FF9500", "#FF3B30", "#FFD60A", "#5E5CE6", "#FF2D55", "#22B4CE" }; Random R = new Random(); List<System.Windows.UIElement> mine = new List<System.Windows.UIElement>();
        for (int i = 0; i < 38; i++) {
            System.Windows.Shapes.Rectangle c = new System.Windows.Shapes.Rectangle(); c.Width = 6 + R.NextDouble() * 5; c.Height = 8 + R.NextDouble() * 7; c.RadiusX = c.RadiusY = 1.8; c.IsHitTestVisible = false; c.RenderTransformOrigin = new System.Windows.Point(.5, .5);
            c.Fill = new System.Windows.Media.SolidColorBrush((System.Windows.Media.Color)System.Windows.Media.ColorConverter.ConvertFromString(col[i % col.Length]));
            System.Windows.Media.ScaleTransform z = new System.Windows.Media.ScaleTransform(); System.Windows.Media.RotateTransform r = new System.Windows.Media.RotateTransform(); System.Windows.Media.TranslateTransform m = new System.Windows.Media.TranslateTransform(); System.Windows.Media.TransformGroup g = new System.Windows.Media.TransformGroup(); g.Children.Add(z); g.Children.Add(r); g.Children.Add(m); c.RenderTransform = g;
            layer.Children.Add(c); mine.Add(c); double an = (-90 + (R.NextDouble() - .5) * 130) * Math.PI / 180, v = 260 + R.NextDouble() * 330, vx = Math.Cos(an) * v, vy = Math.Sin(an) * v, T = 1.7 + R.NextDouble() * .7, sp = (R.NextDouble() - .5) * 900, fl = 5 + R.NextDouble() * 7;
            System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames kx = New(x, 0), ky = New(y, 0), kz = New(1, 0), ko = New(1, 0);
            for (int j = 1; j <= 24; j++) { double t = T * j / 24, dr = (1 - Math.Exp(-1.5 * t)) / 1.5; kx.KeyFrames.Add(new System.Windows.Media.Animation.LinearDoubleKeyFrame(x + vx * dr, At(t * 1000))); ky.KeyFrames.Add(new System.Windows.Media.Animation.LinearDoubleKeyFrame(y + vy * dr + 230 * t * t, At(t * 1000))); kz.KeyFrames.Add(new System.Windows.Media.Animation.LinearDoubleKeyFrame(Math.Cos(fl * t), At(t * 1000))); }
            ko.KeyFrames.Add(new System.Windows.Media.Animation.LinearDoubleKeyFrame(1, At(T * 700))); ko.KeyFrames.Add(new System.Windows.Media.Animation.LinearDoubleKeyFrame(0, At(T * 1000)));
            m.BeginAnimation(TX, kx); m.BeginAnimation(TY, ky); z.BeginAnimation(SY, kz); c.Opacity = 0; c.BeginAnimation(OP, ko); Go(r, RA, 0, sp * T, (int)(T * 1000), 0, "lin");
        }
        Later(2500, delegate { foreach (System.Windows.UIElement c in mine) layer.Children.Remove(c); });
    }

    // --- qulf ekrani manzarasi sichqonchaga qarab sal siljiydi (iPhone'dagi chuqurlik kabi)
    class Lay { public System.Windows.Media.TranslateTransform T; public double Kx, Ky; }
    static readonly List<Lay> lays = new List<Lay>(); static double tx, ty, px, py; static bool drift; static TimeSpan last;
    public static void Depth(System.Windows.Window w, System.Windows.UIElement[] els, double[] k, bool first) {
        lays.Clear(); for (int i = 0; i < els.Length; i++) { Lay l = new Lay(); l.T = Tr<System.Windows.Media.TranslateTransform>(els[i]); l.Kx = k[i]; l.Ky = k[i] * .45; lays.Add(l); } Lays();
        if (first && On) { w.MouseMove += delegate(object o, System.Windows.Input.MouseEventArgs e) { System.Windows.Point p = e.GetPosition(w); Aim(p.X / w.ActualWidth * 2 - 1, p.Y / w.ActualHeight * 2 - 1); }; w.MouseLeave += delegate { Aim(0, 0); }; }
    }
    static void Lays() { foreach (Lay l in lays) { l.T.X = l.Kx * px; l.T.Y = l.Ky * py; } }
    static void Aim(double x, double y) { tx = Math.Max(-1, Math.Min(1, x)); ty = Math.Max(-1, Math.Min(1, y)); if (!drift && (Math.Abs(tx - px) > .01 || Math.Abs(ty - py) > .01)) { drift = true; last = TimeSpan.MinValue; System.Windows.Media.CompositionTarget.Rendering += Drift; } }
    static void Drift(object o, EventArgs e) {
        TimeSpan t = ((System.Windows.Media.RenderingEventArgs)e).RenderingTime; if (t == last) return; double d = last == TimeSpan.MinValue ? .016 : Math.Min(.05, (t - last).TotalSeconds); last = t; double a = 1 - Math.Exp(-d / .16);
        px += (tx - px) * a; py += (ty - py) * a; if (Math.Abs(tx - px) < .004 && Math.Abs(ty - py) < .004) { px = tx; py = ty; drift = false; System.Windows.Media.CompositionTarget.Rendering -= Drift; } Lays();
    }
}

// Suratlar bitta yonma-yon oqimda kichraytirib ochiladi (EXIF burilishi bilan), oyna kutib qolmaydi
public static class XPic {
    static readonly Queue<System.Action> q = new Queue<System.Action>(); static System.Threading.Thread lane; static volatile int gen; static System.Windows.Controls.Panel filling;
    static void Post(System.Action a) {
        lock (q) {
            q.Enqueue(a); System.Threading.Monitor.Pulse(q); if (lane != null) return;
            lane = new System.Threading.Thread(delegate() { while (true) { System.Action x; lock (q) { while (q.Count == 0) System.Threading.Monitor.Wait(q); x = q.Dequeue(); } try { x(); } catch (Exception) { } } });
            lane.SetApartmentState(System.Threading.ApartmentState.STA); lane.IsBackground = true; lane.Priority = System.Threading.ThreadPriority.BelowNormal; lane.Start();
        }
    }
    static System.Windows.Media.Imaging.BitmapSource Read(string path, int w) {
        using (FileStream f = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) {
            System.Windows.Media.Imaging.Rotation r = System.Windows.Media.Imaging.Rotation.Rotate0;
            try {
                System.Windows.Media.Imaging.BitmapMetadata m = System.Windows.Media.Imaging.BitmapDecoder.Create(f, System.Windows.Media.Imaging.BitmapCreateOptions.DelayCreation, System.Windows.Media.Imaging.BitmapCacheOption.None).Frames[0].Metadata as System.Windows.Media.Imaging.BitmapMetadata;
                object o = m == null ? null : m.GetQuery("/app1/ifd/{ushort=274}"); int n = o == null ? 1 : Convert.ToInt32(o);
                if (n == 3) r = System.Windows.Media.Imaging.Rotation.Rotate180; else if (n == 6) r = System.Windows.Media.Imaging.Rotation.Rotate90; else if (n == 8) r = System.Windows.Media.Imaging.Rotation.Rotate270;
            } catch (Exception) { }
            f.Position = 0;
            System.Windows.Media.Imaging.BitmapImage b = new System.Windows.Media.Imaging.BitmapImage(); b.BeginInit(); b.CacheOption = System.Windows.Media.Imaging.BitmapCacheOption.OnLoad; b.DecodePixelWidth = w; b.Rotation = r; b.StreamSource = f; b.EndInit(); b.Freeze(); return b;
        }
    }
    public static void Load(string path, int w, Action<System.Windows.Media.Imaging.BitmapSource> then) {
        System.Windows.Threading.Dispatcher d = System.Windows.Threading.Dispatcher.CurrentDispatcher;
        Post(delegate { System.Windows.Media.Imaging.BitmapSource b = Read(path, w); d.BeginInvoke(System.Windows.Threading.DispatcherPriority.Loaded, then, b); });
    }
    // Tanlangan suratlar telefondagi albomga birma-bir tushadi: chizilganlari haqiqiysiga almashadi
    public static void Fill(System.Windows.Controls.Panel p, System.Windows.FrameworkElement drawn, string[] paths, int max) {
        Stop(); int me = ++gen, shown = 0, ok = 0; filling = p; p.Children.Clear(); System.Windows.Threading.Dispatcher d = p.Dispatcher;
        foreach (string path in paths) {
            string f = path;
            Post(delegate {
                if (me != gen || ok >= max) return; System.Windows.Media.Imaging.BitmapSource b = Read(f, 150); ok++;
                d.BeginInvoke(System.Windows.Threading.DispatcherPriority.Loaded, (System.Action)delegate {
                    if (me != gen) return; if (shown++ == 0) p.Visibility = System.Windows.Visibility.Visible;
                    System.Windows.Controls.Border c = new System.Windows.Controls.Border(); c.Width = 62; c.Height = 62; c.Margin = new System.Windows.Thickness(0, 0, 4, 4); c.RenderTransformOrigin = new System.Windows.Point(.5, .5);
                    System.Windows.Media.ImageBrush i = new System.Windows.Media.ImageBrush(b); i.Stretch = System.Windows.Media.Stretch.UniformToFill; c.Background = i; p.Children.Add(c);
                    XMove.Zoom(c, .6, .38, .68, 0); XMove.Go(c, System.Windows.UIElement.OpacityProperty, 0, 1, 160, 0, "out");
                });
            });
        }
        Post(delegate { d.BeginInvoke(System.Windows.Threading.DispatcherPriority.Loaded, (System.Action)delegate { if (me != gen) return; filling = null; if (shown > 0) drawn.Visibility = System.Windows.Visibility.Collapsed; }); });
    }
    public static void Stop() { gen++; if (filling != null) { filling.Children.Clear(); filling = null; } }
}
'@
# Modul xotirada yig'iladi (diskdagi imzosiz dll'ni Windows himoyasi bloklaydi) va yonma-yon oqimda, kutdirmaslik uchun
$script:eng = Start-Side 'Add-Type -TypeDefinition $code -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml -IgnoreWarnings' @{ code = $engine } $false
function Wait-Engine {
    [void]$script:eng.Ps.EndInvoke($script:eng.Run)
    if ($script:eng.Ps.HadErrors) { throw [string]($script:eng.Ps.Streams.Error | Select-Object -First 1) }
    $script:eng.Ps.Runspace.CloseAsync()
}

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
# Цвета. Имена в обеих темах должны совпадать; в XAML цвет пишется как @Имя@
$Light = @{   # светлая тема
    Bg     = '#F3F6F5'     # фон окна
    Card   = '#FFFFFF'     # карточки и окошки
    Line   = '#D5E0DD'     # линии между строками
    Text   = '#10211F'     # основной текст
    Muted  = '#3E524E'     # второстепенный текст, контраст выше 4,5:1
    Accent = '#0C5E5A'     # ссылки, цветной текст кнопок, рамка фокуса
    Btn    = '#0C6B66'     # основная кнопка, полоса прогресса
    BtnHover = '#0A5854'   # основная кнопка при наведении
    Press  = '#D7E6E3'     # подсветка строки при наведении и нажатии
    Off    = '#C9D5D2'     # выключенный переключатель
    SwOn   = '#0C6B66'     # включённый переключатель
    Ok     = '#1B7A45'     # успешное копирование
    Skip   = '#5C6B68'     # уже было / пропуск
    Bad    = '#C4332A'     # ошибка копирования
    Warn   = '#A15C00'     # сохранено не всё
    Seg    = '#E3EEEB'     # фон выбора «Светлое / Тёмное»
    SegSel = '#FFFFFF'     # выбранная часть
    Red    = '#B42318'     # опасное действие
    Fill   = '#E4EEEb'     # серая кнопка, фон полосы прогресса
    Field  = '#F7FBFA'     # поле ввода
    Chev   = '#7E918C'     # стрелка в строке
    Cable  = '#B7C4C0'     # кабель
    Plug   = '#2C3A38'     # штекер
    Shade  = '.18'         # сила тени телефона
    Shadow = '#1A3330'     # цвет тени карточки
    Scrim  = '#66101816'   # затемнение под вопросом
}
$Dark = @{    # тёмная тема
    Bg     = '#101614'
    Card   = '#1A2321'
    Line   = '#2C3A37'
    Text   = '#F4F7F6'
    Muted  = '#C5D2CE'
    Accent = '#7EE0D6'
    Btn    = '#147A74'
    BtnHover = '#1B8F88'
    Press  = '#243330'
    Off    = '#3A4A47'
    SwOn   = '#1B8F88'
    Ok     = '#3DDC84'
    Skip   = '#A8B6B2'
    Bad    = '#FF6B62'
    Warn   = '#F0B14A'
    Seg    = '#15201E'
    SegSel = '#2A3A37'
    Red    = '#FF8A80'
    Fill   = '#243330'
    Field  = '#121A18'
    Chev   = '#8AA09B'
    Cable  = '#6E827D'
    Plug   = '#8AA09B'
    Shade  = '.45'
    Shadow = '#000000'
    Scrim  = '#99000000'
}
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
<!-- Окно: заголовок, место для страниц, окошко с вопросом. Страницы и телефон лежат в своих файлах -->
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
    xmlns:shell="clr-namespace:System.Windows.Shell;assembly=PresentationFramework" Title="Xotira" Width="1080"
    Height="730" MinWidth="900" MinHeight="460" WindowStartupLocation="CenterScreen" Background="@Bg@"
    Foreground="@Text@" FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="14" UseLayoutRounding="True"
    SnapsToDevicePixels="True" TextOptions.TextFormattingMode="Ideal">
  <shell:WindowChrome.WindowChrome>
    <shell:WindowChrome CaptionHeight="48" ResizeBorderThickness="6" GlassFrameThickness="0,0,0,1" CornerRadius="0"
        UseAeroCaptionButtons="False"/>
  </shell:WindowChrome.WindowChrome>
  <Window.Resources><!-- Стили: кнопки, переключатели, строки, полоса прогресса, список -->
<FontFamily x:Key="Disp">Segoe UI Variable Display, Segoe UI</FontFamily>
<Style x:Key="Focus">
  <Setter Property="Control.Template">
    <Setter.Value>
      <ControlTemplate>
        <Border BorderBrush="@Accent@" BorderThickness="2" CornerRadius="16" Margin="-3"/>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style x:Key="FocusIn">
  <Setter Property="Control.Template">
    <Setter.Value>
      <ControlTemplate>
        <Border BorderBrush="@Accent@" BorderThickness="2" CornerRadius="14" Margin="2"/>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style x:Key="H1" TargetType="TextBlock">
  <Setter Property="FontFamily" Value="{StaticResource Disp}"/>
  <Setter Property="FontSize" Value="34"/>
  <Setter Property="FontWeight" Value="Bold"/>
  <Setter Property="TextWrapping" Value="Wrap"/>
  <Setter Property="LineHeight" Value="40"/>
</Style>
<Style x:Key="Mu" TargetType="TextBlock">
  <Setter Property="Foreground" Value="@Muted@"/>
  <Setter Property="TextWrapping" Value="Wrap"/>
</Style>
<Style x:Key="Base" TargetType="Button">
  <Setter Property="Cursor" Value="Hand"/>
  <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
  <Setter Property="FontWeight" Value="SemiBold"/>
  <Setter Property="FontSize" Value="15"/>
  <Setter Property="Padding" Value="22,0"/>
  <Setter Property="Height" Value="44"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="Button">
        <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="14" RenderTransformOrigin=".5,.5">
          <Border.RenderTransform><ScaleTransform/></Border.RenderTransform>
          <Grid>
            <Border x:Name="hv" Background="White" Opacity="0" CornerRadius="14"/>
            <ContentPresenter Margin="{TemplateBinding Padding}" HorizontalAlignment="Center"
                VerticalAlignment="Center"/>
          </Grid>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True">
            <Setter TargetName="hv" Property="Opacity" Value=".16"/>
          </Trigger>
          <Trigger Property="IsPressed" Value="True">
            <Setter TargetName="hv" Property="Background" Value="Black"/>
            <Setter TargetName="hv" Property="Opacity" Value=".14"/>
            <Trigger.EnterActions>
              <BeginStoryboard>
                <Storyboard>
                  <DoubleAnimation Storyboard.TargetName="b"
                      Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" To=".975"
                      Duration="0:0:0.08"/>
                  <DoubleAnimation Storyboard.TargetName="b"
                      Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To=".975"
                      Duration="0:0:0.08"/>
                </Storyboard>
              </BeginStoryboard>
            </Trigger.EnterActions>
            <Trigger.ExitActions>
              <BeginStoryboard>
                <Storyboard>
                  <DoubleAnimation Storyboard.TargetName="b"
                      Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" To="1"
                      Duration="0:0:0.16"/>
                  <DoubleAnimation Storyboard.TargetName="b"
                      Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="1"
                      Duration="0:0:0.16"/>
                </Storyboard>
              </BeginStoryboard>
            </Trigger.ExitActions>
          </Trigger>
          <Trigger Property="IsEnabled" Value="False">
            <Setter TargetName="b" Property="Opacity" Value=".38"/>
          </Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource Base}">
  <Setter Property="Background" Value="@Btn@"/>
  <Setter Property="Foreground" Value="White"/>
  <Setter Property="Height" Value="52"/>
  <Setter Property="FontSize" Value="16"/>
</Style>
<Style x:Key="Soft" TargetType="Button" BasedOn="{StaticResource Base}">
  <Setter Property="Background" Value="@Fill@"/>
  <Setter Property="Foreground" Value="@Accent@"/>
</Style>
<Style x:Key="SoftRed" TargetType="Button" BasedOn="{StaticResource Soft}">
  <Setter Property="Foreground" Value="@Red@"/>
</Style>
<Style x:Key="Link" TargetType="Button">
  <Setter Property="Cursor" Value="Hand"/>
  <Setter Property="Foreground" Value="@Accent@"/>
  <Setter Property="Height" Value="34"/>
  <Setter Property="VerticalAlignment" Value="Center"/>
  <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
  <Setter Property="shell:WindowChrome.IsHitTestVisibleInChrome" Value="True"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="Button">
        <Border x:Name="b" Background="Transparent" CornerRadius="12" Padding="8,0,12,0">
          <ContentPresenter VerticalAlignment="Center"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True">
            <Setter TargetName="b" Property="Background" Value="@Fill@"/>
          </Trigger>
          <Trigger Property="IsPressed" Value="True">
            <Setter TargetName="b" Property="Opacity" Value=".45"/>
          </Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style x:Key="Icon" TargetType="Button" BasedOn="{StaticResource Link}">
  <Setter Property="Width" Value="36"/>
  <Setter Property="Height" Value="34"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="Button">
        <Border x:Name="b" Background="Transparent" CornerRadius="12">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True">
            <Setter TargetName="b" Property="Background" Value="@Fill@"/>
          </Trigger>
          <Trigger Property="IsPressed" Value="True">
            <Setter TargetName="b" Property="Opacity" Value=".45"/>
          </Trigger>
          <Trigger Property="IsEnabled" Value="False">
            <Setter TargetName="b" Property="Opacity" Value=".35"/>
          </Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style x:Key="Cap" TargetType="Button">
  <Setter Property="Width" Value="46"/>
  <Setter Property="Height" Value="32"/>
  <Setter Property="Foreground" Value="@Text@"/>
  <Setter Property="Tag" Value="@Fill@"/>
  <Setter Property="Focusable" Value="False"/>
  <Setter Property="shell:WindowChrome.IsHitTestVisibleInChrome" Value="True"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="Button">
        <Border x:Name="b" Background="Transparent">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True">
            <Setter TargetName="b" Property="Background"
                Value="{Binding Tag, RelativeSource={RelativeSource TemplatedParent}}"/>
          </Trigger>
          <MultiTrigger>
            <MultiTrigger.Conditions>
              <Condition Property="IsMouseOver" Value="True"/>
              <Condition Property="Tag" Value="#C42B1C"/>
            </MultiTrigger.Conditions>
            <Setter Property="Foreground" Value="White"/>
          </MultiTrigger>
          <Trigger Property="IsPressed" Value="True">
            <Setter TargetName="b" Property="Opacity" Value=".7"/>
          </Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style x:Key="Row" TargetType="Button">
  <Setter Property="Cursor" Value="Hand"/>
  <Setter Property="Foreground" Value="@Text@"/>
  <Setter Property="Background" Value="Transparent"/>
  <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
  <Setter Property="FocusVisualStyle" Value="{StaticResource FocusIn}"/>
  <Setter Property="Padding" Value="16,9"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="Button">
        <Grid>
          <Border x:Name="h" Background="@Press@"
              CornerRadius="{Binding Tag, RelativeSource={RelativeSource TemplatedParent}}" Opacity="0"/>
          <Border Background="Transparent" Padding="{TemplateBinding Padding}">
            <ContentPresenter VerticalAlignment="Center"/>
          </Border>
        </Grid>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True">
            <Setter TargetName="h" Property="Opacity" Value=".5"/>
          </Trigger>
          <Trigger Property="IsPressed" Value="True"><Setter TargetName="h" Property="Opacity" Value="1"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value=".45"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style x:Key="Nudge" TargetType="Viewbox">
  <Setter Property="RenderTransform"><Setter.Value><TranslateTransform/></Setter.Value></Setter>
  <Style.Triggers>
    <DataTrigger Binding="{Binding IsMouseOver, RelativeSource={RelativeSource AncestorType=Button}}" Value="True">
      <DataTrigger.EnterActions>
        <BeginStoryboard>
          <Storyboard>
            <DoubleAnimation Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" To="3"
                Duration="0:0:0.14"/>
          </Storyboard>
        </BeginStoryboard>
      </DataTrigger.EnterActions>
      <DataTrigger.ExitActions>
        <BeginStoryboard>
          <Storyboard>
            <DoubleAnimation Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" To="0"
                Duration="0:0:0.18"/>
          </Storyboard>
        </BeginStoryboard>
      </DataTrigger.ExitActions>
    </DataTrigger>
  </Style.Triggers>
</Style>
<Style x:Key="Al" TargetType="Button">
  <Setter Property="Cursor" Value="Hand"/>
  <Setter Property="Foreground" Value="@Accent@"/>
  <Setter Property="FontSize" Value="16"/>
  <Setter Property="Height" Value="47"/>
  <Setter Property="FocusVisualStyle" Value="{StaticResource FocusIn}"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="Button">
        <Border BorderBrush="@Line@" BorderThickness="0,1,0,0">
          <Grid>
            <Border x:Name="h" Background="@Press@"
                CornerRadius="{Binding Tag, RelativeSource={RelativeSource TemplatedParent}}" Opacity="0"/>
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Grid>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True">
            <Setter TargetName="h" Property="Opacity" Value=".5"/>
          </Trigger>
          <Trigger Property="IsPressed" Value="True"><Setter TargetName="h" Property="Opacity" Value="1"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style x:Key="AlBold" TargetType="Button" BasedOn="{StaticResource Al}">
  <Setter Property="FontWeight" Value="SemiBold"/>
</Style>
<Style x:Key="AlRed" TargetType="Button" BasedOn="{StaticResource Al}">
  <Setter Property="Foreground" Value="@Red@"/>
</Style>
<Style x:Key="Switch" TargetType="CheckBox">
  <Setter Property="Cursor" Value="Hand"/>
  <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
  <Setter Property="VerticalAlignment" Value="Center"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="CheckBox">
        <Grid Width="50" Height="30" Background="Transparent">
          <VisualStateManager.VisualStateGroups>
            <VisualStateGroup x:Name="CheckStates">
              <VisualStateGroup.Transitions>
                <VisualTransition GeneratedDuration="0:0:0.26">
                  <VisualTransition.GeneratedEasingFunction>
                    <CubicEase EasingMode="EaseOut"/>
                  </VisualTransition.GeneratedEasingFunction>
                </VisualTransition>
              </VisualStateGroup.Transitions>
              <VisualState x:Name="Unchecked"/>
              <VisualState x:Name="Checked">
                <Storyboard>
                  <DoubleAnimation Storyboard.TargetName="on" Storyboard.TargetProperty="Opacity" To="1"
                      Duration="0"/>
                  <DoubleAnimation Storyboard.TargetName="kc" Storyboard.TargetProperty="X" To="22" Duration="0"/>
                </Storyboard>
              </VisualState>
            </VisualStateGroup>
          </VisualStateManager.VisualStateGroups>
          <Border Background="@Off@" CornerRadius="15"/>
          <Border x:Name="on" Background="@SwOn@" CornerRadius="15" Opacity="0"/>
          <Rectangle x:Name="k" Width="24" Height="24" RadiusX="12" RadiusY="12" Fill="White"
              HorizontalAlignment="Left" Margin="2,0,0,0">
            <Rectangle.RenderTransform>
              <TransformGroup><TranslateTransform x:Name="kc"/><TranslateTransform x:Name="kp"/></TransformGroup>
            </Rectangle.RenderTransform>
            <Rectangle.Effect>
              <DropShadowEffect BlurRadius="6" ShadowDepth="2" Direction="270" Opacity=".22"/>
            </Rectangle.Effect>
          </Rectangle>
        </Grid>
        <ControlTemplate.Triggers>
          <MultiTrigger>
            <MultiTrigger.Conditions>
              <Condition Property="IsPressed" Value="True"/>
              <Condition Property="IsChecked" Value="False"/>
            </MultiTrigger.Conditions>
            <MultiTrigger.EnterActions>
              <BeginStoryboard>
                <Storyboard>
                  <DoubleAnimation Storyboard.TargetName="k" Storyboard.TargetProperty="Width" To="30"
                      Duration="0:0:0.15">
                    <DoubleAnimation.EasingFunction>
                      <CubicEase EasingMode="EaseOut"/>
                    </DoubleAnimation.EasingFunction>
                  </DoubleAnimation>
                </Storyboard>
              </BeginStoryboard>
            </MultiTrigger.EnterActions>
            <MultiTrigger.ExitActions>
              <BeginStoryboard>
                <Storyboard>
                  <DoubleAnimation Storyboard.TargetName="k" Storyboard.TargetProperty="Width" To="24"
                      Duration="0:0:0.24">
                    <DoubleAnimation.EasingFunction>
                      <CubicEase EasingMode="EaseOut"/>
                    </DoubleAnimation.EasingFunction>
                  </DoubleAnimation>
                </Storyboard>
              </BeginStoryboard>
            </MultiTrigger.ExitActions>
          </MultiTrigger>
          <MultiTrigger>
            <MultiTrigger.Conditions>
              <Condition Property="IsPressed" Value="True"/>
              <Condition Property="IsChecked" Value="True"/>
            </MultiTrigger.Conditions>
            <MultiTrigger.EnterActions>
              <BeginStoryboard>
                <Storyboard>
                  <DoubleAnimation Storyboard.TargetName="k" Storyboard.TargetProperty="Width" To="30"
                      Duration="0:0:0.15">
                    <DoubleAnimation.EasingFunction>
                      <CubicEase EasingMode="EaseOut"/>
                    </DoubleAnimation.EasingFunction>
                  </DoubleAnimation>
                  <DoubleAnimation Storyboard.TargetName="kp" Storyboard.TargetProperty="X" To="-6"
                      Duration="0:0:0.15">
                    <DoubleAnimation.EasingFunction>
                      <CubicEase EasingMode="EaseOut"/>
                    </DoubleAnimation.EasingFunction>
                  </DoubleAnimation>
                </Storyboard>
              </BeginStoryboard>
            </MultiTrigger.EnterActions>
            <MultiTrigger.ExitActions>
              <BeginStoryboard>
                <Storyboard>
                  <DoubleAnimation Storyboard.TargetName="k" Storyboard.TargetProperty="Width" To="24"
                      Duration="0:0:0.24">
                    <DoubleAnimation.EasingFunction>
                      <CubicEase EasingMode="EaseOut"/>
                    </DoubleAnimation.EasingFunction>
                  </DoubleAnimation>
                  <DoubleAnimation Storyboard.TargetName="kp" Storyboard.TargetProperty="X" To="0"
                      Duration="0:0:0.24">
                    <DoubleAnimation.EasingFunction>
                      <CubicEase EasingMode="EaseOut"/>
                    </DoubleAnimation.EasingFunction>
                  </DoubleAnimation>
                </Storyboard>
              </BeginStoryboard>
            </MultiTrigger.ExitActions>
          </MultiTrigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style x:Key="Seg" TargetType="Button">
  <Setter Property="Cursor" Value="Hand"/>
  <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
  <Setter Property="Background" Value="Transparent"/>
  <Setter Property="Foreground" Value="@Text@"/>
  <Setter Property="FontSize" Value="13.5"/>
  <Setter Property="Height" Value="28"/>
  <Setter Property="MinWidth" Value="84"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="10" Padding="12,0" Background="{TemplateBinding Background}">
          <ContentPresenter x:Name="c" HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsPressed" Value="True">
            <Setter TargetName="c" Property="Opacity" Value=".45"/>
          </Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style TargetType="TextBox">
  <Setter Property="Background" Value="@Field@"/>
  <Setter Property="Foreground" Value="@Text@"/>
  <Setter Property="CaretBrush" Value="@Accent@"/>
  <Setter Property="SelectionBrush" Value="@Accent@"/>
  <Setter Property="FontSize" Value="15.5"/>
  <Setter Property="TextAlignment" Value="Right"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="TextBox">
        <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="@Line@" BorderThickness="1.5"
            CornerRadius="12" Padding="12,8">
          <ScrollViewer x:Name="PART_ContentHost"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsKeyboardFocused" Value="True">
            <Setter TargetName="b" Property="BorderBrush" Value="@Accent@"/>
          </Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style TargetType="ProgressBar">
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="ProgressBar">
        <Grid x:Name="g" ClipToBounds="True">
          <Border x:Name="PART_Track" Background="@Fill@" CornerRadius="8"/>
          <Border x:Name="PART_Indicator" HorizontalAlignment="Left" Background="@Btn@" CornerRadius="8"
              ClipToBounds="True">
            <Rectangle x:Name="sh" Width="130" HorizontalAlignment="Left" Opacity="0">
              <Rectangle.Fill>
                <LinearGradientBrush EndPoint="1,0">
                  <GradientStop Color="#00FFFFFF"/>
                  <GradientStop Color="#8CFFFFFF" Offset=".5"/>
                  <GradientStop Color="#00FFFFFF" Offset="1"/>
                </LinearGradientBrush>
              </Rectangle.Fill>
              <Rectangle.RenderTransform><TranslateTransform X="-130"/></Rectangle.RenderTransform>
            </Rectangle>
          </Border>
          <Border x:Name="w" Width="150" HorizontalAlignment="Left" Background="@Btn@" CornerRadius="8"
              Visibility="Collapsed">
            <Border.RenderTransform><TranslateTransform X="-150"/></Border.RenderTransform>
          </Border>
        </Grid>
        <ControlTemplate.Triggers>
          <Trigger Property="Tag" Value="live">
            <Setter TargetName="sh" Property="Opacity" Value="1"/>
            <Trigger.EnterActions>
              <BeginStoryboard x:Name="shine">
                <Storyboard>
                  <DoubleAnimationUsingKeyFrames Storyboard.TargetName="sh"
                      Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)"
                      RepeatBehavior="Forever" Timeline.DesiredFrameRate="40">
                    <LinearDoubleKeyFrame KeyTime="0:0:0" Value="-130"/>
                    <LinearDoubleKeyFrame KeyTime="0:0:1.3" Value="700"/>
                    <LinearDoubleKeyFrame KeyTime="0:0:2.2" Value="700"/>
                  </DoubleAnimationUsingKeyFrames>
                </Storyboard>
              </BeginStoryboard>
            </Trigger.EnterActions>
            <Trigger.ExitActions><StopStoryboard BeginStoryboardName="shine"/></Trigger.ExitActions>
          </Trigger>
          <Trigger Property="IsIndeterminate" Value="True">
            <Setter TargetName="PART_Indicator" Property="Visibility" Value="Collapsed"/>
            <Setter TargetName="w" Property="Visibility" Value="Visible"/>
            <Trigger.EnterActions>
              <BeginStoryboard x:Name="ind">
                <Storyboard>
                  <DoubleAnimation Storyboard.TargetName="w"
                      Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" From="-150"
                      To="660" Duration="0:0:1.5" RepeatBehavior="Forever">
                    <DoubleAnimation.EasingFunction>
                      <SineEase EasingMode="EaseInOut"/>
                    </DoubleAnimation.EasingFunction>
                  </DoubleAnimation>
                </Storyboard>
              </BeginStoryboard>
            </Trigger.EnterActions>
            <Trigger.ExitActions><StopStoryboard BeginStoryboardName="ind"/></Trigger.ExitActions>
          </Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style x:Key="Surf" TargetType="Border">
  <Setter Property="Background" Value="@Card@"/>
  <Setter Property="CornerRadius" Value="18"/>
  <Setter Property="Effect">
    <Setter.Value>
      <DropShadowEffect BlurRadius="22" ShadowDepth="3" Direction="270" Opacity=".14" Color="@Shadow@"/>
    </Setter.Value>
  </Setter>
</Style>
<Style x:Key="Thumb" TargetType="Thumb">
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="Thumb">
        <Border Background="Transparent">
          <Border x:Name="b" Width="5" HorizontalAlignment="Center" Background="@Skip@" Opacity=".55"
              CornerRadius="2.5" Margin="0,3"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True">
            <Setter TargetName="b" Property="Opacity" Value=".75"/>
          </Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style TargetType="ScrollBar">
  <Setter Property="Width" Value="12"/>
  <Setter Property="MinWidth" Value="12"/>
  <Setter Property="Background" Value="Transparent"/>
  <Style.Triggers>
    <Trigger Property="Orientation" Value="Vertical">
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Track x:Name="PART_Track" IsDirectionReversed="True">
              <Track.Thumb><Thumb Style="{StaticResource Thumb}"/></Track.Thumb>
            </Track>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Trigger>
  </Style.Triggers>
</Style>
<Style TargetType="ToolTip">
  <Setter Property="Background" Value="@Card@"/>
  <Setter Property="Foreground" Value="@Text@"/>
  <Setter Property="BorderBrush" Value="@Line@"/>
  <Setter Property="FontSize" Value="12.5"/>
</Style>
<Style TargetType="ComboBoxItem">
  <Setter Property="Foreground" Value="@Text@"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="ComboBoxItem">
        <Border x:Name="b" Background="Transparent" CornerRadius="8" Padding="12,9" Margin="4,2">
          <ContentPresenter/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsHighlighted" Value="True">
            <Setter TargetName="b" Property="Background" Value="@Press@"/>
          </Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
<Style TargetType="ComboBox">
  <Setter Property="Foreground" Value="@Text@"/>
  <Setter Property="FontSize" Value="15"/>
  <Setter Property="Cursor" Value="Hand"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="ComboBox">
        <Grid>
          <ToggleButton Focusable="False" ClickMode="Press"
              IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
            <ToggleButton.Template>
              <ControlTemplate TargetType="ToggleButton">
                <Border Background="@Card@" CornerRadius="14" MinHeight="44" BorderBrush="@Line@" BorderThickness="1">
                  <Viewbox Width="13" Height="13" HorizontalAlignment="Right" Margin="0,0,14,0">
                    <Canvas Width="24" Height="24">
                      <Path Data="M5.8,9.2 L12,15.4 L18.2,9.2" Stroke="@Muted@" StrokeThickness="2.6"
                          StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
                    </Canvas>
                  </Viewbox>
                </Border>
              </ControlTemplate>
            </ToggleButton.Template>
          </ToggleButton>
          <ContentPresenter IsHitTestVisible="False" Content="{TemplateBinding SelectionBoxItem}" Margin="14,0,40,0"
              VerticalAlignment="Center"/>
          <Popup x:Name="PART_Popup" AllowsTransparency="True" Placement="Bottom"
              IsOpen="{TemplateBinding IsDropDownOpen}" Focusable="False" PopupAnimation="Fade">
            <Border Background="@Card@" BorderBrush="@Line@" BorderThickness="1" CornerRadius="14" Margin="0,6,0,0"
                MinWidth="{TemplateBinding ActualWidth}" Padding="0,3">
              <StackPanel IsItemsHost="True"/>
            </Border>
          </Popup>
        </Grid>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style></Window.Resources>
  <Grid x:Name="rootG" Background="@Bg@">
    <Grid.RowDefinitions><RowDefinition Height="48"/><RowDefinition/></Grid.RowDefinitions>
    <DockPanel LastChildFill="False">
      <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Top">
        <Button x:Name="bMin" Style="{StaticResource Cap}" ToolTip="[[Свернуть||Yig‘ish]]"
            AutomationProperties.Name="[[Свернуть||Yig‘ish]]">
          <Path Data="M0,5 H10" Stroke="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}"
              StrokeThickness="1" SnapsToDevicePixels="False" UseLayoutRounding="False"/>
        </Button>
        <Button x:Name="bMax" Style="{StaticResource Cap}" ToolTip="[[Развернуть||Kattalashtirish]]"
            AutomationProperties.Name="[[Развернуть||Kattalashtirish]]">
          <Path Data="M0.5,0.5 H9.5 V9.5 H0.5 Z"
              Stroke="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" StrokeThickness="1"
              SnapsToDevicePixels="False" UseLayoutRounding="False"/>
        </Button>
        <Button x:Name="bClose" Style="{StaticResource Cap}" Tag="#C42B1C" ToolTip="[[Закрыть||Yopish]]"
            AutomationProperties.Name="[[Закрыть||Yopish]]">
          <Path Data="M0,0 L10,10 M10,0 L0,10"
              Stroke="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" StrokeThickness="1"
              SnapsToDevicePixels="False" UseLayoutRounding="False"/>
        </Button>
      </StackPanel>
      <Button x:Name="bSet" DockPanel.Dock="Right" Style="{StaticResource Icon}" Margin="0,0,6,0"
          ToolTip="[[Настройки||Sozlamalar]]" AutomationProperties.Name="[[Настройки||Sozlamalar]]">
        <Viewbox x:Name="gearV" Width="20" Height="20" RenderTransformOrigin=".5,.5">
          <Canvas Width="24" Height="24">
            <Path
                Data="M6.8,12 a5.2,5.2 0 1,0 10.4,0 a5.2,5.2 0 1,0 -10.4,0 Z M17.17,14.14 L20.50,15.52 M14.14,17.17
                  L15.52,20.50 M9.86,17.17 L8.48,20.50 M6.83,14.14 L3.50,15.52 M6.83,9.86 L3.50,8.48 M9.86,6.83
                  L8.48,3.50 M14.14,6.83 L15.52,3.50 M17.17,9.86 L20.50,8.48" Stroke="@Muted@" StrokeThickness="3.2"
                StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
          </Canvas>
        </Viewbox>
      </Button>
      <Button x:Name="bUpd" DockPanel.Dock="Right" Style="{StaticResource Link}" FontSize="13.5" Margin="0,0,8,0"
          Visibility="Collapsed" Content="[[Есть новая версия. Перезапустить||Yangi versiya bor. Qayta ochish]]"/>
      <StackPanel x:Name="brand" Orientation="Horizontal" Margin="18,0,0,0">
        <Viewbox Width="24" Height="24"><Canvas Width="1024" Height="1024"
    Clip="M350.064,0 L673.936,0 C774.735,0 825.135,0 879.388,17.155 C938.623,38.715 985.285,85.377 1006.845,144.612
      C1024,198.865 1024,249.265 1024,350.064 L1024,673.936 C1024,774.735 1024,825.135 1006.845,879.388
      C985.285,938.623 938.623,985.285 879.388,1006.845 C825.135,1024 774.735,1024 673.936,1024 L350.064,1024
      C249.265,1024 198.865,1024 144.612,1006.845 C85.377,985.285 38.715,938.623 17.155,879.388 C0,825.135 0,774.735
      0,673.936 L0,350.064 C0,249.265 0,198.865 17.155,144.612 C38.715,85.377 85.377,38.715 144.612,17.155
      C198.865,0 249.265,0 350.064,0 Z">
  <Rectangle Width="1024" Height="1024">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#57B4FF" Offset="0"/>
        <GradientStop Color="#0A5BE6" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Rectangle Canvas.Left="242.0" Canvas.Top="96" Width="540" Height="600" RadiusX="112" RadiusY="112" Fill="#FFFFFF"/>
  <Rectangle Canvas.Left="300.0" Canvas.Top="154" Width="424" Height="484" RadiusX="54" RadiusY="54" Fill="#0F4654"/>
  <Path Data="M416,372 H608 V664 H762 L512,944 L262,664 H416 Z" Fill="White" Stroke="White" StrokeThickness="108"
      StrokeLineJoin="Round"/>
  <Path Data="M416,372 H608 V664 H762 L512,944 L262,664 H416 Z" Fill="#FF8F46" Stroke="#FF8F46" StrokeThickness="14"
      StrokeLineJoin="Round"/>
</Canvas></Viewbox>
        <TextBlock Text="Xotira" FontSize="14" FontWeight="SemiBold" VerticalAlignment="Center" Margin="9,0,0,0"/>
      </StackPanel>
      <Button x:Name="bBack" Style="{StaticResource Link}" Margin="8,0,0,0" Visibility="Collapsed"
          AutomationProperties.Name="[[Назад||Orqaga]]">
        <StackPanel Orientation="Horizontal">
          <Viewbox Width="17" Height="17">
            <Canvas Width="24" Height="24">
              <Path Data="M14.8,4.8 L7.6,12 L14.8,19.2" Stroke="@Accent@" StrokeThickness="2.6"
                  StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
            </Canvas>
          </Viewbox>
          <TextBlock Text="[[Назад||Orqaga]]" FontSize="15.5" Margin="3,0,0,0"/>
        </StackPanel>
      </Button>
    </DockPanel>
    <TextBlock x:Name="crumb" Text="[[Настройки||Sozlamalar]]" FontSize="15" FontWeight="SemiBold"
        HorizontalAlignment="Center" VerticalAlignment="Center" Opacity="0" IsHitTestVisible="False"/>
    <Border x:Name="hair" Height="1" Background="@Line@" VerticalAlignment="Bottom" Opacity="0"/>
    <Grid x:Name="bodyG" Grid.Row="1" RenderTransformOrigin=".5,.5">
      <Grid.RenderTransform><ScaleTransform/></Grid.RenderTransform>
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="352*"/>
        <ColumnDefinition Width="728*"/>
      </Grid.ColumnDefinitions>
      <!-- Телефон слева: корпус, кабель и пять экранов (scLock, scAsk, scGrid, scPhoto, scDone) -->
<Viewbox x:Name="phonePane" Stretch="Uniform" VerticalAlignment="Stretch" HorizontalAlignment="Center"
    Margin="16,8,0,8">
  <Canvas Width="300" Height="610" ClipToBounds="False">
    <Canvas x:Name="cab">
      <Canvas.RenderTransform>
        <TransformGroup>
          <TranslateTransform x:Name="plugT" Y="0"/>
          <TranslateTransform x:Name="plugB"/>
        </TransformGroup>
      </Canvas.RenderTransform>
      <Path Data="M150,522 C150,566 148,580 166,606 C182,628 214,640 214,700" Stroke="@Cable@" StrokeThickness="8"/>
      <Path x:Name="flowP" Data="M150,522 C150,566 148,580 166,606 C182,628 214,640 214,700" Stroke="@Btn@"
          StrokeThickness="4.4" StrokeDashArray="0.1 3.4" StrokeDashCap="Round" StrokeStartLineCap="Round"
          Visibility="Collapsed"/>
      <Rectangle Canvas.Left="139" Canvas.Top="455" Width="22" Height="24" RadiusX="3" RadiusY="3">
        <Rectangle.Fill>
          <LinearGradientBrush EndPoint="1,0">
            <GradientStop Color="#9FA3AB"/>
            <GradientStop Color="#ECEEF1" Offset=".5"/>
            <GradientStop Color="#9FA3AB" Offset="1"/>
          </LinearGradientBrush>
        </Rectangle.Fill>
      </Rectangle>
      <Rectangle Canvas.Left="131" Canvas.Top="477" Width="38" Height="36" RadiusX="8" RadiusY="8" Fill="@Plug@"/>
      <Rectangle Canvas.Left="142" Canvas.Top="510" Width="16" Height="14" RadiusX="4" RadiusY="4" Fill="@Plug@"/>
    </Canvas>
    <Canvas x:Name="flyL"/>
    <Ellipse x:Name="zap" Canvas.Left="105" Canvas.Top="421" Width="90" Height="90" Stroke="@Accent@"
        StrokeThickness="5" Opacity="0" RenderTransformOrigin=".5,.5"/>
    <Canvas x:Name="phBody">
      <Canvas.RenderTransform><RotateTransform CenterX="150" CenterY="440"/></Canvas.RenderTransform>
      <Rectangle Canvas.Left="46" Canvas.Top="18" Width="208" Height="444" RadiusX="34" RadiusY="34" Fill="#1C3330">
        <Rectangle.Effect>
          <DropShadowEffect BlurRadius="38" ShadowDepth="12" Direction="270" Opacity="@Shade@"/>
        </Rectangle.Effect>
      </Rectangle>
      <Rectangle Canvas.Left="257" Canvas.Top="118" Width="5.5" Height="64" RadiusX="2" RadiusY="2" Fill="#8B8F98"/>
      <Rectangle Canvas.Left="257" Canvas.Top="200" Width="5.5" Height="38" RadiusX="2" RadiusY="2" Fill="#8B8F98"/>
      <Rectangle Canvas.Left="40" Canvas.Top="10" Width="220" Height="456" RadiusX="36" RadiusY="36">
        <Rectangle.Fill>
          <LinearGradientBrush EndPoint="1,1">
            <GradientStop Color="#D5E4E1"/>
            <GradientStop Color="#7FA39C" Offset=".3"/>
            <GradientStop Color="#C5D9D4" Offset=".6"/>
            <GradientStop Color="#5E7C76" Offset="1"/>
          </LinearGradientBrush>
        </Rectangle.Fill>
      </Rectangle>
      <Rectangle Canvas.Left="43" Canvas.Top="13" Width="214" Height="450" RadiusX="33" RadiusY="33" Fill="#08080A"/>
      <Canvas Canvas.Left="49" Canvas.Top="19" Width="202" Height="438">
        <Canvas.Clip><RectangleGeometry Rect="0,0,202,438" RadiusX="27" RadiusY="27"/></Canvas.Clip>
        <Canvas x:Name="scLock">
          <Rectangle Canvas.Left="0" Canvas.Top="0" Width="202" Height="438" RadiusX="0" RadiusY="0">
            <Rectangle.Fill>
              <LinearGradientBrush EndPoint="0,1">
                <GradientStop Color="#0E3A4C"/>
                <GradientStop Color="#1F6E78" Offset=".42"/>
                <GradientStop Color="#8CC3A8" Offset=".66"/>
                <GradientStop Color="#FAD19B" Offset=".8"/>
              </LinearGradientBrush>
            </Rectangle.Fill>
          </Rectangle>
          <Canvas x:Name="dawn">
            <Canvas x:Name="dawnU">
              <Ellipse Canvas.Left="90" Canvas.Top="254" Width="92" Height="92" Fill="#33FFF0CC"/>
              <Ellipse Canvas.Left="109" Canvas.Top="273" Width="54" Height="54" Fill="#FFF1CF"/>
            </Canvas>
          </Canvas>
          <Canvas x:Name="hillA">
            <Canvas x:Name="hillAU">
              <Path
                  Data="M-24,330 C0,318 14,312 28,308 C46,296 54,296 70,306 C92,318 104,286 128,300 C152,314 170,300
                    202,284 C212,279 222,276 230,274 V470 H-24 Z" Fill="#4C9A92"/>
            </Canvas>
          </Canvas>
          <Canvas x:Name="hillB">
            <Canvas x:Name="hillBU">
              <Path
                  Data="M-24,374 C-8,362 10,348 26,340 C48,328 68,330 92,346 C122,366 160,344 202,326 C212,322
                    222,320 230,318 V470 H-24 Z" Fill="#23666B"/>
            </Canvas>
          </Canvas>
          <Canvas x:Name="hillC">
            <Canvas x:Name="hillCU">
              <Path
                  Data="M-24,412 C-6,402 14,390 40,380 C70,370 96,378 120,388 C150,400 178,392 202,380 C212,376
                    222,372 230,370 V470 H-24 Z" Fill="#0D3B46"/>
            </Canvas>
          </Canvas>
          <TextBlock x:Name="phTime" Text="17:21" Width="202" TextAlignment="Center" Canvas.Top="62"
              FontFamily="{StaticResource Disp}" FontSize="50" FontWeight="SemiBold" Foreground="White"/>
          <TextBlock x:Name="phDate" Text="[[понедельник, 28 декабря||dushanba, 28-dekabr]]" Width="202"
              TextAlignment="Center" Canvas.Top="126" FontSize="12.5" Foreground="White"/>
        </Canvas>
        <Canvas x:Name="scAsk" Visibility="Collapsed">
          <Rectangle Canvas.Left="0" Canvas.Top="0" Width="202" Height="438" RadiusX="0" RadiusY="0">
  <Rectangle.Fill>
    <LinearGradientBrush EndPoint="0,1">
      <GradientStop Color="#0E3A4C"/>
      <GradientStop Color="#1F6E78" Offset=".42"/>
      <GradientStop Color="#8CC3A8" Offset=".66"/>
      <GradientStop Color="#FAD19B" Offset=".8"/>
    </LinearGradientBrush>
  </Rectangle.Fill>
</Rectangle>
<Ellipse Canvas.Left="90" Canvas.Top="254" Width="92" Height="92" Fill="#33FFF0CC"/>
<Ellipse Canvas.Left="109" Canvas.Top="273" Width="54" Height="54" Fill="#FFF1CF"/>
<Path
    Data="M-24,330 C0,318 14,312 28,308 C46,296 54,296 70,306 C92,318 104,286 128,300 C152,314 170,300 202,284
      C212,279 222,276 230,274 V470 H-24 Z" Fill="#4C9A92"/>
<Path
    Data="M-24,374 C-8,362 10,348 26,340 C48,328 68,330 92,346 C122,366 160,344 202,326 C212,322 222,320 230,318
      V470 H-24 Z" Fill="#23666B"/>
<Path
    Data="M-24,412 C-6,402 14,390 40,380 C70,370 96,378 120,388 C150,400 178,392 202,380 C212,376 222,372 230,370
      V470 H-24 Z" Fill="#0D3B46"/>
          <Rectangle Canvas.Left="0" Canvas.Top="0" Width="202" Height="438" RadiusX="0" RadiusY="0"
              Fill="#80061A22"/>
          <Border Canvas.Left="13" Canvas.Top="150" Width="176" CornerRadius="22" Background="White"
              Padding="16,15,16,7">
            <StackPanel>
              <TextBlock Text="[[Разрешить доступ к данным телефона?||Telefon ma’lumotlariga ruxsat berilsinmi?]]"
                  FontSize="13" FontWeight="SemiBold" Foreground="#111111" TextWrapping="Wrap"
                  TextAlignment="Center"/>
              <TextBlock Text="[[Компьютер увидит фото и видео||Kompyuter rasm va videolarni ko‘radi]]"
                  FontSize="10.5" Foreground="#6B6B70" TextWrapping="Wrap" TextAlignment="Center" Margin="0,5,0,9"/>
              <Grid>
                <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition/></Grid.ColumnDefinitions>
                <TextBlock Text="[[Нет||Yo‘q]]" FontSize="11.5" Foreground="#6B6B70" HorizontalAlignment="Center"
                    VerticalAlignment="Center"/>
                <Border x:Name="askBtn" Grid.Column="1" CornerRadius="11" Background="@Btn@" Padding="0,6"
                    Margin="0,2,0,4">
                  <TextBlock Text="[[Разрешить||Ruxsat]]" FontSize="11.5" FontWeight="SemiBold" Foreground="White"
                      HorizontalAlignment="Center"/>
                </Border>
              </Grid>
            </StackPanel>
          </Border>
        </Canvas>
        <Canvas x:Name="scGrid" Visibility="Collapsed">
          <Rectangle Canvas.Left="0" Canvas.Top="0" Width="202" Height="438" RadiusX="0" RadiusY="0" Fill="White"/>
          <TextBlock x:Name="phClock" Text="17:21" Canvas.Left="18" Canvas.Top="10" FontSize="9.5"
              FontWeight="SemiBold" Foreground="#111111"/>
          <TextBlock x:Name="phHead" Text="[[Галерея||Galereya]]" Canvas.Left="13" Canvas.Top="34" Width="176"
              FontFamily="{StaticResource Disp}" FontSize="19" FontWeight="Bold" Foreground="#111111"
              TextTrimming="CharacterEllipsis"/>
          <WrapPanel x:Name="phMini" Canvas.Left="4" Canvas.Top="68" Width="200">
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#BFD9F2"/>
        <GradientStop Color="#EAF3FB" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Path Data="M-6,62 L20,18 L46,62 Z" Fill="#5B6F8C"/>
  <Path Data="M20,18 L28,31 L22,29 L17,33 L13,30 Z" Fill="#FFFFFF"/>
  <Path Data="M22,62 L44,28 L70,62 Z" Fill="#3F5270"/>
  <Path Data="M44,28 L50,37 L44,36 L39,39 L38,37 Z" Fill="#FFFFFF"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#FF9A5A"/>
        <GradientStop Color="#FFD9A0" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Ellipse Canvas.Left="30" Canvas.Top="20" Width="20" Height="20" Fill="#FFF3D6"/>
  <Path Data="M0,46 C14,36 26,40 38,44 S56,38 62,34 V62 H0 Z" Fill="#7A3B52"/>
  <Path Data="M0,54 C18,46 36,52 62,46 V62 H0 Z" Fill="#4A2340"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0" Fill="#CFE8C6"/>
  <Ellipse Canvas.Left="35" Canvas.Top="21" Width="18" Height="18" Fill="#F48FB1"/>
  <Ellipse Canvas.Left="28.5" Canvas.Top="32.258" Width="18" Height="18" Fill="#F48FB1"/>
  <Ellipse Canvas.Left="15.5" Canvas.Top="32.258" Width="18" Height="18" Fill="#F48FB1"/>
  <Ellipse Canvas.Left="9" Canvas.Top="21" Width="18" Height="18" Fill="#F48FB1"/>
  <Ellipse Canvas.Left="15.5" Canvas.Top="9.742" Width="18" Height="18" Fill="#F48FB1"/>
  <Ellipse Canvas.Left="28.5" Canvas.Top="9.742" Width="18" Height="18" Fill="#F48FB1"/>
  <Ellipse Canvas.Left="23" Canvas.Top="22" Width="16" Height="16" Fill="#FFD54F"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#8FD0F5"/>
        <GradientStop Color="#D9F1FF" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Rectangle Canvas.Left="0" Canvas.Top="34" Width="62" Height="28" RadiusX="0" RadiusY="0" Fill="#2E86C1"/>
  <Rectangle Canvas.Left="0" Canvas.Top="34" Width="62" Height="2" RadiusX="0" RadiusY="0" Fill="#BFE6FA"/>
  <Path Data="M30,33 L30,14 L44,31 Z" Fill="#FFFFFF"/>
  <Path Data="M26,36 H46 L42,42 H30 Z" Fill="#C0392B"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#A8E0D1"/>
        <GradientStop Color="#E5F7EF" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Path Data="M0,40 C16,30 34,34 62,26 V62 H0 Z" Fill="#5DAE7B"/>
  <Path Data="M0,50 C20,42 40,48 62,40 V62 H0 Z" Fill="#2F7D57"/>
  <Rectangle Canvas.Left="43" Canvas.Top="20" Width="3" Height="16" RadiusX="0" RadiusY="0" Fill="#6B4A2F"/>
  <Ellipse Canvas.Left="36.5" Canvas.Top="9" Width="16" Height="16" Fill="#2F7D57"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0" Fill="#F4E6D4"/>
  <Ellipse Canvas.Left="10" Canvas.Top="12" Width="42" Height="42" Fill="#FFFFFF"/>
  <Ellipse Canvas.Left="15" Canvas.Top="17" Width="32" Height="32" Fill="#E8553D"/>
  <Ellipse Canvas.Left="22" Canvas.Top="25" Width="8" Height="8" Fill="#FBE7A1"/>
  <Ellipse Canvas.Left="31.5" Canvas.Top="31.5" Width="9" Height="9" Fill="#6DA34D"/>
  <Ellipse Canvas.Left="31" Canvas.Top="23" Width="6" Height="6" Fill="#6DA34D"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#10204A"/>
        <GradientStop Color="#2C3F7C" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Rectangle Canvas.Left="6" Canvas.Top="26" Width="12" Height="36" RadiusX="0" RadiusY="0" Fill="#0A1433"/>
  <Rectangle Canvas.Left="20" Canvas.Top="16" Width="14" Height="46" RadiusX="0" RadiusY="0" Fill="#0D1A40"/>
  <Rectangle Canvas.Left="37" Canvas.Top="30" Width="10" Height="32" RadiusX="0" RadiusY="0" Fill="#0A1433"/>
  <Rectangle Canvas.Left="49" Canvas.Top="22" Width="13" Height="40" RadiusX="0" RadiusY="0" Fill="#0D1A40"/>
  <Rectangle Canvas.Left="9" Canvas.Top="31" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="13" Canvas.Top="38" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="9" Canvas.Top="45" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="23" Canvas.Top="21" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="28" Canvas.Top="28" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="23" Canvas.Top="35" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="28" Canvas.Top="42" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="40" Canvas.Top="35" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="52" Canvas.Top="27" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="56" Canvas.Top="34" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="52" Canvas.Top="41" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Ellipse Canvas.Left="43.5" Canvas.Top="6.5" Width="9" Height="9" Fill="#F6F0D8"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#FFE1A8"/>
        <GradientStop Color="#FFC27A" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Ellipse Canvas.Left="20.5" Canvas.Top="14.5" Width="21" Height="21" Fill="#8D5B3E"/>
  <Path Data="M10,62 C10,44 20,39 31,39 S52,44 52,62 Z" Fill="#2F6FB3"/>
  <Path Data="M20,24 C20,12 42,12 42,24 C38,18 26,18 20,24 Z" Fill="#3B2A22"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0" Fill="#DDE3EA"/>
  <Rectangle Canvas.Left="0" Canvas.Top="42" Width="62" Height="20" RadiusX="0" RadiusY="0" Fill="#8E99A8"/>
  <Path Data="M8,42 Q10,30 20,30 H36 Q42,30 47,36 L55,38 Q58,39 58,44 V47 H6 V44 Z" Fill="#D8342F"/>
  <Path Data="M20,37 L23,32 H33 V37 Z M35,32 Q39,32 43,37 H35 Z" Fill="#CFE8F7"/>
  <Ellipse Canvas.Left="11.6" Canvas.Top="41.6" Width="10.8" Height="10.8" Fill="#23262B"/>
  <Ellipse Canvas.Left="41.6" Canvas.Top="41.6" Width="10.8" Height="10.8" Fill="#23262B"/>
  <Ellipse Canvas.Left="14.8" Canvas.Top="44.8" Width="4.4" Height="4.4" Fill="#C8CDD4"/>
  <Ellipse Canvas.Left="44.8" Canvas.Top="44.8" Width="4.4" Height="4.4" Fill="#C8CDD4"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#FF9A5A"/>
        <GradientStop Color="#FFD9A0" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Ellipse Canvas.Left="30" Canvas.Top="20" Width="20" Height="20" Fill="#FFF3D6"/>
  <Path Data="M0,46 C14,36 26,40 38,44 S56,38 62,34 V62 H0 Z" Fill="#7A3B52"/>
  <Path Data="M0,54 C18,46 36,52 62,46 V62 H0 Z" Fill="#4A2340"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#BFD9F2"/>
        <GradientStop Color="#EAF3FB" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Path Data="M-6,62 L20,18 L46,62 Z" Fill="#5B6F8C"/>
  <Path Data="M20,18 L28,31 L22,29 L17,33 L13,30 Z" Fill="#FFFFFF"/>
  <Path Data="M22,62 L44,28 L70,62 Z" Fill="#3F5270"/>
  <Path Data="M44,28 L50,37 L44,36 L39,39 L38,37 Z" Fill="#FFFFFF"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#8FD0F5"/>
        <GradientStop Color="#D9F1FF" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Rectangle Canvas.Left="0" Canvas.Top="34" Width="62" Height="28" RadiusX="0" RadiusY="0" Fill="#2E86C1"/>
  <Rectangle Canvas.Left="0" Canvas.Top="34" Width="62" Height="2" RadiusX="0" RadiusY="0" Fill="#BFE6FA"/>
  <Path Data="M30,33 L30,14 L44,31 Z" Fill="#FFFFFF"/>
  <Path Data="M26,36 H46 L42,42 H30 Z" Fill="#C0392B"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0" Fill="#CFE8C6"/>
  <Ellipse Canvas.Left="35" Canvas.Top="21" Width="18" Height="18" Fill="#F48FB1"/>
  <Ellipse Canvas.Left="28.5" Canvas.Top="32.258" Width="18" Height="18" Fill="#F48FB1"/>
  <Ellipse Canvas.Left="15.5" Canvas.Top="32.258" Width="18" Height="18" Fill="#F48FB1"/>
  <Ellipse Canvas.Left="9" Canvas.Top="21" Width="18" Height="18" Fill="#F48FB1"/>
  <Ellipse Canvas.Left="15.5" Canvas.Top="9.742" Width="18" Height="18" Fill="#F48FB1"/>
  <Ellipse Canvas.Left="28.5" Canvas.Top="9.742" Width="18" Height="18" Fill="#F48FB1"/>
  <Ellipse Canvas.Left="23" Canvas.Top="22" Width="16" Height="16" Fill="#FFD54F"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0" Fill="#DDE3EA"/>
  <Rectangle Canvas.Left="0" Canvas.Top="42" Width="62" Height="20" RadiusX="0" RadiusY="0" Fill="#8E99A8"/>
  <Path Data="M8,42 Q10,30 20,30 H36 Q42,30 47,36 L55,38 Q58,39 58,44 V47 H6 V44 Z" Fill="#D8342F"/>
  <Path Data="M20,37 L23,32 H33 V37 Z M35,32 Q39,32 43,37 H35 Z" Fill="#CFE8F7"/>
  <Ellipse Canvas.Left="11.6" Canvas.Top="41.6" Width="10.8" Height="10.8" Fill="#23262B"/>
  <Ellipse Canvas.Left="41.6" Canvas.Top="41.6" Width="10.8" Height="10.8" Fill="#23262B"/>
  <Ellipse Canvas.Left="14.8" Canvas.Top="44.8" Width="4.4" Height="4.4" Fill="#C8CDD4"/>
  <Ellipse Canvas.Left="44.8" Canvas.Top="44.8" Width="4.4" Height="4.4" Fill="#C8CDD4"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#A8E0D1"/>
        <GradientStop Color="#E5F7EF" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Path Data="M0,40 C16,30 34,34 62,26 V62 H0 Z" Fill="#5DAE7B"/>
  <Path Data="M0,50 C20,42 40,48 62,40 V62 H0 Z" Fill="#2F7D57"/>
  <Rectangle Canvas.Left="43" Canvas.Top="20" Width="3" Height="16" RadiusX="0" RadiusY="0" Fill="#6B4A2F"/>
  <Ellipse Canvas.Left="36.5" Canvas.Top="9" Width="16" Height="16" Fill="#2F7D57"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0" Fill="#F4E6D4"/>
  <Ellipse Canvas.Left="10" Canvas.Top="12" Width="42" Height="42" Fill="#FFFFFF"/>
  <Ellipse Canvas.Left="15" Canvas.Top="17" Width="32" Height="32" Fill="#E8553D"/>
  <Ellipse Canvas.Left="22" Canvas.Top="25" Width="8" Height="8" Fill="#FBE7A1"/>
  <Ellipse Canvas.Left="31.5" Canvas.Top="31.5" Width="9" Height="9" Fill="#6DA34D"/>
  <Ellipse Canvas.Left="31" Canvas.Top="23" Width="6" Height="6" Fill="#6DA34D"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#FFE1A8"/>
        <GradientStop Color="#FFC27A" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Ellipse Canvas.Left="20.5" Canvas.Top="14.5" Width="21" Height="21" Fill="#8D5B3E"/>
  <Path Data="M10,62 C10,44 20,39 31,39 S52,44 52,62 Z" Fill="#2F6FB3"/>
  <Path Data="M20,24 C20,12 42,12 42,24 C38,18 26,18 20,24 Z" Fill="#3B2A22"/>
</Canvas></Canvas>
            <Canvas Width="66" Height="66"><Canvas Width="62" Height="62" ClipToBounds="True">
  <Rectangle Canvas.Left="0" Canvas.Top="0" Width="62" Height="62" RadiusX="0" RadiusY="0">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#10204A"/>
        <GradientStop Color="#2C3F7C" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Rectangle Canvas.Left="6" Canvas.Top="26" Width="12" Height="36" RadiusX="0" RadiusY="0" Fill="#0A1433"/>
  <Rectangle Canvas.Left="20" Canvas.Top="16" Width="14" Height="46" RadiusX="0" RadiusY="0" Fill="#0D1A40"/>
  <Rectangle Canvas.Left="37" Canvas.Top="30" Width="10" Height="32" RadiusX="0" RadiusY="0" Fill="#0A1433"/>
  <Rectangle Canvas.Left="49" Canvas.Top="22" Width="13" Height="40" RadiusX="0" RadiusY="0" Fill="#0D1A40"/>
  <Rectangle Canvas.Left="9" Canvas.Top="31" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="13" Canvas.Top="38" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="9" Canvas.Top="45" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="23" Canvas.Top="21" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="28" Canvas.Top="28" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="23" Canvas.Top="35" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="28" Canvas.Top="42" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="40" Canvas.Top="35" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="52" Canvas.Top="27" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="56" Canvas.Top="34" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Rectangle Canvas.Left="52" Canvas.Top="41" Width="2.6" Height="3.2" RadiusX="0" RadiusY="0" Fill="#FFD76B"/>
  <Ellipse Canvas.Left="43.5" Canvas.Top="6.5" Width="9" Height="9" Fill="#F6F0D8"/>
</Canvas></Canvas>
          </WrapPanel>
          <WrapPanel x:Name="phReal" Canvas.Left="4" Canvas.Top="68" Width="200" Visibility="Collapsed"/>
        </Canvas>
        <Canvas x:Name="scPhoto" Visibility="Collapsed">
          <Rectangle Canvas.Left="0" Canvas.Top="0" Width="202" Height="438" RadiusX="0" RadiusY="0" Fill="#000000"/>
          <Viewbox Canvas.Left="70" Canvas.Top="186" Width="62" Height="62" Opacity=".28">
            <Viewbox.Style>
              <Style TargetType="Viewbox">
                <Setter Property="Visibility" Value="Collapsed"/>
                <Style.Triggers>
                  <DataTrigger Binding="{Binding Source, ElementName=prev}" Value="{x:Null}">
                    <Setter Property="Visibility" Value="Visible"/>
                  </DataTrigger>
                </Style.Triggers>
              </Style>
            </Viewbox.Style>
            <Canvas Width="24" Height="24">
              <Path Fill="White"
                  Data="F0 M6.0,4.6 H18.0 A3.2,3.2 0 0 1 21.2,7.8 V16.2 A3.2,3.2 0 0 1 18.0,19.4 H6.0 A3.2,3.2 0 0 1
                    2.8,16.2 V7.8 A3.2,3.2 0 0 1 6.0,4.6 Z"/>
              <Path Fill="Black" Data="M6.25,9.4 a1.75,1.75 0 1,0 3.5,0 a1.75,1.75 0 1,0 -3.5,0 Z"/>
              <Path Fill="Black"
                  Data="M5.1,16.1 L8.9,12.5 Q9.5,12 10.1,12.5 L12,14.3 L15.1,10.9 Q15.8,10.2 16.5,10.9 L18.9,13.6
                    V15.9 Q18.9,17 17.8,17 H6 Q5.1,17 5.1,16.1 Z"/>
            </Canvas>
          </Viewbox>
          <Image x:Name="prevOld" Width="202" Height="438" Stretch="Uniform"
              RenderOptions.BitmapScalingMode="HighQuality"/>
          <Image x:Name="prev" Width="202" Height="438" Stretch="Uniform"
              RenderOptions.BitmapScalingMode="HighQuality"/>
        </Canvas>
        <Canvas x:Name="scDone" Visibility="Collapsed">
          <Rectangle Canvas.Left="0" Canvas.Top="0" Width="202" Height="438" RadiusX="0" RadiusY="0">
  <Rectangle.Fill>
    <LinearGradientBrush EndPoint="0,1">
      <GradientStop Color="#0E3A4C"/>
      <GradientStop Color="#1F6E78" Offset=".42"/>
      <GradientStop Color="#8CC3A8" Offset=".66"/>
      <GradientStop Color="#FAD19B" Offset=".8"/>
    </LinearGradientBrush>
  </Rectangle.Fill>
</Rectangle>
<Ellipse Canvas.Left="90" Canvas.Top="254" Width="92" Height="92" Fill="#33FFF0CC"/>
<Ellipse Canvas.Left="109" Canvas.Top="273" Width="54" Height="54" Fill="#FFF1CF"/>
<Path
    Data="M-24,330 C0,318 14,312 28,308 C46,296 54,296 70,306 C92,318 104,286 128,300 C152,314 170,300 202,284
      C212,279 222,276 230,274 V470 H-24 Z" Fill="#4C9A92"/>
<Path
    Data="M-24,374 C-8,362 10,348 26,340 C48,328 68,330 92,346 C122,366 160,344 202,326 C212,322 222,320 230,318
      V470 H-24 Z" Fill="#23666B"/>
<Path
    Data="M-24,412 C-6,402 14,390 40,380 C70,370 96,378 120,388 C150,400 178,392 202,380 C212,376 222,372 230,370
      V470 H-24 Z" Fill="#0D3B46"/>
          <Grid x:Name="dBox" Canvas.Left="55" Canvas.Top="128" Width="92" Height="92" RenderTransformOrigin=".5,.5">
            <Grid.RenderTransform><ScaleTransform/></Grid.RenderTransform>
            <Ellipse x:Name="dDot" Fill="@Ok@"/>
            <Viewbox Width="48" Height="48">
              <Canvas Width="24" Height="24">
                <Path x:Name="dPath" Data="M4.8,12.8 L9.8,17.6 L19.4,6.8" Stroke="White" StrokeThickness="2.6"
                    StrokeDashArray="9 9" StrokeDashCap="Round" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
                    StrokeLineJoin="Round"/>
              </Canvas>
            </Viewbox>
          </Grid>
        </Canvas>
        <Canvas Panel.ZIndex="9">
          <Path Data="M0,0 H92 L-40,300 H0 Z" Fill="#0DFFFFFF"/>
          <Ellipse Canvas.Left="95.4" Canvas.Top="9.4" Width="11.2" Height="11.2" Fill="#050506"/>
          <Ellipse Canvas.Left="98.4" Canvas.Top="12.4" Width="5.2" Height="5.2" Fill="#16263F"/>
        </Canvas>
      </Canvas>
    </Canvas>
    <Canvas x:Name="partyL"/>
  </Canvas>
</Viewbox>
      <Grid x:Name="pages" Grid.Column="1" Margin="22,0,48,0">
        <Grid.RenderTransform><TranslateTransform/></Grid.RenderTransform>
        <Grid Margin="0,0,0,0">
          <!-- Главная страница -->
<ScrollViewer x:Name="pgHome" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
  <StackPanel VerticalAlignment="Center" MaxWidth="640" Margin="0,18,8,24">
    <TextBlock x:Name="hTitle" Style="{StaticResource H1}" Text="[[Подключите телефон||Telefonni ulang]]"/>
    <TextBlock x:Name="hSub" Style="{StaticResource Mu}" FontSize="15.5" LineHeight="22" Margin="0,8,0,0"
        Text="[[Любой Android: Samsung, Xiaomi, Honor. Вставьте кабель и разблокируйте экран.||Istalgan Android: Samsung, Xiaomi, Honor. Kabelni ulang va ekran qulfini oching.]]"/>
    <StackPanel x:Name="hStore" Margin="0,16,0,0" Visibility="Collapsed">
      <ProgressBar x:Name="hBar" Maximum="100" Height="12"/>
      <TextBlock x:Name="hFree" Style="{StaticResource Mu}" FontSize="13" Margin="0,8,0,0"/>
    </StackPanel>
    <ComboBox x:Name="cmbPhone" Margin="0,16,0,0" HorizontalAlignment="Left" MinWidth="240" Visibility="Collapsed"/>

    <Button x:Name="cSave" Style="{StaticResource Row}" MinHeight="108" Margin="0,22,0,0"
        AutomationProperties.Name="[[Телефон → Компьютер||Telefon → Kompyuter]]">
      <Button.Tag><CornerRadius>18</CornerRadius></Button.Tag>
      <Border Style="{StaticResource Surf}" Padding="18,16">
        <Grid>
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="Auto"/>
            <ColumnDefinition Width="16"/>
            <ColumnDefinition/>
            <ColumnDefinition Width="Auto"/>
          </Grid.ColumnDefinitions>
          <Border Width="56" Height="56" CornerRadius="16" Background="@Fill@" VerticalAlignment="Center">
            <Viewbox Width="34" Height="34"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#318FFF"/>
        <GradientStop Color="#0A7AFF" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Stroke="White" StrokeThickness="2.3" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M12,3.6 V13.8 M7.5,9.6 L12,14.1 L16.5,9.6"/>
    <Path Stroke="White" StrokeThickness="2.3" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M4.4,15.4 V17.4 Q4.4,19.9 6.9,19.9 H17.1 Q19.6,19.9 19.6,17.4 V15.4"/>
  </Canvas>
</Canvas></Viewbox>
          </Border>
          <StackPanel Grid.Column="2" VerticalAlignment="Center">
            <TextBlock Text="[[Телефон → Компьютер||Telefon → Kompyuter]]" FontSize="18" FontWeight="SemiBold"
                TextTrimming="CharacterEllipsis"/>
            <TextBlock Text="[[Сохранить фото и видео с телефона на компьютер||Telefondagi rasm va videolarni kompyuterga saqlash]]"
                Style="{StaticResource Mu}" FontSize="13.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
          </StackPanel>
          <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0">
            <Viewbox Width="13" Height="13" VerticalAlignment="Center" Margin="8,0,0,0" Style="{StaticResource Nudge}">
  <Canvas Width="24" Height="24">
    <Path Data="M9.4,5.8 L15.6,12 L9.4,18.2" Stroke="@Chev@" StrokeThickness="2.6" StrokeStartLineCap="Round"
        StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
  </Canvas>
</Viewbox>
          </ContentControl>
        </Grid>
      </Border>
    </Button>

    <Button x:Name="cSend" Style="{StaticResource Row}" MinHeight="108" Margin="0,12,0,0"
        AutomationProperties.Name="[[Компьютер → Телефон||Kompyuter → Telefon]]">
      <Button.Tag><CornerRadius>18</CornerRadius></Button.Tag>
      <Border Style="{StaticResource Surf}" Padding="18,16">
        <Grid>
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="Auto"/>
            <ColumnDefinition Width="16"/>
            <ColumnDefinition/>
            <ColumnDefinition Width="Auto"/>
          </Grid.ColumnDefinitions>
          <Border Width="56" Height="56" CornerRadius="16" Background="@Fill@" VerticalAlignment="Center">
            <Viewbox Width="34" Height="34"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#54D074"/>
        <GradientStop Color="#34C759" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Stroke="White" StrokeThickness="2.3" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M12,14.2 V4 M7.5,8.3 L12,3.8 L16.5,8.3"/>
    <Path Stroke="White" StrokeThickness="2.3" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M4.4,15.4 V17.4 Q4.4,19.9 6.9,19.9 H17.1 Q19.6,19.9 19.6,17.4 V15.4"/>
  </Canvas>
</Canvas></Viewbox>
          </Border>
          <StackPanel Grid.Column="2" VerticalAlignment="Center">
            <TextBlock Text="[[Компьютер → Телефон||Kompyuter → Telefon]]" FontSize="18" FontWeight="SemiBold"
                TextTrimming="CharacterEllipsis"/>
            <TextBlock Text="[[Записать фото и видео с компьютера в Галерею телефона||Kompyuterdagi rasm va videolarni telefon Galereyasiga yozish]]"
                Style="{StaticResource Mu}" FontSize="13.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
          </StackPanel>
          <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0">
            <Viewbox Width="13" Height="13" VerticalAlignment="Center" Margin="8,0,0,0" Style="{StaticResource Nudge}">
  <Canvas Width="24" Height="24">
    <Path Data="M9.4,5.8 L15.6,12 L9.4,18.2" Stroke="@Chev@" StrokeThickness="2.6" StrokeStartLineCap="Round"
        StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
  </Canvas>
</Viewbox>
          </ContentControl>
        </Grid>
      </Border>
    </Button>

    <Border Style="{StaticResource Surf}" Margin="0,16,0,0" Padding="18,14">
      <DockPanel>
        <Button x:Name="bFolder" DockPanel.Dock="Right" Style="{StaticResource Soft}" Height="40" MinWidth="128"
            Margin="12,0,0,0" Content="[[Изменить||O‘zgartirish]]"
            AutomationProperties.Name="[[Изменить папку||Papkani o‘zgartirish]]"/>
        <StackPanel VerticalAlignment="Center">
          <TextBlock Text="[[Папка сохранения||Saqlash papkasi]]" FontSize="13" FontWeight="SemiBold"
              Foreground="@Muted@"/>
          <TextBlock x:Name="cSaveS" Text="D:\" FontSize="14.5" Margin="0,3,0,0" TextWrapping="NoWrap"
              TextTrimming="CharacterEllipsis" ToolTip="D:\"/>
        </StackPanel>
      </DockPanel>
    </Border>

    <Border Style="{StaticResource Surf}" Margin="0,16,0,0">
      <StackPanel>
        <Button x:Name="bOpen" Style="{StaticResource Row}" MinHeight="56"
            AutomationProperties.Name="[[Сохранённые фото||Saqlangan rasmlar]]">
          <Button.Tag><CornerRadius>18,18,0,0</CornerRadius></Button.Tag>
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#53B7EA"/>
        <GradientStop Color="#32A9E6" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Fill="White"
        Data="F0 M2.8,7.4 Q2.8,4.9 5.3,4.9 H8.7 Q9.7,4.9 10.4,5.6 L11.6,6.8 H18.7 Q21.2,6.8 21.2,9.3 V16.6
          Q21.2,19.1 18.7,19.1 H5.3 Q2.8,19.1 2.8,16.6 Z"/>
    <Path Stroke="#32A9E6" StrokeThickness="1.2" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M4.6,10 H19.4"/>
  </Canvas>
</Canvas></Viewbox>
            <TextBlock Grid.Column="2" Text="[[Сохранённые фото||Saqlangan rasmlar]]" FontSize="15.5"
                VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
            <TextBlock x:Name="rS" Grid.Column="3" Style="{StaticResource Mu}" FontSize="14" VerticalAlignment="Center"
                TextWrapping="NoWrap" TextTrimming="CharacterEllipsis" MaxWidth="220" Margin="12,0,0,0"/>
            <ContentControl Focusable="False" Grid.Column="4" VerticalAlignment="Center">
              <Viewbox Width="13" Height="13" VerticalAlignment="Center" Margin="8,0,0,0" Style="{StaticResource Nudge}">
  <Canvas Width="24" Height="24">
    <Path Data="M9.4,5.8 L15.6,12 L9.4,18.2" Stroke="@Chev@" StrokeThickness="2.6" StrokeStartLineCap="Round"
        StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
  </Canvas>
</Viewbox>
            </ContentControl>
          </Grid>
        </Button>
        <Border x:Name="sep3u" Height="1" Background="@Line@" Margin="60,0,0,0"/>
        <Button x:Name="b3u" Style="{StaticResource Row}" MinHeight="56"
            AutomationProperties.Name="[[Открыть 3uTools||3uTools’ni ochish]]">
          <Button.Tag><CornerRadius>0,0,18,18</CornerRadius></Button.Tag>
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Grid Width="30" Height="30" VerticalAlignment="Center">
              <ContentControl x:Name="i3uF" Focusable="False">
                <Viewbox Width="30" Height="30"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#7876EA"/>
        <GradientStop Color="#5E5CE6" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Stroke="White" StrokeThickness="2.1" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M8,20 V5 M4,9 L8,4.8 L12,9"/>
    <Path Stroke="White" StrokeThickness="2.1" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M16,4 V19 M12,15 L16,19.2 L20,15"/>
  </Canvas>
</Canvas></Viewbox>
              </ContentControl>
              <Image x:Name="i3u" RenderOptions.BitmapScalingMode="HighQuality"/>
            </Grid>
            <TextBlock Grid.Column="2" Text="[[Открыть 3uTools||3uTools’ni ochish]]" FontSize="15.5"
                VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center">
              <Viewbox Width="13" Height="13" VerticalAlignment="Center" Margin="8,0,0,0" Style="{StaticResource Nudge}">
  <Canvas Width="24" Height="24">
    <Path Data="M9.4,5.8 L15.6,12 L9.4,18.2" Stroke="@Chev@" StrokeThickness="2.6" StrokeStartLineCap="Round"
        StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
  </Canvas>
</Viewbox>
            </ContentControl>
          </Grid>
        </Button>
      </StackPanel>
    </Border>
  </StackPanel>
</ScrollViewer>
          <!-- Страница «Записать на телефон» -->
<StackPanel x:Name="pgSend" VerticalAlignment="Center" MaxWidth="640" Visibility="Collapsed"
    Background="Transparent" AllowDrop="True">
  <TextBlock x:Name="srcT" Style="{StaticResource H1}"
      Text="[[Что записать на телефон?||Telefonga nimani yozamiz?]]"/>
  <TextBlock x:Name="srcS" Style="{StaticResource Mu}" FontSize="15" LineHeight="21" Margin="0,6,0,0"
      Text="[[Можно просто перетащить папку или файлы в это окно.||Papka yoki fayllarni shu oynaga tortib tashlasa ham bo‘ladi.]]"/>
  <Border x:Name="drop" CornerRadius="18" BorderThickness="2" BorderBrush="Transparent" Margin="-2,24,-2,0">
    <Border Style="{StaticResource Surf}">
      <StackPanel>
        <Button x:Name="bDir" Style="{StaticResource Row}" MinHeight="54"
            AutomationProperties.Name="[[Выбрать папку||Papka tanlash]]">
          <Button.Tag><CornerRadius>12,12,0,0</CornerRadius></Button.Tag>
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#53B7EA"/>
        <GradientStop Color="#32A9E6" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Fill="White"
        Data="F0 M2.8,7.4 Q2.8,4.9 5.3,4.9 H8.7 Q9.7,4.9 10.4,5.6 L11.6,6.8 H18.7 Q21.2,6.8 21.2,9.3 V16.6
          Q21.2,19.1 18.7,19.1 H5.3 Q2.8,19.1 2.8,16.6 Z"/>
    <Path Stroke="#32A9E6" StrokeThickness="1.2" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M4.6,10 H19.4"/>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="[[Выбрать папку||Papka tanlash]]" FontSize="15.5" TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0"/>
            <ContentControl Focusable="False" Grid.Column="4" VerticalAlignment="Center">
              <Viewbox Width="13" Height="13" VerticalAlignment="Center" Margin="8,0,0,0" Style="{StaticResource Nudge}">
  <Canvas Width="24" Height="24">
    <Path Data="M9.4,5.8 L15.6,12 L9.4,18.2" Stroke="@Chev@" StrokeThickness="2.6" StrokeStartLineCap="Round"
        StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
  </Canvas>
</Viewbox>
            </ContentControl>
          </Grid>
        </Button>
        <Border Height="1" Background="@Line@" Margin="60,0,0,0"/>
        <Button x:Name="bFiles" Style="{StaticResource Row}" MinHeight="54"
            AutomationProperties.Name="[[Выбрать отдельные файлы||Alohida fayllarni tanlash]]">
          <Button.Tag><CornerRadius>0,0,12,12</CornerRadius></Button.Tag>
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#FFA629"/>
        <GradientStop Color="#FF9500" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Fill="White"
        Data="F0 M6.0,4.6 H18.0 A3.2,3.2 0 0 1 21.2,7.8 V16.2 A3.2,3.2 0 0 1 18.0,19.4 H6.0 A3.2,3.2 0 0 1 2.8,16.2
          V7.8 A3.2,3.2 0 0 1 6.0,4.6 Z"/>
    <Path Fill="#FF9500" Data="M6.25,9.4 a1.75,1.75 0 1,0 3.5,0 a1.75,1.75 0 1,0 -3.5,0 Z"/>
    <Path Fill="#FF9500"
        Data="M5.1,16.1 L8.9,12.5 Q9.5,12 10.1,12.5 L12,14.3 L15.1,10.9 Q15.8,10.2 16.5,10.9 L18.9,13.6 V15.9
          Q18.9,17 17.8,17 H6 Q5.1,17 5.1,16.1 Z"/>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="[[Выбрать отдельные файлы||Alohida fayllarni tanlash]]" FontSize="15.5"
                    TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0"/>
            <ContentControl Focusable="False" Grid.Column="4" VerticalAlignment="Center">
              <Viewbox Width="13" Height="13" VerticalAlignment="Center" Margin="8,0,0,0" Style="{StaticResource Nudge}">
  <Canvas Width="24" Height="24">
    <Path Data="M9.4,5.8 L15.6,12 L9.4,18.2" Stroke="@Chev@" StrokeThickness="2.6" StrokeStartLineCap="Round"
        StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
  </Canvas>
</Viewbox>
            </ContentControl>
          </Grid>
        </Button>
      </StackPanel>
    </Border>
  </Border>
  <Border Style="{StaticResource Surf}" Margin="0,18,0,0" Padding="16,10" MinHeight="58">
    <DockPanel>
      <TextBox x:Name="tAlbum" DockPanel.Dock="Right" Width="250" MaxLength="40" VerticalAlignment="Center"
          AutomationProperties.Name="[[Название альбома||Albom nomi]]"/>
      <TextBlock VerticalAlignment="Center" FontSize="15.5" Text="[[Название альбома||Albom nomi]]"/>
    </DockPanel>
  </Border>
  <TextBlock Style="{StaticResource Mu}" FontSize="12.5" LineHeight="17"
      Text="[[Под этим названием фото появятся в Галерее телефона, старые выше, новые ниже.||Rasmlar telefon Galereyasida shu nom bilan chiqadi: eskilari tepada, yangilari pastda.]]"
      Margin="16,7,16,0"/>
  <Button x:Name="bSend" Style="{StaticResource Primary}" Margin="0,24,0,0" IsEnabled="False"
      Content="[[Записать на телефон||Telefonga yozish]]"/>
</StackPanel>
          <!-- Страница результата -->
<ScrollViewer x:Name="pgDone" VerticalScrollBarVisibility="Auto" Visibility="Collapsed">
  <StackPanel VerticalAlignment="Center" MaxWidth="640" Margin="0,18,8,24">
    <Border Style="{StaticResource Surf}" Padding="22,22,22,18">
      <StackPanel>
        <Border x:Name="dIco" Width="72" Height="72" CornerRadius="36" Background="@Ok@" HorizontalAlignment="Left">
          <TextBlock x:Name="dIcoT" Text="✓" FontSize="34" FontWeight="Bold" Foreground="White"
              HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <TextBlock x:Name="dT" Style="{StaticResource H1}" Margin="0,16,0,0"/>
        <TextBlock x:Name="dS" Style="{StaticResource Mu}" FontSize="15" LineHeight="22" Margin="0,6,0,18"/>
        <Grid>
          <Grid.ColumnDefinitions>
            <ColumnDefinition/>
            <ColumnDefinition Width="10"/>
            <ColumnDefinition/>
            <ColumnDefinition Width="10"/>
            <ColumnDefinition/>
          </Grid.ColumnDefinitions>
          <Border Background="@Fill@" CornerRadius="14" Padding="12,10">
            <StackPanel>
              <TextBlock x:Name="n1" FontSize="26" FontWeight="Bold" FontFamily="{StaticResource Disp}"/>
              <TextBlock x:Name="l1" Style="{StaticResource Mu}" FontSize="12.5" TextWrapping="Wrap" Margin="0,2,0,0"/>
            </StackPanel>
          </Border>
          <Border Grid.Column="2" Background="@Fill@" CornerRadius="14" Padding="12,10">
            <StackPanel>
              <TextBlock x:Name="n2" FontSize="26" FontWeight="Bold" FontFamily="{StaticResource Disp}"/>
              <TextBlock x:Name="l2" Style="{StaticResource Mu}" FontSize="12.5" TextWrapping="Wrap" Margin="0,2,0,0"/>
            </StackPanel>
          </Border>
          <Border Grid.Column="4" Background="@Fill@" CornerRadius="14" Padding="12,10">
            <StackPanel>
              <TextBlock x:Name="n3" FontSize="26" FontWeight="Bold" FontFamily="{StaticResource Disp}"/>
              <TextBlock x:Name="l3" Style="{StaticResource Mu}" FontSize="12.5" TextWrapping="Wrap" Margin="0,2,0,0"/>
            </StackPanel>
          </Border>
        </Grid>
      </StackPanel>
    </Border>
    <Border x:Name="dErrBox" Style="{StaticResource Surf}" Padding="16,14" Margin="0,14,0,0" Visibility="Collapsed">
      <StackPanel>
        <TextBlock Text="[[Не удалось скопировать||Nusxalanmadi]]" FontSize="14" FontWeight="SemiBold"
            Foreground="@Red@" Margin="0,0,0,8"/>
        <ScrollViewer MaxHeight="150" VerticalScrollBarVisibility="Auto">
          <TextBlock x:Name="dErr" Foreground="@Text@" FontSize="13" LineHeight="19" TextWrapping="Wrap"/>
        </ScrollViewer>
      </StackPanel>
    </Border>
    <TextBlock x:Name="dTip" Style="{StaticResource Mu}" FontSize="12.5" LineHeight="17" Margin="4,10,4,0"/>
    <WrapPanel Margin="0,18,0,0">
      <Button x:Name="dOpen" Style="{StaticResource Primary}" Padding="26,0"
          Content="[[Открыть папку||Papkani ochish]]" Margin="0,0,10,10"/>
      <Button x:Name="dRetry" Style="{StaticResource Soft}" Height="52"
          Content="[[Повторить неудавшиеся||Qayta urinish]]" Margin="0,0,10,10" Visibility="Collapsed"/>
      <Button x:Name="d3u" Style="{StaticResource Soft}" Height="52" Content="[[Открыть 3uTools||3uTools’ni ochish]]"
          Margin="0,0,10,10"/>
      <Button x:Name="dHome" Style="{StaticResource Soft}" Height="52" Content="[[Готово||Tayyor]]" Margin="0,0,0,10"/>
    </WrapPanel>
  </StackPanel>
</ScrollViewer>
        </Grid>
        <!-- Страница копирования: ожидание телефона, прогресс, список файлов -->
<Grid x:Name="pgRun" Visibility="Collapsed">
  <StackPanel x:Name="paWait" VerticalAlignment="Center" MaxWidth="640">
    <TextBlock x:Name="wT" Style="{StaticResource H1}"/>
    <TextBlock x:Name="wS" Style="{StaticResource Mu}" FontSize="15" LineHeight="21" Margin="0,6,0,0" MinHeight="21"/>
    <StackPanel x:Name="wSteps" Margin="0,24,0,0">
      <Border Style="{StaticResource Surf}">
        <StackPanel>
          <Border MinHeight="52" Padding="16,9">
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="14"/>
                <ColumnDefinition/>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <Grid x:Name="stA" Width="30" Height="30" VerticalAlignment="Center" RenderTransformOrigin=".5,.5">
                <Viewbox Width="30" Height="30"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#7876EA"/>
        <GradientStop Color="#5E5CE6" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Stroke="White" StrokeThickness="2.1" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M9,3.6 V8 M15,3.6 V8"/>
    <Path Fill="White"
        Data="F0 M5.8,8.1 H18.2 Q18.9,8.1 18.9,8.8 V10.6 Q18.9,16.2 13.2,16.6 V17 H10.8 V16.6 Q5.1,16.2 5.1,10.6
          V8.8 Q5.1,8.1 5.8,8.1 Z"/>
    <Path Stroke="White" StrokeThickness="2.1" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M12,16.8 V20.6"/>
  </Canvas>
</Canvas></Viewbox>
              </Grid>
              <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
                <StackPanel VerticalAlignment="Center">
                  <TextBlock Text="[[Вставьте USB-кабель||USB kabelni ulang]]" FontSize="15.5"
                      TextTrimming="CharacterEllipsis"/>
                </StackPanel>
              </ContentControl>
              <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0"/>
            </Grid>
          </Border>
          <Border Height="1" Background="@Line@" Margin="60,0,0,0"/>
          <Border MinHeight="52" Padding="16,9">
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="14"/>
                <ColumnDefinition/>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <Grid x:Name="stB" Width="30" Height="30" VerticalAlignment="Center" RenderTransformOrigin=".5,.5">
                <Viewbox Width="30" Height="30"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#FFA629"/>
        <GradientStop Color="#FF9500" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Fill="White"
        Data="F0 M7.8,10.4 H16.2 A2.8,2.8 0 0 1 19,13.2 V17.8 A2.8,2.8 0 0 1 16.2,20.6 H7.8 A2.8,2.8 0 0 1 5,17.8
          V13.2 A2.8,2.8 0 0 1 7.8,10.4 Z"/>
    <Path Stroke="White" StrokeThickness="2.1" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M8,10.6 V7.4 A4,4 0 0 1 15.7,5.9"/>
    <Path Fill="#FF9500" Data="M10.45,14.4 a1.55,1.55 0 1,0 3.1,0 a1.55,1.55 0 1,0 -3.1,0 Z"/>
    <Path Fill="#FF9500"
        Data="M12.0,14.6 H12.000000000000002 A0.7,0.7 0 0 1 12.700000000000001,15.299999999999999 V17.1 A0.7,0.7 0 0
          1 12.000000000000002,17.8 H12.0 A0.7,0.7 0 0 1 11.3,17.1 V15.299999999999999 A0.7,0.7 0 0 1 12.0,14.6 Z"/>
  </Canvas>
</Canvas></Viewbox>
              </Grid>
              <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
                <StackPanel VerticalAlignment="Center">
                  <TextBlock Text="[[Разблокируйте экран телефона||Telefon ekranining qulfini oching]]"
                      FontSize="15.5" TextTrimming="CharacterEllipsis"/>
                </StackPanel>
              </ContentControl>
              <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0"/>
            </Grid>
          </Border>
          <Border Height="1" Background="@Line@" Margin="60,0,0,0"/>
          <Border MinHeight="52" Padding="16,9">
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="14"/>
                <ColumnDefinition/>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <Grid x:Name="stC" Width="30" Height="30" VerticalAlignment="Center" RenderTransformOrigin=".5,.5">
                <Viewbox Width="30" Height="30"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#54D074"/>
        <GradientStop Color="#34C759" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Stroke="White" StrokeThickness="2.6" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M5,12.7 L9.8,17.4 L19.2,7"/>
  </Canvas>
</Canvas></Viewbox>
              </Grid>
              <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
                <StackPanel VerticalAlignment="Center">
                  <TextBlock
                      Text="[[Нажмите «Разрешить» или «Передача файлов»||«Ruxsat berish» yoki «Fayl uzatish» ni bosing]]"
                      FontSize="15.5" TextTrimming="CharacterEllipsis"/>
                </StackPanel>
              </ContentControl>
              <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0"/>
            </Grid>
          </Border>
        </StackPanel>
      </Border>
    </StackPanel>
    <ProgressBar x:Name="wBar" Height="12" IsIndeterminate="True" Margin="0,24,0,0" Visibility="Collapsed"/>
    <Button x:Name="bCancel" Style="{StaticResource Soft}" HorizontalAlignment="Left" Margin="0,24,0,0"
        Content="[[Отмена||Bekor qilish]]"/>
  </StackPanel>
  <Grid x:Name="paCopy" Visibility="Collapsed" MaxWidth="700">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition/></Grid.RowDefinitions>
    <Border Style="{StaticResource Surf}" Margin="0,12,0,16" Padding="18,16">
      <StackPanel>
        <DockPanel>
          <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center" Margin="12,0,0,0">
            <Button x:Name="bPause" Style="{StaticResource Soft}" MinWidth="116"/>
            <Button x:Name="bStop" Style="{StaticResource SoftRed}" Margin="10,0,0,0"
                Content="[[Остановить||To‘xtatish]]"/>
          </StackPanel>
          <Grid Width="92" Height="92" Margin="0,0,16,0">
            <Ellipse Stroke="@Fill@" StrokeThickness="10"/>
            <Ellipse x:Name="progRing" Stroke="@Btn@" StrokeThickness="10" StrokeStartLineCap="Round"
                StrokeEndLineCap="Round" StrokeDashArray="0 100" RenderTransformOrigin=".5,.5">
              <Ellipse.RenderTransform>
                <RotateTransform Angle="-90"/>
              </Ellipse.RenderTransform>
            </Ellipse>
            <TextBlock x:Name="pPct" Text="0%" FontFamily="{StaticResource Disp}" FontSize="20" FontWeight="Bold"
                HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Grid>
          <StackPanel VerticalAlignment="Center">
            <TextBlock x:Name="pTitle" FontSize="16" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
            <TextBlock x:Name="pFile" FontSize="15" Margin="0,4,0,0" TextTrimming="CharacterEllipsis"/>
            <TextBlock x:Name="pCount" Style="{StaticResource Mu}" FontSize="13.5" Margin="0,4,0,0"/>
          </StackPanel>
        </DockPanel>
        <ProgressBar x:Name="prog" Maximum="1000" Height="14" Margin="0,14,0,10"/>
        <DockPanel>
          <TextBlock x:Name="pLeft" DockPanel.Dock="Right" FontSize="14"/>
          <TextBlock x:Name="pSpeed" Style="{StaticResource Mu}" FontSize="14" TextWrapping="NoWrap"
              TextTrimming="CharacterEllipsis"/>
        </DockPanel>
      </StackPanel>
    </Border>
    <Border Grid.Row="1" Style="{StaticResource Surf}" Padding="0,6" Margin="0,0,0,20">
      <ListBox x:Name="lv" Foreground="@Text@" Background="Transparent" BorderThickness="0"
          ScrollViewer.HorizontalScrollBarVisibility="Disabled" VirtualizingPanel.ScrollUnit="Pixel"
          Focusable="False">
        <ListBox.ItemContainerStyle>
          <Style TargetType="ListBoxItem">
            <Setter Property="Focusable" Value="False"/>
            <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
            <Setter Property="Template">
              <Setter.Value>
                <ControlTemplate TargetType="ListBoxItem">
                  <Border Background="Transparent" Padding="16,0,16,0"><ContentPresenter/></Border>
                </ControlTemplate>
              </Setter.Value>
            </Setter>
          </Style>
        </ListBox.ItemContainerStyle>
        <ListBox.ItemTemplate>
          <DataTemplate>
            <Grid x:Name="row" Height="50">
              <Grid.RenderTransform><TranslateTransform/></Grid.RenderTransform>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="32"/>
                <ColumnDefinition/>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="96"/>
              </Grid.ColumnDefinitions>
              <Border Grid.Column="1" Grid.ColumnSpan="3" VerticalAlignment="Bottom" Height="1" Background="@Line@"
                  Margin="0,0,-16,0"/>
              <Grid x:Name="ico" Width="20" Height="20" HorizontalAlignment="Left" RenderTransformOrigin=".5,.5">
                <Grid.RenderTransform><ScaleTransform/></Grid.RenderTransform>
                <Ellipse x:Name="d" Fill="@Btn@"/>
                <Viewbox Width="12" Height="12">
                  <Canvas Width="24" Height="24">
                    <Path x:Name="i" Data="M12,5 V19 M6.5,13.5 L12,19 L17.5,13.5" Stroke="White"
                        StrokeThickness="3.4" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
                        StrokeLineJoin="Round"/>
                  </Canvas>
                </Viewbox>
              </Grid>
              <StackPanel Grid.Column="1" VerticalAlignment="Center">
                <TextBlock Text="{Binding Name}" FontSize="14.5" TextTrimming="CharacterEllipsis"/>
                <TextBlock Text="{Binding Rel}" Foreground="@Muted@" FontSize="12" TextTrimming="CharacterEllipsis"/>
              </StackPanel>
              <TextBlock Grid.Column="2" Text="{Binding Size}" Foreground="@Muted@" FontSize="13"
                  VerticalAlignment="Center" Margin="12,0,0,0"/>
              <TextBlock x:Name="s" Grid.Column="3" Text="{Binding Status}" Foreground="@Muted@" FontSize="13"
                  VerticalAlignment="Center" HorizontalAlignment="Right"/>
            </Grid>
            <DataTemplate.Triggers>
              <DataTrigger Binding="{Binding Fresh}" Value="in">
                <DataTrigger.EnterActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="row" Storyboard.TargetProperty="Opacity" From="0"
                          To="1" Duration="0:0:0.22">
                        <DoubleAnimation.EasingFunction>
                          <CubicEase EasingMode="EaseOut"/>
                        </DoubleAnimation.EasingFunction>
                      </DoubleAnimation>
                      <DoubleAnimation Storyboard.TargetName="row"
                          Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.Y)" From="14"
                          To="0" Duration="0:0:0.28">
                        <DoubleAnimation.EasingFunction>
                          <CubicEase EasingMode="EaseOut"/>
                        </DoubleAnimation.EasingFunction>
                      </DoubleAnimation>
                    </Storyboard>
                  </BeginStoryboard>
                </DataTrigger.EnterActions>
              </DataTrigger>
              <DataTrigger Binding="{Binding Fresh}" Value="pop">
                <DataTrigger.EnterActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="ico"
                          Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" From=".45"
                          To="1" Duration="0:0:0.32">
                        <DoubleAnimation.EasingFunction>
                          <BackEase EasingMode="EaseOut" Amplitude=".9"/>
                        </DoubleAnimation.EasingFunction>
                      </DoubleAnimation>
                      <DoubleAnimation Storyboard.TargetName="ico"
                          Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" From=".45"
                          To="1" Duration="0:0:0.32">
                        <DoubleAnimation.EasingFunction>
                          <BackEase EasingMode="EaseOut" Amplitude=".9"/>
                        </DoubleAnimation.EasingFunction>
                      </DoubleAnimation>
                    </Storyboard>
                  </BeginStoryboard>
                </DataTrigger.EnterActions>
              </DataTrigger>
              <DataTrigger Binding="{Binding State}" Value="ok">
                <Setter TargetName="i" Property="Data" Value="M4.8,12.8 L9.8,17.6 L19.4,6.8"/>
                <Setter TargetName="d" Property="Fill" Value="@Ok@"/>
              </DataTrigger>
              <DataTrigger Binding="{Binding State}" Value="skip">
                <Setter TargetName="i" Property="Data" Value="M4.8,12.8 L9.8,17.6 L19.4,6.8"/>
                <Setter TargetName="d" Property="Fill" Value="@Skip@"/>
              </DataTrigger>
              <DataTrigger Binding="{Binding State}" Value="err">
                <Setter TargetName="i" Property="Data" Value="M6.4,6.4 L17.6,17.6 M17.6,6.4 L6.4,17.6"/>
                <Setter TargetName="d" Property="Fill" Value="@Bad@"/>
                <Setter TargetName="s" Property="Foreground" Value="@Red@"/>
              </DataTrigger>
            </DataTemplate.Triggers>
          </DataTemplate>
        </ListBox.ItemTemplate>
      </ListBox>
    </Border>
  </Grid>
</Grid>
      </Grid>
      <!-- Страница настроек -->
<ScrollViewer x:Name="pgSet" Grid.ColumnSpan="2" Visibility="Collapsed" VerticalScrollBarVisibility="Auto"
    Focusable="False">
  <ScrollViewer.RenderTransform><TranslateTransform/></ScrollViewer.RenderTransform>
  <StackPanel Width="640" Margin="0,6,0,36">
    <TextBlock Style="{StaticResource H1}" Text="[[Настройки||Sozlamalar]]" Margin="0,0,0,18"/>
    <TextBlock Text="[[Язык и оформление||Til va ko‘rinish]]" FontSize="13" FontWeight="SemiBold" Foreground="@Muted@"
        Margin="6,0,0,8"/>
    <Border Style="{StaticResource Surf}">
      <StackPanel>
        <Border MinHeight="52" Padding="16,9">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#318FFF"/>
        <GradientStop Color="#0A7AFF" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Stroke="White" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M3.3000000000000007,12 a8.7,8.7 0 1,0 17.4,0 a8.7,8.7 0 1,0 -17.4,0 Z"/>
    <Path Stroke="White" StrokeThickness="1.5" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round"
        Data="M12,3.3 C8.9,6 7.9,9 7.9,12 S8.9,18 12,20.7 M12,3.3 C15.1,6 16.1,9 16.1,12 S15.1,18 12,20.7"/>
    <Path Stroke="White" StrokeThickness="1.5" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M3.7,9.3 H20.3 M3.7,14.7 H20.3"/>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="[[Язык||Til]]" FontSize="15.5" TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0">
              <Border Background="@Seg@" CornerRadius="9" Padding="2">
                <Grid>
                  <Grid>
                    <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition/></Grid.ColumnDefinitions>
                    <Border x:Name="thLang" CornerRadius="7" Background="@SegSel@">
                      <Border.RenderTransform><TranslateTransform/></Border.RenderTransform>
                    </Border>
                  </Grid>
                  <UniformGrid Rows="1">
                    <Button x:Name="sUz" Style="{StaticResource Seg}" Content="O‘zbekcha"/>
                    <Button x:Name="sRu" Style="{StaticResource Seg}" Content="Русский"/>
                  </UniformGrid>
                </Grid>
              </Border>
            </ContentControl>
          </Grid>
        </Border>
        <Border Height="1" Background="@Line@" Margin="60,0,0,0"/>
        <Border MinHeight="52" Padding="16,9">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#6D6D72"/>
        <GradientStop Color="#515157" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Stroke="White" StrokeThickness="1.9" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M3.5999999999999996,12 a8.4,8.4 0 1,0 16.8,0 a8.4,8.4 0 1,0 -16.8,0 Z"/>
    <Path Fill="White" Data="F0 M12,3.6 A8.4,8.4 0 0 1 12,20.4 Z"/>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="[[Оформление||Ko‘rinish]]" FontSize="15.5" TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0">
              <Border Background="@Seg@" CornerRadius="9" Padding="2">
                <Grid>
                  <Grid>
                    <Grid.ColumnDefinitions>
                      <ColumnDefinition/>
                      <ColumnDefinition/>
                      <ColumnDefinition/>
                    </Grid.ColumnDefinitions>
                    <Border x:Name="thTheme" CornerRadius="7" Background="@SegSel@">
                      <Border.RenderTransform><TranslateTransform/></Border.RenderTransform>
                    </Border>
                  </Grid>
                  <UniformGrid Rows="1">
                    <Button x:Name="tL" Style="{StaticResource Seg}" Content="[[Светлое||Yorug‘]]"/>
                    <Button x:Name="tD" Style="{StaticResource Seg}" Content="[[Тёмное||Qorong‘i]]"/>
                    <Button x:Name="tA" Style="{StaticResource Seg}" Content="Windows"/>
                  </UniformGrid>
                </Grid>
              </Border>
            </ContentControl>
          </Grid>
        </Border>
      </StackPanel>
    </Border>
    <TextBlock Text="[[Сохранение на компьютер||Kompyuterga saqlash]]" FontSize="13" FontWeight="SemiBold"
        Foreground="@Muted@" Margin="6,26,0,8"/>
    <Border Style="{StaticResource Surf}">
      <StackPanel>
        <Button x:Name="bDst" Style="{StaticResource Row}" MinHeight="52"
            AutomationProperties.Name="[[Папка для сохранения||Saqlash papkasi]]">
          <Button.Tag><CornerRadius>12,12,0,0</CornerRadius></Button.Tag>
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#53B7EA"/>
        <GradientStop Color="#32A9E6" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Fill="White"
        Data="F0 M2.8,7.4 Q2.8,4.9 5.3,4.9 H8.7 Q9.7,4.9 10.4,5.6 L11.6,6.8 H18.7 Q21.2,6.8 21.2,9.3 V16.6
          Q21.2,19.1 18.7,19.1 H5.3 Q2.8,19.1 2.8,16.6 Z"/>
    <Path Stroke="#32A9E6" StrokeThickness="1.2" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M4.6,10 H19.4"/>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="[[Папка||Papka]]" FontSize="15.5" TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0">
              <TextBlock x:Name="dstT" Style="{StaticResource Mu}" FontSize="15" TextWrapping="NoWrap"
                  TextTrimming="CharacterEllipsis" MaxWidth="360"/>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="4" VerticalAlignment="Center">
              <Viewbox Width="13" Height="13" VerticalAlignment="Center" Margin="8,0,0,0" Style="{StaticResource Nudge}">
  <Canvas Width="24" Height="24">
    <Path Data="M9.4,5.8 L15.6,12 L9.4,18.2" Stroke="@Chev@" StrokeThickness="2.6" StrokeStartLineCap="Round"
        StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
  </Canvas>
</Viewbox>
            </ContentControl>
          </Grid>
        </Button>
        <Border Height="1" Background="@Line@" Margin="60,0,0,0"/>
        <Border MinHeight="52" Padding="16,9">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#FFA629"/>
        <GradientStop Color="#FF9500" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Fill="White"
        Data="F0 M6.0,4.6 H18.0 A3.2,3.2 0 0 1 21.2,7.8 V16.2 A3.2,3.2 0 0 1 18.0,19.4 H6.0 A3.2,3.2 0 0 1 2.8,16.2
          V7.8 A3.2,3.2 0 0 1 6.0,4.6 Z"/>
    <Path Fill="#FF9500" Data="M6.25,9.4 a1.75,1.75 0 1,0 3.5,0 a1.75,1.75 0 1,0 -3.5,0 Z"/>
    <Path Fill="#FF9500"
        Data="M5.1,16.1 L8.9,12.5 Q9.5,12 10.1,12.5 L12,14.3 L15.1,10.9 Q15.8,10.2 16.5,10.9 L18.9,13.6 V15.9
          Q18.9,17 17.8,17 H6 Q5.1,17 5.1,16.1 Z"/>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="[[Фото||Rasmlar]]" FontSize="15.5" TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0">
              <CheckBox x:Name="kPhoto" Style="{StaticResource Switch}"
                  AutomationProperties.Name="[[Фото||Rasmlar]]"/>
            </ContentControl>
          </Grid>
        </Border>
        <Border Height="1" Background="@Line@" Margin="60,0,0,0"/>
        <Border MinHeight="52" Padding="16,9">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#54D074"/>
        <GradientStop Color="#34C759" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Fill="White"
        Data="F0 M5.6,6.6 H12.399999999999999 A3.2,3.2 0 0 1 15.6,9.8 V14.2 A3.2,3.2 0 0 1 12.399999999999999,17.4
          H5.6 A3.2,3.2 0 0 1 2.4,14.2 V9.8 A3.2,3.2 0 0 1 5.6,6.6 Z"/>
    <Path Fill="White" Data="F0 M17.2,10.5 L20.4,8.3 Q21.6,7.6 21.6,8.9 V15.1 Q21.6,16.4 20.4,15.7 L17.2,13.5 Z"/>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="[[Видео||Videolar]]" FontSize="15.5" TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0">
              <CheckBox x:Name="kVideo" Style="{StaticResource Switch}"
                  AutomationProperties.Name="[[Видео||Videolar]]"/>
            </ContentControl>
          </Grid>
        </Border>
        <Border Height="1" Background="@Line@" Margin="60,0,0,0"/>
        <Border MinHeight="52" Padding="16,9">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#A0A0A4"/>
        <GradientStop Color="#8E8E93" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Fill="White" Data="F0 M8,8 a4,4 0 1,0 8,0 a4,4 0 1,0 -8,0 Z"/>
    <Path Fill="White"
        Data="F0 M4.2,18.8 C4.2,15.3 7.7,13.6 12,13.6 S19.8,15.3 19.8,18.8 Q19.8,20.2 18.4,20.2 H5.6 Q4.2,20.2
          4.2,18.8 Z"/>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="[[Контакты и SMS||Kontaktlar va SMS]]" FontSize="15.5"
                    TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0">
              <CheckBox x:Name="kExtra" Style="{StaticResource Switch}"
                  AutomationProperties.Name="[[Контакты и SMS||Kontaktlar va SMS]]"/>
            </ContentControl>
          </Grid>
        </Border>
        <Border Height="1" Background="@Line@" Margin="60,0,0,0"/>
        <Border MinHeight="52" Padding="16,9">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#FF5A51"/>
        <GradientStop Color="#FF3B30" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Fill="White"
        Data="F0 M7.0,4.8 H17.000000000000004 A3.4,3.4 0 0 1 20.400000000000002,8.2 V16.8 A3.4,3.4 0 0 1
          17.000000000000004,20.2 H7.0 A3.4,3.4 0 0 1 3.6,16.8 V8.2 A3.4,3.4 0 0 1 7.0,4.8 Z"/>
    <Path Stroke="White" StrokeThickness="1.9" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M8,3.2 V6 M16,3.2 V6"/>
    <Path Stroke="#FF3B30" StrokeThickness="1.3" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M5.4,9.6 H18.6"/>
    <Path Fill="#FF3B30"
        Data="M7.3,11.7 H8.700000000000001 A0.6,0.6 0 0 1 9.3,12.299999999999999 V13.299999999999999 A0.6,0.6 0 0 1
          8.700000000000001,13.899999999999999 H7.3 A0.6,0.6 0 0 1 6.7,13.299999999999999 V12.299999999999999
          A0.6,0.6 0 0 1 7.3,11.7 ZM11.299999999999999,11.7 H12.7 A0.6,0.6 0 0 1
          13.299999999999999,12.299999999999999 V13.299999999999999 A0.6,0.6 0 0 1 12.7,13.899999999999999
          H11.299999999999999 A0.6,0.6 0 0 1 10.7,13.299999999999999 V12.299999999999999 A0.6,0.6 0 0 1
          11.299999999999999,11.7 ZM15.299999999999999,11.7 H16.7 A0.6,0.6 0 0 1 17.3,12.299999999999999
          V13.299999999999999 A0.6,0.6 0 0 1 16.7,13.899999999999999 H15.299999999999999 A0.6,0.6 0 0 1
          14.7,13.299999999999999 V12.299999999999999 A0.6,0.6 0 0 1 15.299999999999999,11.7 ZM7.3,15.3
          H8.700000000000001 A0.6,0.6 0 0 1 9.3,15.9 V16.9 A0.6,0.6 0 0 1 8.700000000000001,17.5 H7.3 A0.6,0.6 0 0 1
          6.7,16.9 V15.9 A0.6,0.6 0 0 1 7.3,15.3 ZM11.299999999999999,15.3 H12.7 A0.6,0.6 0 0 1
          13.299999999999999,15.9 V16.9 A0.6,0.6 0 0 1 12.7,17.5 H11.299999999999999 A0.6,0.6 0 0 1 10.7,16.9 V15.9
          A0.6,0.6 0 0 1 11.299999999999999,15.3 Z"/>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="[[Дописывать дату в копии||Nusxaga sana yozish]]" FontSize="15.5"
                    TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0">
              <CheckBox x:Name="kDate" Style="{StaticResource Switch}"
                  AutomationProperties.Name="[[Дописывать дату||Sana yozish]]"/>
            </ContentControl>
          </Grid>
        </Border>
      </StackPanel>
    </Border>
    <TextBlock Style="{StaticResource Mu}" FontSize="12.5" LineHeight="17"
        Text="[[У фото из WhatsApp и скриншотов часто нет даты съёмки. С ней они встанут на iPhone по порядку. Оригиналы на телефоне не меняются.||WhatsApp rasmlari va skrinshotlarda ko‘pincha sana bo‘lmaydi. Sana yozilsa, iPhone’da tartib bilan turadi. Telefondagi asl nusxa o‘zgarmaydi.]]"
        Margin="16,7,16,0"/>
    <TextBlock Text="[[При работе||Ish paytida]]" FontSize="13" FontWeight="SemiBold" Foreground="@Muted@"
        Margin="6,22,0,8"/>
    <Border Style="{StaticResource Surf}">
      <StackPanel>
        <Border MinHeight="52" Padding="16,9">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#7876EA"/>
        <GradientStop Color="#5E5CE6" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Stroke="White" StrokeThickness="2.1" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M9,3.6 V8 M15,3.6 V8"/>
    <Path Fill="White"
        Data="F0 M5.8,8.1 H18.2 Q18.9,8.1 18.9,8.8 V10.6 Q18.9,16.2 13.2,16.6 V17 H10.8 V16.6 Q5.1,16.2 5.1,10.6
          V8.8 Q5.1,8.1 5.8,8.1 Z"/>
    <Path Stroke="White" StrokeThickness="2.1" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M12,16.8 V20.6"/>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock
                    Text="[[Спрашивать, что делать, при подключении||Telefon ulanganda nima qilishni so‘rash]]"
                    FontSize="15.5" TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0">
              <CheckBox x:Name="kAsk" Style="{StaticResource Switch}"
                  AutomationProperties.Name="[[Спрашивать при подключении||Ulanganda so‘rash]]"/>
            </ContentControl>
          </Grid>
        </Border>
        <Border Height="1" Background="@Line@" Margin="60,0,0,0"/>
        <Border MinHeight="52" Padding="16,9">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#45C0D6"/>
        <GradientStop Color="#22B4CE" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Stroke="White" StrokeThickness="2.1" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M13.8,4.3 H19.7 V10.2 M19.4,4.6 L11.6,12.4"/>
    <Path Stroke="White" StrokeThickness="2.1" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round"
        Data="M10.2,5.6 H7 Q4.4,5.6 4.4,8.2 V17 Q4.4,19.6 7,19.6 H15.8 Q18.4,19.6 18.4,17 V13.8"/>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="[[Открывать папку после сохранения||Saqlangach papkani ochish]]" FontSize="15.5"
                    TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0">
              <CheckBox x:Name="kOpen" Style="{StaticResource Switch}"
                  AutomationProperties.Name="[[Открывать папку||Papkani ochish]]"/>
            </ContentControl>
          </Grid>
        </Border>
        <Border Height="1" Background="@Line@" Margin="60,0,0,0"/>
        <Border MinHeight="52" Padding="16,9">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#FF4F70"/>
        <GradientStop Color="#FF2D55" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Fill="White"
        Data="F0 M3.2,10.2 Q3.2,9 4.4,9 H7 L10.7,5.7 Q12.3,4.4 12.3,6.4 V17.6 Q12.3,19.6 10.7,18.3 L7,15 H4.4
          Q3.2,15 3.2,13.8 Z"/>
    <Path Stroke="White" StrokeThickness="1.9" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M15.2,9.1 Q16.9,12 15.2,14.9 M17.9,6.6 Q21.4,12 17.9,17.4"/>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="[[Звук по окончании||Tugaganda ovoz]]" FontSize="15.5"
                    TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0">
              <CheckBox x:Name="kSound" Style="{StaticResource Switch}" AutomationProperties.Name="[[Звук||Ovoz]]"/>
            </ContentControl>
          </Grid>
        </Border>
      </StackPanel>
    </Border>
    <TextBlock Text="[[Справка||Ma’lumot]]" FontSize="13" FontWeight="SemiBold" Foreground="@Muted@"
        Margin="6,22,0,8"/>
    <Border Style="{StaticResource Surf}">
      <StackPanel>
        <Button x:Name="bLog" Style="{StaticResource Row}" MinHeight="52">
          <Button.Tag><CornerRadius>12,12,0,0</CornerRadius></Button.Tag>
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30" VerticalAlignment="Center"><Canvas Width="30" Height="30">
  <Path
      Data="M10.548,0 L19.452,0 C22.489,0 24.008,0 25.643,0.517 C27.428,1.167 28.833,2.572 29.483,4.357 C30,5.992
        30,7.511 30,10.548 L30,19.452 C30,22.489 30,24.008 29.483,25.643 C28.833,27.428 27.428,28.833 25.643,29.483
        C24.008,30 22.489,30 19.452,30 L10.548,30 C7.511,30 5.992,30 4.357,29.483 C2.572,28.833 1.167,27.428
        0.517,25.643 C0,24.008 0,22.489 0,19.452 L0,10.548 C0,7.511 0,5.992 0.517,4.357 C1.167,2.572 2.572,1.167
        4.357,0.517 C5.992,0 7.511,0 10.548,0 Z">
    <Path.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#A0A0A4"/>
        <GradientStop Color="#8E8E93" Offset="1"/>
      </LinearGradientBrush>
    </Path.Fill>
  </Path>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX=".8667" ScaleY=".8667"/>
        <TranslateTransform X="4.6" Y="4.6"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Path Fill="White"
        Data="F0 M5.4,5.4 Q5.4,2.9 7.9,2.9 H13.2 L18.6,8.3 V18.6 Q18.6,21.1 16.1,21.1 H7.9 Q5.4,21.1 5.4,18.6 Z"/>
    <Path Stroke="#8E8E93" StrokeThickness="1.4" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M8.6,11.6 H15.4 M8.6,14.6 H15.4 M8.6,17.6 H12.6"/>
    <Path Stroke="#8E8E93" StrokeThickness="1.1" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
        StrokeLineJoin="Round" Data="M13.1,3.4 V6.9 Q13.1,8.5 14.7,8.5 H18.2"/>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="[[Журнал ошибок||Xatolar jurnali]]" FontSize="15.5"
                    TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0"/>
            <ContentControl Focusable="False" Grid.Column="4" VerticalAlignment="Center">
              <Viewbox Width="13" Height="13" VerticalAlignment="Center" Margin="8,0,0,0" Style="{StaticResource Nudge}">
  <Canvas Width="24" Height="24">
    <Path Data="M9.4,5.8 L15.6,12 L9.4,18.2" Stroke="@Chev@" StrokeThickness="2.6" StrokeStartLineCap="Round"
        StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
  </Canvas>
</Viewbox>
            </ContentControl>
          </Grid>
        </Button>
        <Border Height="1" Background="@Line@" Margin="60,0,0,0"/>
        <Border MinHeight="52" Padding="16,9">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Viewbox Width="30" Height="30"><Canvas Width="1024" Height="1024"
    Clip="M350.064,0 L673.936,0 C774.735,0 825.135,0 879.388,17.155 C938.623,38.715 985.285,85.377 1006.845,144.612
      C1024,198.865 1024,249.265 1024,350.064 L1024,673.936 C1024,774.735 1024,825.135 1006.845,879.388
      C985.285,938.623 938.623,985.285 879.388,1006.845 C825.135,1024 774.735,1024 673.936,1024 L350.064,1024
      C249.265,1024 198.865,1024 144.612,1006.845 C85.377,985.285 38.715,938.623 17.155,879.388 C0,825.135 0,774.735
      0,673.936 L0,350.064 C0,249.265 0,198.865 17.155,144.612 C38.715,85.377 85.377,38.715 144.612,17.155
      C198.865,0 249.265,0 350.064,0 Z">
  <Rectangle Width="1024" Height="1024">
    <Rectangle.Fill>
      <LinearGradientBrush EndPoint="0,1">
        <GradientStop Color="#57B4FF" Offset="0"/>
        <GradientStop Color="#0A5BE6" Offset="1"/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Canvas>
    <Canvas.RenderTransform>
      <TransformGroup>
        <ScaleTransform ScaleX="0.925" ScaleY="0.925"/>
        <TranslateTransform X="38.4" Y="20"/>
      </TransformGroup>
    </Canvas.RenderTransform>
    <Rectangle Canvas.Left="306" Canvas.Top="96" Width="412" Height="548" RadiusX="98" RadiusY="98" Fill="White"/>
    <Canvas>
      <Canvas.Clip><RectangleGeometry Rect="336,126,352,488" RadiusX="70" RadiusY="70"/></Canvas.Clip>
      <Rectangle Canvas.Left="336" Canvas.Top="126" Width="352" Height="488" RadiusX="0" RadiusY="0">
        <Rectangle.Fill>
          <LinearGradientBrush EndPoint="0,1">
            <GradientStop Color="#0E3A4C" Offset="0"/>
            <GradientStop Color="#1F6E78" Offset="0.5"/>
            <GradientStop Color="#8CC3A8" Offset="0.85"/>
            <GradientStop Color="#FAD19B" Offset="1"/>
          </LinearGradientBrush>
        </Rectangle.Fill>
      </Rectangle>
      <Path Data="M336,440 C406,388 466,452 546,424 C616,400 646,430 688,404 V614 H336 Z" Fill="#3C8C89"/>
      <Path Data="M336,520 C446,468 546,520 688,470 V614 H336 Z" Fill="#14525C"/>
    </Canvas>
    <Rectangle Canvas.Left="458" Canvas.Top="150" Width="108" Height="28" RadiusX="14" RadiusY="14" Fill="#FFFFFF"/>
    <Path Data="M386,470 H638 V722 H726 L512,930 L298,722 H386 Z" Fill="White" Stroke="White" StrokeThickness="68"
        StrokeLineJoin="Round"/>
    <Canvas Clip="M386,470 H638 V722 H726 L512,930 L298,722 H386 Z">
      <Rectangle Canvas.Left="200" Canvas.Top="440" Width="624" Height="520" RadiusX="0" RadiusY="0">
        <Rectangle.Fill>
          <LinearGradientBrush MappingMode="Absolute" StartPoint="0,30" EndPoint="0,360">
            <GradientStop Color="#FF7350" Offset="0"/>
            <GradientStop Color="#FFA64D" Offset="0.5"/>
            <GradientStop Color="#FFD98A" Offset="1"/>
          </LinearGradientBrush>
        </Rectangle.Fill>
      </Rectangle>
      <Canvas><Ellipse Canvas.Left="514" Canvas.Top="528" Width="92" Height="92" Fill="#FFF7E0"/></Canvas>
      <Path Data="M282,800 L386,700 L452,640 L526,712 L578,668 L638,730 L742,800 V960 H282 Z">
        <Path.Fill>
          <LinearGradientBrush MappingMode="Absolute" StartPoint="0,640" EndPoint="0,930">
            <GradientStop Color="#C8405F" Offset="0"/>
            <GradientStop Color="#8A2A62" Offset="1"/>
          </LinearGradientBrush>
        </Path.Fill>
      </Path>
      <Path Data="M282,812 C392,752 482,836 582,786 C642,758 692,790 742,770 V960 H282 Z" Fill="#5E1B50"/>
    </Canvas>
  </Canvas>
</Canvas></Viewbox>
            <ContentControl Focusable="False" Grid.Column="2" VerticalAlignment="Center">
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="[[Версия||Versiya]]" FontSize="15.5" TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </ContentControl>
            <ContentControl Focusable="False" Grid.Column="3" VerticalAlignment="Center" Margin="12,0,0,0">
              <TextBlock x:Name="ver" Style="{StaticResource Mu}" FontSize="15" Text="5.3"/>
            </ContentControl>
          </Grid>
        </Border>
      </StackPanel>
    </Border>
  </StackPanel>
</ScrollViewer>
    </Grid>
    <Grid x:Name="ovl" Focusable="True" FocusVisualStyle="{x:Null}" KeyboardNavigation.TabNavigation="Cycle"
        Grid.RowSpan="2" Background="@Scrim@" Visibility="Collapsed"
        shell:WindowChrome.IsHitTestVisibleInChrome="True">
      <Border x:Name="ovlCard" Background="@Card@" CornerRadius="20" Width="360" VerticalAlignment="Center"
          HorizontalAlignment="Center" RenderTransformOrigin=".5,.5">
        <Border.RenderTransform><ScaleTransform/></Border.RenderTransform>
        <StackPanel>
          <TextBlock x:Name="oT" FontSize="17" FontWeight="SemiBold" TextAlignment="Center" TextWrapping="Wrap"
              Margin="22,22,22,0"/>
          <ScrollViewer MaxHeight="260" VerticalScrollBarVisibility="Auto" Margin="22,5,22,20">
            <TextBlock x:Name="oS" FontSize="13.5" LineHeight="19" TextAlignment="Center" TextWrapping="Wrap"
                Foreground="@Muted@"/>
          </ScrollViewer>
          <StackPanel x:Name="oB"/>
        </StackPanel>
      </Border>
    </Grid>
  </Grid>
</Window>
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
