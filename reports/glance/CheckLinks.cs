using System;
using System.IO;
using System.Text;
using System.Web.Script.Serialization;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using Map=System.Collections.Generic.Dictionary<string,object>;
static class CheckLinks {
    static void Test(bool b,string label){if(!b)throw new Exception(label);Console.WriteLine("PASS "+label);}
    static Map Json(string s){return new JavaScriptSerializer().DeserializeObject(s.Replace('\'','"')) as Map;}
    [STAThread] static void Main(){
        var root=Path.Combine(Path.GetFullPath("qa"),"link-"+Guid.NewGuid().ToString("N"));
        var first=new LocalDesk(root);
        Test(first.Data.DeepId==""&&first.Data.City==""&&!first.Data.TodoOn&&!first.Data.MeetingOn,"start with no optional providers");
        var fake=new System.Collections.Generic.Dictionary<string,string>();
        var dummy="sk-not_a_live_credential";
        var grant=new BalanceGrant(first,(id,key)=>{fake.Add(id,key);return true;},(id)=>fake.Remove(id));
        string msg;
        Test(!grant.Connect("bad",out msg)&&fake.Count==0,"malformed key never saved");
        Test(grant.Connect(dummy,out msg)&&fake.Count==1,"opt in with mock vault");
        Test(!grant.Connect(dummy,out msg)&&fake.Count==1,"no duplicate credential");
        var w=first.Data.Copy();w.TodoOn=true;w.Todo="TEST-LOCAL-ONLY";w.MeetingOn=true;w.Meeting="fixture";w.MeetTicks=DateTime.Now.AddHours(1).Ticks;w.City="南京";w.ShowMoney=true;
        Test(first.Store(w),"DPAPI encrypt");
        var path=Path.Combine(root,"本机工作.dat");
        var bytes=File.ReadAllBytes(path);
        var raw=Encoding.UTF8.GetString(bytes);
        Test(!raw.Contains(w.Todo)&&!raw.Contains(w.DeepId)&&!raw.Contains(dummy),"no plaintext inside preferences");
        var second=new LocalDesk(root);
        Test(second.Data.Todo==w.Todo&&second.Data.Upcoming.Contains("fixture")&&second.Data.DeepId==w.DeepId&&second.Data.City==w.City,"restore local choices and credential reference");
        var deny=new BalanceGrant(second,(a,b)=>false,id=>false);
        deny.Revoke();
        Test(second.Data.DeepId==w.DeepId,"cannot claim revoke if vault refuses");
        var revoke=new BalanceGrant(second,(a,b)=>false,id=>fake.Remove(id));
        revoke.Revoke();
        var third=new LocalDesk(root);
        Test(fake.Count==0&&third.Data.DeepId==""&&!third.Data.ShowMoney&&third.Data.Todo==w.Todo,"revoke preserves separate channels");
        third.Data.MeetTicks=DateTime.Now.AddMinutes(-5).Ticks;
        Test(third.Data.Upcoming=="","past reminder quiet");
        string rows="{'is_available':false,'balance_infos':[{'currency':'CNY','total_balance':'0.00'},{'currency':'USD','total_balance':'2.0123'}]}";
        var r=Network.ParseBalance(Json(rows));
        Test(r.Ok&&r.Value=="CNY 0.00   USD 2.0123"&&r.Note.Contains("不足"),"zero and currencies as money, not percent");
        foreach(var s in new[]{"{}",rows.Replace("USD","CNY"),rows.Replace("0.00","text"),rows.Replace("USD","EUR"),rows.Replace("balance_infos","fake")}){
            Test(!Network.ParseBalance(Json(s)).Ok,"reject incomplete/unknown amount");
        }
        var weather=Network.ParseWeather(Json("{'current':{'temperature_2m':-1.1,'weather_code':73,'time':'2026-12-15T08:00'}}"),"北京");
        Test(weather.Value.Contains("雪")&&weather.Value.Contains("-1.1"),"negative temperature and snow");
        Test(!Network.ParseWeather(Json("{}"),"北京").Ok,"no invented weather");
        var tampered=Path.Combine(root,"other");
        Directory.CreateDirectory(tampered);
        File.WriteAllBytes(Path.Combine(tampered,"本机工作.dat"),new byte[]{3,4,5});
        var locked=new LocalDesk(tampered);
        Test(locked.Locked&&locked.Data.DeepId==""&&!locked.Store(w),"damaged work archive stops access");
        SynchronizationContext.SetSynchronizationContext(new WindowsFormsSynchronizationContext());
        var feed=new Channel(Source.Deep,5);
        int calls=0;
        Func<CancellationToken,Reading> get=c=>{Interlocked.Increment(ref calls);Thread.Sleep(40);return r;};
        feed.Request(get,delegate{});feed.Request(get,delegate{});
        for(int i=0;i<50&&feed.Busy;i++){Application.DoEvents();Thread.Sleep(12);}
        feed.Request(get,delegate{},true);
        Test(feed.Last.Ok&&calls==1&&!feed.Busy,"dedup and throttle");
        feed.Reset();feed.Request(get,delegate{});feed.Reset();
        Thread.Sleep(100);Application.DoEvents();
        Test(!feed.Last.Ok&&feed.Last.At==default(DateTime),"revoke while fetching discards late result");
    }
}
