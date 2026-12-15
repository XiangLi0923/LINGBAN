using System;
using System.Drawing;
using System.Windows.Forms;
using System.Diagnostics;

internal sealed class DeskPanel : Form {
    readonly DesktopPet pet;
    readonly LocalDesk local;
    readonly BalanceGrant access;
    readonly Color green=Color.FromArgb(21,83,72),cream=Color.FromArgb(253,250,238);
    TabPage links,work,sources;
    Label status,balance,condition,weather;
    Button codex,drop,submit,done;
    TextBox secret,todo,meet;
    CheckBox pin,todoOn,meetOn,weatherOn;
    ComboBox cities;
    DateTimePicker when;
    bool updating;
    readonly Timer timer=new Timer{Interval=900};
    internal DeskPanel(DesktopPet p){
        pet=p;local=p.Local;
        access=new BalanceGrant(local,KeyVault.Save,KeyVault.Forget);
        Text="灵伴 · 工作与连接";Icon=p.Icon;ShowInTaskbar=true;
        Font=new Font("Microsoft YaHei UI",10f,GraphicsUnit.Point);
        FormBorderStyle=FormBorderStyle.FixedDialog;MaximizeBox=false;MinimizeBox=false;
        StartPosition=FormStartPosition.Manual;TopMost=true;BackColor=cream;
        AutoScaleMode=AutoScaleMode.None;
        SuspendLayout();
        ClientSize=new Size(488,511);
        var tabs=new TabControl{Bounds=new Rectangle(12,12,464,444),Padding=new Point(17,8)};
        Controls.Add(tabs);
        work=new TabPage("今日安排"){BackColor=cream};
        links=new TabPage("额度连接"){BackColor=cream};
        sources=new TabPage("来源说明"){BackColor=cream};
        tabs.TabPages.AddRange(new[]{work,links,sources});
        status=LabelAt(this,14,461,360,42,"");
        Btn(this,379,467,94,"关闭",Close);
        BuildWork();BuildLinks();BuildSources();
        if(local.Locked){tabs.Enabled=false;status.Text="无法解密本机工作数据。已停用连接，保留原文件。";}
        else status.Text="默认不接入手机或日历。Esc 关闭。";
        UpdateText();
        timer.Tick+=delegate{UpdateText();};
        timer.Start();ResumeLayout();
    }
    internal void Fit(float dpi,Rectangle area){
        float scale=Math.Min(dpi,Math.Min((area.Width-48)/488f,(area.Height-76)/511f));
        scale=Math.Max(.82f,scale);
        if(scale!=1f)Scale(new SizeF(scale,scale));
        Font=new Font("Microsoft YaHei UI",13.4f*scale,GraphicsUnit.Pixel);
        foreach(var pane in new[]{work,links,sources})
            foreach(Control control in pane.Controls)
                if(control is Label&&control.Font.Bold)control.Font=new Font(Font,FontStyle.Bold);
        AutoScroll=Height>area.Height;
    }
    protected override bool ProcessCmdKey(ref Message m,Keys key){
        if(key==Keys.Escape){Close();return true;}return base.ProcessCmdKey(ref m,key);
    }
    protected override void Dispose(bool disposing){
        if(disposing){timer.Dispose();if(secret!=null)secret.Clear();}
        base.Dispose(disposing);
    }
    Label LabelAt(Control parent,int x,int y,int width,int h,string text,bool major=false){
        var a=new Label{Text=text,Bounds=new Rectangle(x,y,width,h),ForeColor=green,TextAlign=ContentAlignment.MiddleLeft,AutoEllipsis=true,UseMnemonic=false};
        if(major)a.Font=new Font(Font,FontStyle.Bold);parent.Controls.Add(a);return a;
    }
    Button Btn(Control parent,int x,int y,int width,string label,Action act){
        var b=new Button{Text=label,BackColor=green,ForeColor=Color.White,FlatStyle=FlatStyle.Flat,Bounds=new Rectangle(x,y,width,34),Cursor=Cursors.Hand};
        b.FlatAppearance.BorderSize=0;b.Click+=delegate{act();};parent.Controls.Add(b);return b;
    }
    CheckBox Check(Control p,int x,int y,int width,string label,bool value){
        var a=new CheckBox{Text=label,Checked=value,ForeColor=green,Bounds=new Rectangle(x,y,width,32)};
        p.Controls.Add(a);return a;
    }
    TextBox Input(Control p,int x,int y,int w,int max,string text,string accessible){
        var a=new TextBox{Text=text,MaxLength=max,Bounds=new Rectangle(x,y,w,30),AccessibleName=accessible,ShortcutsEnabled=true};
        p.Controls.Add(a);return a;
    }
    static void Official(Source s){
        try{Process.Start(new ProcessStartInfo(s.Link){UseShellExecute=true});}catch{MessageBox.Show(s.Link);}
    }
    bool Save(LocalChoices v){
        if(!local.Store(v)){status.Text="保存失败，连接没有改变。请检查目录权限。";return false;}
        status.Text="已保存在本机的 Windows 账户下。";return true;
    }
    void BuildWork(){
        var v=local.Data;
        todoOn=Check(work,17,8,260,"桌面待办   ·   只保留一件",v.TodoOn);
        todo=Input(work,19,47,305,40,v.Todo,"本机待办");
        done=Btn(work,335,42,100,"完成",delegate{
            if(!local.Data.TodoOn||local.Data.Todo!=todo.Text.Trim()){status.Text="先保存这条待办。";return;}
            var n=local.Data.Copy();n.Done=!n.Done;
            if(Save(n))UpdateText();
        });
        meetOn=Check(work,17,91,343,"下一场会议或提醒   ·   本机时间",v.MeetingOn);
        meet=Input(work,19,130,202,36,v.Meeting,"下一场会议名称");
        when=new DateTimePicker{Format=DateTimePickerFormat.Custom,CustomFormat="yyyy-MM-dd HH:mm",Bounds=new Rectangle(231,130,204,32),ShowUpDown=true,AccessibleName="会议时间"};
        when.Value=v.MeetTicks>=when.MinDate.Ticks&&v.MeetTicks<=when.MaxDate.Ticks?new DateTime(v.MeetTicks):DateTime.Now.AddMinutes(30);
        work.Controls.Add(when);
        weatherOn=Check(work,17,174,275,"城市天气   ·   不使用定位",v.City!="");
        cities=new ComboBox{Bounds=new Rectangle(19,211,151,31),DropDownStyle=ComboBoxStyle.DropDownList,AccessibleName="手动选择城市"};
        cities.Items.AddRange(Network.Cities);cities.SelectedItem=v.City;work.Controls.Add(cities);
        weather=LabelAt(work,179,200,260,51,"");
        LabelAt(work,17,251,422,59,"启用天气会向 Open-Meteo 发送所选城市和城市坐标。待办与会议仅在本机显示，无消息推送。");
        LabelAt(work,17,310,425,40,"取消勾选并保存即可撤销，对应本机条目会清空。");
        Btn(work,17,354,189,"保存所选项目",ApplyWork);
        Btn(work,218,354,218,"天气来源  ·  Open-Meteo ↗",delegate{Official(Source.Weather);});
        EventHandler ev=delegate{SyncEnabled();};
        todoOn.CheckedChanged+=ev;meetOn.CheckedChanged+=ev;weatherOn.CheckedChanged+=ev;
        SyncEnabled();
    }
    void SyncEnabled(){
        todo.Enabled=todoOn.Checked;
        meet.Enabled=when.Enabled=meetOn.Checked;cities.Enabled=weatherOn.Checked;
    }
    void ApplyWork(){
        var v=local.Data.Copy();
        if(todoOn.Checked&&String.IsNullOrWhiteSpace(todo.Text)){status.Text="请先写一条待办。";return;}
        if(meetOn.Checked&&(String.IsNullOrWhiteSpace(meet.Text)||(when.Value.AddSeconds(-when.Value.Second)<=DateTime.Now&&(!v.MeetingOn||v.Meeting!=meet.Text.Trim()||v.MeetTicks!=when.Value.Ticks)))){status.Text="请填写名称，并选一个未来时间。";return;}
        if(weatherOn.Checked&&cities.SelectedIndex<0){status.Text="请先选择城市。";return;}
        v.TodoOn=todoOn.Checked;v.MeetingOn=meetOn.Checked;
        v.Todo=v.TodoOn?todo.Text.Trim():"";v.Meeting=v.MeetingOn?meet.Text.Trim():"";
        if(v.Todo!=local.Data.Todo)v.Done=false;
        v.MeetTicks=v.MeetingOn?when.Value.AddSeconds(-when.Value.Second).Ticks:0;
        v.City=weatherOn.Checked?(string)cities.SelectedItem:"";
        bool change=local.Data.City!=v.City;
        if(!Save(v))return;
        if(!v.TodoOn)todo.Clear();if(!v.MeetingOn)meet.Clear();if(v.City=="")cities.SelectedIndex=-1;
        if(change)pet.Forecast.Reset();
        pet.SyncTools(false);UpdateText();
    }
    void BuildLinks(){
        LabelAt(links,17,8,272,32,"Codex   ·   滚动额度",true);
        LabelAt(links,17,42,416,34,"只读本机签名客户端的额度。关闭后清空内存读数。");
        codex=Btn(links,298,10,136,"",delegate{pet.AllowCodex();if(pet.CodexOn)pet.Fetch();UpdateText();});
        LabelAt(links,17,87,288,28,"DeepSeek   ·   API 余额",true);
        Btn(links,298,84,136,"官方平台 ↗",delegate{Official(Source.Deep);});
        LabelAt(links,17,120,420,69,"仅访问官方余额接口。API 密钥本身可能有付费权限，灵伴不会调用模型。密钥仅存入本机 Windows 凭据管理器。");
        secret=Input(links,18,198,270,256,"","DeepSeek API 密钥");
        secret.UseSystemPasswordChar=true;
        submit=Btn(links,300,193,134,"授权查余额",Connect);
        balance=LabelAt(links,17,233,420,30,"",true);
        condition=LabelAt(links,17,263,420,40,"");
        pin=Check(links,17,303,410,"悬浮卡优先显示余额，隐藏 Codex 环",local.Data.ShowMoney);
        pin.CheckedChanged+=delegate{
            if(updating)return;
            var v=local.Data.Copy();v.ShowMoney=pin.Checked&&v.DeepId!="";
            Save(v);UpdateText();
        };
        Btn(links,17,351,163,"刷新已连接来源",delegate{pet.Fetch();pet.SyncTools(true);status.Text="同一来源 30 秒内不重复请求。";});
        drop=Btn(links,195,351,240,"撤销并移除本机密钥",Disconnect);
        drop.EnabledChanged+=delegate{drop.BackColor=drop.Enabled?green:Color.FromArgb(221,231,220);};
        submit.EnabledChanged+=delegate{submit.BackColor=submit.Enabled?green:Color.FromArgb(221,231,220);};
    }
    void Connect(){
        var s=secret.Text.Trim();secret.Clear();
        string note;bool ok=access.Connect(s,out note);status.Text=note;
        if(!ok)return;
        pet.Money.Reset();pet.SyncTools(false);UpdateText();
    }
    void Disconnect(){
        pet.Money.Reset();
        status.Text=access.Revoke();
        UpdateText();
    }
    void BuildSources(){
        LabelAt(sources,18,8,420,63,"额度、余额与账单分别显示。只有前两项可连接。网页由你主动打开，灵伴不读取浏览器。",true);
        int y=79;
        foreach(var source in new[]{Source.Codex,Source.Deep,Source.Api,Source.Chat,Source.Claude,Source.Muse}){
            var s=source;
            Btn(sources,17,y,146,s.Title+" ↗",delegate{Official(s);});
            LabelAt(sources,174,y-2,268,43,s.Permission);
            y+=43;
        }
        LabelAt(sources,17,338,420,63,"Muse 与 Cloud 的产品名称待核实。仅提供候选官网。未连接手机、日历或其他应用。");
    }
    void UpdateText(){
        var v=local.Data;bool on=v.DeepId!="";
        updating=true;
        done.Enabled=todoOn.Checked&&v.TodoOn;done.Text=v.Done?"撤回完成":"完成";
        weather.Text=v.City==""?"未启用":pet.Forecast.Text+"\n"+pet.Forecast.Time;
        codex.Text=pet.CodexOn?"停止读取":"启用只读";
        pin.Enabled=drop.Enabled=on;pin.Checked=on&&v.ShowMoney;
        secret.Enabled=submit.Enabled=!on;
        balance.Text=on?(pet.Money.Stale?"过期，等待更新":pet.Money.Text):"未授权   ·   不会读取余额";
        condition.Text=on?pet.Money.Time+"  "+(pet.Money.Last.Ok?pet.Money.Last.Note:""):"输入密钥后点击授权，切勿发送到聊天。";
        updating=false;
    }
}
