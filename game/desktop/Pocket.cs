using System;
using System.IO;
using System.Drawing;
using System.Drawing.Imaging;
using System.Drawing.Drawing2D;
using System.Runtime.InteropServices;
using System.Reflection;

internal sealed class Pocket : IDisposable
{
    readonly Bitmap food=Pudding();
    public int Dip=74;
    public float Dpi=1;
    public bool Badge=true,Quiet;
    public float Meter=-1;
    public double Wash=-1;
    public int Stage;
    public int SafeLeft=4,SafeRight=Width-4;
    public float Scale{get{return Dpi*Dip/80f;}}
    public const int Width=368, Height=280, X=184, Y=258;
    public string Form="base";
    public string Words="";
    public int Frame;
    public double Walk, Tilt, Hop, Breath, LookX, LookY, Bite=-1, Tick;
    public int Direction=1;
    public bool Blink, Heart, Curious, Dragged;

    Color tint=Color.FromArgb(127,199,170);
    static readonly Color ink=Html("#352C30"),milk=Html("#FFF2D7"),gold=Html("#FFBF49"),red=Html("#DB4938");
    static Color Html(string c){return ColorTranslator.FromHtml(c);}
    public void SetColor(string code){
        try{tint=code=="#90baa7"?Html("#77C3A5"):Html(code);}catch{}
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

    public Icon IconImage(){
        using(var b=new Bitmap(64,64)){
            using(var g=Graphics.FromImage(b)){
                g.SmoothingMode=SmoothingMode.AntiAlias;
                g.TranslateTransform(32,-6);g.ScaleTransform(1,1);Body(g);
            }
            IntPtr h=b.GetHicon();
            try{using(var icon=Icon.FromHandle(h))return (Icon)icon.Clone();}
            finally{DestroyIcon(h);}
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

    static void Oval(Graphics g,Color color,float x,float y,float w,float h,float line=0){
        using(var b=new SolidBrush(color))g.FillEllipse(b,x-w/2,y-h/2,w,h);
        if(line>0)using(var p=new Pen(ink,line))g.DrawEllipse(p,x-w/2,y-h/2,w,h);
    }
    static void Stroke(Graphics g,Color color,float w,params float[] a){
        using(var p=new Pen(color,w){StartCap=LineCap.Round,EndCap=LineCap.Round}){
            if(a.Length==4)g.DrawLine(p,a[0],a[1],a[2],a[3]);
            else g.DrawBezier(p,a[0],a[1],a[2],a[3],a[4],a[5],a[6],a[7]);
        }
    }
    static void Shape(Graphics g,Color c,float w,params float[] xy){
        using(var path=new GraphicsPath()){
            for(int i=0;i+7<xy.Length;i+=6)path.AddBezier(xy[i],xy[i+1],xy[i+2],xy[i+3],xy[i+4],xy[i+5],xy[i+6],xy[i+7]);
            path.CloseFigure();
            using(var fill=new SolidBrush(c))g.FillPath(fill,path);
            if(w>0)using(var p=new Pen(ink,w){LineJoin=LineJoin.Round})g.DrawPath(p,path);
        }
    }
    void Body(Graphics g){
        bool asleep=Frame==1,joy=Heart&&!Dragged;
        var accent=System.Windows.Forms.ControlPaint.Dark(tint,.14f);
        float wag=Quiet?0:(float)Math.Sin(Tick*3.6)*4;
        float bob=Frame==3?2:Frame==4?-2:0;
        // Curl the plume behind the waist so the silhouette stays light.
        var s=g.Save();g.TranslateTransform(-8,65);g.RotateTransform(2*wag);
        Shape(g,tint,2,-3,6,-23,10,-30,-11,-16,-17,-8,-21,-7,-11,-13,-9,-17,-6,-10,2,-3,-2,-1,0,-2,2,-3,6);
        Stroke(g,milk,3,-20,-9,-21,-13,-17,-15,-15,-15);
        g.Restore(s);
        for(int i=-1;i<=1;i+=2){
            Oval(g,milk,i*7,75+i*bob,10,7,1.8f);
        }
        Shape(g,tint,2,-11,49,-11,58,-18,72,-7,74,-3,76,4,76,9,73,16,69,10,58,11,49,8,47,-8,47,-11,49);
        Oval(g,milk,0,65,17,17);
        Shape(g,red,1.8f,-8,49,-15,52,-22,49,-25,55,-22,55,-21,58,-21,60,-15,59,-9,57,-8,49);
        Stroke(g,gold,1.4f,-22,54,-18,54);
        for(int i=-1;i<=1;i+=2){
            float lift=(Dragged||Bite>1.72)?5:joy&&i==1?10:0;
            float x=i*(11+lift*.72f);
            Stroke(g,ink,9,i*9,56,x,62-lift);
            Stroke(g,tint,6,i*9,56,x,62-lift);
            Oval(g,milk,x,62-lift,7,8,1.2f);
        }
        Stroke(g,ink,8,-11,51,-5,54,5,54,11,51);
        Stroke(g,red,5,-11,51,-5,54,5,54,11,51);
        if(Stage>0)Stroke(g,gold,1.6f,-10,52,-5,55,5,55,10,52);
        if(Stage>1)Stroke(g,gold,1.5f,-19,55,-18,58);
        Oval(g,gold,0,56,8,8,1.5f);Oval(g,milk,-1,54,3,2);Oval(g,ink,0,58,2,2);
        s=g.Save();
        g.TranslateTransform(0,48+(asleep?3:0));g.RotateTransform(asleep?-10:(float)Tilt);
        g.TranslateTransform(0,-48);
        for(int i=-1;i<=1;i+=2){
            float ey=i==1&&Curious?16:19;
            Oval(g,tint,18*i,ey,20,24,2);Oval(g,Html("#FFAE91"),18*i,ey+1,12,16);
            Stroke(g,milk,2,19*i,ey-5,22*i,ey-3);
        }
        Stroke(g,ink,2,0,16,1,8);
        Shape(g,Html("#AED245"),1.6f,1,11,0,4,6,1,11,2,11,8,7,11,1,11);
        Shape(g,Html("#E3E873"),1.5f,1,11,0,5,-5,4,-9,6,-7,10,-4,12,1,11);
        Shape(g,tint,2.1f,0,14,12,13,21,22,22,30,24,33,26,34,27,34,27,36,25,37,24,38,27,39,27,40,27,41,19,51,9,51,0,51,-9,51,-19,51,-27,41,-27,40,-27,39,-24,38,-25,37,-27,36,-27,34,-26,34,-24,33,-22,30,-21,22,-12,13,0,14);
        Shape(g,milk,0,0,29,9,20,18,24,19,33,20,36,23,36,24,38,21,47,10,50,0,50,-10,50,-21,47,-24,38,-23,36,-20,36,-19,33,-18,24,-9,20,0,29);
        Stroke(g,accent,2,-3,18,0,21,1,21,4,18);
        var ch=Bite>=2.42?(float)Math.Sin(Tick*16):0;
        for(int i=-1;i<=1;i+=2){
            float ex=i*10+(float)LookX*1.7f,ey=34+(float)LookY;
            Oval(g,Html("#FFA487"),i*17,40,7+ch,4);
            if(Blink||asleep||joy){
                float dy=joy?-4:3;
                Stroke(g,ink,2.1f,ex-4,ey,ex-2,ey+dy,ex+2,ey+dy,ex+4,ey);
            }else{
                Oval(g,ink,ex,ey,8,10);Oval(g,Html("#AD7234"),ex,ey+2.7f,5,2.6f);
                Oval(g,Color.White,ex-1,ey-2,3.3f,3.3f);Oval(g,milk,ex+2,ey+.7f,1.2f,1.2f);
            }
        }
        if(joy||Bite>=2.42){Oval(g,ink,0,41,6,6+ch*3);Oval(g,Html("#ff9786"),0,42,4,3+ch);}
        else{Stroke(g,ink,1.4f,-4,39,-4,42,-1,41,0,39);Stroke(g,ink,1.4f,0,39,1,41,4,42,4,39);}
        Oval(g,ink,0,38,3.6f,2.3f);
        if(Form=="leaf"||Form=="star")Oval(g,Form=="leaf"?Color.YellowGreen:gold,17,21,8,7,1.5f);
        g.Restore(s);
        if(Frame==5&&Bite<0){
            for(int j=0;j<2;j++)using(var b=new SolidBrush(j==0?ink:gold)){
                PointF[] pts=new PointF[10];
                for(int k=0;k<10;k++){double a=k*Math.PI/5-Math.PI/2,r=(k%2==0?10:5.7)-j*1.8;pts[k]=new PointF((float)(r*Math.Cos(a)),63+(float)(r*Math.Sin(a)));}
                g.FillPolygon(b,pts);
            }
        }
    }
    public void Paint(Graphics g){
        g.SmoothingMode=SmoothingMode.AntiAlias;
        g.TextRenderingHint=System.Drawing.Text.TextRenderingHint.AntiAliasGridFit;
        g.InterpolationMode=InterpolationMode.HighQualityBicubic;
        float cx=(float)(X+Walk),bottom=(float)(Y-Hop*.6),sc=Scale;
        var s=g.Save();
        g.TranslateTransform(cx,bottom);
        g.ScaleTransform(sc*Direction,sc*(float)(1+Breath));
        g.TranslateTransform(0,-80);
        Body(g);
        g.Restore(s);
        if(Wash>=0){
            for(int i=0;i<8;i++){
                float v=(float)((Wash*.52+i*.27)%1),h=(float)Math.Sin(i*10+v);
                float x=cx+sc*24*h,y=bottom-sc*(28+v*48),r=sc*(4+i%4);
                Oval(g,Color.FromArgb(155,147,237,242),x,y,r*2,r*2);
                using(var rim=new Pen(milk,sc))g.DrawEllipse(rim,x-r,y-r,r*2,r*2);
                Oval(g,Color.White,x-r*.4f,y-r*.45f,sc*2,sc*2);
            }
            float tx=cx+(float)Math.Cos(Wash*7)*sc*13,ty=bottom-39*sc;
            using(var wipe=Round(tx-11*sc,ty-5*sc,22*sc,12*sc,3*sc))
            using(var rim=new Pen(ink,sc)){
                g.FillPath(Brushes.Honeydew,wipe);g.DrawPath(rim,wipe);
                Stroke(g,tint,sc*2,tx-9*sc,ty+3*sc,tx+9*sc,ty+3*sc);
            }
        }
        if(Badge&&Bite<0&&Wash<0&&!Dragged&&Words==""){
            float r=9*Dpi,bx=cx+26*sc+3*Dpi,by=bottom-10*sc;
            Oval(g,Html("#153F3C"),bx,by,r*2.25f,r*2.25f);
            using(var p=new Pen(milk,Dpi))g.DrawEllipse(p,bx-r,by-r,2*r,2*r);
            r*=.70f;
            using(var p=new Pen(Html("#618681"),Dpi*2.4f))g.DrawEllipse(p,bx-r,by-r,2*r,2*r);
            if(Meter<0)Oval(g,gold,bx,by,Dpi*5,Dpi*5);
            else using(var p=new Pen(Meter<.15?Color.Coral:Html("#87F5BC"),Dpi*2.6f))g.DrawArc(p,bx-r,by-r,2*r,2*r,-90,360*Meter);
        }
        if(Bite>=0){
            float grab=(float)Math.Min(1,Math.Max(0,(Bite-1.68)/.73)),amount=(float)Math.Min(1,Math.Max(0,(Bite-2.42)/1.57));
            float fx=(X+Direction*113)*(1-grab)+(cx+Direction*3)*grab;
            float fy=(Y-18)*(1-grab)+(bottom-35*sc+(float)Math.Sin(Tick*16)*2)*grab;
            float size=(33-grab*10)*Math.Min(1.5f,sc)*(1-amount);
            if(size>0)g.DrawImage(food,fx-size/2,fy-size/2,size,size);
            if(grab>.5f)for(int j=-1;j<=1;j+=2)Oval(g,milk,fx+j*(size*.28f+5),fy+6,10,9,1.5f);
            if(amount>0)for(int i=0;i<4;i++){
                double age=(Tick*2.6+i*.26)%1;
                Oval(g,gold,(float)(fx+(i%2*2-1)*(11+age*17)),(float)(fy+age*age*18),3,3);
            }
        }
        if(Heart||Curious||Dragged)using(var font=new Font("Segoe UI Symbol",17*Dpi,FontStyle.Bold,GraphicsUnit.Pixel))
            using(var brush=new SolidBrush(Heart?Color.FromArgb(240,91,103):gold))
                g.DrawString(Heart?"♥":Dragged?"♫":"✦",font,brush,cx+23*sc,bottom-78*sc);
        if(Words.Length>0)using(var small=new Font("Microsoft YaHei UI",13*Dpi,FontStyle.Bold,GraphicsUnit.Pixel)){
            float w=Math.Min(SafeRight-SafeLeft,g.MeasureString(Words,small).Width+26),h=32*Dpi;
            float x=Math.Max(SafeLeft,Math.Min(SafeRight-w,cx-w/2));
            float y=Math.Max(1,Y-85*sc-h-13);
            using(var path=Round(x,y,w,h,14))
            using(var rim=new Pen(gold,1))
            using(var dark=new SolidBrush(Color.FromArgb(248,27,57,56)))
            using(var fmt=new StringFormat{Alignment=StringAlignment.Center,LineAlignment=StringAlignment.Center,FormatFlags=StringFormatFlags.NoWrap,Trimming=StringTrimming.EllipsisCharacter}){
                g.FillPath(dark,path);g.DrawPath(rim,path);g.DrawString(Words,small,Brushes.Cornsilk,new RectangleF(x,y,w,h),fmt);
            }
        }
    }
    public void Dispose(){food.Dispose();}
}
