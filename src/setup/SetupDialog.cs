using System;
using System.Drawing;
using System.Media;
using System.Windows.Forms;

namespace DCoTE.Studio.Setup
{
    // A message or a question in setup's own design, in place of the Windows message box.
    sealed class SetupDialog : Form
    {
        readonly SetupPalette palette = SetupPalette.Read();
        readonly float scale;
        readonly string message;

        public static void ShowError(IWin32Window owner, string text)
        {
            using (var dialog = new SetupDialog(text, null, owner == null))
                dialog.ShowDialog(owner);
        }

        // The button names the action. True when it was chosen.
        public static bool Ask(IWin32Window owner, string text, string action)
        {
            using (var dialog = new SetupDialog(text, action, owner == null))
                return dialog.ShowDialog(owner) == DialogResult.OK;
        }

        SetupDialog(string text, string action, bool alone)
        {
            bool error = action == null;
            message = text;
            using (var graphics = Graphics.FromHwnd(IntPtr.Zero))
                scale = graphics.DpiX / 96f;
            Text = Installer.Product + " Setup";
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = MinimizeBox = false;
            ShowInTaskbar = alone;
            StartPosition = alone ? FormStartPosition.CenterScreen : FormStartPosition.CenterParent;
            AutoScaleMode = AutoScaleMode.None;
            Font = new Font("Segoe UI", 10);
            BackColor = palette.Window;
            ForeColor = palette.Text;
            AccessibleRole = AccessibleRole.Alert;
            AccessibleDescription = text;

            int margin = Px(24), width = Px(460), textLeft = Px(64);
            var red = palette.Dark ? Color.FromArgb(255, 153, 164) : Color.FromArgb(196, 43, 28);
            var icon = new Label
            {
                Text = error ? "" : "", Font = new Font("Segoe MDL2 Assets", 18), AutoSize = true, UseMnemonic = false,
                ForeColor = palette.HighContrast ? palette.Text : error ? red : palette.Accent, Location = new Point(margin - Px(3), margin)
            };
            var body = new Label
            {
                Text = text, Font = Font, AutoSize = true, UseMnemonic = false, Margin = Padding.Empty,
                MaximumSize = new Size(width - margin - textLeft, 0)
            };
            var viewport = new Panel { Location = new Point(textLeft, margin) };
            viewport.Controls.Add(body);
            var size = body.GetPreferredSize(body.MaximumSize);
            int shown = Math.Min(size.Height, Px(360));
            viewport.AutoScroll = size.Height > shown;
            viewport.Size = new Size(body.MaximumSize.Width + (viewport.AutoScroll ? SystemInformation.VerticalScrollBarWidth : 0), shown);
            viewport.HandleCreated += (sender, e) => palette.ApplyScrollBar(viewport.Handle);

            int top = margin + Math.Max(shown, icon.PreferredHeight) + Px(24);
            var ok = AddButton(action ?? "OK", true, DialogResult.OK);
            ok.AccessibleDescription = text;
            AcceptButton = CancelButton = ok;
            int right = width - margin;
            if (!error)
            {
                var cancel = AddButton("Cancel", false, DialogResult.Cancel);
                cancel.Location = new Point(right - cancel.Width, top);
                right = cancel.Left - Px(8);
                CancelButton = cancel;
            }
            ok.Location = new Point(right - ok.Width, top);
            Controls.Add(icon);
            Controls.Add(viewport);
            ClientSize = new Size(width, top + ok.Height + margin);
            ActiveControl = ok;
            Shown += (sender, e) => (error ? SystemSounds.Hand : SystemSounds.Asterisk).Play();
        }

        int Px(int logical) { return (int)Math.Round(logical * scale); }

        SetupButton AddButton(string text, bool primary, DialogResult result)
        {
            var button = new SetupButton(text, primary) { Palette = palette, DialogResult = result };
            button.Size = new Size(Px(button.Width), Px(button.Height));
            Controls.Add(button);
            return button;
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            palette.ApplyTitleBar(Handle);
        }

        // Copies the text, like a Windows message box.
        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (keyData != (Keys.Control | Keys.C))
                return base.ProcessCmdKey(ref msg, keyData);
            try { Clipboard.SetText(message); }
            catch (System.Runtime.InteropServices.ExternalException) { }
            return true;
        }
    }
}
