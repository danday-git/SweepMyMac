<div align="center">

# SweepMyMac

**Cari tahu apa yang memenuhi disk Mac Anda, lalu bersihkan dengan aman.**

[![Rilis](https://img.shields.io/github/v/release/danday-git/SweepMyMac?label=rilis&color=blue)](https://github.com/danday-git/SweepMyMac/releases/latest)
[![Unduhan](https://img.shields.io/github/downloads/danday-git/SweepMyMac/total?label=unduhan&color=blue)](https://github.com/danday-git/SweepMyMac/releases)
![Platform](https://img.shields.io/badge/macOS-14%2B-lightgrey)
![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange)
[![Lisensi](https://img.shields.io/badge/lisensi-MIT-green)](LICENSE)

[**Unduh**](https://github.com/danday-git/SweepMyMac/releases/latest) ·
[Mulai Cepat](#mulai-cepat) ·
[Tampilan](#tampilan) ·
[FAQ](#faq) ·
[English](README.en.md)

<img src="docs/screenshots/Result-Dark.png" alt="Hasil pemindaian SweepMyMac" width="720">

</div>

---

## Tentang

SweepMyMac adalah aplikasi macOS native untuk menganalisis dan membersihkan penyimpanan. Ia menunjukkan ke mana ruang disk terpakai, menjelaskan tiap temuan, dan hanya **memindahkan berkas ke Tempat Sampah**, tidak pernah menghapus permanen.

## Fitur

| Fitur | Keterangan |
| --- | --- |
| **Rincian penyimpanan** | Aplikasi, berkas Anda, data aplikasi, data developer, cache, serta sistem |
| **Saran prioritas** | Tiga cara terbesar untuk melegakan ruang, ditampilkan paling atas |
| **Daftar berkelompok** | *Siap dibersihkan*, *Perlu keputusan Anda*, dan *Hanya info* |
| **Penjelasan tiap item** | Apa itu, dan apa akibatnya jika dibersihkan |
| **Profil Colima** | Ukuran, status, dan aktivitas terakhir tiap profil Docker |
| **Privat** | Tidak memakai jaringan, tanpa telemetri, tanpa dependensi eksternal |
| **Dua bahasa** | Indonesia dan Inggris, dengan mode gelap dan terang |

## Mulai Cepat

Tidak perlu Terminal. Dibutuhkan Mac dengan chip Apple (M1 ke atas) dan macOS 14 atau lebih baru.

### Pemasangan

1. Unduh **`SweepMyMac.zip`** dari [halaman rilis](https://github.com/danday-git/SweepMyMac/releases/latest).
2. Klik dua kali file zip, lalu seret **SweepMyMac** ke folder **Applications**.
3. Buka aplikasinya. Pada pembukaan pertama, macOS akan menolak karena aplikasi belum diverifikasi Apple:
   - **macOS 15 ke atas:** buka **System Settings → Privacy & Security**, lalu klik **Open Anyway**.
   - **macOS 14:** klik kanan aplikasi, lalu pilih **Open**.

### Pemakaian

| Langkah | Yang Anda lakukan |
| :---: | --- |
| **1** | Klik **Mulai Pindai**. Pemindaian hanya membaca, tidak mengubah apa pun. |
| **2** | Klik **Bersihkan Sekarang**. Hanya item yang aman yang tercentang otomatis. |
| **3** | Periksa daftarnya, klik **Pindahkan ke Tempat Sampah**, lalu konfirmasi. |
| **4** | Kosongkan **Tempat Sampah** agar ruang disk benar-benar bertambah. |

> [!TIP]
> Salah pilih? Selama Tempat Sampah belum dikosongkan, buka Tempat Sampah, klik kanan berkasnya, lalu pilih **Put Back**.

## Tampilan

### Sebelum Pindai

| Mode Gelap | Mode Terang |
| :---: | :---: |
| <img src="docs/screenshots/Dark.png" alt="Sebelum pindai, mode gelap" width="400"> | <img src="docs/screenshots/Light.png" alt="Sebelum pindai, mode terang" width="400"> |

### Setelah Pindai

| Mode Gelap | Mode Terang |
| :---: | :---: |
| <img src="docs/screenshots/Result-Dark.png" alt="Setelah pindai, mode gelap" width="400"> | <img src="docs/screenshots/Result-Light.png" alt="Setelah pindai, mode terang" width="400"> |

<sub>Tangkapan layar memakai data contoh.</sub>

## Yang Dipindai

| Kategori | Isi | Perlakuan |
| --- | --- | --- |
| **Sisa Aplikasi** | Data dari aplikasi yang sudah dihapus | Cache dan log otomatis; data dan pengaturan dipilih manual |
| **Cache Aplikasi** | `~/Library/Caches` | Hanya cache yang dikenali yang bisa dibersihkan |
| **Data Pengembang** | Xcode DerivedData, npm, Gradle, Maven, CocoaPods, Homebrew, Yarn, pnpm, Android Studio | Sebagian otomatis, sebagian dipilih manual |
| **Berkas Besar** | File dan folder 1 GB ke atas | Hanya ditampilkan |

Xcode Archives, data Docker, dan data Colima ditampilkan tetapi **dilindungi**.

## Keamanan

- **Hanya Tempat Sampah.** Memakai API Trash bawaan macOS; berkas bisa dipulihkan selama Tempat Sampah belum dikosongkan.
- **Selalu minta persetujuan.** Tidak ada pembersihan otomatis atau proses latar belakang.
- **Validasi ulang.** Tiap item diperiksa lagi tepat sebelum dipindahkan; symlink dan lokasi terlindungi ditolak.
- **Tanpa hak admin.** Hanya bekerja di folder home dan tidak pernah meminta `sudo`.

Penjelasan lengkap ada di [SECURITY.md](SECURITY.md).

## FAQ

<details>
<summary><b>Kenapa macOS memperingatkan saat aplikasi pertama dibuka?</b></summary>
<br>
Aplikasi ini bertanda tangan ad-hoc dan belum dinotarisasi Apple. Ikuti langkah 3 pada bagian Pemasangan.
</details>

<details>
<summary><b>Kenapa ruang disk tidak bertambah setelah dibersihkan?</b></summary>
<br>
Berkas masih ada di Tempat Sampah. Ruang baru bertambah setelah Tempat Sampah dikosongkan.
</details>

<details>
<summary><b>Kenapa sebagian cache berlabel "Tidak Dikenal"?</b></summary>
<br>
SweepMyMac tidak tahu aplikasi pemiliknya, jadi tidak menyentuhnya. Anda bisa memeriksanya lewat tombol Finder.
</details>

<details>
<summary><b>Ada folder yang dilewati saat pemindaian?</b></summary>
<br>
macOS membatasi akses ke beberapa folder. Untuk hasil lebih lengkap, aktifkan <b>System Settings → Privacy & Security → Full Disk Access</b> untuk SweepMyMac.
</details>

<details>
<summary><b>Apakah bisa dipakai di Mac Intel?</b></summary>
<br>
File rilis hanya untuk chip Apple. Di Mac Intel, bangun dari kode sumber.
</details>

## Bangun dari Kode Sumber

Cukup Apple Command Line Tools (`xcode-select --install`), tidak perlu Xcode.

```bash
git clone https://github.com/danday-git/SweepMyMac.git
cd SweepMyMac
./run.sh              # kompilasi lalu jalankan
./build_release.sh    # buat SweepMyMac.app dan SweepMyMac.zip
```

Menjalankan test membutuhkan Xcode dan [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
xcodegen generate
xcodebuild -scheme SweepMyMac -destination 'platform=macOS' test CODE_SIGNING_ALLOWED=NO
```

### Struktur proyek

```
SweepMyMac/         Kode aplikasi (Models, Scanner, Safety, Cleanup, ViewModels, Views)
SweepMyMacTests/    Unit test
docs/screenshots/   Gambar untuk README
```

## Kontribusi

Laporan bug dan saran bisa dikirim lewat [Issues](https://github.com/danday-git/SweepMyMac/issues). Pull request dipersilakan; perubahan yang menyangkut penghapusan berkas harus disertai test.

## Lisensi

[MIT](LICENSE) © 2026 danday-git
