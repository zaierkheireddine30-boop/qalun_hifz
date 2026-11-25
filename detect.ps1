$code = @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public class FastImg {
    public static double[] ScanPage(string path, int[] lines) {
        using (Bitmap bmp = new Bitmap(path)) {
            int w = bmp.Width, h = bmp.Height;
            double topY = h * 0.0103;
            double bottomY = h * 0.9936;
            double lineH = (bottomY - topY) / 15.0;

            BitmapData data = bmp.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
            int stride = data.Stride;
            byte[] bytes = new byte[Math.Abs(stride) * h];
            Marshal.Copy(data.Scan0, bytes, 0, bytes.Length);
            bmp.UnlockBits(data);

            int xStart = (int)(w * 0.952);
            int xEnd = (int)(w * 0.048);
            int count = ((xStart - xEnd) / 2) + 1;
            double[] res = new double[1 + lines.Length * count * 2];
            res.SetValue((double)w, 0);
            int idx = 1;

            foreach (int lineNum in lines) {
                int yMid = (int)(topY + (lineNum - 0.5) * lineH);
                int yMin = Math.Max(5, yMid - (int)(lineH * 0.34));
                int yMax = Math.Min(h - 5, yMid + (int)(lineH * 0.34));
                int spanH = yMax - yMin + 1;

                for (int x = xStart; x >= xEnd; x -= 2) {
                    int dark = 0;
                    for (int y = yMin; y <= yMax; y++) {
                        int pos = y * stride + x * 4;
                        byte b = bytes[pos], g = bytes[pos + 1], r = bytes[pos + 2], a = bytes[pos + 3];
                        if (a > 128 && r < 140 && g < 140 && b < 140) dark++;
                    }
                    res[idx++] = x;
                    res[idx++] = (double)dark / spanH;
                }
            }
            return res;
        }
    }
}
"@

Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing
$json = Get-Content "assets/data/qaloon_kfgqpc.json" -Raw | ConvertFrom-Json
$result = @{}
$byEndPage = $json | Group-Object { [int](($_.page -split '-')[-1]) }

foreach ($pg in $byEndPage) {
    $pNum = [int]$pg.Name
    $imgPath = "assets/pages/page{0:D3}.png" -f $pNum
    if (-not (Test-Path $imgPath)) { continue }
    $fullPath = (Resolve-Path $imgPath).Path

    $ayahs = $pg.Group | Sort-Object { [int]$_.sura_no }, { [int]$_.aya_no }
    $byLine = $ayahs | Group-Object line_end | Where-Object { [int]$_.Name -ge 1 -and [int]$_.Name -le 15 }
    if ($byLine.Count -eq 0) { continue }

    [int[]]$validLines = $byLine | ForEach-Object { [int]$_.Name }
    $raw = [FastImg]::ScanPage($fullPath, $validLines)
    $w = $raw.GetValue(0)
    $perLine = ($raw.Length - 1) / $validLines.Length
    $offset = 1

    foreach ($grp in $byLine) {
        $listAyahs = @($grp.Group)
        $scores = for ($i = 0; $i -lt $perLine; $i += 2) {
            [PSCustomObject]@{ X = $raw[$offset + $i]; Ratio = $raw[$offset + $i + 1] }
        }
        $offset += $perLine

        $peaks = @()
        for ($k = 2; $k -lt ($scores.Count - 2); $k++) {
            $r = $scores[$k].Ratio
            if ($r -ge 0.28 -and $r -ge $scores[$k-1].Ratio -and $r -ge $scores[$k+1].Ratio) {
                $xNorm = [math]::Round($scores[$k].X / $w, 4)
                if ($peaks.Count -eq 0 -or ([math]::Abs($peaks[-1].X - $xNorm) -gt 0.045)) {
                    $peaks += [PSCustomObject]@{ X = $xNorm; Ratio = $r }
                }
            }
        }
        $best = @($peaks | Sort-Object Ratio -Descending | Select-Object -First $listAyahs.Count | Sort-Object X -Descending)
        for ($idx = 0; $idx -lt $listAyahs.Count; $idx++) {
            if ($idx -lt $best.Count) {
                $ay = $listAyahs[$idx]
                $result["$($ay.sura_no):$($ay.aya_no)"] = $best[$idx].X
            }
        }
    }
}
$result | ConvertTo-Json -Compress | Out-File "assets/data/exact_rosettes.json" -Encoding UTF8
Write-Host "OK : $($result.Count) rosaces exactes generees" -ForegroundColor Green
