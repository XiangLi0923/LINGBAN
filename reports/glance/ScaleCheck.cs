using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
class ScaleCheck {
    [STAThread] static void Main(string[] args){
        using(var b=new Bitmap(1070,665))
        using(var g=Graphics.FromImage(b))
        using(var f=new Font("Microsoft YaHei UI",15,FontStyle.Bold,GraphicsUnit.Pixel))
        using(var old=new Portrait())
        using(var p=new Pocket()){
            g.Clear(ColorTranslator.FromHtml("#183B40"));
            for(int y=0;y<3;y++){
                p.Dpi=1+y*.25f;
                int top=35+y*210;
                if(y==1)g.FillRectangle(Brushes.Linen,0,top,1070,210);
                Brush c=y==1?Brushes.DarkSlateGray:Brushes.Cornsilk;
                g.DrawString((100+25*y)+"%",f,c,18,top+90);
                for(int x=0;x<4;x++){
                    p.Dip=x<=1?74:x==2?56:98;
                    using(var layer=new Bitmap(368,280))
                    using(var d=Graphics.FromImage(layer)){
                        if(x==0)old.Paint(d);else p.Paint(d);
                        int yMin=280,yMax=0,xMin=368,xMax=0,n=0;
                        for(int j=0;j<280;j++)for(int i=0;i<368;i++)if(layer.GetPixel(i,j).A>10){
                            xMin=Math.Min(i,xMin);xMax=Math.Max(i,xMax);yMin=Math.Min(j,yMin);yMax=Math.Max(j,yMax);n++;
                        }
                        Console.WriteLine("Scale {0} / {1} bbox {2} x {3} coverage {4}",p.Dpi,x,xMax-xMin+1,yMax-yMin+1,n);
                        int center=179+x*240;
                        g.DrawImageUnscaled(layer,center-184,top+181-258);
                        g.DrawString((xMax-xMin+1)+" × "+(yMax-yMin+1)+" px",f,c,center-44,top+185);
                    }
                }
            }
            for(int i=0;i<4;i++)g.DrawString(new[]{"原版  ·  固定像素","紧凑  ·  默认","迷你","标准"}[i],f,Brushes.Cornsilk,135+i*240,7);
            b.Save(args[0]);
        }
    }
}
