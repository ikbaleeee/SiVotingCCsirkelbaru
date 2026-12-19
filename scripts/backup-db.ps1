# PowerShell 5.1+: .\scripts\backup-db.ps1 [-OutputPath .\backup.sql]
# Tidak memakai operator > untuk data SQL agar byte UTF-8 tetap terjaga.
param([string]$OutputPath = "backup.sql")
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $projectRoot
$backupStage = $null
$containerDump = "/tmp/cc-backup-" + [Guid]::NewGuid().ToString("N") + ".sql"
try {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw "Docker belum ditemukan." }
    if ([System.IO.Path]::IsPathRooted($OutputPath)) {
        $backupTarget = [System.IO.Path]::GetFullPath($OutputPath)
    } else {
        $backupTarget = [System.IO.Path]::GetFullPath((Join-Path (Get-Location).Path $OutputPath))
    }
    $backupDir = Split-Path -Parent $backupTarget
    [void][System.IO.Directory]::CreateDirectory($backupDir)
    $backupStage = Join-Path $backupDir (".cc-backup-" + [Guid]::NewGuid().ToString("N") + ".sql")

    & docker compose exec -T db pg_dump -U postgres -d postgres --file $containerDump
    if ($LASTEXITCODE -ne 0) { throw "pg_dump gagal. Backup lama dipertahankan." }
    & docker compose cp ("db:" + $containerDump) $backupStage
    if ($LASTEXITCODE -ne 0) { throw "Penyalinan backup gagal. Backup lama dipertahankan." }
    if (-not (Test-Path -LiteralPath $backupStage)) { throw "File hasil backup tidak ditemukan." }
    $backupInfo = Get-Item -LiteralPath $backupStage
    if ($backupInfo.Length -eq 0) { throw "File backup kosong. Backup lama dipertahankan." }
    $backupText = [System.IO.File]::ReadAllText($backupStage, [System.Text.Encoding]::UTF8)
    if ($backupText -notmatch '(?m)^CREATE TABLE public[.]votes\s*\(') {
        throw "Tabel public.votes belum ada dalam dump. Jalankan worker dan kirim satu suara dahulu."
    }
    if (Test-Path -LiteralPath $backupTarget) {
        [System.IO.File]::Replace($backupStage, $backupTarget, $null)
    } else {
        [System.IO.File]::Move($backupStage, $backupTarget)
    }
    $savedBackup = Get-Item -LiteralPath $backupTarget
    Write-Host ("Backup berhasil: " + $savedBackup.FullName)
    Write-Host ("Ukuran: " + $savedBackup.Length + " byte")
    Write-Host "Tabel terverifikasi: public.votes"
} finally {
    try {
        if ($backupStage -and (Test-Path -LiteralPath $backupStage)) {
            Remove-Item -LiteralPath $backupStage -Force -ErrorAction SilentlyContinue
        }
        if (Get-Command docker -ErrorAction SilentlyContinue) {
            $cleanupPreference = $ErrorActionPreference
            try {
                $ErrorActionPreference = "SilentlyContinue"
                & docker compose exec -T db rm -f $containerDump 2>$null | Out-Null
                if ($LASTEXITCODE -ne 0) {
                    Write-Warning "Tidak dapat menghapus file sementara dalam container; hasil backup/error awal tetap berlaku."
                }
            } finally {
                $ErrorActionPreference = $cleanupPreference
            }
        }
    } catch {
        Write-Warning "Pembersihan sementara tidak selesai; hasil backup/error awal tetap berlaku."
    } finally {
        Pop-Location
    }
}
