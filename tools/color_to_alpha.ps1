param(
    [Parameter(Mandatory = $true)][string]$InputDir,
    [Parameter(Mandatory = $true)][string]$OutputDir
)

Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class ColorToAlpha
{
    static byte[] Read(Bitmap bitmap)
    {
        Rectangle rect = new Rectangle(0, 0, bitmap.Width, bitmap.Height);
        BitmapData data = bitmap.LockBits(rect, ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        byte[] pixels = new byte[data.Stride * bitmap.Height];
        Marshal.Copy(data.Scan0, pixels, 0, pixels.Length);
        bitmap.UnlockBits(data);
        return pixels;
    }

    public static int Convert(string inputPath, string outputPath)
    {
        using (Bitmap source = new Bitmap(inputPath))
        using (Bitmap result = new Bitmap(source.Width, source.Height, PixelFormat.Format32bppArgb))
        {
            byte[] pixels = Read(source);
            double[] background = { pixels[0], pixels[1], pixels[2] };
            int transparent = 0;
            for (int i = 0; i < pixels.Length; i += 4)
            {
                double alpha = 0.0;
                for (int c = 0; c < 3; c++)
                {
                    double value = pixels[i + c];
                    if (value < background[c])
                    {
                        alpha = Math.Max(alpha, (background[c] - value) / background[c]);
                    }
                }
                if (alpha <= 0.0)
                {
                    pixels[i] = 0; pixels[i + 1] = 0; pixels[i + 2] = 0; pixels[i + 3] = 0;
                    transparent++;
                    continue;
                }
                for (int c = 0; c < 3; c++)
                {
                    double restored = (pixels[i + c] - background[c] * (1.0 - alpha)) / alpha;
                    pixels[i + c] = (byte)Math.Max(0.0, Math.Min(255.0, Math.Round(restored)));
                }
                pixels[i + 3] = (byte)Math.Round(alpha * 255.0);
            }
            Rectangle rect = new Rectangle(0, 0, result.Width, result.Height);
            BitmapData data = result.LockBits(rect, ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
            Marshal.Copy(pixels, 0, data.Scan0, pixels.Length);
            result.UnlockBits(data);
            result.Save(outputPath, ImageFormat.Png);
            return transparent;
        }
    }

    public static int MaxDifference(string originalPath, string convertedPath)
    {
        using (Bitmap original = new Bitmap(originalPath))
        using (Bitmap converted = new Bitmap(convertedPath))
        {
            byte[] a = Read(original);
            byte[] b = Read(converted);
            int bgB = a[0], bgG = a[1], bgR = a[2];
            int max = 0;
            for (int i = 0; i < a.Length; i += 4)
            {
                double alpha = b[i + 3] / 255.0;
                int[] background = { bgB, bgG, bgR };
                for (int c = 0; c < 3; c++)
                {
                    double composed = b[i + c] * alpha + background[c] * (1.0 - alpha);
                    max = Math.Max(max, (int)Math.Abs(Math.Round(composed) - a[i + c]));
                }
            }
            return max;
        }
    }
}
"@

New-Item -ItemType Directory -Force $OutputDir | Out-Null
Get-ChildItem -LiteralPath $InputDir -Filter *.png | ForEach-Object {
    $out = Join-Path $OutputDir $_.Name
    $transparent = [ColorToAlpha]::Convert($_.FullName, $out)
    $diff = [ColorToAlpha]::MaxDifference($_.FullName, $out)
    "{0,-18} transparent px: {1,6}   max difference when composited back on paper: {2}/255" -f $_.Name, $transparent, $diff
}
