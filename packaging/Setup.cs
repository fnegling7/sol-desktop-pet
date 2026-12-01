using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Reflection;
using System.Security.Cryptography;
using System.Threading.Tasks;
using System.Windows.Forms;

internal static class Setup
{
    internal const string DataName = "Sol-1.15.4-Transitions.bin";
    internal const long DataBytes = 2138005815L;
    internal static readonly string SourceDirectory = AppDomain.CurrentDomain.BaseDirectory;

    [STAThread]
    private static int Main(string[] args)
    {
        if (args.Length == 2 && args[0] == "--extract")
        {
            try { Extract(args[1], Path.Combine(SourceDirectory, DataName), delegate { }); return 0; }
            catch (Exception ex) { Console.Error.WriteLine(ex.Message); return 1; }
        }
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new SetupWindow());
        return 0;
    }

    internal static void Extract(string destination, string dataFile, Action<int, string> progress)
    {
        string target = Path.GetFullPath(destination).TrimEnd(Path.DirectorySeparatorChar);
        string parent = Path.GetDirectoryName(target);
        if (string.IsNullOrWhiteSpace(parent) || string.IsNullOrWhiteSpace(Path.GetFileName(target)))
            throw new IOException("请选择一个用于安装 Sol 的文件夹。");
        if (Directory.Exists(target) && (Directory.EnumerateFileSystemEntries(target).Any() ||
            (File.GetAttributes(target) & FileAttributes.ReparsePoint) != 0))
            throw new IOException("这个目录已有文件或是目录链接。请选择一个空文件夹，或创建一个新文件夹。");
        if (!File.Exists(dataFile) || new FileInfo(dataFile).Length != DataBytes)
            throw new IOException("动作数据缺失或未下载完整。请检查 " + DataName + "。");
        Directory.CreateDirectory(parent);
        string stage = Path.Combine(parent, ".sol-install-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(stage);
        bool finished = false;
        try
        {
            string prefix = stage + Path.DirectorySeparatorChar;
            var assembly = Assembly.GetExecutingAssembly();
            using (var stream = assembly.GetManifestResourceStream("Sol.Core.zip"))
            using (var zip = new ZipArchive(stream, ZipArchiveMode.Read))
            {
                long bytes = zip.Entries.Sum(entry => entry.Length);
                long done = 0;
                foreach (var entry in zip.Entries)
                {
                    string path = Path.GetFullPath(Path.Combine(stage, entry.FullName.Replace('/', '\\')));
                    if (!path.StartsWith(prefix, StringComparison.OrdinalIgnoreCase))
                        throw new InvalidDataException("安装包内的相对路径无效。");
                    if (entry.FullName.EndsWith("/")) { Directory.CreateDirectory(path); continue; }
                    Directory.CreateDirectory(Path.GetDirectoryName(path));
                    using (var source = entry.Open())
                    using (var output = new FileStream(path, FileMode.CreateNew, FileAccess.Write, FileShare.None))
                        source.CopyTo(output);
                    done += entry.Length;
                    progress((int)(18 * done / Math.Max(1L, bytes)), "正在安装程序、动作和配音…");
                }
            }
            var motionFolder = Directory.CreateDirectory(Path.Combine(stage, @"assets\motion15"));
            string expected;
            using (var reader = new StreamReader(assembly.GetManifestResourceStream("Sol.Transitions.sha256")))
                expected = reader.ReadToEnd().Trim();
            using (var hash = SHA256.Create())
            using (var input = new FileStream(dataFile, FileMode.Open, FileAccess.Read, FileShare.Read, 1024 * 1024, FileOptions.SequentialScan))
            using (var output = new FileStream(Path.Combine(motionFolder.FullName, "links.pack"), FileMode.CreateNew, FileAccess.Write, FileShare.None, 1024 * 1024))
            {
                byte[] buffer = new byte[1024 * 1024];
                int count;
                long copied = 0;
                while ((count = input.Read(buffer, 0, buffer.Length)) != 0)
                {
                    output.Write(buffer, 0, count);
                    hash.TransformBlock(buffer, 0, count, buffer, 0);
                    copied += count;
                    progress(18 + (int)(81 * copied / DataBytes), "正在复制并校验动作过渡…");
                }
                hash.TransformFinalBlock(new byte[0], 0, 0);
                if (!string.Equals(BitConverter.ToString(hash.Hash).Replace("-", ""), expected, StringComparison.OrdinalIgnoreCase))
                    throw new InvalidDataException("动作数据的 SHA-256 校验失败，请重新下载数据文件。");
            }
            if (Directory.Exists(target)) Directory.Delete(target, false);
            Directory.Move(stage, target);
            finished = true;
            progress(100, "安装完成");
        }
        finally
        {
            if (!finished && Directory.Exists(stage) &&
                string.Equals(Path.GetDirectoryName(Path.GetFullPath(stage)), parent, StringComparison.OrdinalIgnoreCase) &&
                Path.GetFileName(stage).StartsWith(".sol-install-", StringComparison.Ordinal) &&
                (File.GetAttributes(stage) & FileAttributes.ReparsePoint) == 0)
                Directory.Delete(stage, true);
        }
    }

    internal static void CreateShortcut(string root)
    {
        dynamic shell = Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
        string menu = Environment.GetFolderPath(Environment.SpecialFolder.Programs);
        dynamic shortcut = shell.CreateShortcut(Path.Combine(menu, "Sol 桌宠.lnk"));
        shortcut.TargetPath = Path.Combine(root, "Sol.exe");
        shortcut.WorkingDirectory = root;
        shortcut.Description = "Sol 桌宠";
        shortcut.Save();
    }
}

