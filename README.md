# CreamTask

Catat rencanamu dengan bahasa sehari-hari, lalu biarkan CreamTask mengisi detailnya.

CreamTask adalah aplikasi catatan tugas untuk Android yang bekerja tanpa internet.
Kamu cukup menulis hal yang ingin dikerjakan seperti sedang ngobrol, misalnya
*"Kontrol dokter besok jam 3 sore #Kesehatan"*. Dari kalimat itu, aplikasi dapat
membaca tanggal, jam, prioritas, kategori, dan pengingatnya. Semua data itu
tersimpan di dalam HP, jadi daftar tugasmu tetap bisa dibuka saat tidak ada koneksi.

Versi rilis terbaru saat ini adalah
[v1.1.0](https://github.com/rafifandriyanto/Cream-Task/releases/tag/v1.1.0),
sedangkan catatan pengembangan dan handoff ada di [PROGRESS.md](PROGRESS.md).

**Platform:** CreamTask hanya tersedia untuk Android. Folder `app/ios/` masih berupa template bawaan Flutter yang belum dikonfigurasi dan belum pernah diuji, jadi belum ada dukungan atau build iOS.

---

## Tampilan aplikasi

Screenshot di bawah diambil dari build rilis di HP Android dengan mode gelap.

| Hari ini dan tombol tambah | Tugas baru dan tips kategori | Pilih kategori |
|---|---|---|
| ![Home dengan tombol tambah besar di tengah navbar bawah](docs/screenshots/home_v1.1.0.png) | ![Form tugas baru dengan tips kategori dan tombol Baru](docs/screenshots/add_task_v1.1.0.png) | ![Bottom sheet pilihan kategori dengan tombol Kategori baru](docs/screenshots/category_picker_v1.1.0.png) |

| Fitur Baru | Tur singkat | Fokus Pomodoro |
|---|---|---|
| ![Sheet Fitur Baru berisi empat shortcut utama](docs/screenshots/whats_new_v1.1.0.png) | ![Langkah pertama tur dengan spotlight dan panah ke kolom AI](docs/screenshots/tour_v1.1.0.png) | ![Dial fokus interaktif dengan preset durasi dan tombol Mulai fokus](docs/screenshots/focus_v1.1.0.png) |

| Tinjauan mingguan | Kalender | Pengaturan |
|---|---|---|
| ![Halaman Tinjauan mingguan dengan grafik tujuh hari dan Pomodoro](docs/screenshots/weekly_review_v1.1.0.png) | ![Kalender bulanan dengan tanggal terpilih dan tugas hari itu](docs/screenshots/calendar_v1.1.0.png) | ![Pengaturan dengan kartu profil ber-ring dan menu Panduan & Fitur Baru](docs/screenshots/settings_v1.1.0.png) |

---

## Yang bisa kamu lakukan

Di kolom AI, tulis kalimat seperti *"Bayar listrik besok jam 9 pagi #Rumah"* lalu
tekan `Isi otomatis`. Parser offline akan mengisi judul, tanggal, jam, prioritas,
kategori, pengulangan, pengingat, dan label (`#kerja`, `@email`). Kalau sedang
online dan sudah memasang API key Gemini pribadi, CreamTask dapat memakai parser
online; saat koneksi atau API key tidak tersedia, ia kembali ke parser offline.

Halaman Home merangkum jadwal hari itu melalui sapaan, streak, tiga tombol cepat
(`Fokus`, `Energi`, `Matriks`), strip tanggal tujuh hari, dan agenda untuk hari
yang sedang dipilih. Geser kartu tugas ke kanan kalau sudah selesai dan ke kiri
kalau mau menghapus. Tahan kartunya untuk membuka aksi cepat.

Timer Pomodoro dapat dipakai secara global maupun sebagai sesi fokus untuk tiap
tugas. Pilih preset 15/25/45 menit dengan jeda 5 menit, lalu putar dial
interaktif untuk mengatur durasi. Tombolnya memakai label yang jelas: `Mulai
fokus`, `Jeda`/`Lanjut`, `Selesai` berwarna hijau, dan `Tahan batal` yang netral
untuk berhenti. Menit fokus yang sudah terkumpul akan otomatis masuk ke Tinjauan
mingguan.

Saat kamu pertama kali membuka form Tugas Baru, akan muncul tips singkat tentang
pemilih kategori dan tombol `Baru`. Tur empat langkah juga bisa diputar ulang
kapan saja dari menu `Panduan & Fitur Baru` di Pengaturan.

Semua datamu disimpan di dalam database Drift lokal, tanpa server. Kamu dapat
masuk dengan Google lewat Firebase Auth atau memakai akun email/password lokal,
lalu seluruh data itu bisa diekspor ke JSON melalui menu bagikan.

Di CreamTask tidak ada sistem XP, level, atau trophy. Hitungannya hanya tugas yang selesai
dan menit fokus, sementara kebiasaan yang konsisten akan terlihat di habit tracker.

---

## Fitur lengkap

### Mencatat tugas

Kolom AI bisa menerima kalimat bahasa Indonesia maupun Inggris, dan parser
offline-nya mengenali prioritas, kategori, pengulangan, pengingat, serta label
seperti `#kerja` dan `@email` selain tanggal dan jam. Karena parser offline
berjalan di perangkat, fitur ini tetap dapat dipakai tanpa internet. Jika kamu
memasang API key Gemini pribadi, CreamTask dapat mengirim teks ke parser online
dan akan otomatis memakai parser offline saat koneksi atau API key tidak tersedia.

Form Tugas Baru memiliki kolom untuk judul, catatan, tanggal, jam, prioritas,
kategori, dan label. Pola pengulangan tersedia untuk harian, mingguan, hari
tertentu, dan bulanan, sementara pengingatnya dapat memakai preset atau dial kustom
5 sampai 240 menit. Tombol `Buat tugas` selalu terlihat di bagian bawah form.

Kategori diatur dari satu baris pemilih: label dan swatch warna di kiri, chevron
di kanan. Di sebelah kanan baris itu selalu ada tombol `Baru`, jadi kamu tidak
perlu membuka menu lain untuk membuat kategori. Kalau pemilihnya diketuk, muncul
bottom sheet `Pilih kategori` dengan pilihan `Tanpa kategori`, seluruh kategori di
dalam `Wrap` yang bisa di-scroll, dan tombol `Kategori baru`. Kategori yang baru
dibuat langsung terpilih dan dikonfirmasi lewat toast. Di atas pemilih, banner
tips `add_task_category` akan muncul sekali dengan pesan berikut: *"Tips: ketuk
Kategori untuk memilih atau menghapus, atau ketuk Baru untuk membuat kategori
sendiri."* Banner itu bisa ditutup dan tidak akan muncul lagi.

Tugas yang lebih besar juga dapat dipecah menjadi beberapa subtugas dengan
checklist. Selain itu, setiap tugas punya mode fokusnya sendiri. Kamu juga dapat
menandai selesai, undo, mengubah, menghapus, atau menjadwalkan ulang tugas tersebut.
Halaman pencarian menyediakan filter dengan segmented toggle yang bergeser mulus,
pilihan kategori, rentang tanggal, dan geser ke kanan untuk selesai atau batal.

### Tampilan harian

Halaman Home berisi sapaan, avatar, tombol pencarian, pengaturan, dan streak. Di
bawahnya ada strip cepat tiga tombol (`Fokus`, `Energi`, `Matriks`) dan strip
tanggal tujuh hari. Agenda untuk hari yang sedang dipilih tampil tepat di
bawahnya, sedangkan gestur tarik ke bawah di Home membuka tambah tugas cepat
(*pull-down quick add*).

Pada agenda hari terpilih, tugas yang sudah selesai akan dianimasikan pindah
urutan. Kartu `Berikutnya` menunjukkan tugas berikutnya, sedangkan capaian per
kategori tersimpan dalam accordion yang bisa dilipat. Kalender bulanan dan
mingguan dapat digeser atau diubah skalanya lewat toggle yang tersedia, dengan
agenda untuk setiap hari dan geser kanan untuk selesai atau batal.

Matriks prioritas Eisenhower membagi tugas ke dalam empat kuadran: Kerjakan dulu,
Jadwalkan, Delegasikan, dan Hapus. Setiap kuadran memiliki accordion, dan tersedia
aksi cepat untuk mengubah prioritas atau jadwal tugas tersebut. Habit tracker akan
menampilkan banner progres harian, check-in tujuh hari, bar konsistensi mingguan,
dan streak. Kalau belum ada kebiasaan yang tercatat, empty state-nya dibuat ramah.

### Pengingat dan notifikasi

Notifikasi lokal dijadwalkan tepat waktu dan tetap muncul setelah HP reboot,
sedangkan notifikasi heads-up-nya menyediakan aksi `Tandai selesai` dan `Tunda`.
Kamu dapat mengatur suara notifikasi pilihanmu, getar, durasi tampil, dan pratinjau
banner melalui pengaturan notifikasi. Pada Android 13 ke atas, CreamTask akan
meminta izin notifikasi lewat dialog yang menjelaskan kegunaannya.

### Fokus dan tinjauan

Timer Pomodoro dapat dipakai secara global maupun sebagai sesi fokus untuk tiap
tugas. Kamu dapat memilih preset 15/25/45 menit dengan jeda 5 menit, lalu memutar
dial interaktif untuk mengatur durasi. Tombol `Mulai fokus`, `Jeda`/`Lanjut`,
`Selesai` berwarna hijau, dan `Tahan batal` yang netral akan memudahkan kamu
mengatur setiap sesi.

Halaman Tinjauan mingguan menampilkan persentase tugas selesai, grafik tujuh hari,
rincian per kategori, carry-over, streak, menit fokus, dan kartu rekap yang bisa
disalin. Kalau semua tugas di hari terpilih sudah selesai, akan muncul banner
penyelesaian harian.

### Navigasi dan panduan

Di bagian bawah layar terdapat Center Dock yang terdiri dari empat tab inti
mengapit tombol `+` bulat berukuran 72dp dengan ring 4dp dan ikon 34dp. Tombol `+`
itu terangkat di tengah dan akan membuka sheet Tugas Baru dengan transisi Hero.
Saat halaman di-scroll, navbar beserta tombolnya ikut menyusut ke mode ringkas.
Kalau tombol tersebut ditahan, akan muncul aksi cepat untuk `Tugas`, `Kebiasaan`,
dan `Fokus`.

Sheet `Fitur Baru` akan tampil otomatis sekali per versi dan dapat dibuka ulang
dari `Panduan & Fitur Baru` di Pengaturan. Tur singkatnya terdiri dari empat
langkah dengan spotlight cutout, bubble berpanah, ikon untuk tiap langkah, dan
titik progres. Tombol `Lewati`/`Lanjut`/`Selesai` berukuran 48dp, dan ada tombol
untuk kembali ke langkah sebelumnya. Tampilan tur ini aman untuk layar kecil
maupun saat ukuran teks diperbesar.

Titik berdenyut akan menandai fitur yang belum dicoba, sementara banner tips satu
baris muncul pada konteks yang tepat dan tersimpan per fitur (`home_gestures`,
`add_task_category`, `add_task_dial`, `focus_dial`). Semua animasi yang ada
menghormati pengaturan Reduce Motion dan tetap mulus di layar 90Hz atau 120Hz.

Kontrol fokus memakai label yang menjelaskan akibatnya, sehingga tidak ada ikon
yang tampil tanpa keterangan. Tampilan aplikasi mendukung mode terang dan gelap,
dengan bahasa Indonesia sebagai pilihan bawaan dan bahasa Inggris sebagai
alternatif. Data tersimpan di database lokal Drift, dan kamu dapat masuk dengan
Google lewat Firebase Auth atau akun email/password lokal. Foto profil dapat
diambil dari galeri dengan frame ring avatar, lalu seluruh data bisa diekspor ke
JSON lewat menu bagikan.

### Widget layar utama

Widget di layar utama akan menampilkan maksimal lima tugas hari ini beserta
tombol tambah. Di dalamnya juga terdapat hitung mundur ke deadline terdekat dan
total menit fokus hari ini maupun pekan ini.

---

## Teknologi

- Flutter 3.50.1 / Dart 3.14.0
- Drift untuk database lokal
- Riverpod untuk state management
- go_router untuk navigasi
- Firebase Auth dan Google Sign-In
- flutter_local_notifications dan AlarmManager Android untuk pengingat
- Gemini API opsional untuk parsing online
- AppWidgetProvider native untuk widget layar utama

---

## Menjalankan

Di PowerShell, jalankan perintah berikut setelah mengatur variabel lingkungan
`GRADLE_USER_HOME` dan `PUB_CACHE` ke folder yang saat ini dipakai di mesin ini.

```powershell
$env:GRADLE_USER_HOME='D:\gradle'
$env:PUB_CACHE='D:\pub-cache'

cd "D:\Coding\MOBILE (Android)\aplikasi-CreamTask\app"

& 'D:\flutter\bin\flutter.bat' pub get
& 'D:\flutter\bin\flutter.bat' analyze
& 'D:\flutter\bin\flutter.bat' test -j 1
& 'D:\flutter\bin\flutter.bat' run
```

Untuk membuat build APK, jalankan:

```powershell
& 'D:\flutter\bin\flutter.bat' build apk --debug
& 'D:\flutter\bin\flutter.bat' build apk --release --split-per-abi
```

Build release saat ini masih memakai debug keystore. Untuk rilis di Play Store,
siapkan release keystore sendiri beserta akun developer.

Kalau kamu mengubah tabel Drift, jalankan `build_runner` untuk memperbarui kode
yang dihasilkan:

```powershell
& 'D:\flutter\bin\dart.bat' run build_runner build --delete-conflicting-outputs
```

---

## Struktur proyek

```
aplikasi-CreamTask/
├─ app/                  # project Flutter (package app.creamtask)
│  ├─ lib/
│  │  ├─ core/           # theme, router, utils
│  │  ├─ data/           # Drift, repository
│  │  ├─ domain/         # entity
│  │  └─ presentation/   # provider, screen, widget
│  └─ test/              # 185 unit dan widget test
├─ docs/screenshots/     # screenshot runtime
├─ PROGRESS.md           # catatan progres & handoff pengembangan
└─ README.md
```

---

## Catatan pengembangan

Proyek ini dikembangkan dengan pendekatan **vibe coding**: arah produk,
keputusan desain, dan verifikasi di perangkat dilakukan oleh manusia, sedangkan
sebagian besar penulisan kode dibantu AI. Setiap perubahan yang dibuat tetap
melewati `flutter analyze`, `flutter test -j 1`, dan build APK.

Ada beberapa prinsip yang dipegang: aplikasi harus tetap jalan tanpa jaringan;
Firebase dan Gemini memakai paket gratis tanpa billing; dan tidak ada sistem XP
atau trophy. Warna dan ikon diambil dari design system warm cream, sedangkan
animasinya mengikuti aturan yang sama, yaitu tanpa glassmorphism dan tanpa warna
hardcoded di widget.

Jangan mengedit file `*.g.dart` secara langsung; jalankan `build_runner` bila
tabel Drift berubah.
