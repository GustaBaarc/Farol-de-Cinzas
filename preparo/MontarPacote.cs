using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using System.Security.Cryptography;

// PCK v2, Godot 4.4.1. Read the project files once and hash the same bytes written.
public static class PacoteFarol {
    sealed class Entrada { public byte[] Nome, Dados, Hash; public long Posicao; }
    static void Alinhar(BinaryWriter w, int n) {
        while (w.BaseStream.Position % n != 0) w.Write((byte)0);
    }
    public static void Criar(string pasta) {
        string raiz = Path.GetFullPath(pasta);
        string fonte = Path.Combine(raiz, "Fonte");
        List<string> nomes = new List<string>();
        foreach (string path in Directory.GetFiles(fonte)) {
            string ext = Path.GetExtension(path);
            if (ext == ".gd" || ext == ".tscn" || ext == ".json" || ext == ".godot") nomes.Add(Path.GetFileName(path));
        }
        foreach (string arquivo in Directory.GetFiles(Path.Combine(fonte, "arte"))) {
            string ext = Path.GetExtension(arquivo).ToLowerInvariant();
            if(ext==".jpg" || ext==".png") nomes.Add("arte/"+Path.GetFileName(arquivo));
        }
        nomes.Add(".godot/global_script_class_cache.cfg");
        nomes.Sort(StringComparer.Ordinal);
        List<Entrada> entradas = new List<Entrada>();
        long posicao = 0;
        using(MD5 md5=MD5.Create()) {
            foreach (string n in nomes) {
                Entrada e = new Entrada();
                e.Dados = n == ".godot/global_script_class_cache.cfg" ? Encoding.UTF8.GetBytes("list=Array[Dictionary]([])\n") : File.ReadAllBytes(Path.Combine(fonte,n));
                e.Nome = Encoding.UTF8.GetBytes(n);
                e.Hash = md5.ComputeHash(e.Dados);
                e.Posicao = posicao;
                entradas.Add(e);
                posicao = (posicao + e.Dados.Length + 31) & ~31L;
            }
        }
        string saida=Path.Combine(raiz,"Farol de Cinzas.pck");
        
        string temp=saida+"."+Guid.NewGuid().ToString("N")+".tmp";
        try {
            using(BinaryWriter w=new BinaryWriter(File.Open(temp,FileMode.CreateNew,FileAccess.Write))) {
                foreach(int n in new int[]{0x43504447,2,4,4,1,0}) w.Write(n);
                w.Write(0L);w.Write(new byte[64]);w.Write(entradas.Count);
                foreach(Entrada e in entradas) {
                    int largura=(e.Nome.Length+3)&~3;
                    w.Write(largura);w.Write(e.Nome);w.Write(new byte[largura-e.Nome.Length]);
                    w.Write(e.Posicao);w.Write((long)e.Dados.Length);w.Write(e.Hash);w.Write(0);
                }
                Alinhar(w,32);long inicio=w.BaseStream.Position;
                w.BaseStream.Position=24;w.Write(inicio);w.BaseStream.Position=inicio;
                foreach(Entrada e in entradas){w.Write(e.Dados);Alinhar(w,32);}
            }
            if(File.Exists(saida)) File.Replace(temp,saida,null); else File.Move(temp,saida);
        } finally { if(File.Exists(temp)) File.Delete(temp); }
    }
}
