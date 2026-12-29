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
