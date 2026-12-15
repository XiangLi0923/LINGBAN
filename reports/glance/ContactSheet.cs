using System;
using System.IO;
using System.Drawing;
using System.Drawing.Drawing2D;
class ContactSheet {
    static void Main(string[] args){
        string[] inputs=Directory.GetFiles(args[0],"*.png");
        Array.Sort(inputs);
        const int col=3;
        using(var surface=new Bitmap(col*430,((inputs.Length+col-1)/col)*296))
        using(var g=Graphics.FromImage(surface))
        using(var font=new Font("Microsoft YaHei UI",13,FontStyle.Bold,GraphicsUnit.Pixel)){
            g.Clear(Color.FromArgb(30,40,41));
            g.InterpolationMode=InterpolationMode.HighQualityBicubic;
            for(int i=0;i<inputs.Length;i++){
                using(var f=Image.FromFile(inputs[i])){
                    int x=i%col*430+3,y=(i/col)*296+2;
                    g.DrawImage(f,x,y,424,265);g.DrawString(Path.GetFileNameWithoutExtension(inputs[i]),font,Brushes.Linen,x+4,y+268);
                }
            }
            surface.Save(args[1]);
        }
    }
}
