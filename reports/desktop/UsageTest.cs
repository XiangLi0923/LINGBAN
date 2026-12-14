using System;
using System.Web.Script.Serialization;
using Map=System.Collections.Generic.Dictionary<string,object>;
static class Probe{
 static void Main(string[] args){
  var j=new JavaScriptSerializer();
  if(Usage.Parse(new Map()).Rows.Count!=0) throw new Exception("empty");
  var test=j.DeserializeObject(@"{""rateLimitsByLimitId"":{""codex"":{""limitId"":""codex"",""primary"":{""usedPercent"":0,""windowDurationMins"":300,""resetsAt"":1900000000},""secondary"":{""usedPercent"":46,""windowDurationMins"":10080}}}}") as Map;
  var u=Usage.Parse(test);
  if(u.Rows.Count!=2||u.Rows[0].Label!="5 小时"||u.Rows[0].Percent!="0%"||u.Rows[1].Next!="重置未提供")throw new Exception("parse");
  if(Usage.Parse(j.DeserializeObject(@"{""rateLimits"":{""limitId"":""unrelated"",""primary"":{""usedPercent"":52}}}") as Map).Rows.Count!=0)throw new Exception("bucket");
  var stale=Usage.Parse(j.DeserializeObject(@"{""rateLimits"":{""limitId"":""codex"",""primary"":{""usedPercent"":10,""resetsAt"":12345}}}") as Map);
  if(!stale.Expired)throw new Exception("stale");
  Console.WriteLine("Empty / zero / multi-window / missing reset / other bucket / stale OK");
  if(args.Length!=1||args[0]!="--official")return;
  u=Usage.Fetch();
  Console.WriteLine(u.Status+" · 已取得的窗口数 "+u.Rows.Count+" · 含重置时间 "+u.Rows.FindAll(r=>r.Reset.HasValue).Count);
 }
}
