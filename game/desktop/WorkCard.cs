using System;
using System.Drawing;
using System.Windows.Forms;
using System.Diagnostics;
using System.Drawing.Drawing2D;
using System.Collections.Generic;

internal sealed class WorkCard : Form
{
    readonly DesktopPet pet;
    readonly Icon portrait;
    readonly Font heading=new Font("Microsoft YaHei UI",19,FontStyle.Bold,GraphicsUnit.Pixel);
    readonly Font label=new Font("Microsoft YaHei UI",14,FontStyle.Bold,GraphicsUnit.Pixel);
    readonly Font note=new Font("Microsoft YaHei UI",13,FontStyle.Regular,GraphicsUnit.Pixel);
    static readonly Color Green=Color.FromArgb(23,91,81),Ink=Color.FromArgb(32,58,52),Soft=Color.FromArgb(84,105,93);
    static readonly Color Mint=Color.FromArgb(218,238,222),Cream=Color.FromArgb(255,248,227),Sun=Color.FromArgb(255,215,141);
    readonly List<Rectangle> rects=new List<Rectangle>();
    readonly List<Action> actions=new List<Action>();
    internal bool Keep{get;private set;}
    internal float ScaleBy=1;
    internal void Fit(float dpi,Rectangle area){
        float scale=Math.Min(dpi,Math.Min((area.Width-14)/396f,(area.Height-14)/552f));
        if(Math.Abs(scale-ScaleBy)<.001)return;
        ScaleBy=scale;
        ClientSize=new Size((int)Math.Round(396*scale),(int)Math.Round(552*scale));
        using(var mask=Pocket.Round(0,0,Width,Height,20*scale))Region=new Region(mask);
    }
    int hover=-1,press=-1,key=-1;
    public WorkCard(DesktopPet owner,Icon icon)
    {
        pet=owner;portrait=icon;
        Text="灵伴 · 工作卡";
        FormBorderStyle=FormBorderStyle.None;
        AutoScaleMode=AutoScaleMode.None;
        StartPosition=FormStartPosition.Manual;
        TopMost=true;ShowInTaskbar=true;DoubleBuffered=true;Icon=portrait;
        ClientSize=new Size(396,552);BackColor=Cream;
        using(var mask=Pocket.Round(0,0,Width,Height,20))Region=new Region(mask);
        Bind(340,16,38,34,Hide);
        Bind(18,75,155,43,owner.Eat);
        Bind(184,75,194,43,owner.FocusToggle);
        Bind(270,145,90,34,owner.Fetch);
        Bind(222,301,138,33,delegate{try{Process.Start(new ProcessStartInfo(Usage.Dashboard){UseShellExecute=true});}catch{MessageBox.Show(Usage.Dashboard);}});
        Bind(318,75,60,43,owner.StopFocus);
        Bind(18,388,111,37,owner.Pin);
        Bind(140,388,115,37,owner.Quiet);
        Bind(266,388,112,37,owner.Toggle);
        Bind(279,433,98,35,owner.ExitPet);
        Bind(257,17,78,32,delegate{Keep=!Keep;Invalidate();});
        Bind(18,433,127,35,delegate{if(pet.InHouse)pet.Toggle();else pet.Home();});
        Bind(270,492,108,42,delegate{if(pet.InHouse)pet.Toggle();else if(pet.Care<0)pet.Eat();else pet.Wash();});
        Bind(153,433,115,35,owner.Manage);
    }
    void Bind(int x,int y,int w,int h,Action a){rects.Add(new Rectangle(x,y,w,h));actions.Add(a);}
    int Hit(Point p){return rects.FindLastIndex(r=>r.Contains((int)(p.X/ScaleBy),(int)(p.Y/ScaleBy)));}
    protected override void OnMouseMove(MouseEventArgs e){int n=Hit(e.Location);if(hover!=n){hover=n;Cursor=n<0?Cursors.Default:Cursors.Hand;Invalidate();}}
    protected override void OnMouseDown(MouseEventArgs e){press=e.Button==MouseButtons.Left?Hit(e.Location):-1;}
    protected override void OnMouseUp(MouseEventArgs e){int n=press;press=-1;if(n>=0&&n==Hit(e.Location))actions[n]();}
    protected override void OnDeactivate(EventArgs e){base.OnDeactivate(e);if(!Keep)Hide();press=key=hover=-1;Invalidate();}
    protected override void OnVisibleChanged(EventArgs e){
        base.OnVisibleChanged(e);
        if(!Visible){Keep=false;press=key=hover=-1;}
    }
    protected override void OnFormClosing(FormClosingEventArgs e){
        if(e.CloseReason==CloseReason.UserClosing){e.Cancel=true;Hide();return;}
        base.OnFormClosing(e);
    }
    protected override void OnMouseLeave(EventArgs e){base.OnMouseLeave(e);hover=-1;Invalidate();}
    protected override bool ProcessCmdKey(ref Message m,Keys k)
    {
        if(k==Keys.Escape){Hide();return true;}
        if(k==Keys.Tab||k==(Keys.Shift|Keys.Tab)){
            if(key<0&&k!=Keys.Tab)key=0;
            do{key=(key+(k==Keys.Tab?1:rects.Count-1))%rects.Count;}while(key==5&&!pet.HasFocusClock);
            Invalidate();return true;
        }
        if((k==Keys.Space||k==Keys.Enter)&&key>=0){actions[key]();return true;}
        return base.ProcessCmdKey(ref m,k);
    }
    static void Box(Graphics g,Rectangle r,float radius,Color c)
    {
        using(var path=Pocket.Round(r.X,r.Y,r.Width,r.Height,radius))
        using(var b=new SolidBrush(c))g.FillPath(b,path);
    }
    static void Line(Graphics g,string str,Font f,Color c,int x,int y,int w,int h,bool center=false)
    {
        using(var brush=new SolidBrush(c))
        using(var fmt=new StringFormat{Alignment=center?StringAlignment.Center:StringAlignment.Near,LineAlignment=StringAlignment.Center,FormatFlags=StringFormatFlags.NoWrap,Trimming=StringTrimming.EllipsisCharacter})
            g.DrawString(str,f,brush,new RectangleF(x,y,w,h),fmt);
    }
    void Button(Graphics g,int i,string s,Color bg, Color fg)
    {
        var r=rects[i];
        if(hover==i||key==i){bg=Color.FromArgb(216,124,66);fg=Color.White;}
        Box(g,r,11,bg);Line(g,s,i==0?heading:label,fg,r.X,r.Y,r.Width,r.Height,true);
    }
    protected override void OnPaint(PaintEventArgs e)
    {
        var g=e.Graphics;
        g.ScaleTransform(ScaleBy,ScaleBy);
        g.TextRenderingHint=System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;
        g.SmoothingMode=SmoothingMode.AntiAlias;
        using(var p=Pocket.Round(1,1,393,549,20))
        using(var edge=new Pen(Color.FromArgb(189,151,87),2))g.DrawPath(edge,p);
        g.DrawIcon(portrait,new Rectangle(15,9,54,54));
        Line(g,"灵伴  ·  "+pet.Stage,heading,Ink,72,10,182,28);
        Line(g,(pet.InHouse?"浮光岛上":pet.Care<0?"照料状态未读取":"相处 "+pet.Care+" 次    /    "+pet.Mood),note,Soft,73,38,180,24);
        Button(g,0,"×",Cream,Ink);
        Button(g,10,Keep?"已钉住":"钉住",Keep?Green:Mint,Keep?Cream:Green);
        Button(g,1,pet.InHouse?"回到桌面":pet.Washing?"收起毛巾":pet.Eating?"收起点心":pet.FoodText,Green,Color.White);
        rects[2]=new Rectangle(184,75,pet.HasFocusClock?126:194,43);
        rects[5]=pet.HasFocusClock?new Rectangle(318,75,60,43):Rectangle.Empty;
        Button(g,2,pet.FocusText,Sun,Ink);
        if(pet.HasFocusClock)Button(g,5,"结束",Mint,Green);
        Box(g,new Rectangle(18,132,360,218),17,Color.FromArgb(20,65,62));
        Line(g,"Codex   ·   账号额度",label,Cream,34,145,210,32);
        var u=pet.Quota;
        Button(g,3,!pet.CodexOn?"已停用":pet.Reading?"读取中":pet.RefreshWait>0?pet.RefreshWait+" 秒后":"刷新",Mint,Green);
        if(pet.Reading||u.Rows.Count==0||u.Expired){
            string title=!pet.CodexOn?"已停止读取 Codex":pet.Reading?"正在读取本机 Codex 账号…":u.Expired?"已到重置时间，请刷新":u.Status;
            Line(g,title,heading,Sun,34,196,328,32);
            string noteText=!pet.CodexOn?"在托盘菜单可重新启用。":pet.Reading?"这里只请求额度，不会发送对话。":"可稍后重试或打开官方用量页。";
            Line(g,noteText,note,Cream,34,234,324,26);
        }else{
            for(int i=0;i<u.Rows.Count;i++){
                var row=u.Rows[i];int y=185+52*i;
                Line(g,row.Label+"   已用 "+row.Percent,label,Cream,34,y,182,25);
                Line(g,row.Next,note,Mint,216,y,147,25);
                Box(g,new Rectangle(37,y+30,322,6),3,Color.FromArgb(57,102,95));
                int n=(int)Math.Round(row.Used*3.22);
                if(n>0)Box(g,new Rectangle(37,y+30,n,6),Math.Min(3,n*.5f),row.Used>85?Color.FromArgb(255,148,110):Sun);
            }
        }
        Line(g,"OpenAI 官方客户端",note,Mint,34,295,183,21);
        Line(g,u.Checked==default(DateTime)?"尚无缓存":(u.Rows.Count>0?"更新  ":"查询  ")+u.Checked.ToString("MM/dd HH:mm:ss"),note,Mint,34,316,183,21);
        Button(g,4,"官方用量页 ↗",Green,Cream);
        Line(g,pet.WorkLine==""?"时间按本机显示   ·   其他来源见「工作与连接」":pet.WorkLine,note,Soft,16,350,364,35,true);
        Button(g,6,pet.TopMost?"灵伴置顶  ✓":"灵伴置顶",Mint,Green);
        Button(g,7,pet.Slow?"减动  ✓":"减少动态",Mint,Green);
        Button(g,8,pet.InHouse?"返回桌面":pet.Visible?"隐藏灵伴":"显示灵伴",Mint,Green);
        Button(g,11,pet.InHouse?"回到桌面":"进入浮光岛",Green,Cream);
        Button(g,13,"工作与连接",Sun,Ink);
        Button(g,9,"退出灵伴",Cream,Color.FromArgb(150,67,45));
        Line(g,pet.InHouse?"照料请回到岛上小屋":pet.Care<0?"状态暂不可用":"清洁  "+pet.Clean+" / 100    ·    "+(pet.FoodText.StartsWith("吃饱")?"刚吃饱":"可以吃点心"),label,Ink,17,485,252,26);
        Line(g,pet.Care<0||pet.InHouse?"":pet.Next=="围巾添了金边"?pet.Next:"成长提示   "+pet.Next,note,Soft,17,512,250,24);
        Button(g,12,pet.InHouse?"回到桌面":pet.Care<0?"重读状态":pet.Eating?"收起点心":pet.Washing?"收起毛巾":pet.Clean==100?"已经干净":"洗洗脸",Mint,Green);
    }
    protected override void Dispose(bool disposing){if(disposing){heading.Dispose();label.Dispose();note.Dispose();}base.Dispose(disposing);}
}
