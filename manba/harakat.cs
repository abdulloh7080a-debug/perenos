using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;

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
