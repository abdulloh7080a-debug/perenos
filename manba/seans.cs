using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;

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
