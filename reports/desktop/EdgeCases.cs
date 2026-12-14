using System;
using System.Drawing;
using System.Web.Script.Serialization;
using Map=System.Collections.Generic.Dictionary<string,object>;
class EdgeCases
{
 static void Main(){
  foreach(var area in new[]{new Rectangle(-1920,-500,1920,1050),new Rectangle(1920,0,1440,860),new Rectangle(0,-1080,1920,1080),new Rectangle(0,0,1080,1920)})
   foreach(var p in new[]{new Point(-9000,11000),new Point(7700,-2220),new Point(area.Left+125,area.Bottom-15)}){
    var a=DesktopPet.Clamp(p,area);
    if(!area.Contains(a)||a.Y-258<area.Top||a.X-105<area.Left||a.X+105>area.Right||a!=DesktopPet.Clamp(a,area))throw new Exception("edge");
   }
  Console.WriteLine("12 synthetic working-area clamps OK");
  var parse=new JavaScriptSerializer();
  foreach(var s in new[]{"{}","{\"rateLimits\":{\"limitId\":\"codex\",\"primary\":{\"usedPercent\":null}}}","{\"rateLimits\":{\"limitId\":\"codex\",\"primary\":{\"usedPercent\":-1}}}","{\"rateLimits\":{\"limitId\":\"codex\",\"primary\":{\"usedPercent\":101}}}"}){
   if(Usage.Parse((Map)parse.DeserializeObject(s)).Rows.Count!=0)throw new Exception("invalid quota");
  }
  Console.WriteLine("4 absent/invalid quota payloads OK");
 }
}
