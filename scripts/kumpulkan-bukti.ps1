# PowerShell 5.1+: .\scripts\kumpulkan-bukti.ps1 -Label sepi
# Contoh label: awal, worker-stop, worker-pulih, db-stop, redis-stop, sepi, ramai.
# Hanya membaca kondisi saat ini. Tidak stop/start, tidak menambah suara.
param([string]$Label = "snapshot")
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
$cleanLabel = $Label -replace '[^a-zA-Z0-9_-]', '-'
if ([string]::IsNullOrWhiteSpace($cleanLabel)) { $cleanLabel = "snapshot" }
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$folder = Join-Path $projectRoot ("evidence/" + $stamp + "-" + $cleanLabel + "-" + [Guid]::NewGuid().ToString("N").Substring(0,6))
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
Push-Location $projectRoot
try {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw "Docker belum ditemukan." }
    [void][System.IO.Directory]::CreateDirectory($folder)
    $summary = New-Object System.Collections.Generic.List[string]
    $summary.Add("Waktu: " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss zzz"))
    $summary.Add("Label: " + $Label)
    $summary.Add("Folder proyek: " + $projectRoot)
    $checks = @(
        @{ File = "compose-ps.txt"; Args = @("compose", "ps", "--all") },
        @{ File = "stats.txt"; Args = @("stats", "--no-stream") },
        @{ File = "worker-log.txt"; Args = @("compose", "logs", "--no-color", "--tail", "20", "worker") },
        @{ File = "redis-queue.txt"; Args = @("compose", "exec", "-T", "redis", "redis-cli", "LLEN", "votes") },
        @{ File = "db-votes.txt"; Args = @("compose", "exec", "-T", "db", "psql", "-U", "postgres", "-d", "postgres", "-c", "SELECT vote, COUNT(*) FROM votes GROUP BY vote ORDER BY vote;") }
    )
    foreach ($check in $checks) {
        $dockerArgs = $check.Args
        # Native stderr tetap direkam saat service sedang sengaja dihentikan.
        $oldPreference = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        $lines = & docker @dockerArgs 2>&1
        $nativeExit = $LASTEXITCODE
        $ErrorActionPreference = $oldPreference
        $content = ($lines | ForEach-Object { $_.ToString() }) -join [Environment]::NewLine
        [System.IO.File]::WriteAllText((Join-Path $folder $check.File), $content + [Environment]::NewLine, $utf8NoBom)
        $summary.Add($check.File + ": exit code " + $nativeExit)
        if ($nativeExit -ne 0) { Write-Warning ($check.File + " merekam error; wajar bila service terkait sedang dimatikan. Baca isi file.") }
    }
    $summary.Add("File teks bukan pengganti screenshot yang diwajibkan brief. Ambil screenshot terminal dan browser sendiri.")
    [System.IO.File]::WriteAllLines((Join-Path $folder "ringkasan.txt"), $summary.ToArray(), $utf8NoBom)
    Write-Host ("Snapshot tersimpan: " + $folder)
    Write-Host "Ambil juga screenshot terminal dan halaman browser sesuai percobaan."
} finally {
    Pop-Location
}
