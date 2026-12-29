using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;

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
