using System;
using System.Diagnostics;
using System.IO;
using System.Drawing;
using System.Windows.Forms;
using System.Web.Script.Serialization;
using System.Text;
using System.Threading.Tasks;
using System.Runtime.InteropServices;
using System.Collections.Generic;
using Map=System.Collections.Generic.Dictionary<string,object>;

internal sealed class DesktopPet : Layer
{
    readonly string root,folder,prefs;
    readonly NotifyIcon tray=new NotifyIcon();
    readonly Icon trayIcon;
    readonly ContextMenuStrip menu=new ContextMenuStrip();
    readonly Timer tick=new Timer{Interval=55};
    readonly Pocket art=new Pocket();
    readonly Stopwatch watch=Stopwatch.StartNew();
    readonly WorkCard card;
    readonly Glance glance;
    internal readonly LocalDesk Local;
    internal readonly Channel Money=new Channel(Source.Deep,5),Forecast=new Channel(Source.Weather,30);
    DeskPanel settings;
    internal bool MoneyFirst{get{return Local.Data.DeepId!=""&&(Local.Data.ShowMoney||!CodexOn);}}
    internal string WorkLine {
        get{
            var v=Local.Data;
            if(v.Upcoming!="")return v.Upcoming;
            if(v.TodoOn&&!v.Done)return "待办  "+v.Todo;
            if(v.City!=""&&!Forecast.Stale&&Forecast.Last.Ok)return Forecast.Text+"  ·  Open-Meteo";
            return "";
        }
    }
    internal void Manage(){
        Dismiss();card.Hide();
        if(settings!=null&&!settings.IsDisposed){settings.Activate();return;}
        settings=new DeskPanel(this);
        var p=Visible?Feet:Cursor.Position;
        var area=Screen.FromPoint(p).WorkingArea;
        settings.Fit(art.Dpi,area);
        settings.Location=new Point(area.Left+(area.Width-settings.Width)/2,area.Top+(area.Height-settings.Height)/2);
        settings.FormClosed+=delegate{settings=null;Dismiss();};
        settings.Show();settings.Activate();SyncTools(false);
    }
    internal void SyncTools(bool manual){
        var v=Local.Data;
        Action draw=delegate{if(!closing){card.Invalidate();glance.Invalidate();}};
        if(v.DeepId!=""&&(!glance.Visible||MoneyFirst))Money.Request(ct=>Network.Money(v.DeepId,ct),draw,manual);
        if(v.City!="")Forecast.Request(ct=>Network.Weather(v.City,ct),draw,manual);
    }
    bool hoverOn=true;
    internal bool CodexOn=true;
    int generation;
    System.Threading.CancellationTokenSource fetching;
    double entered=-1,away=-1,suppress,lastRead=-900;
    Point hoverStart;
    [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(Point pt);
    [DllImport("user32.dll")] static extern uint GetDpiForWindow(IntPtr hwnd);
    internal string Stage="初见",Mood="自在",Next="摸摸头";
    internal int Clean=-1;
    double scrub=-1;
    internal bool Washing{get{return scrub>=0;}}
    internal string Gist{get{return Care<0?"照料状态未读取":Stage+"   ·   "+Mood+"   ·   "+(until>NowUnix()?"刚吃饱":Clean<70?"想洗脸":"可以吃点心");}}
    internal void Wash(){
        if(house!=null||busy||Care<0)return;
        Dismiss();card.Hide();pending=false;
        if(!Visible)Show();
        if(Eating||Washing){CancelSnack();return;}
        if(Clean==100){Say("脸已经干净啦。");return;}
        scrub=Now;expire=0;
    }
    internal void Dismiss(){glance.Hide();entered=away=-1;suppress=Now+.72;}
    internal void Official(){
        var uri=MoneyFirst?Source.Deep.Link:Usage.Dashboard;
        try{Process.Start(new ProcessStartInfo(uri){UseShellExecute=true});}catch{MessageBox.Show(uri);}
    }
    void Hover(Point p,double t){
        if(!hoverOn||focusEnd>0||card.Visible||settings!=null||menu.Visible||down||pending||drag||Eating||Washing||t<suppress||t<expire||Control.MouseButtons!=MouseButtons.None){
            entered=away=-1;if(glance.Visible)glance.Hide();return;
        }
        var window=WindowFromPoint(p);
        bool over=window==Handle;
        if(glance.Visible){
            if(over||window==glance.Handle){away=-1;RefreshStale();}
            else if(away<0)away=t;
            else if(t-away>.28)Dismiss();
        }else if(!over)entered=-1;
        else if(entered<0||Math.Abs(p.X-hoverStart.X)>6||Math.Abs(p.Y-hoverStart.Y)>6){entered=t;hoverStart=p;}
        else if(t-entered>=.32){
            glance.Place(Feet,Screen.FromPoint(Feet).WorkingArea,art.Dpi,(int)(art.Scale*32+art.Dpi*10));
            glance.Show();RefreshStale();
        }
    }
    void RefreshStale(){
        SyncTools(false);
        if(MoneyFirst&&glance.Visible)return;
        if(!Reading&&CodexOn&&(Quota.Checked==default(DateTime)||Quota.Expired||Now-lastRead>=(Quota.Rows.Count==0?90:300)))Fetch();
    }
    internal void AllowCodex(){
        generation++;CodexOn=!CodexOn;Remember();Quota=new Usage{Status=CodexOn?"等待更新":"已停止读取 Codex"};
        if(fetching!=null)fetching.Cancel();
        if(!CodexOn)Dismiss();
        card.Invalidate();
    }
    readonly ToolStripMenuItem showItem,pinItem,feedItem,backItem,slowItem;
    Process house;
    bool down,drag,busy,slow,closing,quitting,openAfter;
    bool pending;
    Point press,anchor,previousClick;
    double clickTime,last,seen=-60,treat=-1,delight=-20,expire,drop=-10;
    string block="",phrase="";
    long until;
    double rest,focusEnd,headingBack=-10;
    internal int Care=-1;
    internal Usage Quota=new Usage();
    internal bool Reading;
    public static void Run(string path,System.Threading.EventWaitHandle show)
    {
        EnableDpi();
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        using(var pet=new DesktopPet(path)){
            pet.tick.Tick+=delegate{
                if(!show.WaitOne(0))return;
                if(pet.house!=null)pet.Home();
                else if(pet.card.Visible)pet.card.Activate();
                else pet.OpenCard();
            };
            Application.Run(pet);
        }
    }
    double Now{get{return watch.Elapsed.TotalSeconds;}}
    internal static Point Clamp(Point p,Rectangle work)
    {
        p.X=Math.Max(work.Left+68,Math.Min(work.Right-79,p.X));
        p.Y=Math.Max(work.Top+214,Math.Min(work.Bottom-10,p.Y));
        return p;
    }
    Point Feet{get{return new Point(Left+Pocket.X,Top+Pocket.Y);} set{Location=new Point(value.X-Pocket.X,value.Y-Pocket.Y);}}
    void Park(bool reset)
    {
        var work=Screen.PrimaryScreen.WorkingArea;
        Point p=new Point(work.Right-87,work.Bottom-18);
        if(!reset){
            try{
                var r=File.ReadAllLines(prefs);
                int x,y;
                if(r.Length>=4&&Int32.TryParse(r[0],out x)&&Int32.TryParse(r[1],out y)){
                    p=new Point(x,y);
                    TopMost=r[2]!="0";slow=r[3]=="1";
                    if(r.Length>=8){
                        art.Dip=r[4]=="56"?56:r[4]=="98"?98:74;
                        art.Badge=r[5]!="0";hoverOn=r[6]!="0";CodexOn=r[7]!="0";
                    }
                }
            }catch{}
        }
        Feet=Clamp(p,Screen.FromPoint(p).WorkingArea);
    }
    void Remember()
    {
        try{
            Directory.CreateDirectory(folder);
            var path=prefs+".pending";
            File.WriteAllLines(path,new[]{Feet.X.ToString(),Feet.Y.ToString(),TopMost?"1":"0",slow?"1":"0",art.Dip.ToString(),art.Badge?"1":"0",hoverOn?"1":"0",CodexOn?"1":"0"});
            if(File.Exists(prefs))File.Replace(path,prefs,null);else File.Move(path,prefs);
        }catch{Say("位置没有写入，下次可能会复位。");}
    }
    ToolStripMenuItem Item(string text,Action f)
    {
        var item=new ToolStripMenuItem(text);
        item.Click+=delegate{f();};menu.Items.Add(item);return item;
    }
    DesktopPet(string path)
    {
        root=path;folder=Path.Combine(root,"灵伴存档");prefs=Path.Combine(folder,"桌面位置.ini");
        Local=new LocalDesk(folder);
        Text="灵伴 · 桌面";
        Park(false);
        trayIcon=art.IconImage();
        Icon=trayIcon;
        card=new WorkCard(this,trayIcon);
        glance=new Glance(this);
        tray.Icon=trayIcon;tray.Text="灵伴 · 悬停看用量，右键工作卡";
        tray.ContextMenuStrip=menu;tray.Visible=true;
        tray.MouseClick+=delegate(object s,MouseEventArgs e){if(e.Button==MouseButtons.Left && house==null)OpenCard();};
        menu.Font=new Font("Microsoft YaHei UI",10);
        Item("工作卡与用量",OpenCard);
        Item("工作与连接…",Manage);
        var island=Item("进入浮光岛",Home);
        feedItem=Item("喂草莓果冻",Eat);
        var wash=Item("洗洗脸",Wash);
        backItem=Item("回到桌面",Return);
        showItem=Item("暂时隐藏",Toggle);
        pinItem=Item("始终在上层",Pin);
        slowItem=Item("减少动态",Quiet);
        var sizes=Item("灵伴大小",delegate{});
        foreach(int sz in new[]{56,74,98}){
            int n=sz;
            var item=new ToolStripMenuItem((n==56?"迷你":n==74?"紧凑":"标准")+"  "+n);
            item.Click+=delegate{art.Dip=n;Dismiss();Remember();};
            sizes.DropDownItems.Add(item);
            sizes.DropDownOpening+=delegate{item.Checked=n==art.Dip;};
        }
        var badge=Item("显示额度环",delegate{art.Badge=!art.Badge;Remember();});
        var expand=Item("悬停展开小卡",delegate{hoverOn=!hoverOn;Dismiss();Remember();});
        var codex=Item("读取本机 Codex 额度",AllowCodex);
        Item("回到右下角",delegate{if(house==null){CancelSnack();Park(true);Remember();Show();PositionCard();}});
        menu.Items.Add(new ToolStripSeparator());
        Item("退出灵伴",ExitPet);
        menu.Opening+=delegate{
            Dismiss();badge.Checked=art.Badge;expand.Checked=hoverOn;codex.Checked=CodexOn;island.Enabled=house==null;
            showItem.Text=Visible?"暂时隐藏":"显示灵伴";
            showItem.Enabled=house==null;
            feedItem.Enabled=house==null&&!busy&&!Washing;
            wash.Enabled=house==null&&!busy&&!Eating&&Care>=0;
            wash.Text=Washing?"收起毛巾":"洗洗脸";
            feedItem.Text=Eating?"收起点心":FoodText;
            backItem.Enabled=house!=null;
            pinItem.Checked=TopMost;slowItem.Checked=slow;
        };
        Shown+=delegate{RefreshCare("status");Frame();tick.Start();};
        tick.Tick+=delegate{Frame();};
        Microsoft.Win32.SystemEvents.DisplaySettingsChanged+=ScreensChanged;
    }
    void ScreensChanged(object sender,EventArgs args)
    {
        if(IsHandleCreated&&!closing)BeginInvoke(new Action(delegate{Feet=Clamp(Feet,Screen.FromPoint(Feet).WorkingArea);PositionCard();}));
    }
    internal void Pin(){TopMost=!TopMost;Remember();card.Invalidate();}
    internal bool Slow{get{return slow;}}
    internal void Quiet(){slow=!slow;Remember();card.Invalidate();}
    internal void Toggle()
    {
        Dismiss();pending=false;
        card.Hide();
        if(house!=null){Return();return;}
        if(Visible){CancelSnack();Hide();}else Show();
    }
    internal void OpenCard()
    {
        if(settings!=null){settings.Activate();return;}
        Dismiss();RefreshStale();
        if(card.Visible){card.Hide();return;}
        PositionCard();
        card.Show();card.Activate();card.Invalidate();
    }
    void PositionCard()
    {
        var p=house==null&&Visible?Feet:Cursor.Position;
        var area=Screen.FromPoint(p).WorkingArea;
        card.Fit(art.Dpi,area);
        int space=(int)(45*art.Scale+15*art.Dpi);
        int x=p.X-space-card.Width;
        if(x<area.Left)x=p.X+space;
        card.Location=new Point(Math.Max(area.Left,Math.Min(area.Right-card.Width,x)),Math.Max(area.Top,Math.Min(area.Bottom-card.Height,p.Y-card.Height)));
    }
    internal int RefreshWait{get{return (int)Math.Max(0,Math.Ceiling(30-(Now-lastRead)));}}
    internal void Fetch(){
        if(Reading||!CodexOn||Now-lastRead<30)return;
        lastRead=Now;int request=generation;
        var stop=fetching=new System.Threading.CancellationTokenSource();
        var token=stop.Token;
        Reading=true;card.Invalidate();
        Task.Run(()=>Usage.Fetch(token)).ContinueWith(t=>{
            if(!closing && IsHandleCreated)BeginInvoke(new Action(delegate{
                fetching=null;stop.Dispose();
                Reading=false;
                if(!CodexOn||request!=generation)return;
                Quota=t.IsFaulted?new Usage{Status="请查看官方用量",Checked=DateTime.Now}:t.Result;
                card.Invalidate();glance.Invalidate();
            }));
        });
    }
    internal bool HasFocusClock{get{return focusEnd>0||rest>0;}}
    internal string FocusText{
        get{
            double s=focusEnd>0?focusEnd-Now:rest;
            if(s<=0)return "专注 25 分钟";
            return (focusEnd>0?"暂停  ":"继续  ")+TimeSpan.FromSeconds(Math.Ceiling(s)).ToString(@"mm\:ss");
        }
    }
    internal void FocusToggle(){
        if(focusEnd>0){rest=Math.Max(0,focusEnd-Now);focusEnd=0;}
        else{focusEnd=Now+(rest>0?rest:1500);rest=0;}
        card.Invalidate();
    }
    internal void StopFocus(){focusEnd=rest=0;card.Invalidate();}
    ProcessStartInfo StartInfo(string args)
    {
        var p=new ProcessStartInfo(Path.Combine(root,@"bin\LingbanRuntime.exe"),"--main-pack \""+Path.Combine(root,"Lingban.pck")+"\" "+args);
        p.UseShellExecute=false;p.CreateNoWindow=true;p.WorkingDirectory=root;
        p.EnvironmentVariables["LINGBAN_DATA_PATH"]=folder;
        p.EnvironmentVariables["LINGBAN_LEGACY_PATH"]="";
        return p;
    }
    Map StateCommand(string verb)
    {
        var start=StartInfo("--headless --script res://desktop_care.gd");
        var nonce=Guid.NewGuid().ToString("N");
        string reply=Path.Combine(folder,nonce+".reply");
        start.EnvironmentVariables["LINGBAN_CARE"]=verb;
        start.EnvironmentVariables["LINGBAN_REPLY"]=nonce;
        try{
            using(var process=Process.Start(start)){
                if(!process.WaitForExit(15000)){
                    if(!process.HasExited)process.Kill();
                    process.WaitForExit();
                    return null;
                }
                if(process.ExitCode!=0)return null;
            }
            return new JavaScriptSerializer().DeserializeObject(File.ReadAllText(reply,Encoding.UTF8)) as Map;
        }catch{return null;}
        finally{try{if(File.Exists(reply))File.Delete(reply);}catch{}}
    }
    void RefreshCare(string verb)
    {
        if(busy||house!=null)return;
        busy=true;
        Task.Run(()=>StateCommand(verb)).ContinueWith(t=>{
            if(closing||!IsHandleCreated)return;
            BeginInvoke(new Action(delegate{
                busy=false;
                var data=t.IsFaulted?null:t.Result;
                if(data==null){Care=-1;Say("状态暂不可用，请检查存档目录。");}
                else{
                    Care=(bool)data["available"]?Convert.ToInt32(data["care"]):-1;until=Convert.ToInt64(data["until"]);block=(string)data["block"];
                    art.Form=(string)data["form"];art.SetColor((string)data["fur"]);
                    var stats=(Map)data["well"];
                    int old=art.Stage;
                    art.Stage=Convert.ToInt32(stats["stage"]);
                    Stage=(string)stats["name"];Mood=(string)stats["mood"];Next=(string)stats["next"];Clean=Convert.ToInt32(stats["clean"]);
                    if(!(bool)data["ok"])Say((string)data["text"]);
                    else if(verb!="status"){
                        delight=Now;
                        Say(art.Stage>old?"我们更"+Stage+"啦！":(verb=="feed"?"吃饱啦！":verb=="wash"?"耳朵也擦亮啦。":"再摸一下嘛。")+"  相处 "+Care+" 次");
                    }
                }
                card.Invalidate();
                if(quitting)ExitPet();else if(openAfter){openAfter=false;Home();}
            }));
        });
    }
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr hwnd);
    internal void Home()
    {
        if(settings!=null)settings.Close();
        Dismiss();
        if(house!=null){if(!house.HasExited)SetForegroundWindow(house.MainWindowHandle);return;}
        CancelSnack();card.Hide();pending=false;
        if(busy){openAfter=true;return;}
        var area=Screen.FromPoint(Feet).WorkingArea;
        double ratio=Math.Min(1,Math.Min((area.Width-42)/1280.0,(area.Height-86)/800.0));
        int w=(int)(160*Math.Max(.35,ratio))*8,h=w*5/8;
        var start=StartInfo("--resolution "+w+"x"+h+" --position "+(area.Left+(area.Width-w)/2)+","+(area.Top+(area.Height-h)/2));
        start.EnvironmentVariables["LINGBAN_HOUSE"]="1";
        try{house=Process.Start(start);Hide();tray.Text="灵伴 · 关闭浮光岛或按 F10 回到桌面";}
        catch{house=null;Show();Say("小屋没有打开，请检查安装文件。");}
    }
    void Return()
    {
        if(house!=null&&!house.HasExited){
            house.Refresh();
            if(!house.CloseMainWindow())tray.ShowBalloonTip(2000,"灵伴","请在小屋按 F10 返回桌面。",ToolTipIcon.Info);
        }
    }
    internal void ExitPet()
    {
        quitting=true;pending=false;CancelSnack();card.Hide();
        if(house!=null){Return();return;}
        if(!busy)Close();
    }
    void Say(string s){phrase=s;expire=Now+2.85;}
    internal bool InHouse{get{return house!=null;}}
    internal string FoodText{get{return Care<0?"再读状态":until>NowUnix()?"吃饱了  "+TimeSpan.FromSeconds(Math.Max(0,until-NowUnix())).ToString(@"mm\:ss"):"喂草莓果冻";}}
    static long NowUnix(){return (long)(DateTime.UtcNow-new DateTime(1970,1,1)).TotalSeconds;}
    int dir=1;
    internal void Eat()
    {
        Dismiss();
        if(house!=null){Return();card.Hide();return;}
        card.Hide();pending=false;
        if(!Visible)Show();
        if(Eating||Washing){CancelSnack();return;}
        if(busy){Say("稍等一下，我正收好手记。");return;}
        if(Care<0){RefreshCare("status");return;}
        var area=Screen.FromPoint(Feet).WorkingArea;
        dir=Feet.X>area.Right-177?-1:1;
        treat=Now;expire=0;delight=-20;drop=-10;headingBack=-10;
    }
    internal bool Eating{get{return treat>=0;}}
    void CancelSnack(){
        if(Washing){scrub=-1;Say("先收好毛巾。");return;}
        if(treat<0)return;
        treat=-1; Say("先收好，想吃再叫我。");
    }
    protected override void OnMouseDown(MouseEventArgs e)
    {
        Dismiss();
        if(e.Button==MouseButtons.Right){pending=false;return;}
        if(e.Button!=MouseButtons.Left)return;
        down=true;drag=false;press=Cursor.Position;anchor=Location;Capture=true;
    }
    protected override void OnMouseMove(MouseEventArgs e)
    {
        if(!down){Hover(Cursor.Position,Now);return;}
        Point p=Cursor.Position;int dx=p.X-press.X,dy=p.Y-press.Y;
        if(!drag&&Math.Abs(dx)<SystemInformation.DragSize.Width&&Math.Abs(dy)<SystemInformation.DragSize.Height)return;
        if(!drag){CancelSnack();if(!card.Keep)card.Hide();pending=false;drag=true;}
        Feet=Clamp(new Point(anchor.X+dx+Pocket.X,anchor.Y+dy+Pocket.Y),Screen.FromPoint(p).WorkingArea);
        if(card.Visible)PositionCard();
    }
    protected override void OnMouseUp(MouseEventArgs e)
    {
        if(e.Button==MouseButtons.Right){if(!drag)OpenCard();return;}
        if(!down||e.Button!=MouseButtons.Left)return;
        down=false;Capture=false;
        if(drag){drag=false;pending=false;drop=Now;headingBack=-10;Remember();return;}
        var p=Cursor.Position;
        if(pending&&Now-clickTime<=SystemInformation.DoubleClickTime*.001 && Math.Abs(p.X-previousClick.X)<=SystemInformation.DoubleClickSize.Width && Math.Abs(p.Y-previousClick.Y)<=SystemInformation.DoubleClickSize.Height){
            pending=false;if(Eating||Washing)CancelSnack();else delight=Now;return;
        }
        pending=true;clickTime=Now;previousClick=p;
    }
    protected override void OnMouseCaptureChanged(EventArgs e){
        base.OnMouseCaptureChanged(e);
        if(down&&!Capture){down=drag=pending=false;Remember();}
    }
    void Frame()
    {
        double t=Now;
        if(house!=null&&house.HasExited){
            var code=house.ExitCode;house.Dispose();house=null;
            if(quitting){Close();return;}
            Show();tray.Text="灵伴 · 悬停看用量，右键工作卡";
            if(code!=0)Say("小屋意外关闭，请检查存档。");
            RefreshCare("status");
        }
        if(focusEnd>0&&t>=focusEnd){
            StopFocus();
            Say("陪你忙完啦，歇一会儿吧。");delight=t;
        }
        if(until>0&&until<=NowUnix()){until=0;if(block.StartsWith("吃饱"))block="";}
        if((int)t!=(int)last){
            if(card.Visible){card.Invalidate();RefreshStale();}
            if(glance.Visible)glance.Invalidate();
        }
        last=t;
        if(house!=null||!Visible){tick.Interval=180;return;}
        if(pending&&!down&&t-clickTime>SystemInformation.DoubleClickTime*.001){
            pending=false;
            if(Eating||Washing)CancelSnack();
            else if(!busy){delight=t;RefreshCare("pet");}
        }
        Point mouse=Cursor.Position;
        try{art.Dpi=Math.Min(2f,Math.Max(1,GetDpiForWindow(Handle)/96f));}catch(EntryPointNotFoundException){}
        Hover(mouse,t);
        art.Meter=MoneyFirst||!CodexOn||Quota.Rows.Count==0||Quota.Expired||t-lastRead>=300?-1:(float)(1-Quota.Rows[0].Used/100);
        art.Quiet=slow;
        double dx=mouse.X-Feet.X,dy=mouse.Y-Feet.Y+45*art.Scale;
        var distance=Math.Sqrt(dx*dx+dy*dy);
        bool close=distance<245;
        if(close)seen=t;
        bool sleep=t-seen>5&&t%30>21;
        art.Tick=t;art.Walk=art.Hop=art.Tilt=0;art.Bite=-1;art.Direction=1;
        art.Wash=-1;
        art.Breath=slow?0:Math.Sin(t*2.75)*.018;
        art.LookX=close?Math.Tanh(dx/62):.48*Math.Sin(t*.93);
        art.LookY=close?Math.Tanh(dy/75):0;
        art.Blink=t%4.7<.16;
        art.Curious=close&&distance>72&&!slow&&focusEnd<=0;
        art.Heart=art.Dragged=false;
        art.Frame=(!close&&focusEnd>0)?5:sleep?1:(!close&&t%30>13&&t%30<18?5:0);
        if(close&&!slow&&focusEnd<=0){art.Tilt=art.LookX*5;art.Walk=art.LookX*3;art.Hop=distance<65?3:0;}
        if(drag){
            art.Frame=2;art.Dragged=true;art.Curious=false;art.Tilt=slow?0:Math.Sin(t*10)*9;art.Hop=10;
        }else if(Washing){
            art.Wash=t-scrub;art.Frame=0;art.Curious=false;art.Blink=true;
            art.Tilt=slow?0:Math.Sin(t*7)*7;
            phrase=art.Wash<1?"先擦擦耳朵……":"还有鼻尖！";
            if(art.Wash>=2.16){scrub=-1;art.Wash=-1;RefreshCare("wash");}
        }else if(treat>=0){
            double age=t-treat;
            art.Curious=age<.7;art.Direction=dir;art.LookX=1;art.LookY=.8;art.Frame=0;
            art.Bite=age;art.Blink=false;
            double walk=Math.Min(1,Math.Max(0,(age-.69)/.89));
            art.Walk=dir*72*walk;
            if(age<.69){phrase="咦？草莓的味道！";art.Tilt=dir*8;}
            else if(age<1.68){phrase="等我过来！";art.Frame=3+(int)(age*7)%2;art.Hop=slow?0:Math.Abs(Math.Sin(t*11))*10;}
            else if(block!=""){treat=-1;headingBack=t;art.Frame=1;art.Bite=-1;Say(block);}
            else if(age<2.42){phrase="接住啦。";art.Tilt=dir*9;}
            else if(age<4.1){
                phrase="啊呜……";art.Blink=true;art.Breath=slow?0:Math.Sin(t*16)*.022;
            }else{
                treat=-1;headingBack=t;art.Bite=-1;Say("最后一口……");RefreshCare("feed");
            }
        }else if(t-headingBack<.86){
            var progress=(t-headingBack)/.86;
            art.Walk=dir*72*(1-progress);art.Direction=-dir;art.Curious=false;
            art.Frame=3+(int)(t*8)%2;art.Hop=slow?0:Math.Abs(Math.Sin(t*12))*9;
        }else if(t-delight<1.7||t-drop<.45||pending){
            art.Frame=2;art.Curious=false;art.Heart=t-delight<1.7||pending;
            art.Hop=slow?0:Math.Abs(Math.Sin((t-Math.Max(drop,delight))*6))*16;
        }
        art.Words=(t<expire||Eating||Washing)?phrase:"";
        if(art.Words.Length>0){
            var area=Screen.FromPoint(Feet).WorkingArea;
            art.SafeLeft=Math.Max(4,area.Left-Left+4);art.SafeRight=Math.Min(Pocket.Width-4,area.Right-Left-4);
        }
        tick.Interval=down||Eating||Washing||pending||t-delight<2?34:close?48:slow?230:96;
        Draw(art);
    }
    protected override void OnFormClosed(FormClosedEventArgs e)
    {
        closing=true;
        if(fetching!=null)fetching.Cancel();
        Money.Reset();Forecast.Reset();if(settings!=null)settings.Close();
        Microsoft.Win32.SystemEvents.DisplaySettingsChanged-=ScreensChanged;
        tick.Stop();tick.Dispose();tray.Visible=false;tray.Dispose();menu.Dispose();glance.Dispose();card.Dispose();trayIcon.Dispose();art.Dispose();
        base.OnFormClosed(e);
    }
}
