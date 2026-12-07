# Hermes di Muse — Tutorial Lengkap A–Z

Tutorial menjalankan **Hermes Agent** (agen AI open-source dari Nous Research) di dalam
**Muse** (agen pribadi Meta) — dari install sampai pola kerja harian: one-shot, fallback,
gateway, dan daemon yang tahan restart VM.

Ditulis dalam Bahasa Indonesia, untuk semua orang. Semua perintah di sini bisa kamu salin
langsung; yang perlu diganti sudah ditandai `ISI-DENGAN-MILIKMU`.

> **Bukan repo resmi.** Tutorial ini tidak berafiliasi dengan Nous Research atau Meta.
> Hermes Agent adalah proyek MIT oleh Nous Research. Dokumentasi resmi Hermes ada di
> situs dokumentasinya — kalau ada yang beda dengan repo ini, yang resmi yang menang.

---

## Daftar isi

- [0. Apa itu Hermes, apa itu Muse](#0-apa-itu-hermes-apa-itu-muse)
- [1. Yang kamu butuhkan](#1-yang-kamu-butuhkan)
- [2. Install Hermes](#2-install-hermes)
- [3. Setup pertama](#3-setup-pertama)
- [4. Provider dan model](#4-provider-dan-model)
- [5. Fallback: kalau model utama mati](#5-fallback-kalau-model-utama-mati)
- [6. Cara pakai sehari-hari](#6-cara-pakai-sehari-hari)
- [7. Jalanin Hermes DI Muse](#7-jalanin-hermes-di-muse)
- [8. Gateway: chat dari Telegram / WhatsApp / Discord](#8-gateway-chat-dari-telegram--whatsapp--discord)
- [9. Troubleshooting](#9-troubleshooting)
- [10. Keamanan: jangan bocorin kredensial](#10-keamanan-jangan-bocorin-kredensial)
- [11. FAQ](#11-faq)

---

## 0. Apa itu Hermes, apa itu Muse

**Hermes Agent** adalah agen AI yang jalan di terminal: bisa baca/tulis file, menjalankan
perintah, browsing, menjadwalkan tugas (cron), dan ngobrol lewat Telegram/WhatsApp/Discord
melalui satu proses gateway. Dia punya learning loop — membuat skill dari pengalaman dan
mengingat konteks antar sesi. Kamu bebas pilih model apa pun (Nous Portal, OpenRouter,
OpenAI, Anthropic, Gemini, atau endpoint apa pun yang kompatibel dengan API OpenAI).

**Muse** adalah agen pribadi Meta yang menemani kamu di chat — dia punya komputer sendiri
(VM Linux), browser, dan akses ke akun-akun yang kamu hubungkan. Tutorial ini menjelaskan
cara memakai Hermes *sebagai pekerja kedua* di dalam lingkungan Muse: Muse yang memberi
tugas, Hermes yang mengerjakan potongan tugasnya, lalu hasilnya kembali ke Muse.

Pola ini berguna kalau kamu mau:
- satu tugas besar dibagi ke dua agen yang jalan paralel,
- ada agen khusus baca kode / riset sementara agen utama tetap responsif di chat,
- tugas panjang jalan di background tanpa bikin chat diam.

---

## 1. Yang kamu butuhkan

| Kebutuhan | Keterangan |
|---|---|
| OS | Linux, macOS, WSL2, atau Windows (native) |
| Koneksi internet | Untuk install + panggilan ke provider model |
| Akun provider model | Salah satu: Nous Portal (OAuth, tanpa API key), OpenRouter, OpenAI, Anthropic, Google AI Studio, atau endpoint OpenAI-compatible apa pun |
| `curl`, `git` | Untuk installer dan update |

Tidak butuh GPU. Tidak butuh server mahal — Hermes jalan di VPS $5 sekalipun.

---

## 2. Install Hermes

### Linux, macOS, WSL2

```bash
curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash
```

### Windows (PowerShell, native)

```powershell
iex (irm https://hermes-agent.nousresearch.com/install.ps1)
```

Kalau lebih suka WSL2, pakai one-liner Linux di atas di dalam WSL2.

### Verifikasi install

```bash
hermes --version
hermes doctor
```

`hermes --version` menampilkan versi (contoh: `Hermes Agent v0.23.6`) dan lokasi install
(`~/.hermes/hermes-agent`). `hermes doctor` memeriksa konfigurasi dan dependensi — jalankan
ini dulu kalau ada yang aneh.

### Update

```bash
hermes update
```

---

## 3. Setup pertama

Ada dua jalan: wizard interaktif, atau Nous Portal (tanpa kumpulin API key).

### Jalan A — wizard (pilih provider sendiri)

```bash
hermes setup
```

Wizard menanyakan provider, model, dan key yang dibutuhkan. Key disimpan di `~/.hermes/.env`
— file itu **rahasia** (lihat [bagian 10](#10-keamanan-jangan-bocorin-kredensial)).

### Jalan B — Nous Portal (tanpa API key)

Kalau kamu tidak mau kumpulin lima API key terpisah (model, web search, image, TTS, cloud
browser), Nous Portal menutup semuanya dalam satu langganan:

```bash
hermes setup --portal
```

Perintah ini login via OAuth, menjadikan Nous sebagai provider, dan menyalakan Tool Gateway.
Cek yang sudah terhubung kapan saja:

```bash
hermes portal info
```

Kamu tetap bisa membawa key sendiri per fitur — gateway itu per-backend, bukan all-or-nothing.

### Perintah dasar setelah setup

```bash
hermes              # Chat interaktif (TUI) — mulai percakapan
hermes model        # Pilih provider dan model default
hermes tools        # Atur tool apa saja yang aktif
hermes config set   # Ubah satu nilai konfigurasi
hermes config get   # Lihat satu nilai konfigurasi
hermes gateway      # Jalankan messaging gateway (Telegram, Discord, dsb.)
hermes update       # Update ke versi terbaru
hermes doctor       # Diagnosis masalah
```

---

## 4. Provider dan model

Hermes tidak mengunci kamu ke satu provider. Ganti kapan saja tanpa ubah kode:

```bash
hermes model
```

Atau sekali jalan saja:

```bash
hermes -m "openrouter:deepseek/deepseek-chat" -z "Jelaskan apa itu fotosintesis."
```

### Cara kerja provider

- `provider: "auto"` (default) — Hermes mendeteksi provider dari kredensial yang ada.
- Setiap provider butuh key-nya sendiri, disimpan sebagai environment variable di
  `~/.hermes/.env`. Contoh yang umum:

```bash
# ~/.hermes/.env — JANGAN commit file ini ke git (lihat .gitignore repo ini)
OPENROUTER_API_KEY=isi-api-key-openrouter-kamu
OPENAI_API_KEY=isi-api-key-openai-kamu
ANTHROPIC_API_KEY=isi-api-key-anthropic-kamu
GOOGLE_API_KEY=isi-api-key-google-ai-studio-kamu
```

Lihat [`.env.example`](.env.example) di repo ini untuk daftar lengkap placeholder.

### Provider custom (endpoint OpenAI-compatible apa pun)

Punya endpoint sendiri (LM Studio, Ollama, vLLM, llama.cpp, atau gateway lain)? Pakai
provider `"custom"` dengan `base_url` di `~/.hermes/config.yaml`:

```yaml
model:
  provider: "custom"
  default: "nama-model-di-endpoint-kamu"
  base_url: "https://endpoint-kamu-contoh.com/v1"
```

Key-nya tetap lewat environment variable, bukan ditulis di `config.yaml`. Contoh config
lengkap ada di [`config.example.yaml`](config.example.yaml).

### Ganti model di tengah percakapan

Di chat interaktif atau messaging, ketik:

```
/model [provider:model]
```

Contoh: `/model openrouter:deepseek/deepseek-chat`.

---

## 5. Fallback: kalau model utama mati

Model utama bisa gagal (rate limit, provider down, model stall). Hermes bisa mencoba
provider/model cadangan secara berurutan:

```bash
hermes fallback
```

Perintah itu membuka manajemen fallback. Susun daftar cadangan dari yang paling kamu
percaya ke yang paling murah — kalau yang pertama gagal, Hermes lanjut ke berikutnya
tanpa kamu perlu campur tangan.

Tips dari pengalaman:
- Isi fallback dengan provider yang **berbeda** (bukan cuma model berbeda di provider yang
  sama) — kalau providernya yang down, ganti model tidak menolong.
- Model gratisan cocok untuk tugas baca kode / riset; simpan model berbayar untuk
  penilaian akhir.
- Kalau sebuah model sering stall di tengah tool-call, jangan jadikan dia utama —
  pindahkan ke fallback bawah atau ganti.

---

## 6. Cara pakai sehari-hari

### Chat interaktif

```bash
hermes
```

TUI lengkap: edit multi-baris, autocomplete slash-command, riwayat percakapan,
interrupt-and-redirect, streaming output.

### One-shot (satu perintah, tanpa masuk chat)

Ini pola terpenting untuk tutorial ini:

```bash
hermes -z "Bacakan file README.md di folder ini dan ringkas dalam 5 poin."
```

- `-z` menjalankan satu prompt lalu selesai.
- `--yolo` menjalankan tanpa berhenti minta konfirmasi tiap aksi (untuk tugas background
  yang sudah kamu percayakan):

```bash
hermes --yolo -z "Tugas kamu ada di brief.md, tulis hasilnya ke laporan.md."
```

- `--provider` / `-m` meng-override provider/model untuk satu jalan itu saja.
- `--resume` melanjutkan sesi sebelumnya; `--continue` melanjutkan dengan nama sesi.

### Perintah slash yang sering dipakai

| Perintah | Fungsi |
|---|---|
| `/new`, `/reset` | Mulai percakapan baru |
| `/model [provider:model]` | Ganti model |
| `/personality [nama]` | Ganti kepribadian |
| `/retry`, `/undo` | Ulangi / batalkan giliran terakhir |
| `/compress`, `/usage` | Padatkan konteks / cek pemakaian |
| `/skills` | Lihat skill yang terpasang |
| `/stop` | Hentikan pekerjaan yang sedang jalan |

### Cron (tugas terjadwal)

```bash
hermes cron
```

Buat tugas yang jalan sendiri (laporan harian, backup mingguan, audit malam) dan
dikirim ke platform apa pun yang gateway kamu layani.

---

## 7. Jalanin Hermes DI Muse

Ini inti repo ini. Muse adalah agen utama yang ngobrol sama kamu; Hermes adalah pekerja
kedua yang dipanggil untuk potongan tugas. Aturannya:

### 7.1 Satu Hermes saja

Jalankan **satu** Hermes dalam satu waktu untuk satu pekerjaan. Jangan menumpuk beberapa
proses Hermes yang mengerjakan hal yang sama — mereka akan saling berebut dan hasilnya
membingungkan. Satu tugas, satu proses, satu laporan.

### 7.2 Pola one-shot dengan brief file

Jangan kirim tugas panjang lewat argumen command line. Tulis brief ke file, lalu suruh
Hermes membacanya. Ini pola yang dipakai di lingkungan Muse:

**1. Tulis brief** — `brief-tugas.md`:

```markdown
# Tugas — baca kode X

## Konteks
Repo ada di /path/ke/repo. Audit lama ada di audit.txt (semua temuan di situ
sudah diketahui — jangan laporkan ulang).

## Tugas kamu (satu potong saja)
Baca file A dan B. Verifikasi apakah perbaikan untuk temuan 1, 2, 3 benar-benar
ada di kode. Cari kandidat bug BARU di luar audit.

## Aturan
- READ-ONLY. Jangan ubah apa pun di repo. Jangan submit apa pun.
- Cek tiap kandidat ke audit.txt dulu — kalau sudah ada di sana, coret.
- Kamu melapor; penilaian akhir tetap di agen utama.

## Output (skeleton-first)
Tulis ke laporan.md. TULIS KERANGKA DULU (judul + tabel kosong), lalu isi bagian
demi bagian dan simpan tiap selesai satu bagian, supaya progres tidak hilang
kalau proses terputus.
```

**2. Jalankan dari Muse** (background, supaya chat tetap responsif):

```bash
NO_PROXY=localhost,127.0.0.1 hermes --yolo -z "$(cat brief-tugas.md)" >> tugas.log 2>&1
```

**3. Ambil hasilnya** — baca `laporan.md` saat Hermes selesai. Jangan menilai dari log
mentah; laporan yang ditulis Hermes itulah hasil kerjanya.

Kenapa brief file, bukan perintah langsung:
- Tugas panjang tidak rusak oleh quoting shell.
- Brief bisa dibaca ulang dan dipakai lagi.
- Hermes bisa merujuk ke brief saat konteksnya terpotong.

Kenapa skeleton-first:
- Tugas panjang bisa terputus (VM restart, model stall). Kalau kerangka + bagian awal
  sudah tersimpan di file, pekerjaan tidak hilang total.

### 7.3 Pembagian tugas yang sehat

| Kerjaan Muse (agen utama) | Kerjaan Hermes (pekerja kedua) |
|---|---|
| Ngobrol sama kamu, menjaga konteks | Baca kode, riset, jalanin scanner |
| Bagi tugas dan tentukan scope | Kerjakan SATU potong tugas sampai selesai |
| Penilaian akhir, PoC final, recheck | Draf PoC, kandidat temuan |
| Submit / kirim / bayar | **Tidak pernah** — tanpa perintah eksplisit darimu |

Kalau Hermes mentok, itu bukan alasan berhenti — agen utama yang cari jalan lain.

### 7.4 Lingkungan Muse: VM bisa restart kapan saja

Muse jalan di VM Linux yang bisa di-restart (deployment) — proses yang kamu jalankan
dengan tangan akan mati saat restart. Dua konsekuensinya:

**a. Jangan andalkan proses background biasa untuk hal yang harus hidup terus.**
Pakai systemd (transient unit) supaya proses dihidupkan lagi otomatis:

```bash
systemd-run --unit=hermes-gateway \
  --property=Restart=always --property=RestartSec=30 \
  hermes gateway start
```

Cek statusnya:

```bash
systemctl status hermes-gateway
journalctl -u hermes-gateway -n 50
```

> Catatan: `systemctl --user` tidak bekerja di lingkungan ini — pakai system bus.
> Unit transient hilang saat VM restart; buat ulang setelah restart, atau pasang
> watchdog yang membuatnya lagi.

**b. Tulis hasil ke file, bukan cuma ke chat.**
Laporan, progres, dan keputusan yang disimpan di file akan selamat dari restart;
yang cuma ada di kepala proses akan hilang.

### 7.5 Variabel lingkungan yang penting

```bash
# Localhost tidak boleh lewat proxy — Hermes dan service lokal bicara langsung.
export NO_PROXY=localhost,127.0.0.1
```

Kalau Hermes perlu memanggil service di mesin yang sama (gateway, proxy lokal, database
lokal), pastikan `NO_PROXY` mencakup `localhost` dan `127.0.0.1`. Tanpa ini, panggilan
lokal bisa nyasar ke proxy dan gagal misterius.

### 7.6 Contoh script siap pakai

Repo ini menyertakan [`scripts/run-one-shot.sh`](scripts/run-one-shot.sh) — pembungkus
kecil untuk pola di 7.2 (brief file → Hermes one-shot → log). Isi `BRIEF` dan `REPORT`
dengan file kamu sendiri.

---

## 8. Gateway: chat dari Telegram / WhatsApp / Discord

Satu proses gateway melayani banyak platform sekaligus:

```bash
hermes gateway setup   # Pandu setup platform (Telegram, Discord, dsb.)
hermes gateway start   # Jalankan gateway
```

Untuk WhatsApp:

```bash
hermes whatsapp        # Setup integrasi WhatsApp
```

Setelah gateway jalan, kamu bisa ngobrol dengan Hermes dari HP sementara dia bekerja di
VM. Perintah slash di messaging sama dengan di CLI (`/new`, `/model`, `/stop`, dsb.).

Kalau gateway harus hidup terus, jalankan di bawah systemd seperti di
[7.4](#74-lingkungan-muse-vm-bisa-restart-kapan-saja).

---

## 9. Troubleshooting

| Gejala | Periksa dulu |
|---|---|
| `hermes` tidak ditemukan | Install belum selesai / PATH belum termuat — tutup terminal dan buka lagi, lalu `hermes --version` |
| Model gagal / error provider | `hermes fallback` — coba fallback; cek key di `~/.hermes/.env`; cek status provider |
| Model stall di tengah tool-call (proses mati dengan error tool tertunda) | Biasanya modelnya, bukan koneksi — coba model lain (`-m`) atau ulangi dengan brief yang lebih kecil |
| Tugas besar mati kosong tanpa hasil | Brief terlalu besar — pecah jadi tugas tunggal yang kecil, dan minta Hermes menulis skeleton dulu baru mengisi |
| Gateway tidak menerima pesan | `hermes gateway start` masih jalan? Cek `systemctl status` / log; token bot masih valid? |
| Update macet | `hermes doctor`, lalu `hermes update` lagi |
| Perilaku aneh setelah update | Baca changelog upstream; kalau perlu, `hermes setup` ulang untuk bagian yang berubah |

Aturan umum: **cek egress/koneksi dulu, baru salahkan modelnya.** Kalau panggilan
jaringan ke provider gagal, ganti model tidak akan menolong.

---

## 10. Keamanan: jangan bocorin kredensial

- **Jangan pernah commit `~/.hermes/.env` atau `~/.hermes/config.yaml` yang berisi key.**
  Repo ini sudah punya [`.gitignore`](.gitignore) yang menolak file-file itu — tapi
  `.gitignore` hanya menolong kalau kamu tidak memaksa (`git add -f`).
- **Jangan paste API key ke chat publik, issue GitHub, atau screenshot.** Key yang
  bocor harus dianggap sudah dicuri: cabut di dashboard provider dan buat yang baru.
- **Jangan tulis identitas pribadi di repo publik**: bukan cuma key — email, username
  akun, nomor HP, alamat wallet, ID proyek, dan nama asli tidak punya tempat di repo
  tutorial. Pakai placeholder (`ISI-DENGAN-MILIKMU`, `nama-kamu`, `contoh.com`).
- **Pisahkan rahasia dari konfigurasi**: rahasia di `.env`, perilaku di `config.yaml`.
  Itu aturan upstream Hermes sendiri — `.env` isinya secrets only.
- **Review sebelum push**: sebelum `git push` pertama (dan setiap push besar), jalankan:

```bash
grep -ri "api[_-]\?key\s*=\s*[A-Za-z0-9]\{16,\}" --exclude-dir=.git . || echo "bersih (tidak ada pola key)"
git status --short
git diff --cached --stat
```

---

## 11. FAQ

**Apakah Hermes gratis?**
Hermes Agent sendiri open-source (MIT) dan gratis. Yang berbayar adalah pemakaian model
di provider (atau langganan Nous Portal). Banyak provider punya tier gratis — cukup untuk
mulai.

**Apakah harus pakai Nous Portal?**
Tidak. Portal itu jalan pintas (satu langganan untuk model + tool gateway). Kamu bebas
pakai OpenRouter, OpenAI, Anthropic, atau endpoint sendiri.

**Bisakah Hermes jalan tanpa Muse?**
Sangat bisa — install di laptop/VPS dan pakai langsung. Bagian 7 hanya menjelaskan pola
memakainya *bersama* Muse.

**Bisakah dua Hermes jalan bersamaan?**
Bisa, tapi jangan untuk tugas yang sama. Satu tugas = satu proses. Kalau mau paralel,
bagi tugasnya dulu, baru jalankan satu Hermes per potong.

**Di mana Hermes menyimpan datanya?**
`~/.hermes/` — `config.yaml` (pengaturan), `.env` (rahasia), `logs/`, database sesi, dan
skill. Jangan utak-atik manual kecuali kamu tahu yang kamu lakukan.

**Hermes saya mentok, siapa yang bantu?**
Cek dokumentasi resmi, repo upstream (Issues), dan Discord Nous Research.

---

## Tautan

- Hermes Agent (upstream): repositori NousResearch/hermes-agent di GitHub
- Dokumentasi resmi: situs dokumentasi Hermes Agent
- Nous Portal: portal Nous Research
- OpenRouter: situs OpenRouter
- Lisensi repo ini: MIT — lihat [LICENSE](LICENSE).
