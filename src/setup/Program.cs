using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace DCoTE.Studio.Setup
{
    static class Program
    {
        static readonly string LogFile = Path.Combine(Path.GetTempPath(), "DCoTEModStudio_Setup.log");
        const string TemporaryUninstallerPrefix = "DCoTEModStudio_Uninstall-";

        [STAThread]
        static int Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            string exe = Application.ExecutablePath;
            bool uninstall = Has(args, "/uninstall") ||
                             string.Equals(Path.GetFileName(exe), Installer.Uninstaller, StringComparison.OrdinalIgnoreCase);
            bool silent = Has(args, "/silent");
            bool register = !Has(args, "/noregister");
            string from = Value(args, "/dir=");
            try
            {
                if (from == null && uninstall && Installer.IsInstalled(Path.GetDirectoryName(exe)))
                    from = Path.GetDirectoryName(exe);
                string registered = register ? Installer.RegisteredFolder() : null;
                string folder = Installer.Normalize(from ?? registered ?? Installer.DefaultFolder);
                bool managed = Installer.IsInstalled(folder);
                bool desktop = !Has(args, "/nodesktop") &&
                               (!managed || register && Installer.HasShortcut(Environment.SpecialFolder.DesktopDirectory, folder));
                bool startMenu = !Has(args, "/nostartmenu") &&
                                 (!managed || register && Installer.HasShortcut(Environment.SpecialFolder.Programs, folder));

                int parent;
                if (int.TryParse(Value(args, "/wait="), out parent))
                {
                    try
                    {
                        using (var process = Process.GetProcessById(parent))
                            if (!process.WaitForExit(15000))
                                throw new IOException("Studio's uninstaller is still closing. Try again.");
                    }
                    catch (ArgumentException) { } // It already closed.
                }

                if (uninstall && managed &&
                    string.Equals(exe, Path.Combine(folder, Installer.Uninstaller), StringComparison.OrdinalIgnoreCase))
                {
                    // The installed executable is locked until this process exits. Use a small temporary copy
                    // to remove the registered copy along with the other installed files.
                    string temp = Path.Combine(Path.GetTempPath(), TemporaryUninstallerPrefix + Guid.NewGuid().ToString("N") + ".exe");
                    File.Copy(exe, temp);
                    Process.Start(new ProcessStartInfo(temp, string.Join(" ", new[]
                    {
                        "/uninstall", Installer.Quote("/dir=" + folder),
                        "/wait=" + Process.GetCurrentProcess().Id,
                        silent ? "/silent" : "",
                        register ? "" : "/noregister"
                    })) { UseShellExecute = false });
                    return 0;
                }
                if (silent)
                {
                    if (!uninstall && !Has(args, "/install"))
                        throw new InvalidOperationException("Use /install /silent or /uninstall /silent.");
                    Run(folder, uninstall, desktop, startMenu, register);
                }
                else
                {
                    using (var form = new SetupForm(folder, registered != null || uninstall, uninstall, desktop, startMenu, register))
                        Application.Run(form);
                }
                return 0;
            }
            catch (Exception ex)
            {
                Report(ex, silent);
                return 1;
            }
            finally
            {
                if (uninstall && Value(args, "/wait=") != null)
                    RemoveTemporaryCopy(exe);
            }
        }

        static void RemoveTemporaryCopy(string exe)
        {
            string leaf = Path.GetFileName(exe);
            string stem = Path.GetFileNameWithoutExtension(leaf);
            string temp = Path.GetFullPath(Path.GetTempPath()).TrimEnd(Path.DirectorySeparatorChar);
            Guid id;
            if (!string.Equals(Path.GetDirectoryName(exe), temp, StringComparison.OrdinalIgnoreCase) ||
                !string.Equals(Path.GetExtension(leaf), ".exe", StringComparison.OrdinalIgnoreCase) ||
                !stem.StartsWith(TemporaryUninstallerPrefix, StringComparison.Ordinal) ||
                !Guid.TryParseExact(stem.Substring(TemporaryUninstallerPrefix.Length), "N", out id))
                return;

            // Only the generated leaf goes to cmd. The actual temp path is set without shell parsing.
            try
            {
                Process.Start(new ProcessStartInfo(Path.Combine(Environment.SystemDirectory, "cmd.exe"),
                    "/d /c if exist " + leaf + " (\"%SystemRoot%\\System32\\ping.exe\" -n 3 127.0.0.1 >nul & del /q " + leaf + ")")
                {
                    WorkingDirectory = temp,
                    CreateNoWindow = true,
                    UseShellExecute = false
                });
            }
            catch (System.ComponentModel.Win32Exception) { }
        }

        static bool Has(string[] args, string key)
        {
            return args.Any(a => string.Equals(a, key, StringComparison.OrdinalIgnoreCase));
        }

        static string Value(string[] args, string prefix)
        {
            var arg = args.FirstOrDefault(a => a.StartsWith(prefix, StringComparison.OrdinalIgnoreCase));
            return arg == null ? null : arg.Substring(prefix.Length);
        }

        public static void Run(string folder, bool uninstall, bool desktop, bool startMenu, bool register)
        {
            using (var gate = new Mutex(false, @"Local\DCoTEModStudio_Setup"))
            {
                bool held;
                try { held = gate.WaitOne(0); }
                catch (AbandonedMutexException) { held = true; }
                if (!held)
                    throw new InvalidOperationException("Another Studio setup is running. Close it and try again.");
                try
                {
                    if (uninstall) Installer.Uninstall(folder, register);
                    else Installer.Install(folder, desktop, startMenu, register);
                    File.WriteAllText(LogFile, (uninstall ? "Removed " : "Installed ") + folder + Environment.NewLine);
                }
                finally { gate.ReleaseMutex(); }
            }
        }

        public static void Report(Exception ex, bool silent)
        {
            try { File.WriteAllText(LogFile, ex + Environment.NewLine); }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
            if (!silent)
                MessageBox.Show(ex.Message, Installer.Product + " Setup", MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
    }

    sealed class SetupForm : Form
    {
        readonly TextBox folder = new TextBox { Dock = DockStyle.Fill };
        readonly Label instruction = new Label { AutoSize = true, Dock = DockStyle.Fill };
        readonly CheckBox desktop = new CheckBox { Text = "Create a desktop shortcut", AutoSize = true };
        readonly CheckBox startMenu = new CheckBox { Text = "Create a Start menu shortcut", AutoSize = true };
        readonly Button apply = new Button { AutoSize = true };
        readonly Button close = new Button { Text = "Close", AutoSize = true };
        readonly Button remove = new Button { Text = "Uninstall", AutoSize = true };
        readonly Button browse = new Button { Text = "Browse…", AutoSize = true, Dock = DockStyle.Fill };
        readonly bool uninstall, register;
        bool busy, done;

        public SetupForm(string initial, bool lockFolder, bool uninstall, bool desktop, bool startMenu, bool register)
        {
            this.uninstall = uninstall;
            this.register = register;
            Text = Installer.Product + " Setup";
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            AutoScaleMode = AutoScaleMode.Dpi;
            Font = new Font("Segoe UI", 9);
            Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            ClientSize = new Size(570, 294);

            var layout = new TableLayoutPanel { Padding = new Padding(22), Dock = DockStyle.Fill, ColumnCount = 2, RowCount = 6 };
            layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            layout.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 38));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 48));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 34));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 28));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 28));
            layout.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            Controls.Add(layout);
            var title = new Label { Text = Installer.Product, Font = new Font(Font.FontFamily, 18), Dock = DockStyle.Fill };
            layout.Controls.Add(title, 0, 0);
            layout.SetColumnSpan(title, 2);
            layout.Controls.Add(instruction, 0, 1);
            layout.SetColumnSpan(instruction, 2);
            folder.Text = initial;
            folder.ReadOnly = lockFolder;
            folder.AccessibleName = "Studio installation folder";
            folder.TextChanged += (sender, e) => Describe();
            layout.Controls.Add(folder, 0, 2);
            browse.Enabled = !lockFolder;
            browse.Click += (sender, e) =>
            {
                using (var picker = new FolderBrowserDialog { Description = "Choose the Studio installation folder", SelectedPath = folder.Text })
                    if (picker.ShowDialog(this) == DialogResult.OK)
                        folder.Text = picker.SelectedPath;
            };
            layout.Controls.Add(browse, 1, 2);
            this.startMenu.Checked = startMenu;
            this.desktop.Checked = desktop;
            this.startMenu.Visible = this.desktop.Visible = !uninstall && register;
            layout.Controls.Add(this.startMenu, 0, 3);
            layout.Controls.Add(this.desktop, 0, 4);
            var actions = new FlowLayoutPanel { FlowDirection = FlowDirection.RightToLeft, Dock = DockStyle.Fill };
            close.DialogResult = DialogResult.Cancel;
            close.Click += (sender, e) => Close();
            apply.Click += async (sender, e) => await Apply(uninstall);
            remove.Click += async (sender, e) => await Apply(true);
            actions.Controls.Add(close);
            actions.Controls.Add(apply);
            actions.Controls.Add(remove);
            layout.Controls.Add(actions, 0, 5);
            layout.SetColumnSpan(actions, 2);
            AcceptButton = apply;
            CancelButton = close;
            FormClosing += (sender, e) => { if (busy) e.Cancel = true; };
            Describe();
        }

        void Describe()
        {
            bool managed = false, update = false;
            try
            {
                managed = Installer.IsInstalled(folder.Text);
                update = managed || Installer.IsPortableCopy(folder.Text);
            }
            catch (ArgumentException) { }
            remove.Visible = managed && !uninstall;
            apply.Text = uninstall ? "Uninstall" : update ? "Update" : "Install";
            instruction.Text = uninstall
                ? "Remove Studio and its command-line tool. Your projects and settings stay."
                : update
                    ? "Update Studio to version " + Installer.Version + ". Your projects and settings stay."
                    : "Install Studio " + Installer.Version + " and its command-line tool. To update a portable copy, choose its folder.";
        }

        async Task Apply(bool removing)
        {
            if (done)
            {
                try
                {
                    string app = Path.Combine(Installer.Normalize(folder.Text), Installer.Studio);
                    Process.Start(new ProcessStartInfo(app) { WorkingDirectory = Path.GetDirectoryName(app), UseShellExecute = true });
                    Close();
                }
                catch (Exception ex) { Program.Report(ex, false); }
                return;
            }
            if (removing && !uninstall &&
                MessageBox.Show(this, "Remove Studio and its command-line tool? Your projects and settings stay.",
                                Text, MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes)
                return;
            busy = true;
            bool readOnly = folder.ReadOnly, canBrowse = browse.Enabled;
            folder.ReadOnly = true;
            apply.Enabled = close.Enabled = browse.Enabled = desktop.Enabled = startMenu.Enabled = remove.Enabled = false;
            string destination = folder.Text;
            bool desktopOn = desktop.Checked, startMenuOn = startMenu.Checked;
            instruction.Text = removing ? "Removing Studio…" : "Installing Studio…";
            try
            {
                await Task.Run(() => Program.Run(destination, removing, desktopOn, startMenuOn, register));
                done = true;
                instruction.Text = removing ? "Studio was removed. Your projects and settings are still available." : "Studio is ready to open.";
                apply.Text = "Open Studio";
                apply.Visible = !removing;
                remove.Visible = false;
            }
            catch (Exception ex)
            {
                Program.Report(ex, false);
                folder.ReadOnly = readOnly;
                browse.Enabled = canBrowse;
                desktop.Enabled = startMenu.Enabled = true;
                Describe();
            }
            finally
            {
                busy = false;
                close.Enabled = apply.Enabled = remove.Enabled = true;
            }
        }
    }
}
