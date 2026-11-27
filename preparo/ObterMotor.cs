using System;
using System.IO;
using System.Net;
using System.IO.Compression;

// ZipArchive seeks to the directory at the end of the official archive, then
// reads only the compressed Windows runtime. A non-range mirror is cached on disk.
sealed class ReleaseStream : Stream {
    const int BlockSize = 2 * 1024 * 1024;
    Uri source;
    long length, position, blockStart = -1;
    byte[] block = new byte[BlockSize];
    int valid;
    FileStream full;
    public ReleaseStream(Uri release) {
        source = release;
        using (HttpWebResponse response = Request(0, 0)) {
            source = response.ResponseUri;
            if (response.StatusCode == HttpStatusCode.OK) {
                Console.WriteLine("O servidor enviou o pacote completo. Aguarde o download.");
                full = new FileStream(Path.GetTempFileName(), FileMode.Open, FileAccess.ReadWrite,
                    FileShare.None, 65536, FileOptions.DeleteOnClose);
                try { using (Stream body = response.GetResponseStream()) body.CopyTo(full); }
                catch { full.Dispose(); throw; }
                length = full.Length;
            } else {
                string range = response.Headers["Content-Range"];
                if (range == null || !range.StartsWith("bytes 0-0/")) throw new IOException("Resposta de intervalo invalida.");
                length = long.Parse(range.Substring(range.LastIndexOf('/') + 1));
            }
        }
    }
    HttpWebResponse Request(long first, long last) {
        HttpWebRequest r = (HttpWebRequest)WebRequest.Create(source);
        r.UserAgent = "Farol-de-Cinzas/0.2"; r.Timeout = 90000; r.ReadWriteTimeout = 120000;
        r.AddRange(first,last);
        return (HttpWebResponse)r.GetResponse();
    }
    void ReadBlock() {
        long start = position / BlockSize * BlockSize;
        int count = (int)Math.Min(BlockSize,length-start);
        using (HttpWebResponse r = Request(start,start+count-1)) {
            string expected = "bytes " + start + "-" + (start+count-1) + "/" + length;
            if (r.StatusCode != HttpStatusCode.PartialContent || r.Headers["Content-Range"] != expected)
                throw new IOException("Servidor nao confirmou o intervalo solicitado.");
            using (Stream input = r.GetResponseStream()) {
                for (int read = 0; read < count;) {
                    int n = input.Read(block, read, count-read);
                    if (n == 0) throw new EndOfStreamException();
                    read += n;
                }
            }
        }
        blockStart = start; valid = count;
    }
    public override int Read(byte[] dest, int offset, int count) {
        if(position >= length || count == 0) return 0;
        if(full != null) { full.Position=position; int n=full.Read(dest,offset,count); position+=n; return n; }
        if(position < blockStart || position >= blockStart+valid) ReadBlock();
        int index=(int)(position-blockStart);
        int size=Math.Min(count,valid-index);
        Buffer.BlockCopy(block,index,dest,offset,size); position+=size; return size;
    }
    public override long Seek(long offset, SeekOrigin origin) {
        long p=origin==SeekOrigin.Begin ? offset : origin==SeekOrigin.End ? length+offset : position+offset;
        if(p<0) throw new IOException("Posicao negativa."); return position=p;
    }
    public override long Length { get { return length; } }
    public override long Position { get {return position;} set {Seek(value,SeekOrigin.Begin);} }
    public override bool CanSeek {get{return true;}} public override bool CanRead {get{return true;}}
    public override bool CanWrite {get{return false;}} public override void Flush(){}
    public override void Write(byte[] b,int o,int n){throw new NotSupportedException();}
    public override void SetLength(long l){throw new NotSupportedException();}
    protected override void Dispose(bool disposing){if(disposing&&full!=null)full.Dispose();base.Dispose(disposing);}
}
class ObterMotor {
    const string Asset="https://github.com/godotengine/godot-builds/releases/download/4.4.1-stable/Godot_v4.4.1-stable_export_templates.tpz";
    static int Main(string[] args) {
        try {
            ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072;
            using(Stream source=new ReleaseStream(new Uri(Asset)))
            using(ZipArchive zip=new ZipArchive(source,ZipArchiveMode.Read)) {
                ZipArchiveEntry win=zip.GetEntry("templates/windows_release_x86_64.exe");
                if(win==null || win.Length<1024) throw new IOException("Modelo Windows ausente.");
                using(Stream input=win.Open())
                using(FileStream output=new FileStream(args[0],FileMode.CreateNew,FileAccess.Write)) {
                    input.CopyTo(output);
                    if(output.Length!=win.Length) throw new IOException("Download incompleto.");
                }
            }
            return 0;
        } catch(Exception e) {Console.Error.WriteLine(e.Message);return 1;}
    }
}
