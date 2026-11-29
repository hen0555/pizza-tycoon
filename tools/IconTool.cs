// Small image helpers for the Canva GUI tiles (used from PowerShell via Add-Type).
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

public static class IconTool
{
    static Bitmap Copy(Bitmap src)
    {
        var b = new Bitmap(src.Width, src.Height, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(b)) g.DrawImage(src, 0, 0, src.Width, src.Height);
        return b;
    }

    static bool NearWhite(Color c) { return c.R > 222 && c.G > 222 && c.B > 222 && Math.Max(c.R, Math.Max(c.G, c.B)) - Math.Min(c.R, Math.Min(c.G, c.B)) < 30; }

    // flood from the edges through white pixels -> transparent; light fringe next to it fades out
    public static Bitmap KnockOutWhite(Bitmap src)
    {
        var b = Copy(src);
        int w = b.Width, h = b.Height;
        var seen = new bool[w, h];
        var q = new Queue<Point>();
        for (int x = 0; x < w; x++) { q.Enqueue(new Point(x, 0)); q.Enqueue(new Point(x, h - 1)); }
        for (int y = 0; y < h; y++) { q.Enqueue(new Point(0, y)); q.Enqueue(new Point(w - 1, y)); }
        while (q.Count > 0)
        {
            var p = q.Dequeue();
            if (p.X < 0 || p.Y < 0 || p.X >= w || p.Y >= h || seen[p.X, p.Y]) continue;
            var c = b.GetPixel(p.X, p.Y);
            if (!NearWhite(c)) continue;
            seen[p.X, p.Y] = true;
            b.SetPixel(p.X, p.Y, Color.FromArgb(0, 0, 0, 0));
            q.Enqueue(new Point(p.X + 1, p.Y)); q.Enqueue(new Point(p.X - 1, p.Y)); q.Enqueue(new Point(p.X, p.Y + 1)); q.Enqueue(new Point(p.X, p.Y - 1));
        }
        // soften the edge: opaque pixels touching the cleared area keep colour but lose the white
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                if (seen[x, y]) continue;
                bool edge = (x > 0 && seen[x - 1, y]) || (x < w - 1 && seen[x + 1, y]) || (y > 0 && seen[x, y - 1]) || (y < h - 1 && seen[x, y + 1]);
                if (!edge) continue;
                var c = b.GetPixel(x, y);
                int lum = (c.R + c.G + c.B) / 3;
                int a = Math.Max(0, Math.Min(255, (int)((255 - lum) * 1.6)));
                if (lum > 120) b.SetPixel(x, y, Color.FromArgb(a, 20, 24, 44));
            }
        return b;
    }

    public static Rectangle OpaqueBounds(Bitmap b)
    {
        int x0 = b.Width, y0 = b.Height, x1 = -1, y1 = -1;
        for (int y = 0; y < b.Height; y++)
            for (int x = 0; x < b.Width; x++)
                if (b.GetPixel(x, y).A > 40) { x0 = Math.Min(x0, x); y0 = Math.Min(y0, y); x1 = Math.Max(x1, x); y1 = Math.Max(y1, y); }
        return Rectangle.FromLTRB(x0, y0, x1 + 1, y1 + 1);
    }

    public static Bitmap Crop(Bitmap b, Rectangle r, int pad)
    {
        var o = new Bitmap(r.Width + pad * 2, r.Height + pad * 2, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(o)) g.DrawImage(b, new Rectangle(pad, pad, r.Width, r.Height), r, GraphicsUnit.Pixel);
        return o;
    }

    static int Diff(Color a, Color b) { return Math.Abs(a.R - b.R) + Math.Abs(a.G - b.G) + Math.Abs(a.B - b.B); }

    // the tile's background (a smooth gradient) grown from a seed; stops at the dark outlines
    public static bool[,] BackgroundRegion(Bitmap b, int sx, int sy, int step)
    {
        int w = b.Width, h = b.Height;
        var r = new bool[w, h];
        var q = new Queue<Point>();
        q.Enqueue(new Point(sx, sy));
        r[sx, sy] = true;
        while (q.Count > 0)
        {
            var p = q.Dequeue();
            var c = b.GetPixel(p.X, p.Y);
            foreach (var d in new[] { new Point(1, 0), new Point(-1, 0), new Point(0, 1), new Point(0, -1) })
            {
                int nx = p.X + d.X, ny = p.Y + d.Y;
                if (nx < 0 || ny < 0 || nx >= w || ny >= h || r[nx, ny]) continue;
                var n = b.GetPixel(nx, ny);
                if (n.A < 200 || Diff(c, n) > step) continue;
                r[nx, ny] = true;
                q.Enqueue(new Point(nx, ny));
            }
        }
        return r;
    }

    // pixels enclosed by the background region (the picture on the tile)
    public static bool[,] IconMask(Bitmap b, bool[,] bg)
    {
        int w = b.Width, h = b.Height;
        var outside = new bool[w, h];
        var q = new Queue<Point>();
        for (int x = 0; x < w; x++) { q.Enqueue(new Point(x, 0)); q.Enqueue(new Point(x, h - 1)); }
        for (int y = 0; y < h; y++) { q.Enqueue(new Point(0, y)); q.Enqueue(new Point(w - 1, y)); }
        while (q.Count > 0)
        {
            var p = q.Dequeue();
            if (p.X < 0 || p.Y < 0 || p.X >= w || p.Y >= h || outside[p.X, p.Y] || bg[p.X, p.Y]) continue;
            outside[p.X, p.Y] = true;
            q.Enqueue(new Point(p.X + 1, p.Y)); q.Enqueue(new Point(p.X - 1, p.Y)); q.Enqueue(new Point(p.X, p.Y + 1)); q.Enqueue(new Point(p.X, p.Y - 1));
        }
        var m = new bool[w, h];
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
                m[x, y] = !outside[x, y] && !bg[x, y];
        return m;
    }

    // drops mask pieces that touch the tile's outline (its shine / edge), keeping the floating picture
    public static bool[,] KeepFloating(bool[,] mask, bool[,] bg)
    {
        int w = mask.GetLength(0), h = mask.GetLength(1);
        var done = new bool[w, h];
        var keep = new bool[w, h];
        for (int sy = 0; sy < h; sy++)
            for (int sx = 0; sx < w; sx++)
            {
                if (!mask[sx, sy] || done[sx, sy]) continue;
                var comp = new List<Point>();
                bool touches = false;
                var q = new Queue<Point>(); q.Enqueue(new Point(sx, sy)); done[sx, sy] = true;
                while (q.Count > 0)
                {
                    var p = q.Dequeue(); comp.Add(p);
                    foreach (var d in new[] { new Point(1, 0), new Point(-1, 0), new Point(0, 1), new Point(0, -1) })
                    {
                        int nx = p.X + d.X, ny = p.Y + d.Y;
                        if (nx < 0 || ny < 0 || nx >= w || ny >= h) { touches = true; continue; }
                        if (mask[nx, ny]) { if (!done[nx, ny]) { done[nx, ny] = true; q.Enqueue(new Point(nx, ny)); } }
                        else if (!bg[nx, ny]) touches = true;
                    }
                }
                if (!touches && comp.Count > 40) foreach (var p in comp) keep[p.X, p.Y] = true;
            }
        return keep;
    }

    public static void DrawCash(Graphics g, float cx, float cy, float W)
    {
        float H = W * 0.5f;
        for (int k = 2; k >= 0; k--)
        {
            float ox = cx - W / 2 + k * W * 0.04f, oy = cy - H / 2 - k * H * 0.16f;
            var p = RoundRect(ox, oy, W, H, H * 0.12f);
            using (var br = new LinearGradientBrush(new RectangleF(ox, oy, W, H), Color.FromArgb(255, 120, 214, 110), Color.FromArgb(255, 60, 160, 70), 90f))
                Outlined(g, p, br, W * 0.05f);
            if (k == 0)
            {
                var inner = RoundRect(ox + W * 0.08f, oy + H * 0.14f, W * 0.84f, H * 0.72f, H * 0.08f);
                using (var pen = new Pen(Color.FromArgb(255, 40, 120, 55), W * 0.025f)) g.DrawPath(pen, inner);
                var seal = new GraphicsPath(); seal.AddEllipse(ox + W / 2 - H * 0.28f, oy + H / 2 - H * 0.28f, H * 0.56f, H * 0.56f);
                using (var br = new SolidBrush(Color.FromArgb(255, 150, 230, 140))) Outlined(g, seal, br, W * 0.025f);
                Dollar(g, ox + W / 2, oy + H / 2, H * 0.42f, Color.FromArgb(255, 30, 110, 45));
            }
        }
        // a gold coin in front
        float cr = H * 0.42f, ccx = cx + W * 0.36f, ccy = cy + H * 0.36f;
        var coin = new GraphicsPath(); coin.AddEllipse(ccx - cr, ccy - cr, 2 * cr, 2 * cr);
        using (var br = new LinearGradientBrush(new RectangleF(ccx - cr, ccy - cr, 2 * cr, 2 * cr), Color.FromArgb(255, 255, 228, 90), Color.FromArgb(255, 238, 160, 20), 90f))
            Outlined(g, coin, br, W * 0.05f);
        using (var pen = new Pen(Color.FromArgb(255, 210, 130, 20), W * 0.02f)) g.DrawEllipse(pen, ccx - cr * 0.72f, ccy - cr * 0.72f, cr * 1.44f, cr * 1.44f);
        Dollar(g, ccx, ccy, cr * 1.0f, Color.FromArgb(255, 190, 110, 10));
    }

    static void Dollar(Graphics g, float x, float y, float size, Color c)
    {
        using (var f = new Font("Arial Black", size, FontStyle.Bold, GraphicsUnit.Pixel))
        using (var br = new SolidBrush(c))
        using (var sf = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center })
            g.DrawString("$", f, br, x, y + size * 0.04f, sf);
    }

    static GraphicsPath RoundRect(float x, float y, float w, float h, float r)
    {
        var p = new GraphicsPath();
        p.AddArc(x, y, 2 * r, 2 * r, 180, 90); p.AddArc(x + w - 2 * r, y, 2 * r, 2 * r, 270, 90);
        p.AddArc(x + w - 2 * r, y + h - 2 * r, 2 * r, 2 * r, 0, 90); p.AddArc(x, y + h - 2 * r, 2 * r, 2 * r, 90, 90);
        p.CloseFigure();
        return p;
    }

    // just the picture, on transparent
    public static Bitmap ExtractIcon(Bitmap b, bool[,] mask)
    {
        var o = new Bitmap(b.Width, b.Height, PixelFormat.Format32bppArgb);
        for (int y = 0; y < b.Height; y++)
            for (int x = 0; x < b.Width; x++)
                if (mask[x, y]) o.SetPixel(x, y, b.GetPixel(x, y));
        return o;
    }

    // the tile with the picture painted over by the background colour of each row, then re-tinted
    public static Bitmap BlankTile(Bitmap b, bool[,] bg, bool[,] icon, float hueShift, float satMul)
    {
        var o = Copy(b);
        for (int y = 0; y < b.Height; y++)
        {
            int n = 0; long sr = 0, sg = 0, sb = 0;
            for (int x = 0; x < b.Width; x++) if (bg[x, y]) { var c = b.GetPixel(x, y); sr += c.R; sg += c.G; sb += c.B; n++; }
            if (n == 0) continue;
            var avg = Color.FromArgb(255, (int)(sr / n), (int)(sg / n), (int)(sb / n));
            for (int x = 0; x < b.Width; x++)
                if (icon[x, y]) o.SetPixel(x, y, avg);
        }
        // recolour the background (and the painted-over picture) only; the outline stays navy
        for (int y = 0; y < b.Height; y++)
            for (int x = 0; x < b.Width; x++)
                if (bg[x, y] || icon[x, y]) o.SetPixel(x, y, Shift(o.GetPixel(x, y), hueShift, satMul));
        return o;
    }

    static Color Shift(Color c, float dh, float sm)
    {
        float h = c.GetHue(), s = c.GetSaturation(), l = c.GetBrightness();
        h = (h + dh + 360f) % 360f; s = Math.Min(1f, s * sm);
        return FromHsl(c.A, h, s, l);
    }

    static Color FromHsl(int a, float h, float s, float l)
    {
        float c = (1 - Math.Abs(2 * l - 1)) * s, x = c * (1 - Math.Abs((h / 60f) % 2 - 1)), m = l - c / 2;
        float r = 0, g = 0, bl = 0;
        if (h < 60) { r = c; g = x; } else if (h < 120) { r = x; g = c; } else if (h < 180) { g = c; bl = x; }
        else if (h < 240) { g = x; bl = c; } else if (h < 300) { r = x; bl = c; } else { r = c; bl = x; }
        return Color.FromArgb(a, Clamp((r + m) * 255), Clamp((g + m) * 255), Clamp((bl + m) * 255));
    }
    static int Clamp(float v) { return Math.Max(0, Math.Min(255, (int)Math.Round(v))); }

    // ---------------------------------------------------------------- drawn pictures (same outline style)
    static readonly Color NAVY = Color.FromArgb(255, 24, 28, 52);

    static void Outlined(Graphics g, GraphicsPath p, Brush fill, float ow)
    {
        using (var pen = new Pen(NAVY, ow) { LineJoin = LineJoin.Round }) g.DrawPath(pen, p);
        g.FillPath(fill, p);
    }

    public static void DrawGear(Graphics g, float cx, float cy, float R, int teeth)
    {
        var p = new GraphicsPath();
        var pts = new List<PointF>();
        for (int k = 0; k < teeth * 4; k++)
        {
            double a = k / (double)(teeth * 4) * Math.PI * 2 - Math.PI / 2;
            float r = (k % 4 == 1 || k % 4 == 2) ? R : R * 0.76f;
            pts.Add(new PointF(cx + (float)Math.Cos(a) * r, cy + (float)Math.Sin(a) * r));
        }
        p.AddPolygon(pts.ToArray());
        using (var br = new LinearGradientBrush(new RectangleF(cx - R, cy - R, 2 * R, 2 * R), Color.FromArgb(255, 255, 196, 70), Color.FromArgb(255, 238, 120, 20), 90f))
            Outlined(g, p, br, R * 0.14f);
        var hub = new GraphicsPath(); hub.AddEllipse(cx - R * 0.36f, cy - R * 0.36f, R * 0.72f, R * 0.72f);
        using (var br = new SolidBrush(Color.FromArgb(255, 40, 52, 96))) Outlined(g, hub, br, R * 0.1f);
        // shine
        using (var pen = new Pen(Color.FromArgb(150, 255, 255, 255), R * 0.08f) { StartCap = LineCap.Round, EndCap = LineCap.Round })
            g.DrawArc(pen, cx - R * 0.62f, cy - R * 0.62f, R * 1.24f, R * 1.24f, 200, 70);
    }

    public static void DrawPizza(Graphics g, float cx, float cy, float R)
    {
        var crust = new GraphicsPath(); crust.AddEllipse(cx - R, cy - R, 2 * R, 2 * R);
        using (var br = new LinearGradientBrush(new RectangleF(cx - R, cy - R, 2 * R, 2 * R), Color.FromArgb(255, 246, 190, 105), Color.FromArgb(255, 214, 140, 60), 90f))
            Outlined(g, crust, br, R * 0.1f);
        using (var br = new SolidBrush(Color.FromArgb(255, 222, 70, 40))) g.FillEllipse(br, cx - R * 0.84f, cy - R * 0.84f, R * 1.68f, R * 1.68f);
        using (var br = new SolidBrush(Color.FromArgb(255, 255, 214, 92))) g.FillEllipse(br, cx - R * 0.76f, cy - R * 0.76f, R * 1.52f, R * 1.52f);
        // slice lines
        using (var pen = new Pen(Color.FromArgb(160, 214, 150, 60), R * 0.04f))
            for (int k = 0; k < 4; k++) { double a = k * Math.PI / 4; g.DrawLine(pen, cx - (float)Math.Cos(a) * R * 0.76f, cy - (float)Math.Sin(a) * R * 0.76f, cx + (float)Math.Cos(a) * R * 0.76f, cy + (float)Math.Sin(a) * R * 0.76f); }
        var peps = new[] { new PointF(0, 0), new PointF(0.45f, 0.1f), new PointF(-0.4f, 0.25f), new PointF(0.12f, -0.48f), new PointF(-0.25f, -0.38f), new PointF(0.3f, 0.45f), new PointF(-0.1f, 0.5f), new PointF(0.5f, -0.25f) };
        foreach (var pp in peps)
        {
            var e = new GraphicsPath(); float r = R * 0.15f;
            e.AddEllipse(cx + pp.X * R - r, cy + pp.Y * R - r, 2 * r, 2 * r);
            using (var br = new SolidBrush(Color.FromArgb(255, 196, 40, 40))) Outlined(g, e, br, R * 0.045f);
        }
        using (var br = new SolidBrush(Color.FromArgb(255, 70, 160, 60)))
            foreach (var pp in new[] { new PointF(0.25f, -0.05f), new PointF(-0.2f, 0.05f), new PointF(-0.05f, 0.28f) })
                g.FillEllipse(br, cx + pp.X * R - R * 0.07f, cy + pp.Y * R - R * 0.045f, R * 0.14f, R * 0.09f);
        // shine on the crust
        using (var pen = new Pen(Color.FromArgb(140, 255, 255, 255), R * 0.06f) { StartCap = LineCap.Round, EndCap = LineCap.Round })
            g.DrawArc(pen, cx - R * 0.92f, cy - R * 0.92f, R * 1.84f, R * 1.84f, 205, 60);
    }

    public static void DrawStar(Graphics g, float cx, float cy, float R)
    {
        var pts = new PointF[10];
        for (int k = 0; k < 10; k++)
        {
            double a = -Math.PI / 2 + k * Math.PI / 5; float r = k % 2 == 0 ? R : R * 0.45f;
            pts[k] = new PointF(cx + (float)Math.Cos(a) * r, cy + (float)Math.Sin(a) * r);
        }
        var p = new GraphicsPath(); p.AddPolygon(pts);
        using (var br = new LinearGradientBrush(new RectangleF(cx - R, cy - R, 2 * R, 2 * R), Color.FromArgb(255, 255, 230, 90), Color.FromArgb(255, 245, 170, 20), 90f))
            Outlined(g, p, br, R * 0.16f);
    }

    public static Graphics Canvas(Bitmap b)
    {
        var g = Graphics.FromImage(b);
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.InterpolationMode = InterpolationMode.HighQualityBicubic;
        g.PixelOffsetMode = PixelOffsetMode.HighQuality;
        return g;
    }
}
