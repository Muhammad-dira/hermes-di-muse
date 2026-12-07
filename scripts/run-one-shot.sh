#!/usr/bin/env bash
# run-one-shot.sh — jalankan Hermes one-shot dari sebuah brief file.
#
# Pola yang dipakai di lingkungan Muse (lihat README bagian 7.2):
#   brief file  ->  hermes --yolo -z "$(cat brief)"  ->  laporan ditulis Hermes
#
# Cara pakai:
#   BRIEF=brief-tugas.md REPORT=laporan.md ./scripts/run-one-shot.sh
#   BRIEF=brief-tugas.md MODEL="openrouter:deepseek/deepseek-chat" ./scripts/run-one-shot.sh
#
# Variabel (semua opsional, ada nilai default):
#   BRIEF   file brief yang dibaca Hermes (default: brief-tugas.md)
#   REPORT  file laporan yang harus ditulis Hermes (default: laporan.md)
#   LOG     file log mentah (default: tugas.log)
#   MODEL   override model untuk satu jalan ini (default: kosong = pakai default)
#   HERMES  path binary hermes (default: hermes)

set -euo pipefail

BRIEF="${BRIEF:-brief-tugas.md}"
REPORT="${REPORT:-laporan.md}"
LOG="${LOG:-tugas.log}"
MODEL="${MODEL:-}"
HERMES="${HERMES:-hermes}"

if [ ! -f "$BRIEF" ]; then
  echo "Brief tidak ditemukan: $BRIEF" >&2
  echo "Buat dulu file brief-nya (lihat README bagian 7.2)." >&2
  exit 1
fi

# Localhost tidak boleh lewat proxy.
export NO_PROXY=localhost,127.0.0.1

ARGS=(--yolo -z "$(cat "$BRIEF")")
if [ -n "$MODEL" ]; then
  ARGS=(-m "$MODEL" "${ARGS[@]}")
fi

echo "Menjalankan Hermes: brief=$BRIEF laporan=$REPORT log=$LOG"
"$HERMES" "${ARGS[@]}" >> "$LOG" 2>&1

echo "Selesai. Baca hasilnya di: $REPORT (log mentah: $LOG)"
