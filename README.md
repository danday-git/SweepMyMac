# SweepMyMac

**Bahasa Indonesia** · [English](README.en.md)

![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey)
![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange)
![UI](https://img.shields.io/badge/UI-SwiftUI-blue)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

Aplikasi macOS untuk mencari tahu apa yang memenuhi disk Anda, lalu membersihkannya dengan aman. Berkas hanya **dipindahkan ke Tempat Sampah**, tidak pernah dihapus permanen.

## 🚀 Mulai Cepat (untuk Pemula)

Tidak perlu Terminal dan tidak perlu bisa coding. Untuk Mac dengan chip Apple (M1 ke atas), macOS 14 atau lebih baru.

### 1. Unduh

Buka [halaman unduhan](https://github.com/danday-git/SweepMyMac/releases/latest), lalu klik **SweepMyMac.zip**.

### 2. Pasang

Klik dua kali file zip-nya, lalu seret **SweepMyMac** ke folder **Applications**.

### 3. Buka (cukup sekali ini)

Klik dua kali **SweepMyMac**. macOS akan menolak karena aplikasi ini belum diverifikasi Apple. Tutup pesannya, lalu buka **System Settings → Privacy & Security**, gulir ke bawah, dan klik **Open Anyway**.

(Di macOS 14: klik kanan aplikasinya → **Open**.)

### 4. Bersihkan

| Langkah | Yang Anda lakukan |
| :---: | --- |
| 1 | Klik **Mulai Pindai**, lalu tunggu. Tidak ada file yang diubah. |
| 2 | Klik **Bersihkan Sekarang**. Yang aman sudah dicentang otomatis. |
| 3 | Periksa daftarnya, klik **Pindahkan ke Tempat Sampah**, lalu konfirmasi. |
| 4 | Kosongkan **Tempat Sampah** supaya ruang disk benar-benar bertambah. |

> [!TIP]
> Salah pilih? Selama Tempat Sampah belum dikosongkan, file bisa dikembalikan: buka Tempat Sampah, klik kanan filenya → **Put Back**.

## Tampilan

### Sebelum Pindai

| Mode Gelap | Mode Terang |
| :---: | :---: |
| <img src="docs/screenshots/Dark.png" alt="Sebelum Pindai, Mode Gelap" width="400"> | <img src="docs/screenshots/Light.png" alt="Sebelum Pindai, Mode Terang" width="400"> |

### Setelah Pindai

| Mode Gelap | Mode Terang |
| :---: | :---: |
| <img src="docs/screenshots/Result-Dark.png" alt="Setelah Pindai, Mode Gelap" width="400"> | <img src="docs/screenshots/Result-Light.png" alt="Setelah Pindai, Mode Terang" width="400"> |

<sub>Tangkapan layar memakai data contoh.</sub>

## Daftar Isi

- [Mulai Cepat](#-mulai-cepat-untuk-pemula)
- [Tampilan](#tampilan)
- [Fitur](#fitur)
- [Bangun dari Kode Sumber](#bangun-dari-kode-sumber)
- [Yang Dipindai](#yang-dipindai)
- [Keamanan](#keamanan)
- [Pengembangan](#pengembangan)
- [Kontribusi](#kontribusi)
- [Lisensi](#lisensi)

## Fitur

- **Rincian disk dari data asli**: Aplikasi, Berkas Anda, Data Aplikasi, Data Pengembang, Cache, serta Sistem & Lainnya.
- **Cara Melegakan Ruang**: tiga peluang terbesar ditampilkan paling atas.
- **Daftar yang dikelompokkan**: *Siap dibersihkan*, *Perlu keputusan Anda*, dan *Hanya info*.
- **Penjelasan tiap item**: tombol ⓘ menjelaskan apa itu dan apa akibatnya jika dibersihkan.
- **Profil Colima (Docker)**: ukuran, status, dan aktivitas terakhir tiap profil.
- **Progres pemindaian**: timer dan status tiap tahap.
- **Bahasa Indonesia & Inggris**, mode gelap & terang.
- Tanpa dependensi eksternal dan tanpa telemetri.

## Bangun dari Kode Sumber

Cukup Apple Command Line Tools (`xcode-select --install`), tidak perlu Xcode.

```bash
git clone https://github.com/danday-git/SweepMyMac.git
cd SweepMyMac
./run.sh
```

Untuk membuat `SweepMyMac.app` dan `SweepMyMac.zip`:

```bash
./build_release.sh
```

Hasil build mengikuti arsitektur Mac yang membangunnya (bukan Universal Binary).

## Yang Dipindai

| Kategori | Isi | Dibersihkan? |
| --- | --- | --- |
| Sisa Aplikasi | Data dari aplikasi yang sudah dihapus | Cache dan log otomatis; data dan pengaturan pilih sendiri |
| Cache Aplikasi | `~/Library/Caches` | Hanya cache yang dikenali |
| Data Pengembang | Xcode DerivedData, npm, Gradle, Maven, CocoaPods, Homebrew, Yarn, pnpm, Android Studio | Sebagian otomatis, sebagian pilih sendiri |
| Berkas Besar | File dan folder 1 GB ke atas | Tidak, hanya ditampilkan |

Xcode Archives, data Docker, dan data Colima ditampilkan tetapi **dilindungi**. Untuk profil Colima, aplikasi hanya menyalin perintah yang bisa Anda jalankan sendiri di Terminal.

## Keamanan

- Hanya memakai API Trash bawaan macOS. Berkas bisa dipulihkan selama Tempat Sampah belum dikosongkan.
- Tidak ada pembersihan otomatis atau proses latar belakang.
- Setiap item divalidasi ulang tepat sebelum dipindahkan; symlink dan lokasi terlindungi ditolak.
- Hanya bekerja di folder home Anda dan tidak pernah meminta `sudo`.

Detailnya ada di [SECURITY.md](SECURITY.md).

> [!TIP]
> Beberapa folder dibatasi macOS dan akan dilewati. Untuk hasil lebih lengkap, aktifkan **System Settings → Privacy & Security → Full Disk Access** untuk SweepMyMac.

## Pengembangan

```
SweepMyMac/         Kode aplikasi (Models, Scanner, Safety, Cleanup, ViewModels, Views)
SweepMyMacTests/    Unit test
docs/screenshots/   Gambar untuk README
```

Menjalankan test membutuhkan Xcode dan [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
xcodegen generate
xcodebuild -scheme SweepMyMac -destination 'platform=macOS' test CODE_SIGNING_ALLOWED=NO
```

## Kontribusi

Issue dan pull request dipersilakan. Untuk perubahan yang menyangkut penghapusan berkas, sertakan test.

## Lisensi

[MIT](LICENSE) © 2026 danday-git
