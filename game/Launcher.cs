using System;
using System.Diagnostics;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Windows.Forms;

internal static class Launcher
{
    [STAThread]
    private static void Main(string[] args)
    {
        string folder = AppDomain.CurrentDomain.BaseDirectory;
        string identifier;
        using (SHA256 hash = SHA256.Create())
        {
            identifier = BitConverter.ToString(hash.ComputeHash(Encoding.UTF8.GetBytes(folder.ToLowerInvariant()))).Replace("-", "");
        }
        bool ownsMutex;
        using (EventWaitHandle show = new EventWaitHandle(false,EventResetMode.AutoReset,"Local\\LingbanCard_" + identifier))
        using (Mutex mutex = new Mutex(true, "Local\\LingbanPrototype_" + identifier, out ownsMutex))
        {
            if (!ownsMutex)
            {
                if(args.Length==0)show.Set();
                return;
            }
            try
            {
                if (args.Length == 0)
                {
                    DesktopPet.Run(folder,show);
                    return;
                }
                if (args.Length != 1 || args[0] != "--smoke") return;
                ProcessStartInfo start = new ProcessStartInfo();
                start.FileName = Path.Combine(folder, "bin", "LingbanRuntime.exe");
                start.Arguments = "--main-pack \"" + Path.Combine(folder, "Lingban.pck") + "\"";
                bool smoke = args.Length == 1 && args[0] == "--smoke";
                if (smoke)
                    start.Arguments += " --quit-after 60 --log-file \"" + Path.Combine(folder, "smoke.log") + "\" -- --qa --island";
                start.WorkingDirectory = folder;
                start.UseShellExecute = false;
                start.EnvironmentVariables["LINGBAN_DATA_PATH"] = Path.Combine(folder, "灵伴存档");
                start.EnvironmentVariables["LINGBAN_LEGACY_PATH"] = Path.GetFullPath(
                    Path.Combine(folder, "..", "lingban-test-0.5", "灵伴存档"));
                using (Process game = Process.Start(start))
                {
                    game.WaitForExit();
                    if (smoke) { Environment.ExitCode = game.ExitCode; return; }
                    if (game.ExitCode != 0)
                    {
                        MessageBox.Show("游戏启动遇到问题。请保留当前文件夹，并告诉工作者出现问题的步骤。", "灵伴");
                    }
                }
            }
            catch (Exception error)
            {
                MessageBox.Show("暂时无法启动游戏，请确认文件已完整解压。\n" + error.Message, "灵伴");
            }
            finally
            {
                mutex.ReleaseMutex();
            }
        }
    }
}
