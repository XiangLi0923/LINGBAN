using System;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Windows.Forms;

static class LingbanInstaller
{
    const string FolderName = "Lingban-v0.11.0-desktop.3";
    const string ZipRoot = "lingban-harbor/";
    static readonly string[] Files = {
        "Lingban.exe", "Lingban.pck", "bin/LingbanRuntime.exe", "PLAY.txt", "GODOT-LICENSES.txt"
    };

    [STAThread]
    static int Main(string[] args)
    {
        bool unattended = args.Length == 2 && args[0] == "--extract";
        try
        {
            if (unattended)
            {
                Install(Path.GetFullPath(args[1]));
                return 0;
            }
            Application.EnableVisualStyles();
            using (var picker = new FolderBrowserDialog())
            {
                picker.Description = "选择安装位置。安装程序会在所选位置创建 " + FolderName + " 文件夹。";
                picker.SelectedPath = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
                if (picker.ShowDialog() != DialogResult.OK) return 0;
                string target = Path.Combine(picker.SelectedPath, FolderName);
                Install(target);
                string exe = Path.Combine(target, "Lingban.exe");
                if (MessageBox.Show("已安装到\n" + target + "\n\n现在启动灵伴？", "灵伴安装完成", MessageBoxButtons.YesNo, MessageBoxIcon.Information) == DialogResult.Yes)
                    Process.Start(new ProcessStartInfo(exe) { WorkingDirectory = target, UseShellExecute = true });
            }
            return 0;
        }
        catch (Exception err)
        {
            if (!unattended) MessageBox.Show(err.Message, "安装未完成", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }

    static void Install(string target)
    {
        if (Directory.Exists(target) || File.Exists(target))
            throw new IOException("已有同名文件或文件夹。请选一个新的安装位置。");
        string staging = target + ".setup-" + Guid.NewGuid().ToString("N");
        Directory.CreateDirectory(staging);
        try
        {
            using (var resource = Assembly.GetExecutingAssembly().GetManifestResourceStream("LingbanPackage"))
            using (var zip = new ZipArchive(resource, ZipArchiveMode.Read))
            {
                foreach (string relative in Files)
                {
                    var entry = zip.GetEntry(ZipRoot + relative.Replace('\\', '/'));
                    if (entry == null) throw new InvalidDataException("安装包缺少 " + relative);
                    string output = Path.Combine(staging, relative);
                    Directory.CreateDirectory(Path.GetDirectoryName(output));
                    using (Stream data = entry.Open())
                    using (Stream file = new FileStream(output, FileMode.CreateNew))
                        data.CopyTo(file);
                }
            }
            Directory.Move(staging, target);
        }
        catch
        {
            Directory.Delete(staging, true);
            throw;
        }
    }
}
