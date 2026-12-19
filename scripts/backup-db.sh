#!/usr/bin/env bash
# Jalankan dari Bash di Linux/macOS/WSL: bash scripts/backup-db.sh [lokasi/backup.sql]
set -euo pipefail
project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_root"
backup_output="${1:-backup.sql}"
if [[ -d "$backup_output" ]]; then
  echo "Tujuan backup harus berupa nama file, bukan direktori." >&2
  exit 1
fi
backup_dir="$(dirname "$backup_output")"
mkdir -p "$backup_dir"
backup_stage="$(mktemp "$backup_dir/.cc-backup.XXXXXXXX")"
backup_token="$(date +%Y%m%d%H%M%S)-$$"
container_dump="/tmp/cc-backup-${backup_token}.sql"
cleanup() {
  rm -f "$backup_stage"
  docker compose exec -T db rm -f "$container_dump" >/dev/null 2>&1 || true
}
trap cleanup EXIT
command -v docker >/dev/null 2>&1 || { echo "Docker belum ditemukan." >&2; exit 1; }
docker compose exec -T db pg_dump -U postgres -d postgres --file "$container_dump"
docker compose cp "db:$container_dump" "$backup_stage"
if [[ ! -s "$backup_stage" ]] || ! grep -Eq '^CREATE TABLE public[.]votes[[:space:]]*\(' "$backup_stage"; then
  echo "Backup tidak valid atau tabel votes belum dibuat. Backup lama dipertahankan." >&2
  exit 1
fi
# Temp berada pada direktori tujuan: penggantian dilakukan setelah seluruh cek lulus.
mv -f "$backup_stage" "$backup_output"
printf 'Backup berhasil: %s\n' "$backup_output"
printf 'Ukuran: %s byte\n' "$(wc -c < "$backup_output" | tr -d '[:space:]')"
printf 'Tabel terverifikasi: public.votes\n'