internal sealed class SetupWindow : Form
{
    private readonly TextBox directory = new TextBox();
    private readonly Button browse = new Button();
    private readonly Button install = new Button();
    private readonly CheckBox menu = new CheckBox();
    private readonly Label status = new Label();
    private readonly ProgressBar bar = new ProgressBar();
    private bool busy;
    private string installed;

    internal SetupWindow()
    {
        Text = "Sol 桌宠 1.15.4 安装";
        Font = new Font("Microsoft YaHei UI", 9);
        StartPosition = FormStartPosition.CenterScreen;
        ClientSize = new Size(580, 235);
        AutoScaleMode = AutoScaleMode.Font;
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        var heading = new Label { Text = "安装 Sol 桌宠", AutoSize = true, Font = new Font(Font.FontFamily, 15, FontStyle.Bold), Location = new Point(18, 14) };
        var label = new Label { Text = "安装文件夹（约需 2.5 GB 空间）", Location = new Point(20, 55), AutoSize = true };
        directory.SetBounds(22, 80, 444, 27);
        directory.Text = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Programs\SolDesktopPet");
        browse.Text = "浏览…";
        browse.SetBounds(476, 78, 82, 29);
        menu.Text = "在开始菜单创建 Sol 桌宠快捷方式";
        menu.Checked = true;
        menu.SetBounds(21, 115, 360, 26);
        status.AutoSize = false;
        status.SetBounds(20, 153, 540, 23);
        status.Text = "请将安装程序和动作数据文件放在同一文件夹。";
        bar.SetBounds(21, 187, 422, 20);
        install.Text = "安装";
        install.SetBounds(454, 178, 104, 38);
        browse.Click += delegate {
            using (var dialog = new FolderBrowserDialog { Description = "选择安装位置。Sol 将放入其中的 SolDesktopPet 文件夹。" })
                if (dialog.ShowDialog(this) == DialogResult.OK) directory.Text = Path.Combine(dialog.SelectedPath, "SolDesktopPet");
        };
        install.Click += InstallClick;
        FormClosing += delegate(object s, FormClosingEventArgs e) { if (busy) e.Cancel = true; };
        Controls.AddRange(new Control[] { heading, label, directory, browse, menu, status, bar, install });
        AcceptButton = install;
    }

    private async void InstallClick(object sender, EventArgs args)
    {
        if (installed != null)
        {
            Process.Start(new ProcessStartInfo(Path.Combine(installed, "Sol.exe")) { WorkingDirectory = installed });
            Close();
            return;
        }
        string data = Path.Combine(Setup.SourceDirectory, Setup.DataName);
        if (!File.Exists(data))
        {
            using (var dialog = new OpenFileDialog { Title = "选择随安装程序下载的动作数据文件", Filter = "Sol 动作数据 (*.bin)|*.bin", FileName = Setup.DataName })
            {
                if (dialog.ShowDialog(this) != DialogResult.OK) return;
                data = dialog.FileName;
            }
        }
        string target;
        try { target = Path.GetFullPath(directory.Text.Trim()); }
        catch (Exception ex) { MessageBox.Show(this, ex.Message, Text); return; }
        bool addMenu = menu.Checked;
        busy = true;
        install.Enabled = browse.Enabled = directory.Enabled = menu.Enabled = false;
        status.Text = "正在准备安装…";
        var progress = new Progress<Tuple<int, string>>(p => { bar.Value = p.Item1; status.Text = p.Item2; });
        IProgress<Tuple<int, string>> reporter = progress;
        try
        {
            await Task.Run(delegate {
                int last = -1;
                Setup.Extract(target, data, delegate(int percent, string message) {
                    if (percent != last) { last = percent; reporter.Report(Tuple.Create(percent, message)); }
                });
            });
            installed = target;
            if (addMenu)
            {
                try { Setup.CreateShortcut(target); }
                catch (Exception ex) { MessageBox.Show(this, "Sol 已安装。创建开始菜单快捷方式时出现问题：" + ex.Message, Text); }
            }
            install.Text = "启动 Sol";
            status.Text = "安装完成。以后可双击安装目录中的 Sol.exe。";
            bar.Value = 100;
        }
        catch (Exception ex)
        {
            MessageBox.Show(this, ex.Message, "安装未完成", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            browse.Enabled = directory.Enabled = menu.Enabled = true;
            bar.Value = 0;
            status.Text = "请检查安装位置和动作数据后重试。";
        }
        finally { busy = false; install.Enabled = true; }
    }
}
