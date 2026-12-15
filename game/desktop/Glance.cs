using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
using System.Diagnostics;

internal sealed class Glance : Form
{
    readonly DesktopPet pet;
    float dpi=1;
    int hover=-1,press=-1;
    static readonly Color Lake=Color.FromArgb(21,55,54), Sea=Color.FromArgb(34,79,74),Mint=Color.FromArgb(141,231,188),Sand=Color.FromArgb(255,215,144),Mist=Color.FromArgb(181,210,201);
    internal Glance(DesktopPet p){
        pet=p;Text="灵伴 · 一瞥";TopMost=true;ShowInTaskbar=false;
        BackColor=Lake;DoubleBuffered=true;AutoScaleMode=AutoScaleMode.None;
        FormBorderStyle=FormBorderStyle.None;StartPosition=FormStartPosition.Manual;
    }
    protected override CreateParams CreateParams{get{var c=base.CreateParams;c.ExStyle|=0x08000080;return c;}}
    protected override bool ShowWithoutActivation{get{return true;}}
    protected override void WndProc(ref Message m){
        if(m.Msg==0x21){m.Result=new IntPtr(3);return;}
        base.WndProc(ref m);
    }
    internal void Place(Point p,Rectangle area,float scale,int offset){
        dpi=Math.Min(scale,Math.Min(area.Width/324f,area.Height/214f));
        int w=(int)Math.Round(324*dpi),h=(int)Math.Round(211*dpi);
        int x=p.X-w-offset;
        if(x<area.Left)x=p.X+offset;
        Bounds=new Rectangle(Math.Max(area.Left,Math.Min(area.Right-w,x)),Math.Max(area.Top,Math.Min(area.Bottom-h,p.Y-h)),w,h);
        using(var mask=Pocket.Round(0,0,w,h,17*dpi))Region=new Region(mask);
        hover=press=-1;
    }
    int Hit(Point p){
        int x=(int)(p.X/dpi),y=(int)(p.Y/dpi);
        if(y>162&&y<201)return x>=16&&x<=157?1:x>=166&&x<=308?2:-1;
        if(y<39&&x>283)return 3;
        if(y>40&&y<134)return 4;
        return -1;
    }
    protected override void OnMouseMove(MouseEventArgs e){
        int n=Hit(e.Location);if(hover!=n){hover=n;Cursor=n<0?Cursors.Default:Cursors.Hand;Invalidate();}
    }
    protected override void OnMouseDown(MouseEventArgs e){press=e.Button==MouseButtons.Left?Hit(e.Location):-1;}
    protected override void OnMouseUp(MouseEventArgs e){
        int n=press;press=-1;if(n<0||Hit(e.Location)!=n)return;
        pet.Dismiss();
        if(n==1)pet.Home();
        if(n==2)pet.OpenCard();
        if(n==4)pet.Official();
    }
    static void Say(Graphics g,string s,Color c,int x,int y,int w,int h,float size,bool bold=false,bool center=false){
        using(var f=new Font("Microsoft YaHei UI",size,bold?FontStyle.Bold:FontStyle.Regular,GraphicsUnit.Pixel))
        using(var b=new SolidBrush(c))
        using(var fmt=new StringFormat{Alignment=center?StringAlignment.Center:StringAlignment.Near,LineAlignment=StringAlignment.Center,FormatFlags=StringFormatFlags.NoWrap,Trimming=StringTrimming.EllipsisCharacter})
            g.DrawString(s,f,b,new RectangleF(x,y,w,h),fmt);
    }
    static void Box(Graphics g,Color c,float x,float y,float w,float h,float r){
        if(w<=0)return;
        using(var p=Pocket.Round(x,y,w,h,Math.Min(r,w/2)))
        using(var b=new SolidBrush(c))g.FillPath(b,p);
    }
    protected override void OnPaint(PaintEventArgs e){
        var g=e.Graphics;g.ScaleTransform(dpi,dpi);g.SmoothingMode=SmoothingMode.AntiAlias;
        g.TextRenderingHint=System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;
        using(var path=Pocket.Round(1,1,322,209,16))using(var pen=new Pen(Color.FromArgb(94,143,122),1.5f))g.DrawPath(pen,path);
        var u=pet.Quota;
        bool money=pet.MoneyFirst;
        var bal=pet.Money;
        Say(g,money?"DeepSeek  ·  余额":"Codex  ·  账号额度",Color.White,15,9,152,26,15,true);
        Say(g,money?bal.Time:pet.Reading?"正在更新…":!pet.CodexOn?"已关闭":u.Checked==default(DateTime)?"尚未读取":(u.Rows.Count>0?"更新 ":"查询 ")+u.Checked.ToString("HH:mm:ss"),Mist,164,10,123,25,12);
        Say(g,"×",hover==3?Sand:Mist,285,6,30,30,19,true,true);
        if(hover==4)Box(g,Sea,12,39,300,92,8);
        if(money){
            Say(g,bal.Stale?"余额已过期":bal.Text,Sand,16,45,293,34,17,true);
            Say(g,bal.Last.Ok?"API 余额   ·   "+bal.Last.Note:"打开官方平台 ↗",Mint,16,84,292,32,13);
        }else if(pet.CodexOn&&u.Rows.Count>0&&!u.Expired&&(DateTime.Now-u.Checked).TotalMinutes<5){
            for(int i=0;i<u.Rows.Count;i++){
                var r=u.Rows[i];int y=40+i*46;
                Say(g,r.Label+"  已用 "+r.Percent,Color.White,15,y,157,23,14,true);
                Say(g,"余 "+(100-r.Used).ToString("0.##")+"%",Mint,165,y,72,23,13,true);
                Say(g,r.Reset.HasValue?r.Reset.Value.ToString("MM/dd HH:mm"):"暂无时间",Mist,226,y,88,23,12,false,true);
                Box(g,Sea,18,y+28,192,5,2.5f);
                Box(g,r.Used>=85?Color.Coral:Mint,18,y+28,1.92f*(float)r.Used,5,2.5f);
                Say(g,r.Reset.HasValue?"重置":"未给出重置",Mist,226,y+20,88,20,11,false,true);
            }
        }else{
            Say(g,!pet.CodexOn?"已停止读取 Codex":pet.Reading?"正在向本机 Codex 查询…":u.Expired?"已过重置时间":u.Status,Sand,16,48,294,34,16,true);
            Say(g,"打开官方用量页  ↗",Mint,16,85,289,31,13);
        }
        Say(g,pet.WorkLine==""?pet.Gist:pet.WorkLine,Mist,16,132,292,25,13);
        Box(g,hover==1?Sand:Mint,16,164,141,34,11);
        Box(g,hover==2?Color.FromArgb(50,107,92):Sea,166,164,142,34,11);
        Say(g,"进入浮光岛",Lake,16,164,141,34,14,true,true);
        Say(g,"工作与照料",Color.White,166,164,142,34,14,true,true);
    }
}
