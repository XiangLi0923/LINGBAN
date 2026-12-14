using System;
using System.IO;
using System.Drawing;
using System.Drawing.Imaging;
using System.Drawing.Drawing2D;
using System.Runtime.InteropServices;
using System.Reflection;

internal sealed class Portrait : IDisposable
{
    readonly Bitmap[] poses=new Bitmap[6];
    readonly Bitmap food,leaf,star;
    readonly Font small=new Font("Microsoft YaHei UI",13f,FontStyle.Bold,GraphicsUnit.Pixel);
    readonly Font marks=new Font("Segoe UI Symbol",20f,FontStyle.Bold,GraphicsUnit.Pixel);
    string color;
    const int side=204;
    static readonly int[] foot={459,458,414,440,402,448};
    public const int Width=368, Height=280, X=184, Y=258;
    public string Form="base";
    public string Words="";
    public int Frame;
    public double Walk, Tilt, Hop, Breath, LookX, LookY, Bite=-1, Tick;
    public int Direction=1;
    public bool Blink, Heart, Curious, Dragged;
    public Portrait()
    {
        food=Pudding();
        using(var s=Sheet("sprites")){leaf=Slice(s,128,512,128,48);star=Slice(s,256,512,128,48);}
        SetColor("#90baa7");
    }
    static Bitmap Sheet(string key)
    {
        using(var source=Assembly.GetExecutingAssembly().GetManifestResourceStream(key))
        using(var image=Image.FromStream(source))return new Bitmap(image);
    }
    static Bitmap Pudding()
    {
        var b=new Bitmap(128,128,PixelFormat.Format32bppPArgb);
        using(var g=Graphics.FromImage(b))
        using(var ink=new Pen(Color.FromArgb(122,48,32),4))
        using(var glaze=new LinearGradientBrush(new Point(0,52),new Point(0,110),Color.FromArgb(255,249,196),Color.FromArgb(254,159,55)))
        using(var berry=new LinearGradientBrush(new Point(40,24),new Point(86,63),Color.FromArgb(255,111,91),Color.FromArgb(196,23,50)))
        using(var p=new GraphicsPath()){
            g.SmoothingMode=SmoothingMode.AntiAlias;
            p.AddBezier(27,58,32,34,95,34,101,58);
            p.AddLine(101,58,114,92);p.AddBezier(114,92,116,126,12,126,14,92);p.CloseFigure();
            g.FillPath(glaze,p);g.DrawPath(ink,p);
            g.FillEllipse(berry,27,39,74,32);g.DrawEllipse(ink,27,39,74,32);
            g.FillEllipse(Brushes.Cornsilk,43,40,42,20);
            g.FillEllipse(berry,47,15,34,39);g.DrawEllipse(ink,47,15,34,39);
            g.FillEllipse(Brushes.SeaGreen,42,9,24,12);g.FillEllipse(Brushes.OliveDrab,62,7,20,13);
            foreach(var q in new[]{new Point(54,26),new Point(65,32),new Point(57,40),new Point(70,24)})
                g.FillEllipse(Brushes.LemonChiffon,q.X,q.Y,4,5);
            g.FillEllipse(Brushes.FloralWhite,31,73,11,22);
        }
        return b;
    }
    static Bitmap Slice(Bitmap source,int x,int y,int size,int dst)
    {
        var b=new Bitmap(dst,dst,PixelFormat.Format32bppPArgb);
        using(var g=Graphics.FromImage(b)){
            g.InterpolationMode=InterpolationMode.HighQualityBicubic;
            g.DrawImage(source,new Rectangle(0,0,dst,dst),new Rectangle(x,y,size,size),GraphicsUnit.Pixel);
        }
        return b;
    }
    static int Byte(double v){return Math.Min(255,Math.Max(0,(int)Math.Round(255*v)));}
    public void SetColor(string code)
    {
        if(code==color)return;
        Color tint=ColorTranslator.FromHtml("#90baa7");
        try{tint=ColorTranslator.FromHtml(code.Substring(0,7));}catch{}
        var h=tint.GetHue()/60.0;
        var max=Math.Max(tint.R,Math.Max(tint.G,tint.B));
        var sat=max==0?0:1.0-Math.Min(tint.R,Math.Min(tint.G,tint.B))/(double)max;
        using(var sheet=Sheet("mint"))
        for(int i=0;i<6;i++){
            if(poses[i]!=null)poses[i].Dispose();
            var b=poses[i]=Slice(sheet,i%3*512,i/3*512,512,side);
            for(int y=0;y<side;y++)for(int x=0;x<side;x++){
                var c=b.GetPixel(x,y);
                if(c.A<32){if(c.A!=0)b.SetPixel(x,y,Color.Transparent); continue;}
                if(tint.ToArgb()==Color.FromArgb(144,186,167).ToArgb()||c.G<=1.015*c.R||c.G<=.96*c.B||c.GetHue()<=68.4||c.GetHue()>=201.6)continue;
                double v=Math.Max(c.R,Math.Max(c.G,c.B))/255.0;
                double chroma=v*Math.Min(.78,.85*(1-Math.Min(c.R,Math.Min(c.G,c.B))/(v*255))+.44*sat);
                double m=v-chroma,a=chroma*(1-Math.Abs(h%2-1))+m;
                double[] band={v,a,m,m,a,v};
                int k=(int)h%6;
                b.SetPixel(x,y,Color.FromArgb(c.A,Byte(band[k]),Byte(band[(k+4)%6]),Byte(band[(k+2)%6])));
            }
        }
        color=code;
    }
    public Icon IconImage()
    {
        using(var b=new Bitmap(poses[0],new Size(40,40))){
            IntPtr handle=b.GetHicon();
            try{using(var icon=Icon.FromHandle(handle))return (Icon)icon.Clone();}
            finally{DestroyIcon(handle);}
        }
    }
    [DllImport("user32.dll")] static extern bool DestroyIcon(IntPtr h);
    public static GraphicsPath Round(float x,float y,float w,float h,float r)
    {
        var p=new GraphicsPath();
        p.AddArc(x,y,r*2,r*2,180,90);p.AddArc(x+w-r*2,y,r*2,r*2,270,90);
        p.AddArc(x+w-r*2,y+h-r*2,r*2,r*2,0,90);p.AddArc(x,y+h-r*2,r*2,r*2,90,90);
        p.CloseFigure();return p;
    }
    void Eyes(Graphics g,Bitmap b)
    {
        foreach(int ex in new[]{90,130}){
            using(var p=new GraphicsPath()){
                p.AddEllipse(ex-12,67,24,21);
                var state=g.Save();
                g.SetClip(p);
                using(var cream=new SolidBrush(Color.FromArgb(255,237,201)))g.FillEllipse(cream,ex-12,67,24,21);
                if(Blink){
                    using(var pen=new Pen(Color.FromArgb(67,30,24),2.7f))g.DrawArc(pen,ex-9,72,18,8,8,164);
                }else{
                    g.DrawImageUnscaled(b,(int)Math.Round(LookX*2.9),(int)Math.Round(LookY*1.9));
                }
                g.Restore(state);
            }
        }
    }
    public void Paint(Graphics g)
    {
        g.SmoothingMode=SmoothingMode.AntiAlias;
        g.InterpolationMode=InterpolationMode.HighQualityBilinear;
        g.TextRenderingHint=System.Drawing.Text.TextRenderingHint.AntiAliasGridFit;
        var a=g.Save();
        float cx=(float)(X+Walk),bottom=(float)(Y-Hop);
        g.TranslateTransform(cx,bottom-side*.43f);
        g.RotateTransform((float)Tilt);
        float sy=1+(float)Breath;
        g.ScaleTransform(Direction*(1-(float)Breath*.42f),sy);
        g.TranslateTransform(-side/2,side*.43f-(float)foot[Frame]*side/512);
        var b=poses[Frame];
        g.DrawImageUnscaled(b,0,0);
        if(Frame==0&&(Blink||Math.Abs(LookX)+Math.Abs(LookY)>.3)) Eyes(g,b);
        if(Form=="leaf"||Form=="star")g.DrawImageUnscaled(Form=="leaf"?leaf:star,124,49);
        if(Bite>=0&&Frame==0){
            float ch=(float)Math.Sin(Tick*16);
            using(var br=new SolidBrush(Color.FromArgb(85,31,22)))g.FillEllipse(br,105,81,14,6+ch*4);
            using(var br=new SolidBrush(Color.FromArgb(235,115,90)))g.FillEllipse(br,107,83,10,3+ch*2);
            using(var pink=new SolidBrush(Color.FromArgb(92,255,121,96))){
                g.FillEllipse(pink,73,87,18+ch*2,10);g.FillEllipse(pink,133,87,18+ch*2,10);
            }
        }
        g.Restore(a);
        if(Bite>=0){
            double grab=Math.Min(1,Math.Max(0,(Bite-1.68)/.73));
            double amount=Math.Min(1,Math.Max(0,(Bite-2.42)/1.57));
            float foodX=(float)((X+Direction*130)*(1-grab)+(cx+Direction*10)*grab);
            float foodY=(float)((Y-26)*(1-grab)+(bottom-78-12*amount+Math.Sin(Tick*16)*3)*grab);
            float scale=(float)((54-grab*13)*(1-amount*.98));
            if(amount<1)g.DrawImage(food,foodX-scale/2,foodY-scale/2,scale,scale);
            if(grab>.55){
                using(var outline=new Pen(Color.FromArgb(91,47,37),2.2f))
                using(var paw=new SolidBrush(Color.FromArgb(255,231,193))){
                    foreach(int s in new[]{-1,1}){
                        float px=foodX+s*(scale*.26f+6)-9;
                        g.FillEllipse(paw,px,foodY+6,18,14);g.DrawEllipse(outline,px,foodY+6,18,14);
                    }
                }
            }
            if(amount>0){
                for(int i=0;i<4;i++){
                    double t=(Tick*2.6+i*.26)%1;
                    g.FillEllipse(Brushes.Gold,(float)(foodX+(i%2*2-1)*(13+t*24)),(float)(foodY+t*t*32),4,4);
                }
            }
        }
        if(Heart||Curious||Dragged){
            using(var brush=new SolidBrush(Heart?Color.FromArgb(240,91,103):Color.FromArgb(255,192,73)))
                g.DrawString(Heart?"♥":Dragged?"♫":"✦",marks,brush,cx+63,bottom-173+(float)Math.Sin(Tick*6)*5);
        }
        if(Words.Length>0){
            float w=Math.Min(344,g.MeasureString(Words,small).Width+32);
            float x=Math.Max(4,Math.Min(Width-4-w,cx-w/2));
            using(var path=Round(x,6,w,34,16))
            using(var rim=new Pen(Color.FromArgb(242,197,125),1.3f))
            using(var dark=new SolidBrush(Color.FromArgb(247,27,57,56)))
            using(var fmt=new StringFormat{Alignment=StringAlignment.Center,LineAlignment=StringAlignment.Center,FormatFlags=StringFormatFlags.NoWrap,Trimming=StringTrimming.EllipsisCharacter}){
                g.FillPath(dark,path);g.DrawPath(rim,path);
                g.DrawString(Words,small,Brushes.Cornsilk,new RectangleF(x,6,w,34),fmt);
            }
        }
    }
    public void Dispose(){foreach(var b in poses)b.Dispose(); food.Dispose();star.Dispose();leaf.Dispose();small.Dispose();marks.Dispose();}
}
