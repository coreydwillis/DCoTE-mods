using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using Microsoft.Win32;

namespace DCoTE.Studio.Setup
{
    sealed class SetupPalette
    {
        public Color Window, Field, Border, Text, Secondary, Accent, AccentText, Notice, Success, Error;
        public bool Dark, HighContrast;

        public static SetupPalette Read()
        {
            bool dark = false;
            Color accent = Color.FromArgb(0, 103, 192);
            try
            {
                using (var key = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"))
                    dark = key != null && Equals(key.GetValue("AppsUseLightTheme"), 0);
                if (dark)
                    accent = Color.FromArgb(76, 194, 255);
                using (var key = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent"))
                {
                    var colors = key == null ? null : key.GetValue("AccentPalette") as byte[];
                    int index = dark ? 4 : 16;
                    if (colors != null && colors.Length >= index + 3)
                        accent = Color.FromArgb(colors[index], colors[index + 1], colors[index + 2]);
                }
            }
            catch (System.Security.SecurityException) { }
            catch (UnauthorizedAccessException) { }

            if (SystemInformation.HighContrast)
                return new SetupPalette
                {
                    HighContrast = true, Dark = SystemColors.Window.GetBrightness() < 0.5f,
                    Window = SystemColors.Window, Field = SystemColors.Window, Border = SystemColors.WindowText,
                    Text = SystemColors.WindowText, Secondary = SystemColors.WindowText,
                    Accent = SystemColors.Highlight, AccentText = SystemColors.HighlightText,
                    Notice = SystemColors.Window, Success = SystemColors.Window, Error = SystemColors.Window
                };

            return new SetupPalette
            {
                Dark = dark,
                Window = dark ? Color.FromArgb(32, 32, 32) : Color.FromArgb(243, 243, 243),
                Field = dark ? Color.FromArgb(43, 43, 43) : Color.FromArgb(251, 251, 251),
                Border = dark ? Color.FromArgb(58, 58, 58) : Color.FromArgb(220, 220, 220),
                Text = dark ? Color.White : Color.FromArgb(26, 26, 26),
                Secondary = dark ? Color.Gainsboro : Color.FromArgb(87, 87, 87),
                Accent = accent, AccentText = dark ? Color.Black : Color.White,
                Notice = dark ? Color.FromArgb(45, 45, 45) : Color.FromArgb(235, 241, 247),
                Success = dark ? Color.FromArgb(30, 57, 35) : Color.FromArgb(223, 246, 221),
                Error = dark ? Color.FromArgb(67, 37, 40) : Color.FromArgb(253, 231, 233)
            };
        }

        [DllImport("dwmapi.dll")]
        static extern int DwmSetWindowAttribute(IntPtr window, int attribute, ref int value, int size);

        [DllImport("uxtheme.dll", CharSet = CharSet.Unicode)]
        static extern int SetWindowTheme(IntPtr window, string application, string idList);

        public void ApplyTitleBar(IntPtr handle)
        {
            int dark = Dark ? 1 : 0;
            if (DwmSetWindowAttribute(handle, 20, ref dark, sizeof(int)) != 0)
                DwmSetWindowAttribute(handle, 19, ref dark, sizeof(int));
            int caption = HighContrast ? -1 : Window.R | Window.G << 8 | Window.B << 16;
            int ink = HighContrast ? -1 : Text.R | Text.G << 8 | Text.B << 16;
            DwmSetWindowAttribute(handle, 35, ref caption, sizeof(int));
            DwmSetWindowAttribute(handle, 36, ref ink, sizeof(int));
        }

        public void ApplyScrollBar(IntPtr handle)
        {
            SetWindowTheme(handle, Dark && !HighContrast ? "DarkMode_Explorer" : "Explorer", null);
        }

        public static int Pixels(Graphics g, int logical) { return Math.Max(1, (int)Math.Round(logical * g.DpiX / 96f)); }

        public static Color Mix(Color a, Color b, double amount)
        {
            return Color.FromArgb((int)(a.R + (b.R - a.R) * amount),
                                  (int)(a.G + (b.G - a.G) * amount),
                                  (int)(a.B + (b.B - a.B) * amount));
        }

        public static GraphicsPath Rounded(Rectangle bounds, int radius)
        {
            int diameter = Math.Min(radius * 2, Math.Min(bounds.Width, bounds.Height));
            var path = new GraphicsPath();
            if (diameter < 2)
                path.AddRectangle(bounds);
            else
            {
                path.AddArc(bounds.Left, bounds.Top, diameter, diameter, 180, 90);
                path.AddArc(bounds.Right - diameter, bounds.Top, diameter, diameter, 270, 90);
                path.AddArc(bounds.Right - diameter, bounds.Bottom - diameter, diameter, diameter, 0, 90);
                path.AddArc(bounds.Left, bounds.Bottom - diameter, diameter, diameter, 90, 90);
                path.CloseFigure();
            }
            return path;
        }
    }

    sealed class SetupSurface : Panel
    {
        public Color Fill { get; set; }
        public Color Stroke { get; set; }
        public Color GradientEnd { get; set; }
        public int Radius { get; set; }

        public SetupSurface()
        {
            DoubleBuffered = true;
            Radius = 6;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            if (Width < 2 || Height < 2)
                return;
            e.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
            var rect = new Rectangle(0, 0, Width - 1, Height - 1);
            using (var path = SetupPalette.Rounded(rect, SetupPalette.Pixels(e.Graphics, Radius)))
            using (Brush brush = GradientEnd.IsEmpty ? (Brush)new SolidBrush(Fill)
                : new LinearGradientBrush(rect, Fill, GradientEnd, LinearGradientMode.Horizontal))
            {
                e.Graphics.FillPath(brush, path);
                if (!Stroke.IsEmpty)
                    using (var pen = new Pen(Stroke))
                        e.Graphics.DrawPath(pen, path);
            }
            base.OnPaint(e);
        }
    }

    sealed class SetupButton : Button
    {
        public SetupPalette Palette { get; set; }
        public bool Primary { get; private set; }
        public string Glyph { get; set; }
        bool hover;

        public SetupButton(string text, bool primary = false)
        {
            Text = text;
            Primary = primary;
            Size = new Size(120, 34);
            Margin = new Padding(8, 0, 0, 0);
            FlatStyle = FlatStyle.Flat;
            DoubleBuffered = true;
        }

        protected override void OnMouseEnter(EventArgs e) { base.OnMouseEnter(e); hover = true; Invalidate(); }
        protected override void OnMouseLeave(EventArgs e) { base.OnMouseLeave(e); hover = false; Invalidate(); }

        protected override void OnPaint(PaintEventArgs e)
        {
            var p = Palette;
            if (p == null || Width < 2 || Height < 2)
            {
                base.OnPaint(e);
                return;
            }
            e.Graphics.Clear(Parent.BackColor);
            e.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
            var fill = Primary && Enabled ? p.Accent : p.Field;
            if (Enabled && hover && !p.HighContrast)
                fill = SetupPalette.Mix(fill, Primary ? p.Window : p.Text, MouseButtons == MouseButtons.Left ? 0.17 : 0.08);
            var ink = !Enabled ? p.Secondary : Primary ? p.AccentText : p.Text;
            var border = Primary && Enabled ? p.Accent : p.Border;
            using (var path = SetupPalette.Rounded(new Rectangle(0, 0, Width - 1, Height - 1), SetupPalette.Pixels(e.Graphics, 5)))
            using (var brush = new SolidBrush(fill))
            using (var pen = new Pen(border))
            {
                e.Graphics.FillPath(brush, path);
                e.Graphics.DrawPath(pen, path);
            }
            var flags = TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine;
            if (string.IsNullOrEmpty(Glyph))
                TextRenderer.DrawText(e.Graphics, Text, Font, ClientRectangle, ink, flags);
            else
            {
                using (var iconFont = new Font("Segoe MDL2 Assets", Font.Size))
                {
                    int iconWidth = TextRenderer.MeasureText(e.Graphics, Glyph, iconFont).Width;
                    int textWidth = TextRenderer.MeasureText(e.Graphics, Text, Font).Width;
                    int gap = SetupPalette.Pixels(e.Graphics, 5);
                    int left = (Width - iconWidth - gap - textWidth) / 2;
                    TextRenderer.DrawText(e.Graphics, Glyph, iconFont, new Rectangle(left, 0, iconWidth, Height), ink, flags);
                    TextRenderer.DrawText(e.Graphics, Text, Font, new Rectangle(left + iconWidth + gap, 0, textWidth, Height), ink, flags);
                }
            }
            if (Focused && ShowFocusCues)
                ControlPaint.DrawFocusRectangle(e.Graphics, Rectangle.Inflate(ClientRectangle, -4, -4), ink, fill);
        }
    }

    sealed class SetupCheckBox : CheckBox
    {
        public SetupPalette Palette { get; set; }

        public SetupCheckBox(string text)
        {
            Text = text;
            AutoSize = true;
            MinimumSize = new Size(0, 28);
            Margin = Padding.Empty;
            DoubleBuffered = true;
        }

        public override Size GetPreferredSize(Size proposedSize)
        {
            return base.GetPreferredSize(proposedSize) + new Size(12, 0);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            var p = Palette;
            if (p == null)
            {
                base.OnPaint(e);
                return;
            }
            e.Graphics.Clear(Parent.BackColor);
            e.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
            int side = SetupPalette.Pixels(e.Graphics, 18);
            var box = new Rectangle(0, (Height - side) / 2, side - 1, side - 1);
            var fill = Checked && Enabled ? p.Accent : p.Field;
            using (var outline = SetupPalette.Rounded(box, SetupPalette.Pixels(e.Graphics, 4)))
            using (var pen = new Pen(Checked && Enabled ? p.Accent : p.Border))
            using (var brush = new SolidBrush(fill))
            {
                e.Graphics.FillPath(brush, outline);
                e.Graphics.DrawPath(pen, outline);
            }
            if (Checked)
                using (var tick = new Pen(Enabled ? p.AccentText : p.Secondary, SetupPalette.Pixels(e.Graphics, 2)))
                {
                    tick.StartCap = tick.EndCap = LineCap.Round;
                    e.Graphics.DrawLines(tick, new[]
                    {
                        new PointF(box.X + side * .23f, box.Y + side * .50f),
                        new PointF(box.X + side * .43f, box.Y + side * .68f),
                        new PointF(box.X + side * .75f, box.Y + side * .33f)
                    });
                }
            int left = side + SetupPalette.Pixels(e.Graphics, 10);
            var textArea = new Rectangle(left, 0, Math.Max(0, Width - left), Height);
            TextRenderer.DrawText(e.Graphics, Text, Font, textArea, Enabled ? p.Text : p.Secondary,
                TextFormatFlags.NoPrefix | TextFormatFlags.SingleLine | TextFormatFlags.VerticalCenter);
            if (Focused && ShowFocusCues)
                ControlPaint.DrawFocusRectangle(e.Graphics, textArea);
        }
    }
}
