using System;
using System.Diagnostics;
using System.IO;
using System.Windows.Forms;

internal static class Launcher
{
    [STAThread]
    private static int Main()
    {
        try
        {
            string root = AppDomain.CurrentDomain.BaseDirectory;
            string script = Path.Combine(root, @"codex\gpt-niang-usage\widget.ps1");
            if (!File.Exists(script)) throw new FileNotFoundException("请从完整安装目录启动 Sol。", script);
            string windows = Environment.GetFolderPath(Environment.SpecialFolder.Windows);
            var info = new ProcessStartInfo(Path.Combine(windows, @"System32\WindowsPowerShell\v1.0\powershell.exe"));
            info.Arguments = "-NoLogo -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + script + "\"";
            info.WorkingDirectory = root;
            info.UseShellExecute = false;
            info.CreateNoWindow = true;
            using (Process child = Process.Start(info))
            {
                if (child.WaitForExit(2500) && child.ExitCode != 0)
                    throw new InvalidOperationException(@"启动失败。可查看 %LOCALAPPDATA%\SolDesktopPet\state\sol-desktop-error.txt。");
            }
            return 0;
        }
        catch (Exception ex)
        {
            MessageBox.Show(ex.Message, "Sol 桌宠", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }
}
