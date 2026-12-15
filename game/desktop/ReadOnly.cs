using System;
using System.IO;
using System.Web.Script.Serialization;
using System.Text;
using System.Net;
using System.Collections.Generic;
using System.Globalization;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Threading;
using System.Threading.Tasks;
using Map=System.Collections.Generic.Dictionary<string,object>;

internal enum Measure { Rolling, Money, Bill, Unavailable, Weather }
internal sealed class Source {
    public readonly string Title,Link,Permission;
    public readonly Measure Kind;
    public Source(string title,Measure kind,string permission,string link){
        Title=title;Kind=kind;Permission=permission;Link=link;
    }
    public static readonly Source Codex=new Source("Codex",Measure.Rolling,"本机签名客户端 · 只读额度",Usage.Dashboard);
    public static readonly Source Deep=new Source("DeepSeek",Measure.Money,"只读 API 余额 · 不含聊天额度","https://platform.deepseek.com/");
    public static readonly Source Api=new Source("OpenAI API",Measure.Bill,"账单 · 未授权，不读取","https://platform.openai.com/usage");
    public static readonly Source Chat=new Source("ChatGPT",Measure.Unavailable,"聊天额度 · 未接通","https://chatgpt.com/");
    public static readonly Source Claude=new Source("Claude",Measure.Unavailable,"仅供核对名称 · 未连接","https://claude.ai/settings/usage");
    public static readonly Source Muse=new Source("Meta Muse",Measure.Unavailable,"仅供核对名称 · 未连接","https://ai.meta.com/muse/");
    public static readonly Source Weather=new Source("Open-Meteo",Measure.Weather,"只发所选城市和该城市的公开坐标","https://open-meteo.com/");
}
// One randomly scoped Windows generic credential. No enumeration, no shared login files.
internal static class KeyVault {
    [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)]
    struct Cred {
        internal uint flags,type;
        internal string target,comment;
        internal System.Runtime.InteropServices.ComTypes.FILETIME written;
        internal uint size;
        internal IntPtr blob;
        internal uint persist,attributes;
        internal IntPtr pairs;
        internal string alias,user;
    }
    [DllImport("advapi32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    static extern bool CredWriteW(ref Cred c,uint flags);
    [DllImport("advapi32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    static extern bool CredReadW(string target,uint type,uint flags,out IntPtr ptr);
    [DllImport("advapi32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    static extern bool CredDeleteW(string target,uint type,uint flags);
    [DllImport("advapi32.dll")] static extern void CredFree(IntPtr ptr);
    static string Name(string id){return "Lingban/DeepSeek/"+Guid.ParseExact(id,"N").ToString("N");}
    internal static bool Save(string id,string key){
        var bytes=Encoding.UTF8.GetBytes(key);
        var pin=GCHandle.Alloc(bytes,GCHandleType.Pinned);
        try{
            var cred=new Cred{type=1,target=Name(id),size=(uint)bytes.Length,blob=pin.AddrOfPinnedObject(),persist=2,user="Lingban balance"};
            return CredWriteW(ref cred,0);
        }finally{Array.Clear(bytes,0,bytes.Length);pin.Free();}
    }
    internal static bool Forget(string id){return CredDeleteW(Name(id),1,0)||Marshal.GetLastWin32Error()==1168;}
    internal static string Read(string id){
        IntPtr ptr;
        if(!CredReadW(Name(id),1,0,out ptr))return null;
        try{
            var c=(Cred)Marshal.PtrToStructure(ptr,typeof(Cred));
            if(c.size<1||c.size>512)return null;
            var bytes=new byte[c.size];
            try{Marshal.Copy(c.blob,bytes,0,bytes.Length);return Encoding.UTF8.GetString(bytes);}
            finally{Array.Clear(bytes,0,bytes.Length);}
        }finally{CredFree(ptr);}
    }
}
// Keep the permission transaction separate from HTTP and inject an in-memory store in tests.
internal sealed class BalanceGrant {
    readonly LocalDesk local;
    readonly Func<string,string,bool> put;
    readonly Func<string,bool> remove;
    internal BalanceGrant(LocalDesk l,Func<string,string,bool> write,Func<string,bool> forget){
        local=l;put=write;remove=forget;
    }
    internal bool Connect(string secret,out string result){
        result="未授权。";
        if(local.Locked||local.Data.DeepId!="")return false;
        if(!Network.LooksLikeKey(secret)){result="密钥格式异常。请只在此处输入。";return false;}
        var v=local.Data.Copy();
        v.DeepId=Guid.NewGuid().ToString("N");
        try{
            if(!put(v.DeepId,secret)){result="无法保存本机凭据，未连接。";return false;}
            if(!local.Store(v)){
                result=remove(v.DeepId)?"偏好写入失败，已撤回。":"请在 Windows 凭据管理器移除 Lingban 项。";
                return false;
            }
            result="已授权，仅查询 API 余额。";return true;
        }catch{result="Windows 凭据服务暂不可用。";return false;}
    }
    internal string Revoke(){
        var v=local.Data.Copy();
        if(v.DeepId=="")return "未连接。";
        try{
            if(!remove(v.DeepId))return "凭据移除失败，请重试。";
        }catch{return "Windows 凭据服务不可用，请重试。";}
        v.DeepId="";v.ShowMoney=false;
        return local.Store(v)?"本机密钥已移除。平台密钥仍由官网管理。":"本机密钥已移除，偏好尚未保存。";
    }
}
internal sealed class LocalChoices {
    public string DeepId="",City="",Todo="",Meeting="";
    public bool TodoOn,MeetingOn,ShowMoney;
    public long MeetTicks;
    public bool Done;
    [ScriptIgnore] public string Upcoming {
        get {
            if(!MeetingOn||Meeting==""||MeetTicks<DateTime.Now.Ticks||MeetTicks>DateTime.MaxValue.Ticks)return "";
            return new DateTime(MeetTicks).ToString("MM/dd HH:mm")+"  "+Meeting;
        }
    }
    public LocalChoices Copy(){return (LocalChoices)MemberwiseClone();}
}
// DPAPI protects opt-in notes, times and the random credential reference separately from game saves.
internal sealed class LocalDesk {
    readonly string file;
    static readonly byte[] Purpose=Encoding.UTF8.GetBytes("Lingban.work.1");
    public LocalChoices Data=new LocalChoices();
    public bool Locked;
    public LocalDesk(string folder){
        file=Path.Combine(folder,"本机工作.dat");
        if(!File.Exists(file))return;
        try{
            var plain=ProtectedData.Unprotect(File.ReadAllBytes(file),Purpose,DataProtectionScope.CurrentUser);
            try{
                var v=new JavaScriptSerializer().Deserialize<LocalChoices>(Encoding.UTF8.GetString(plain));
                if(v==null||v.City==null||v.Todo==null||v.Meeting==null||v.DeepId==null)throw new InvalidDataException();
                if(v.DeepId!="")Guid.ParseExact(v.DeepId,"N");
                if(v.City!=""&&Array.IndexOf(Network.Cities,v.City)<0)throw new InvalidDataException();
                Data=v;
            }finally{Array.Clear(plain,0,plain.Length);}
        }catch{Locked=true;}
    }
    public bool Store(LocalChoices next){
        if(Locked)return false;
        try{
            Directory.CreateDirectory(Path.GetDirectoryName(file));
            var raw=Encoding.UTF8.GetBytes(new JavaScriptSerializer().Serialize(next));
            var tmp=file+".writing";
            try{File.WriteAllBytes(tmp,ProtectedData.Protect(raw,Purpose,DataProtectionScope.CurrentUser));}
            finally{Array.Clear(raw,0,raw.Length);}
            if(File.Exists(file))File.Replace(tmp,file,null);else File.Move(tmp,file);
            Data=next;return true;
        }catch{return false;}
    }
}
internal sealed class Reading {
    public string Value="",Note="尚未查询";
    public DateTime At;
    public bool Ok{get{return Value.Length!=0;}}
    public static Reading Bad(string text){return new Reading{Note=text};}
}
internal sealed class Channel {
    public readonly Source Spec;
    public readonly int Minutes;
    public Reading Last=new Reading();
    public bool Busy;
    CancellationTokenSource cancel;
    long lastStart;
    public Channel(Source spec,int minutes){Spec=spec;Minutes=minutes;}
    public void Reset(){
        if(cancel!=null){cancel.Cancel();cancel.Dispose();cancel=null;}
        Busy=false;Last=new Reading();lastStart=0;
    }
    public void Request(Func<CancellationToken,Reading> get,Action repaint,bool manual=false){
        var now=System.Diagnostics.Stopwatch.GetTimestamp();
        double elapsed=(now-lastStart)/(double)System.Diagnostics.Stopwatch.Frequency;
        if(Busy||(lastStart!=0&&elapsed<(manual?30:Last.Ok?Minutes*60:90)))return;
        lastStart=now;
        var thisCall=cancel=new CancellationTokenSource();
        var token=thisCall.Token; Busy=true;
        var dispatcher=TaskScheduler.FromCurrentSynchronizationContext();
        Task.Run(()=>get(token)).ContinueWith(t=>{
            if(cancel!=thisCall)return;
            Last=t.IsFaulted||t.IsCanceled?Reading.Bad("连接失败，请稍后重试"):t.Result;
            Last.At=DateTime.Now;Busy=false;cancel=null;thisCall.Dispose();repaint();
        },dispatcher);
    }
    public string Text{get{return Busy?"正在查询…":Last.Ok?Last.Value:Last.Note;}}
    public string Time{get{return Last.At==default(DateTime)?"":(Last.Ok?"更新 ":"查询 ")+Last.At.ToString("MM/dd HH:mm");}}
    public bool Stale{get{return Last.At!=default(DateTime)&&(DateTime.Now-Last.At).TotalMinutes>=Minutes;}}
}
internal static class Network {
    static Network(){
        if((int)ServicePointManager.SecurityProtocol!=0)ServicePointManager.SecurityProtocol=(SecurityProtocolType)3072;
    }
    public static readonly string[] Cities={"北京","上海","广州","深圳","成都","杭州","武汉","南京","天津","重庆","西安","长沙","苏州","青岛","厦门","福州","郑州","济南","合肥","南昌","昆明","哈尔滨","大连","沈阳","长春","宁波","珠海","石家庄","贵阳","南宁","海口","太原","兰州","乌鲁木齐","拉萨","西宁","银川","呼和浩特","香港","澳门","台北"};
    const string Balance="https://api.deepseek.com/user/balance";
    const string CityApi="https://geocoding-api.open-meteo.com/v1/search?";
    const string WeatherApi="https://api.open-meteo.com/v1/forecast?";
    static readonly CultureInfo Invariant=CultureInfo.InvariantCulture;
    static Map ReadJson(string address,string token,CancellationToken ct){
        ct.ThrowIfCancellationRequested();
        var r=(HttpWebRequest)WebRequest.Create(address);
        r.Method="GET";r.AllowAutoRedirect=false;r.Timeout=8000;r.ReadWriteTimeout=8000;
        r.UserAgent="Lingban-Desktop";r.Accept="application/json";r.KeepAlive=false;
        r.UseDefaultCredentials=false;
        if(token!=null){
            if(address!=Balance)throw new InvalidOperationException();
            r.Headers[HttpRequestHeader.Authorization]="Bearer "+token;
        }
        using(ct.Register(r.Abort))
        using(var response=(HttpWebResponse)r.GetResponse()){
            if(response.StatusCode!=HttpStatusCode.OK)throw new InvalidDataException();
            using(var reader=new StreamReader(response.GetResponseStream(),Encoding.UTF8)){
                var buf=new char[65537];int size=reader.ReadBlock(buf,0,buf.Length);
                if(size==buf.Length)throw new InvalidDataException();
                return new JavaScriptSerializer().DeserializeObject(new string(buf,0,size)) as Map;
            }
        }
    }
    public static bool LooksLikeKey(string s){
        return !String.IsNullOrEmpty(s)&&s.Length<=256&&s.Length>=12&&System.Text.RegularExpressions.Regex.IsMatch(s,@"\Ask-[A-Za-z0-9_-]+\z");
    }
    public static Reading ParseBalance(Map payload){
        var invalid=Reading.Bad("官方未返回可识别的余额");
        object available,rows;
        if(payload==null||!payload.TryGetValue("is_available",out available)||!(available is bool)||
           !payload.TryGetValue("balance_infos",out rows)||!(rows is object[]))return invalid;
        var amounts=new List<string>();var seen=new HashSet<string>();
        foreach(var row in (object[])rows){
            var m=row as Map;object c,v;decimal n;
            if(m==null||!m.TryGetValue("currency",out c)||!m.TryGetValue("total_balance",out v))return invalid;
            var code=c as string;
            if((code!="USD"&&code!="CNY")||!seen.Add(code)||!decimal.TryParse(v as string,NumberStyles.AllowDecimalPoint|NumberStyles.AllowLeadingSign,Invariant,out n))return invalid;
            amounts.Add(code+" "+n.ToString("0.00##########################",Invariant));
        }
        if(amounts.Count==0)return invalid;
        return new Reading{Value=String.Join("   ",amounts),Note=(bool)available?"含赠送及充值 · 无重置周期":"官方标记余额不足 · 无重置周期"};
    }
    public static Reading Money(string id,CancellationToken token){
        try{
            token.ThrowIfCancellationRequested();
            string key=KeyVault.Read(id);
            if(!LooksLikeKey(key))return Reading.Bad("未找到本机凭据，请重新连接");
            return ParseBalance(ReadJson(Balance,key,token));
        }catch(WebException e){
            using(var r=e.Response as HttpWebResponse){
                if(r!=null&&((int)r.StatusCode==401||(int)r.StatusCode==403))return Reading.Bad("授权无效，请重新连接");
                if(r!=null&&(int)r.StatusCode==429)return Reading.Bad("请求受限，请稍后查询");
            }
            return Reading.Bad("余额服务暂不可用");
        }catch{return Reading.Bad("未能核实余额");}
    }
    public static Reading ParseWeather(Map root,string city){
        var invalid=Reading.Bad("天气暂不可用");
        object value;
        if(root==null||!root.TryGetValue("current",out value))return invalid;
        var cur=value as Map;object deg,code,at;
        if(cur==null||!cur.TryGetValue("temperature_2m",out deg)||!cur.TryGetValue("weather_code",out code)||
            !cur.TryGetValue("time",out at)||!(at is string)||!(code is int)||!(deg is decimal||deg is double||deg is int))return invalid;
        double temp=Convert.ToDouble(deg);int n=(int)code;
        if(temp< -100||temp>65||n<0||n>99)return invalid;
        string sky=n==0?"晴":n<3?"少云":n==3?"阴":n==45||n==48?"雾":n>=95?"雷雨":(n>=71&&n<=77)||n==85||n==86?"雪":n>=51?"有降水":"";
        return new Reading{Value=city+"  "+sky+"  "+temp.ToString("0.#")+"℃",Note="当地预报  "+((string)at).Replace("T"," ")};
    }
    public static Reading Weather(string city,CancellationToken token){
        if(Array.IndexOf(Cities,city)<0)return Reading.Bad("未选择城市");
        try{
            var geo=ReadJson(CityApi+"name="+Uri.EscapeDataString(city)+"&count=8&language=zh&format=json",null,token);
            foreach(var result in (object[])geo["results"]){
                var m=(Map)result;
                if(!m.ContainsKey("country_code")||Array.IndexOf(new[]{"CN","HK","MO","TW"},m["country_code"] as string)<0)continue;
                if(((string)m["name"]).TrimEnd('市')!=city)continue;
                string url=WeatherApi+"latitude="+Convert.ToDouble(m["latitude"]).ToString("0.###",Invariant)+"&longitude="+Convert.ToDouble(m["longitude"]).ToString("0.###",Invariant)+"&current=temperature_2m,weather_code&timezone=auto";
                return ParseWeather(ReadJson(url,null,token),city);
            }
            return Reading.Bad("城市未匹配，请改选");
        }catch{return Reading.Bad("天气服务暂不可用");}
    }
}
