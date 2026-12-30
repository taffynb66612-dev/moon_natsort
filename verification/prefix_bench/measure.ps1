# Run on Windows from the repository root. Requires a working Native toolchain.
$ErrorActionPreference = "Stop"
moon build verification/prefix_bench --target native --release -j 2
if ($LASTEXITCODE -ne 0) { throw "MoonBit build failed" }
$exe = (Resolve-Path -LiteralPath "_build/native/release/build/verification/prefix_bench/prefix_bench.exe").Path
$logs = (New-Item -ItemType Directory -Path "_build/prefix-memory" -Force).FullName
$names = @("raw", "cached", "shared")
$measurements = foreach ($round in 0..2) {
    foreach ($slot in 0..2) {
        $name = $names[($round + $slot) % 3]
        $out = Join-Path $logs "$round-$name.log"
        $err = Join-Path $logs "$round-$name.err"
        $proc = Start-Process -FilePath $exe -ArgumentList "--memory-$name" -WindowStyle Hidden -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
        try {
            $max = 0L
            while (-not $proc.HasExited) {
                $proc.Refresh()
                try {
                    $max = [Math]::Max($max, $proc.PeakWorkingSet64)
                } catch {
                    if (-not $proc.HasExited) { throw }
                }
                Start-Sleep -Milliseconds 10
            }
            $proc.WaitForExit()
            if ($proc.ExitCode -ne 0 -or $max -eq 0 -or (Get-Content -Raw -LiteralPath $out).Trim() -ne "OK $name 100000") {
                throw "Unexpected result for $name. See $logs"
            }
            [pscustomobject]@{ trial=($round+1); strategy=$name; rows=100000; peak_bytes=$max }
        } finally {
            $proc.Dispose()
        }
    }
}
$measurements | Export-Csv -LiteralPath (Join-Path $logs "peaks.csv") -Encoding utf8
$measurements | Format-Table
