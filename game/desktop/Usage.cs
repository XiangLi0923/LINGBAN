using System;
using System.Diagnostics;
using System.Text;
using System.IO;
using System.Collections.Generic;
using System.Globalization;
using System.Threading;
using System.Web.Script.Serialization;
using Map = System.Collections.Generic.Dictionary<string,object>;

// Deliberately no login, thread, generation, purchase or credit-consumption RPCs.
internal sealed class Usage
{
    public const string Dashboard = "https://chatgpt.com/codex/settings/usage";
    public string Status = "尚未读取";
    public sealed class Window
    {
        public string Label;
        public double Used;
        public DateTime? Reset;
        public string Percent { get { return Used.ToString("0.##",CultureInfo.InvariantCulture)+"%"; } }
        public string Next { get { return Reset.HasValue ? Reset.Value.ToString("MM/dd HH:mm")+" 重置" : "重置未提供"; } }
    }
    public readonly List<Window> Rows = new List<Window>();
    public DateTime Checked;
    public bool Expired { get { return Rows.Exists(w=>w.Reset.HasValue&&w.Reset.Value<=DateTime.Now); } }
    public static ProcessStartInfo Pipe(string file, string args)
    {
        var s = new ProcessStartInfo(file,args);
        s.UseShellExecute=false;
        s.RedirectStandardInput=s.RedirectStandardOutput=s.RedirectStandardError=true;
        s.CreateNoWindow=true;
        s.StandardOutputEncoding=Encoding.UTF8;
        s.WorkingDirectory=Environment.GetFolderPath(Environment.SpecialFolder.System);
        return s;
    }
    static string OfficialClient(CancellationToken cancel)
    {
        // Use only the installed, publisher-signed app, never a project-relative command.
        const string script = @"$ErrorActionPreference='Stop'
[Console]::OutputEncoding=New-Object System.Text.UTF8Encoding($false)
$f=(Get-Command codex.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if(!$f){$root=(Get-AppxPackage -Name OpenAI.Codex | Select-Object -First 1).InstallLocation
if($root){$f=Join-Path $root 'app\resources\codex.exe'}}
if($f){$s=Get-AuthenticodeSignature -LiteralPath $f
if($s.Status -eq 'Valid' -and $s.SignerCertificate.Subject -match '(^|, )O=\x22?OpenAI( OpCo)?, LLC\x22?(,|$)'){[Console]::WriteLine($f)}}";
        var ps=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System),@"WindowsPowerShell\v1.0\powershell.exe");
        var probe=Pipe(ps,"-NoLogo -NoProfile -NonInteractive -Command \""+script.Replace("\r","").Replace("\n",";")+"\"");
        probe.EnvironmentVariables["PSModulePath"]=Path.Combine(Path.GetDirectoryName(ps),"Modules");
        using(var p=Process.Start(probe))
        using(cancel.Register(()=>Stop(p)))
        {
            p.StandardInput.Close();
            p.BeginErrorReadLine();
            if(!p.WaitForExit(12000)){ Stop(p); return null; }
            var file=p.StandardOutput.ReadToEnd().Trim();
            return Path.IsPathRooted(file) && Path.GetFileName(file).Equals("codex.exe",StringComparison.OrdinalIgnoreCase) && File.Exists(file)?file:null;
        }
    }
    static void Stop(Process p)
    {
        try { if(!p.HasExited) p.Kill(); } catch {}
    }
    static object Get(Map m,string k)
    {
        object v;
        return m!=null && m.TryGetValue(k,out v)?v:null;
    }
    static bool Number(object o)
    {
        return o is int || o is long || o is double || o is decimal;
    }
    public static Usage Parse(Map result)
    {
        var u=new Usage{Checked=DateTime.Now, Status="官方未返回可读额度"};
        var bucket=Get(Get(result,"rateLimitsByLimitId") as Map,"codex") as Map;
        if(bucket==null) bucket=Get(result,"rateLimits") as Map;
        if(bucket==null || !String.Equals(Get(bucket,"limitId") as string,"codex",StringComparison.OrdinalIgnoreCase))return u;
        foreach(var key in new[]{"primary","secondary"})
        {
            var w=Get(bucket,key) as Map;
            object pct=Get(w,"usedPercent"),mins=Get(w,"windowDurationMins"),reset=Get(w,"resetsAt");
            if(!Number(pct))continue;
            double used=Convert.ToDouble(pct);
            if(used<0||used>100||Double.IsNaN(used))continue;
            var m=Number(mins)?Convert.ToInt64(mins):0;
            var label=m<=0?(key=="primary"?"主额度":"附加额度"):m==10080?"每周":m%1440==0?(m/1440)+" 天":m%60==0?(m/60)+" 小时":m+" 分钟";
            DateTime? next=null;
            if(Number(reset)){
                long ts=Convert.ToInt64(reset);
                if(ts>0 && ts<253402214400L) next=new DateTime(1970,1,1,0,0,0,DateTimeKind.Utc).AddSeconds(ts).ToLocalTime();
            }
            u.Rows.Add(new Window{Label=label,Used=used,Reset=next});
        }
        if(u.Rows.Count>0)u.Status="官方返回";
        return u;
    }
    static Map Response(Process p,int id,Stopwatch clock)
    {
        const int Deadline=23500;
        var json=new JavaScriptSerializer();
        while(clock.ElapsedMilliseconds<Deadline)
        {
            var read=p.StandardOutput.ReadLineAsync();
            if(!read.Wait(Math.Max(1,Deadline-(int)clock.ElapsedMilliseconds))||read.Result==null)break;
            var msg=json.DeserializeObject(read.Result) as Map;
            if(msg!=null && !msg.ContainsKey("method") && Get(msg,"id") is int && (int)msg["id"]==id)
                return Get(msg,"result") as Map;
        }
        return null;
    }
    public static Usage Fetch(CancellationToken cancel=default(CancellationToken))
    {
        var u=new Usage{Status="无法读取，请查看官网"};
        try{
            cancel.ThrowIfCancellationRequested();
            string client=OfficialClient(cancel);
            cancel.ThrowIfCancellationRequested();
            if(client==null){u.Status="未找到可验证的本机 Codex";return u;}
            using(var p=Process.Start(Pipe(client,"app-server")))
            using(cancel.Register(()=>Stop(p)))
            {
                try {
                    p.BeginErrorReadLine();
                    var clock=Stopwatch.StartNew();
                    // The desktop host can choose UTF-8 with a BOM. A JSON-RPC line must start with '{'.
                    var writer=new StreamWriter(p.StandardInput.BaseStream,new UTF8Encoding(false));
                    writer.AutoFlush=true;
                    // .NET Framework enables AutoFlush before returning the process. If the
                    // framework has emitted a preamble, end that line before the first RPC.
                    if(p.StandardInput.Encoding.GetPreamble().Length!=0)writer.WriteLine();
                    writer.WriteLine(@"{""method"":""initialize"",""id"":1,""params"":{""clientInfo"":{""name"":""lingban_desktop"",""title"":""Lingban"",""version"":""0.11.0""}}}");
                    if(Response(p,1,clock)==null)return u;
                    cancel.ThrowIfCancellationRequested();
                    writer.WriteLine(@"{""method"":""initialized"",""params"":{}}");
                    writer.WriteLine(@"{""method"":""account/rateLimits/read"",""id"":2}");
                    var result=Response(p,2,clock);
                    if(result!=null)return Parse(result);
                    u.Status=clock.ElapsedMilliseconds>=23450?"查询超时，可打开官网":"未读到额度，请检查登录或网络";
                }finally{
                    try{p.StandardInput.BaseStream.Close();}catch{}
                    if(!p.WaitForExit(900))Stop(p);
                }
            }
        }catch{u.Status="本机接口不可用，请查看官网";}
        finally{u.Checked=DateTime.Now;}
        return u;
    }
}
