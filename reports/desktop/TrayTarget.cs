using System;
using System.Windows.Automation;
using System.Runtime.InteropServices;
class TrayTarget{
 [DllImport("user32.dll",CharSet=CharSet.Unicode)]static extern IntPtr FindWindow(string cls,string title);
 [DllImport("user32.dll")]static extern IntPtr SetThreadDpiAwarenessContext(IntPtr v);
 static int Main(string[] args){
  SetThreadDpiAwarenessContext(new IntPtr(-4));
  foreach(var cls in new[]{"TopLevelWindowForOverflowXamlIsland","NotifyIconOverflowWindow","Shell_TrayWnd","OverflowWindow","TopLevelWindowForOverflowXamlIsland2"}){
   var hwnd=FindWindow(cls,null);
   if(hwnd==IntPtr.Zero)continue;
   var root=AutomationElement.FromHandle(hwnd);
   var all=root.FindAll(TreeScope.Descendants,Condition.TrueCondition);
   if(args[0]=="pet")Console.Error.WriteLine(cls+" count "+all.Count);
   foreach(AutomationElement el in all){
    try{
     var name=el.Current.Name??"";
     if(name.StartsWith("灵伴"))Console.Error.WriteLine("found "+el.Current.ClassName+" "+el.Current.BoundingRectangle);
     if(el.Current.IsOffscreen)continue;
     if(args[0]=="more"?(el.Current.AutomationId=="SystemTrayIcon"&&name.Contains("隐藏")||el.Current.AutomationId=="Chevron"||name=="显示隐藏的图标"||name=="Show hidden icons"||name=="显示隐藏图标"):name.StartsWith("灵伴 · ")){
      var r=el.Current.BoundingRectangle;
      if(r.Width>4&&r.Width<120&&r.Height>4&&r.Height<120){
       Console.WriteLine((int)(r.Left+r.Width/2)+" "+(int)(r.Top+r.Height/2));return 0;
      }
     }
    }catch(ElementNotAvailableException){}
   }
  }
  return 1;
 }
}
