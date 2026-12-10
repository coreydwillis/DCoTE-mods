using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace DCoTE.Studio.Setup
{
    sealed class SetupForm : Form
    {
        readonly TextBox folder = new TextBox { BorderStyle = BorderStyle.None, Dock = DockStyle.Fill };
        readonly TextBox log = new TextBox
        {
            BorderStyle = BorderStyle.None, Dock = DockStyle.Fill, Multiline = true, ReadOnly = true,
            ScrollBars = ScrollBars.Vertical, TabStop = false
        };
        readonly Label statusTitle = new Label { AutoSize = true, UseMnemonic = false };
        readonly Label statusDetail = new Label { AutoSize = true, UseMnemonic = false };
        readonly SetupCheckBox desktop = new SetupCheckBox("Desktop shortcut");
        readonly SetupCheckBox startMenu = new SetupCheckBox("Start menu shortcut");
        readonly SetupButton apply = new SetupButton("Install", true) { Width = 158 };
        readonly SetupButton close = new SetupButton("Close");
        readonly SetupButton remove = new SetupButton("Uninstall");
        readonly SetupButton browse = new SetupButton("Browse") { Glyph = "\uE838" };
        readonly SetupSurface header = new SetupSurface { Height = 96, Radius = 9, Dock = DockStyle.Top };
        readonly SetupSurface folderField = new SetupSurface { Height = 34, Padding = new Padding(9, 8, 9, 5), Dock = DockStyle.Top };
        readonly SetupSurface status = new SetupSurface { AutoSize = true, Padding = new Padding(15, 10, 15, 10), Dock = DockStyle.Top };
        readonly SetupSurface options = new SetupSurface { AutoSize = true, Padding = new Padding(14, 10, 14, 10), Dock = DockStyle.Top };
        readonly SetupSurface logField = new SetupSurface { Height = 136, Padding = new Padding(10), Dock = DockStyle.Top };
        readonly Panel footer = new Panel { Height = 64, Dock = DockStyle.Bottom, Padding = new Padding(12, 15, 20, 0) };
        readonly bool uninstall, register;
        readonly Label optionsLabel, brand, title, version;
        SetupPalette palette;
        bool busy, done, failed, found;

        public SetupForm(string initial, bool lockFolder, bool uninstall, bool desktopOn, bool startMenuOn, bool register)
        {
            SuspendLayout();
            this.uninstall = uninstall;
            this.register = register;
            Text = Installer.Product + " Setup";
            FormBorderStyle = FormBorderStyle.FixedSingle;
            MaximizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            AutoScaleMode = AutoScaleMode.None;
            Font = new Font("Segoe UI", 10);
            ClientSize = new Size(720, 640);
            try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); }
            catch (ArgumentException) { }

            var viewport = new Panel { Dock = DockStyle.Fill, AutoScroll = true, Padding = new Padding(20, 16, 20, 8) };
            var content = new TableLayoutPanel { AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, Dock = DockStyle.Top, ColumnCount = 1 };
            content.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            viewport.Controls.Add(content);
            Controls.Add(viewport);
            Controls.Add(footer);

            header.Margin = new Padding(0, 0, 0, 18);
            brand = new Label { Text = "CALL OF CTHULHU", AutoSize = true, BackColor = Color.Transparent, Font = new Font(Font.FontFamily, 9) };
            title = new Label { Text = Installer.Product, AutoSize = true, BackColor = Color.Transparent, Font = new Font(Font.FontFamily, 21, FontStyle.Bold) };
            version = new Label { Text = "Setup  ·  Version " + Installer.Version, AutoSize = true, BackColor = Color.Transparent };
            var heroText = new TableLayoutPanel { AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, BackColor = Color.Transparent, Location = new Point(22, 13), ColumnCount = 1 };
            foreach (var label in new[] { brand, title, version })
            {
                label.Margin = Padding.Empty;
                AddRow(heroText, label);
            }
            header.Controls.Add(heroText);
            AddRow(content, header);

            AddRow(content, Section("Installation folder"));
            var pathRow = new TableLayoutPanel { AutoSize = true, Dock = DockStyle.Top, ColumnCount = 2, Margin = new Padding(0, 0, 0, 12) };
            pathRow.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            pathRow.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            pathRow.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            folderField.Margin = Padding.Empty;
            folder.Text = initial;
            folder.ReadOnly = lockFolder;
            folder.AccessibleName = "Installation folder";
            folderField.Controls.Add(folder);
            pathRow.Controls.Add(folderField, 0, 0);
            browse.Enabled = !lockFolder;
            browse.Click += (sender, e) => Browse();
            pathRow.Controls.Add(browse, 1, 0);
            AddRow(content, pathRow);

            var noticeStack = new TableLayoutPanel { AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, BackColor = Color.Transparent, Dock = DockStyle.Top, ColumnCount = 1 };
            noticeStack.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            statusTitle.Font = new Font(Font, FontStyle.Bold);
            statusTitle.Margin = new Padding(0, 0, 0, 3);
            statusDetail.Margin = Padding.Empty;
            AddRow(noticeStack, statusTitle);
            AddRow(noticeStack, statusDetail);
            status.Controls.Add(noticeStack);
            status.Margin = new Padding(0, 0, 0, 16);
            status.SizeChanged += (sender, e) => WrapStatus();
            AddRow(content, status);

            optionsLabel = Section("Options");
            AddRow(content, optionsLabel);
            var shortcutRow = new TableLayoutPanel { AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, BackColor = Color.Transparent, Dock = DockStyle.Top, ColumnCount = 2 };
            shortcutRow.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            shortcutRow.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            var shortcutList = new FlowLayoutPanel
            {
                AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, Margin = Padding.Empty,
                FlowDirection = FlowDirection.TopDown, WrapContents = false, Dock = DockStyle.Fill
            };
            desktop.Checked = desktopOn;
            startMenu.Checked = startMenuOn;
            shortcutList.Controls.AddRange(new Control[] { desktop, startMenu });
            shortcutList.Visible = !uninstall && register;
            shortcutRow.Controls.Add(shortcutList, 0, 0);
            remove.Click += async (sender, e) => await Apply(true);
            shortcutRow.Controls.Add(remove, 1, 0);
            options.Margin = new Padding(0, 0, 0, 14);
            options.Controls.Add(shortcutRow);
            AddRow(content, options);
            options.Visible = optionsLabel.Visible = !uninstall && register;

            AddRow(content, Section("Setup log"));
            log.Font = new Font("Consolas", 9);
            log.AccessibleName = "Setup log";
            log.HandleCreated += (sender, e) => { if (palette != null) palette.ApplyScrollBar(log.Handle); };
            logField.Margin = Padding.Empty;
            logField.Controls.Add(log);
            AddRow(content, logField);

            var buttons = new FlowLayoutPanel { Dock = DockStyle.Fill, FlowDirection = FlowDirection.RightToLeft, WrapContents = false };
            close.DialogResult = DialogResult.Cancel;
            close.Click += (sender, e) => Close();
            apply.Click += async (sender, e) => await Apply(uninstall);
            buttons.Controls.AddRange(new Control[] { close, apply });
            footer.Controls.Add(buttons);
            footer.Paint += (sender, e) =>
            {
                using (var line = new Pen(palette.Border))
                    e.Graphics.DrawLine(line, 0, 0, footer.Width, 0);
            };
            AcceptButton = apply;
            CancelButton = close;
            ActiveControl = apply;

            folder.TextChanged += (sender, e) => Describe();
            FormClosing += (sender, e) => { if (busy) e.Cancel = true; };
            Shown += (sender, e) =>
            {
                var screen = Screen.FromControl(this).WorkingArea;
                Size = new Size(Math.Min(Width, screen.Width), Math.Min(Height, screen.Height));
                Location = new Point(screen.Left + (screen.Width - Width) / 2, screen.Top + (screen.Height - Height) / 2);
                WrapStatus();
            };
            ApplyTheme();
            Describe();

            // Scale the logical layout once. Point-size fonts already use the Windows DPI.
            using (var graphics = CreateGraphics())
                Scale(new SizeF(graphics.DpiX / 96f, graphics.DpiY / 96f));
            ResumeLayout(true);
            WrapStatus();
        }

        static void AddRow(TableLayoutPanel stack, Control control)
        {
            int row = stack.RowCount++;
            stack.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            stack.Controls.Add(control, 0, row);
        }

        Label Section(string text)
        {
            return new Label { Text = text, AutoSize = true, Margin = new Padding(0, 0, 0, 7), Font = new Font(Font, FontStyle.Bold) };
        }

        void WrapStatus()
        {
            int width = Math.Max(1, status.ClientSize.Width - status.Padding.Horizontal);
            statusTitle.MaximumSize = statusDetail.MaximumSize = new Size(width, 0);
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            if (palette != null)
                palette.ApplyTitleBar(Handle);
        }

        protected override void WndProc(ref Message m)
        {
            base.WndProc(ref m);
            if ((m.Msg == 0x001A || m.Msg == 0x0015 || m.Msg == 0x031A || m.Msg == 0x0320) && palette != null)
                ApplyTheme();
        }

        void ApplyTheme()
        {
            palette = SetupPalette.Read();
            BackColor = footer.BackColor = palette.Window;
            ForeColor = palette.Text;
            foreach (var button in new[] { apply, close, remove, browse })
                button.Palette = palette;
            desktop.Palette = startMenu.Palette = palette;
            foreach (var card in new[] { folderField, options, logField })
            {
                card.Fill = palette.Field;
                card.Stroke = palette.Border;
            }
            desktop.Parent.BackColor = options.Fill;
            folder.BackColor = log.BackColor = palette.Field;
            folder.ForeColor = log.ForeColor = palette.Text;
            if (log.IsHandleCreated)
                palette.ApplyScrollBar(log.Handle);
            header.Fill = palette.HighContrast ? palette.Window : SetupPalette.Mix(palette.Accent, Color.Black, palette.Dark ? .70 : .78);
            header.GradientEnd = palette.HighContrast ? Color.Empty : Color.FromArgb(16, 16, 16);
            header.Stroke = palette.HighContrast ? palette.Border : Color.Empty;
            title.ForeColor = palette.HighContrast ? palette.Text : Color.White;
            brand.ForeColor = version.ForeColor = palette.HighContrast ? palette.Text : Color.Gainsboro;
            statusTitle.ForeColor = palette.Text;
            statusDetail.ForeColor = palette.Secondary;
            SetStatusColor();
            if (IsHandleCreated)
                palette.ApplyTitleBar(Handle);
            Invalidate(true);
        }

        void SetStatusColor()
        {
            status.Fill = failed ? palette.Error : done || found ? palette.Success : palette.Notice;
            status.Stroke = palette.HighContrast ? palette.Border : Color.Empty;
            status.Invalidate();
        }

        void Browse()
        {
            using (var picker = new FolderBrowserDialog { Description = "Choose the Studio installation folder", SelectedPath = folder.Text })
                if (picker.ShowDialog(this) == DialogResult.OK)
                    folder.Text = picker.SelectedPath;
        }

        void Describe()
        {
            bool managed = false, update = false, valid = true;
            try
            {
                string destination = Installer.Normalize(folder.Text);
                managed = Installer.IsInstalled(destination);
                update = managed || Installer.IsPortableCopy(destination);
            }
            catch (ArgumentException) { valid = false; }
            catch (InvalidOperationException) { valid = false; }
            failed = !valid || uninstall && !managed;
            found = update;
            remove.Visible = managed && !uninstall;
            options.Visible = optionsLabel.Visible = !uninstall && (register || managed);
            apply.Enabled = !failed;
            apply.Text = uninstall ? "Uninstall" : update ? "Update" : "Install";

            if (failed)
                ShowStatus("Check the installation folder", uninstall ? "Choose a folder installed by Studio setup." : "Enter the full path to an installation folder.");
            else if (uninstall)
                ShowStatus("Ready to uninstall", "Remove Studio and its command-line tool. Your projects and settings stay.");
            else if (update)
                ShowStatus(managed ? "Studio installation found" : "Portable copy found",
                    "Update to version " + Installer.Version + ". Your projects and settings stay.");
            else
                ShowStatus("Ready to install", "Setup installs Studio and its command-line tool. To update a portable copy, choose its folder.");
        }

        void ShowStatus(string title, string detail)
        {
            statusTitle.Text = title;
            statusDetail.Text = detail;
            WrapStatus();
            SetStatusColor();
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

            string action = removing ? "Uninstall" : apply.Text;
            bool wasReadOnly = folder.ReadOnly, couldBrowse = browse.Enabled;
            string destination = folder.Text;
            bool desktopOn = desktop.Checked, startMenuOn = startMenu.Checked;
            busy = true;
            found = false;
            folder.ReadOnly = true;
            apply.Enabled = close.Enabled = browse.Enabled = desktop.Enabled = startMenu.Enabled = remove.Enabled = false;
            ShowStatus(action + " in progress", destination);
            log.AppendText(action + " · " + destination + Environment.NewLine);

            try
            {
                await Task.Run(() => Program.Run(destination, removing, desktopOn, startMenuOn, register));
                done = true;
                failed = false;
                ShowStatus(removing ? "Studio was removed" : "Studio is ready to open",
                    removing ? "Your projects and settings are still available." : "Select Open Studio to start using it.");
                log.AppendText(action + " complete." + Environment.NewLine);
                apply.Text = "Open Studio";
                apply.Visible = !removing;
                remove.Visible = false;
            }
            catch (Exception ex)
            {
                log.AppendText(ex.Message + Environment.NewLine);
                Program.Report(ex, false);
                folder.ReadOnly = wasReadOnly;
                browse.Enabled = couldBrowse;
                desktop.Enabled = startMenu.Enabled = true;
                Describe();
                failed = true;
                ShowStatus(action + " did not finish", "See the setup log for details.");
            }
            finally
            {
                busy = false;
                close.Enabled = remove.Enabled = true;
                apply.Enabled = true;
            }
        }
    }
}
