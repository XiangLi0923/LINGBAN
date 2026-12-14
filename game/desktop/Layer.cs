using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using System.ComponentModel;
using Portrait=Pocket;

// ULW_ALPHA lets Windows hit-test the actual nonzero pixels, including moving paws.
internal abstract class Layer : Form
{
    [StructLayout(LayoutKind.Sequential)] struct Info {
        public int size,width,height;
        public ushort planes,bits;
        public int compression,length,x,y,used,important;
    }
    [StructLayout(LayoutKind.Sequential,Pack=1)] struct Blend {
        public byte op,flags,alpha,format;
    }
    [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr value);
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
    [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr o);
    [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr dc,IntPtr obj);
    [DllImport("gdi32.dll")] static extern IntPtr CreateDIBSection(IntPtr dc,ref Info bi,uint usage,out IntPtr bits, IntPtr section,uint offset);
    [DllImport("user32.dll",SetLastError=true)] static extern bool UpdateLayeredWindow(IntPtr hwnd,IntPtr dst,ref Point where,ref Size sz,IntPtr src,ref Point zero,int key,ref Blend blend,int flags);
    readonly IntPtr dc,dib,previous;
    readonly Bitmap surface;
    protected Layer(){
        FormBorderStyle=FormBorderStyle.None;
        AutoScaleMode=AutoScaleMode.None;
        ShowInTaskbar=false;TopMost=true;
        StartPosition=FormStartPosition.Manual;
        var size=new Size(Portrait.Width,Portrait.Height);
        ClientSize=size;
        dc=CreateCompatibleDC(IntPtr.Zero);
        IntPtr pixels;
        var info=new Info{size=40,width=size.Width,height=-size.Height,planes=1,bits=32};
        dib=CreateDIBSection(dc,ref info,0,out pixels,IntPtr.Zero,0);
        if(dib==IntPtr.Zero)throw new Win32Exception();
        previous=SelectObject(dc,dib);
        surface=new Bitmap(size.Width,size.Height,size.Width*4,PixelFormat.Format32bppPArgb,pixels);
    }
    protected static void EnableDpi(){
        try{SetProcessDpiAwarenessContext(new IntPtr(-4));}catch(EntryPointNotFoundException){SetProcessDPIAware();}
    }
    protected override CreateParams CreateParams{
        get{var cp=base.CreateParams;cp.ExStyle|=0x80000|0x80|0x8000000;return cp;}
    }
    protected override bool ShowWithoutActivation{get{return true;}}
    protected void Draw(Portrait portrait)
    {
        using(var g=Graphics.FromImage(surface)){g.Clear(Color.Transparent);portrait.Paint(g);}
        Point where=Location,origin=Point.Empty;
        Size s=surface.Size;
        var blend=new Blend{alpha=255,format=1};
        if(!UpdateLayeredWindow(Handle,IntPtr.Zero,ref where,ref s,dc,ref origin,0,ref blend,2))
            throw new Win32Exception(Marshal.GetLastWin32Error());
    }
    bool cleaned;
    protected override void Dispose(bool disposing){
        if(disposing&&!cleaned){
            cleaned=true;
            surface.Dispose();SelectObject(dc,previous);DeleteObject(dib);DeleteDC(dc);
        }
        base.Dispose(disposing);
    }
}
