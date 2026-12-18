using System;
using System.IO;
using System.Drawing;
using System.Windows.Forms;
using System.Reflection;
using System.Diagnostics;
using System.Threading;
using System.Runtime.InteropServices;
using System.Collections.Generic;
// Test host runs the packaged entry point on its own UI thread. Only exercises its own objects.
// No external input injection. Works in an empty test folder under qa.
internal static class DeskFlow {
    const BindingFlags flags=BindingFlags.NonPublic|BindingFlags.Public|BindingFlags.Instance;
    static object Call(object o,string k,params object[] args){return o.GetType().InvokeMember(k,flags|BindingFlags.InvokeMethod,null,o,args);}
    static object Get(object o,string k){return o.GetType().InvokeMember(k,flags|BindingFlags.GetProperty|BindingFlags.GetField,null,o,null);}
    static void Set(object o,string k,object v){o.GetType().GetField(k,flags).SetValue(o,v);}
    static void Ok(bool b,string s){Console.WriteLine((b?"PASS ":"FAIL ")+s); if(!b)throw new Exception(s);}
    static void Pause(int n){var w=Stopwatch.StartNew();while(w.ElapsedMilliseconds<n){Application.DoEvents();Thread.Sleep(12);}}
    static void Until(Func<bool> f,int max,string s){var w=Stopwatch.StartNew();while(!f()&&w.ElapsedMilliseconds<max)Pause(30);Ok(f(),s);}
    static void Shot(Form w,string name){using(var b=new Bitmap(w.Width,w.Height)){w.DrawToBitmap(b,new Rectangle(0,0,b.Width,b.Height));b.Save(Path.Combine("..",name+".png"));}}
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(Point p);
    static Form pet;
    static void Act(Form f,int x,int y){
        var a=new MouseEventArgs(MouseButtons.Left,1,x,y,0);Call(f,"OnMouseDown",a);Call(f,"OnMouseUp",a);
    }
    static void Hover(Point p,double seconds){Call(pet,"Hover",p,seconds);}
    static bool Failed;
    static string mode;
    static void InstalledPlaythrough(ContextMenuStrip tray, Form card, System.Windows.Forms.Timer tick, int visits)
    {
        tick.Start();
        foreach(ToolStripItem item in tray.Items)
            if(item.Text=="读取本机 Codex 额度"&&(bool)Get(pet,"CodexOn"))item.PerformClick();
        for(int visit=1;visit<=visits;visit++){
            Call(pet,"OpenCard");
            Ok(card.Visible,"installed work card visit "+visit);
            float scale=(float)Get(card,"ScaleBy");
            Act(card,(int)(80*scale),(int)(451*scale));
            Until(()=>{
                var child=(Process)Get(pet,"house");
                if(child==null||child.HasExited)return false;
                child.Refresh();
                return child.MainWindowHandle!=IntPtr.Zero;
            },15000,"installed build launched island visit "+visit);
            Console.Out.Flush();
            Until(()=>!(bool)Get(pet,"InHouse")&&pet.Visible&&!(bool)Get(pet,"busy"),240000,"island closed and desktop returned visit "+visit);
        }
        Call(pet,"OpenCard");
        float exitScale=(float)Get(card,"ScaleBy");
        Act(card,(int)(326*exitScale),(int)(451*exitScale));
        Ok(!pet.Visible,"exit via installed work card");
    }
    static void Run(){
        var tray=(ContextMenuStrip)Get(pet,"menu");
        var card=(Form)Get(pet,"card");var glance=(Form)Get(pet,"glance");
        var tick=(System.Windows.Forms.Timer)Get(pet,"tick");
        Until(()=>!(bool)Get(pet,"busy"),18000,"care service");
        if(mode=="installed-play"||mode=="installed-reopen"){
            InstalledPlaythrough(tray,card,tick,mode=="installed-play"?2:1);
            return;
        }
        Pause(180);
        tick.Stop();
        var feet=(Point)Get(pet,"Feet");var art=Get(pet,"art");
        float dpi=(float)Get(art,"Dpi");
        Console.WriteLine("Dpi "+dpi+" feet "+feet);
        var face=new Point(feet.X,feet.Y-(int)(38*dpi));
        var empty=new Point(feet.X+53,feet.Y-185);
        if(mode=="reopen"){
            Ok((int)Get(pet,"Care")==3&&(int)Get(pet,"Clean")==100&&(string)Get(pet,"Stage")=="熟悉","restart keeps care, wash and stage");
            var pos=File.ReadAllLines(Path.Combine("灵伴存档","桌面位置.ini"));
            Ok(feet.X==Int32.Parse(pos[0])&&feet.Y==Int32.Parse(pos[1]),"restart restores position");
            tick.Start();Call(pet,"ExitPet");return;
        }
        Ok(WindowFromPoint(face)==pet.Handle,"Windows hit opaque face");
        Ok(WindowFromPoint(empty)!=pet.Handle,"Windows transparent pixel skips our HWND");
        var active=GetForegroundWindow();
        Hover(face,1);Hover(face,1.2);Hover(empty,1.3);
        Ok(!glance.Visible,"pass over stays closed");
        Hover(face,2);Hover(face,2.37);
        Ok(glance.Visible&&active==GetForegroundWindow(),"370 ms opens without activation");
        var inside=glance.PointToScreen(new Point(95,100));
        Hover(new Point(feet.X-38,feet.Y-27),2.42);Hover(inside,2.56);Hover(inside,3.0);
        Ok(glance.Visible,"move to card across gap");
        Until(()=>!(bool)Get(pet,"Reading"),42000,"query returned");
        var u=Get(pet,"Quota");
        if(mode=="official"){
            int count=(int)Get(Get(u,"Rows"),"Count");
            Console.WriteLine("Official windows "+count+" · "+Get(u,"Status"));
            Ok(count>0,"real signed client data by hover, no click");
            tick.Start();Call(pet,"ExitPet");return;
        }
        Ok((int)Get(Get(u,"Rows"),"Count")==0,"empty Codex home does not invent a number");
        Shot(glance,"offline");
        var read=Get(pet,"lastRead");
        Hover(empty,3.4);Hover(empty,3.8);
        Ok(!glance.Visible,"leave to collapse");
        Hover(face,80);Hover(face,80.4);
        Ok(glance.Visible&&Equals(read,Get(pet,"lastRead")),"cache throttle");
        Call(pet,"Dismiss");
        Call(pet,"FocusToggle");Hover(face,85);Hover(face,86);
        Ok(!glance.Visible,"focus clock suppresses hover");
        Call(pet,"StopFocus");
        // Render synthetic rate windows through the actual packaged card. No account data.
        var buckets=new Dictionary<string,object>();
        buckets["limitId"]="codex";
        foreach(var a in new[]{"primary","secondary"}){
            buckets[a]=new Dictionary<string,object>{{"usedPercent",a=="primary"?34:71},{"windowDurationMins",a=="primary"?300:10080},{"resetsAt",1900000000}};
        }
        var test=u.GetType().GetMethod("Parse").Invoke(null,new object[]{new Dictionary<string,object>{{"rateLimits",buckets}}});
        Set(pet,"Quota",test);
        for(int i=4;i<=6;i++){Call(glance,"Place",feet,Screen.PrimaryScreen.WorkingArea,i*.25f,62);Shot(glance,"sample-"+i*25);}
        Set(pet,"Quota",u);
        Act(pet,184,210);Act(pet,184,210);
        Ok(!(bool)Get(pet,"pending")&&!(bool)Get(pet,"InHouse"),"double only emote");
        var down=new MouseEventArgs(MouseButtons.Left,1,184,210,0);
        Call(pet,"OnMouseDown",down);
        var real=Cursor.Position;
        Set(pet,"press",new Point(real.X+127,real.Y+50));
        Call(pet,"OnMouseMove",down);Call(pet,"OnMouseUp",down);
        Ok(!(bool)Get(pet,"pending")&&(Point)Get(pet,"Feet")!=feet&&!(bool)Get(pet,"InHouse"),"drag prevents double activation");
        tick.Start();
        int start=(int)Get(pet,"Care");
        Act(pet,184,210);Pause(800);
        Until(()=>!(bool)Get(pet,"busy"),16000,"pet action saved");
        Ok((int)Get(pet,"Care")==start+1,"single tap +1");
        Call(pet,"Eat");Pause(1750);Call(pet,"Eat");
        Ok((int)Get(pet,"Care")==start+1&&!(bool)Get(pet,"Eating"),"snack interrupted");
        Call(pet,"Eat");Pause(4300);
        Until(()=>!(bool)Get(pet,"busy"),16000,"swallow completed");
        Ok((int)Get(pet,"Care")==start+2,"swallow once");
        Call(pet,"Eat");Pause(2120);
        Ok((int)Get(pet,"Care")==start+2&&!(bool)Get(pet,"Eating"),"full refusal");
        int expected=start+2;
        if(pet.GetType().GetMethod("Wash",flags)!=null){
            Call(pet,"Wash");Pause(750);Call(pet,"Wash");
            Ok(!(bool)Get(pet,"Washing")&&(int)Get(pet,"Care")==expected,"wipe interruption");
            Call(pet,"Wash");Pause(2300);
            Until(()=>!(bool)Get(pet,"busy"),16000,"wipe complete");
            expected++;
            Ok((int)Get(pet,"Clean")==100&&(int)Get(pet,"Care")==expected&&(string)Get(pet,"Stage")=="熟悉","clean 100 and stage");
            Call(pet,"Wash");Pause(150);Ok(!(bool)Get(pet,"Washing"),"refused second wash");
        }
        Call(pet,"OpenCard");Pause(120);Shot(card,"work");
        Ok(card.Visible,"work card");
        if(pet.GetType().GetMethod("Manage",flags)!=null){
            float scale=(float)Get(card,"ScaleBy");
            Act(card,(int)(202*scale),(int)(451*scale));Pause(100);
            var panel=(Form)Get(pet,"settings");
            Ok(panel.Visible&&!card.Visible,"work panel open");
            Shot(panel,"work-default");
            var todo=(TextBox)Get(panel,"todo");var meet=(TextBox)Get(panel,"meet");
            Ok(!todo.Enabled&&!meet.Enabled&&!((ComboBox)Get(panel,"cities")).Enabled,"no default access");
            ((CheckBox)Get(panel,"todoOn")).Checked=true;todo.Text="装订画册";
            ((CheckBox)Get(panel,"meetOn")).Checked=true;meet.Text="样稿讨论";
            Call(panel,"ApplyWork");Pause(80);Shot(panel,"work-saved");
            Ok(((string)Get(pet,"WorkLine")).Contains("样稿讨论"),"next meeting visible");
            ((CheckBox)Get(panel,"meetOn")).Checked=false;
            Call(panel,"ApplyWork");
            Ok(((string)Get(pet,"WorkLine")).Contains("装订画册"),"revoking meeting restores todo");
            ((Button)Get(panel,"done")).PerformClick();
            Ok((string)Get(pet,"WorkLine")=="","finish todo");
            ((CheckBox)Get(panel,"todoOn")).Checked=false;Call(panel,"ApplyWork");
            Ok(todo.Text==""&&meet.Text=="","clear only selected options");
            var tabs=(TabControl)((TabPage)Get(panel,"work")).Parent;
            tabs.SelectedIndex=1;Pause(75);Shot(panel,"links");
            Ok(((TextBox)Get(panel,"secret")).UseSystemPasswordChar&&!((Button)Get(panel,"drop")).Enabled,"masked and no secret");
            tabs.SelectedIndex=2;Pause(75);Shot(panel,"sources");
            panel.Close();Pause(100);
        }
        foreach(ToolStripItem i in tray.Items)if(i.Text=="进入浮光岛")i.PerformClick();
        Pause(2200);
        Ok((bool)Get(pet,"InHouse")&&!pet.Visible&&!card.Visible,"tray to island process");
        var child=(Process)Get(pet,"house");child.Refresh();
        Ok(child.MainWindowHandle!=IntPtr.Zero&&!child.HasExited,"island visible "+child.MainWindowTitle);
        foreach(ToolStripItem i in tray.Items)if(i.Text=="回到桌面")i.PerformClick();
        Until(()=>!(bool)Get(pet,"InHouse")&&pet.Visible&&!(bool)Get(pet,"busy"),16000,"tray back + care reload");
        Ok((int)Get(pet,"Care")==expected,"care persisted");
        tick.Stop();
        face.Offset(-127,-50);Hover(face,101);Hover(face,101.45);
        Ok(glance.Visible,"hover again after island");
        Act(glance,(int)(84*dpi),(int)(181*dpi));tick.Start();Pause(2000);
        Ok((bool)Get(pet,"InHouse")&&!pet.Visible,"glance to island process");
        Call(pet,"Return");
        Until(()=>!(bool)Get(pet,"InHouse")&&pet.Visible&&!(bool)Get(pet,"busy"),16000,"second island return");
        foreach(ToolStripItem i in tray.Items)if(i.Text=="显示额度环")i.PerformClick();
        Ok(!(bool)Get(art,"Badge"),"separate badge switch");
        foreach(ToolStripItem i in tray.Items)if(i.Text=="悬停展开小卡")i.PerformClick();
        Hover(face,121);Hover(face,122);Ok(!glance.Visible,"hover opt out");
        foreach(ToolStripItem i in tray.Items)if(i.Text=="读取本机 Codex 额度")i.PerformClick();
        Ok(!(bool)Get(pet,"CodexOn"),"disconnect codex");
        var sizes=(ToolStripMenuItem)tray.Items[9];
        foreach(ToolStripItem i in tray.Items)if(i.Text=="灵伴大小")sizes=(ToolStripMenuItem)i;
        foreach(ToolStripItem i in sizes.DropDownItems){i.PerformClick();Ok(i.Text.EndsWith(Get(art,"Dip").ToString()),"size "+Get(art,"Dip"));}
        foreach(ToolStripItem i in tray.Items)if(i.Text=="退出灵伴"){i.PerformClick();break;}
        Ok(!pet.Visible,"tray exit");
    }
    [STAThread] static int Main(string[] args){
        string root=AppDomain.CurrentDomain.BaseDirectory;
        if(!root.Contains(@"\qa\")||!root.EndsWith(@"\lingban-harbor\")||!File.Exists(Path.Combine(root,".fixture")))return 3;
        mode=args.Length>0?args[0]:"";
        if(mode!="official"){
            Environment.SetEnvironmentVariable("CODEX_HOME",Path.GetFullPath(@"..\blank-account"));
            Directory.CreateDirectory(@"..\blank-account");
            foreach(string key in new[]{"OPENAI_API_KEY","CODEX_API_KEY","CODEX_ACCESS_TOKEN"})Environment.SetEnvironmentVariable(key,null);
        }
        var program=Assembly.LoadFrom(Path.Combine(root,"Lingban.exe"));
        EventHandler init=null;
        init=delegate{
            if(Application.OpenForms.Count<1)return;
            Application.Idle-=init;
            pet=Application.OpenForms[0];
            pet.BeginInvoke(new Action(delegate{
                try{Run();}catch(Exception e){Failed=true;Console.WriteLine(e);Call(pet,"ExitPet");}
            }));
        };
        Application.Idle+=init;
        program.EntryPoint.Invoke(null,new object[]{new string[0]});
        return Failed?1:0;
    }
}
