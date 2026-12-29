using System;
using System.Collections.Generic;
using System.IO;
using System.Threading;

// Имитация телефона для проверки без настоящего Android (sinov.bat).
// Вместо USB берётся папка sinov\telefon: пока она есть, телефон «подключён». Переименуйте её во время копирования, и программа увидит обрыв кабеля.
public class XItem { public string Id; public string Name; public long Size; public DateTime Date; public bool IsFolder; }

public class XDev {
    const int KUSOK = 4096, KUTISH = 45;   // байт за один шаг и пауза между шагами, мс: чтобы копирование было видно
    static readonly string Root = Environment.GetEnvironmentVariable("XOTIRA_SINOV"); static readonly int T0 = Environment.TickCount;
    static volatile int turn; static volatile bool hold;
    static bool On { get { return Environment.TickCount - T0 > 4000 && Directory.Exists(Root); } }
    static void Check() { if (!On) throw new IOException("Кабель вынули"); }

    public static string LastError = "";
    public static int Turn { get { return turn; } }
    public static bool Hold { get { return hold; } set { hold = value; } }
    public static string[] Found { get { return On ? new string[] { "sinov" } : new string[0]; } }
    public static string NameOf(string id) { return "Galaxy S10e"; }
    public static void Watch() {
        Thread t = new Thread(delegate() { while (true) { turn++; Thread.Sleep(300); } });
        t.IsBackground = true; t.Start();
    }

    public string Id = "", Name = "Galaxy S10e", Model = "SM-G970F", Maker = "samsung", Serial = "SINOV";
    XItem[] list; FileStream f; string path; DateTime date;
    public void Open(string id) { Check(); Thread.Sleep(350); Id = id; }
    public void Close() { EndIO(); }
    public XItem[] Storages() { Check(); return new XItem[] { new XItem { Id = Root, Name = "Phone", IsFolder = true } }; }
    public double Capacity(string storage) { return 128e9; }
    public double Free(string storage) { return 31e9; }

    public void BeginEnum(string parent) {
        Check(); Thread.Sleep(60); List<XItem> r = new List<XItem>();
        foreach (FileSystemInfo x in new DirectoryInfo(parent).GetFileSystemInfos()) {
            FileInfo q = x as FileInfo;
            r.Add(new XItem { Id = x.FullName, Name = x.Name, IsFolder = q == null, Size = q == null ? 0 : q.Length, Date = x.LastWriteTime });
        }
        list = r.ToArray();
    }
    public XItem[] NextBatch(int n) { Check(); XItem[] r = list; list = null; return r == null || r.Length == 0 ? null : r; }
    public string MakeFolder(string parent, string name) { Check(); return Directory.CreateDirectory(Path.Combine(parent, name)).FullName; }
    public void Remove(string id) { Check(); File.Delete(id); }

    public void OpenRead(string id) { Check(); f = File.OpenRead(id); }
    public int Read(Stream dst) { return Step(f, dst); }
    public void OpenWrite(string parent, string name, long size, DateTime dt) { Check(); path = Path.Combine(parent, name); date = dt; f = new FileStream(path, FileMode.CreateNew); }
    public int Write(Stream src) { return Step(src, f); }
    public void Commit() { EndIO(); File.SetLastWriteTime(path, date); }
    public void EndIO() { if (f != null) f.Dispose(); f = null; }
    int Step(Stream from, Stream to) { Check(); Thread.Sleep(KUTISH); byte[] b = new byte[KUSOK]; int n = from.Read(b, 0, b.Length); if (n > 0) to.Write(b, 0, n); return n; }
}
