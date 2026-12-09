<div align="center">

# 🌱 NANEM Mobile

**Rekomendasi tanaman berdasarkan kondisi cuaca & media tanam kamu, sekarang dalam genggaman.**

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Django REST Framework](https://img.shields.io/badge/Django%20REST-092E20?style=for-the-badge&logo=django&logoColor=white)
![Status](https://img.shields.io/badge/Status-In%20Development-F39C12?style=for-the-badge)

📱 [**Unduh APK**](https://github.com/PBP-C13-25/NANEM-mobile/releases/latest/download/app-release.apk) &nbsp;|&nbsp; 🌐 [**Web NANEM (PWS)**](https://jihan-nabiilah-nanem.pws.cs.ui.ac.id/) &nbsp;|&nbsp; 🎨 [**Desain Figma**](https://www.figma.com/design/cHfPMtY5z1b3hZdhOH6qLj/Untitled?t=8elytltRLo4KhqEf-1)

</div>

---

## 📑 Daftar Isi

- [👥 Anggota Tim](#-anggota-tim)
- [📖 Deskripsi Aplikasi](#-deskripsi-aplikasi)
- [🧩 Daftar Modul & Pembagian Kerja](#-daftar-modul--pembagian-kerja)
- [🔐 Peran Pengguna](#-peran-pengguna)
- [🔄 Alur Integrasi Data Mobile ↔ Web](#-alur-integrasi-data-mobile--web)
- [🎨 Desain Figma](#-desain-figma)
- [🚀 Deployment](#-deployment)
- [⚙️ Menjalankan Secara Lokal](#️-menjalankan-secara-lokal)
- [🤖 Penggunaan AI](#-penggunaan-ai)
- [🔗 Tautan Penting](#-tautan-penting)

---

## 👥 Anggota Tim

| No  | Nama                          | NPM        |
| :-: | ----------------------------- | ---------- |
|  1  | Jihan Nabiilah Permata Sukma  | 2506549026 |
|  2  | Muhammad Hafidz Muazzam       | 2506621812 |
|  3  | Zhafira Richas                | 2506540941 |
|  4  | Muhammad Eshan Bobby Bhaskara | 2506546333 |
|  5  | Johannes Nichola Simatupang   | 2406495930 |

---

## 📖 Deskripsi Aplikasi

**NANEM** adalah aplikasi yang memberikan **rekomendasi tanaman berdasarkan kondisi cuaca di lokasi pengguna**, dengan mempertimbangkan media tanam yang dipakai (tanah atau hidroponik). Pengguna jadi tahu tanaman apa yang cocok ditanam tanpa harus menebak-nebak.

**NANEM Mobile** adalah versi aplikasi Android dari [situs web NANEM](https://jihan-nabiilah-nanem.pws.cs.ui.ac.id/) yang dikembangkan pada Proyek Tengah Semester. Aplikasi ini dibangun dengan **Flutter** dan memakai **data serta logika yang sama** dengan versi web melalui web service **Django REST Framework**, sehingga akun, riwayat, dan koleksi pengguna tersinkron di kedua platform.

### 🎯 Target pengguna

- 🌿 Masyarakat yang ingin mulai bercocok tanam
- 🏡 Pemilik lahan skala kecil
- 🔰 Pemula yang belum tahu tanaman apa yang cocok dengan kondisi lingkungannya
- 🏙️ Pengguna urban farming dengan media tanam terbatas, termasuk hidroponik

### 💡 Cara kerja

Pengguna memasukkan:

| Input              | Wajib? | Keterangan                                                                          |
| ------------------ | ------ | ----------------------------------------------------------------------------------- |
| 📍 **Lokasi**      | Ya     | Latitude (−90 s.d. 90) & longitude (−180 s.d. 180), bisa diambil dari GPS perangkat |
| 🏷️ **Nama lahan**  | Ya     | Nama untuk mengenali lahan di riwayat, maksimal 100 karakter                        |
| 📐 **Luas lahan**  | Ya     | Luas area tanam dalam m², minimal 0,01                                              |
| 🪴 **Media tanam** | Ya     | Tanah atau hidroponik                                                               |

Kemudian server NANEM akan:

1. Mengambil data **suhu, kelembapan, dan curah hujan** rata-rata ±90 hari terakhir dari koordinat tersebut lewat **Open-Meteo API**.
2. Mencocokkan data cuaca, media tanam, dan luas lahan dengan katalog tanaman menggunakan **rule-based recommendation engine**.
3. Mengirim **10 tanaman teratas** beserta **tingkat kecocokan** dan alasannya ke aplikasi untuk ditampilkan.

> Proses rekomendasi tetap berjalan di server Django. Aplikasi Flutter hanya mengirim input dan menampilkan hasil, sehingga hasil rekomendasi di web dan mobile selalu konsisten.

---

## 🧩 Daftar Modul & Pembagian Kerja

Setiap anggota bertanggung jawab atas modul yang sama seperti di Proyek Tengah Semester, mencakup **halaman Flutter** dan **endpoint Django REST Framework** untuk modulnya.

|  #  | Modul                                 | PIC          |
| :-: | ------------------------------------- | ------------ |
|  1  | 🔐 Autentikasi, Rekomendasi & Riwayat | **Jihan**    |
|  2  | 👤 Profil Pengguna                    | **Hafidz**   |
|  3  | 📔 Koleksi Tanaman                    | **Zhafira**  |
|  4  | 📚 Katalog Tanaman                    | **Bobby**    |
|  5  | 🧑‍🌾 Panduan Budidaya                   | **Nicholas** |

### 1️⃣ Autentikasi, Rekomendasi & Riwayat — _Jihan_

- Halaman register, login, dan logout yang terhubung ke akun Django.
- Form rekomendasi (lokasi, nama lahan, luas lahan, media tanam) dan halaman hasil berisi daftar tanaman + skor kecocokan.
- Simpan hasil rekomendasi ke riwayat (khusus pengguna yang login).
- Riwayat rekomendasi: lihat daftar dan detail, cari berdasarkan nama lahan, ubah nama lahan, hapus riwayat.

### 2️⃣ Profil Pengguna — _Hafidz_

- Melihat profil sendiri dan profil pengguna lain, beserta koleksi tanamannya.
- Mencari pengguna lain berdasarkan username.
- Mengubah nama, username, foto profil, dan kata sandi.
- Menghapus akun.

### 3️⃣ Koleksi Tanaman — _Zhafira_

- Feed koleksi tanaman dari semua pengguna, dengan fitur suka (like).
- Membuat postingan koleksi (foto dari kamera/galeri, judul, deskripsi).
- Mengubah dan menghapus postingan milik sendiri.

### 4️⃣ Katalog Tanaman — _Bobby_

- Melihat, mencari, dan memfilter katalog tanaman.
- Admin: menambah, mengubah, dan menghapus data tanaman.

### 5️⃣ Panduan Budidaya — _Nicholas_

- Melihat panduan budidaya tiap tanaman (cara menanam, penyiraman, cahaya, pemupukan, waktu panen).
- Admin: menambah, mengubah, dan menghapus panduan.

> 📝 Katalog Tanaman dan Panduan Budidaya tetap dua modul terpisah, meskipun di aplikasi keduanya tampil dalam satu halaman _Plant Detail_.

---

## 🔐 Peran Pengguna

| Fitur                                |      👻 Guest       |      👤 User       | 🛡️ Admin |
| ------------------------------------ | :-----------------: | :----------------: | :------: |
| Rekomendasi Tanaman                  | ✅ (tidak disimpan) | ✅ (bisa disimpan) |    ✅    |
| Lihat, cari & filter Katalog Tanaman |         ❌          |         ✅         |    ✅    |
| Detail Tanaman + Panduan Budidaya    |         ❌          |         ✅         |    ✅    |
| CRUD Riwayat Rekomendasi\*           |         ❌          |         ✅         |    ✅    |
| CRUD Profil Pengguna                 |         ❌          |         ✅         |    ✅    |
| CRUD Koleksi Tanaman                 |         ❌          |         ✅         |    ✅    |
| CRUD Katalog Tanaman                 |         ❌          |         ❌         |    ✅    |
| CRUD Panduan Budidaya                |         ❌          |         ❌         |    ✅    |

\* Hasil rekomendasi tidak dapat diubah manual, hanya nama lahan.

- **👻 Guest:** pengguna yang belum login. Bisa mencoba rekomendasi, tetapi hasilnya tidak disimpan.
- **👤 User:** pengguna terdaftar. Bisa menyimpan riwayat, mengelola profil dan koleksi, serta menjelajahi katalog dan panduan.
- **🛡️ Admin:** akun Django dengan `is_staff=True`. Mengelola data master katalog tanaman dan panduan budidaya.

---

## 🔄 Alur Integrasi Data Mobile ↔ Web

> 🚧 Integrasi sedang berjalan. Setup DRF, autentikasi, serta API Rekomendasi & Riwayat **sudah diimplementasikan**; endpoint modul lain masih rancangan dan dapat berubah saat implementasi. Status tiap endpoint ada di tabel di bawah.

Aplikasi Flutter **tidak memiliki database sendiri**. Semua data diambil dan disimpan ke **database yang sama dengan situs web NANEM di PWS**. Penghubungnya adalah web service yang ditambahkan ke proyek Django menggunakan **Django REST Framework (DRF)**.

```mermaid
sequenceDiagram
    participant F as 📱 Flutter App
    participant D as 🌐 Django + DRF (PWS)
    participant DB as 🗄️ Database
    participant OM as ☁️ Open-Meteo

    F->>D: HTTP request (GET/POST/PATCH/DELETE) + kredensial login
    D->>D: Autentikasi & cek hak akses
    D->>DB: Query model (Plant, RecommendationHistory, dll.)
    D->>OM: (Khusus rekomendasi) ambil data cuaca
    D->>D: Serializer ubah data model → JSON
    D-->>F: Response JSON
    F->>F: Parse JSON → objek model Dart → tampilkan di UI
```

### Langkah integrasi

1. **Sisi Django (proyek PTS)**
   - `djangorestframework` sudah terpasang, dengan pengaturan bersama di `REST_FRAMEWORK` (`config/settings.py`).
   - Setiap modul menaruh API-nya di `apps/<modul>/api/` (`serializers.py`, `views.py`, `urls.py`) dan mendaftarkannya di `config/urls.py` dengan `path("api/", include("apps.<modul>.api.urls"))`. Contoh lengkap: `apps/recommendations/api/`.
   - Validasi memakai ulang form yang sudah ada di web, dan logika rekomendasi (Open-Meteo + rule-based engine) **dipakai ulang**, bukan ditulis ulang, sehingga aturan web dan mobile identik.
   - Permission mengikuti tabel peran: `AllowAny` untuk guest, `IsAuthenticated` untuk user, admin untuk CRUD katalog & panduan; data milik orang lain dijawab 404.

2. **Sisi Flutter**
   - Membuat **model Dart** untuk tiap entitas, lengkap dengan `fromJson` dan `toJson`.
   - Mengirim request ke API PWS dan **menyimpan cookie `sessionid`** dari respons login, lalu mengirimnya lagi di setiap request berikutnya.
   - Menampilkan data hasil parsing di widget (misalnya `FutureBuilder`/`ListView`) dan mengirim data form kembali ke server.
   - Unggah foto (profil dan koleksi) dikirim sebagai `multipart/form-data`.

3. **Autentikasi: session cookie**
   - Login di aplikasi memakai akun Django yang sama dengan web, sehingga satu akun berlaku di dua platform.
   - API memakai **session yang sama dengan web** (`apps.core.api.MobileSessionAuthentication`). Login mengembalikan cookie `sessionid`; aplikasi wajib menyimpan dan mengirim cookie itu di setiap request.
   - Cek CSRF dimatikan **khusus untuk API**, karena aplikasi mobile bukan browser. Browser tetap terlindungi oleh cookie `SameSite=Lax`, dan halaman web tetap memakai CSRF.
   - Guest yang mengakses endpoint khusus user mendapat **401** (bukan redirect ke halaman login).
   - Hasil rekomendasi guest tetap tersimpan di session setelah login atau register, sehingga pengguna bisa mencoba dulu lalu login untuk menyimpannya.

### Format respons

| Status    | Arti                                           | Contoh body                                                      |
| --------- | ---------------------------------------------- | ---------------------------------------------------------------- |
| 200 / 201 | berhasil                                       | data JSON sesuai endpoint                                        |
| 204       | berhasil dihapus                               | kosong                                                           |
| 400       | input tidak valid                              | `{"errors": {"land_area": ["..."]}}` (error umum di `"__all__"`) |
| 401       | belum login                                    | `{"detail": "..."}`                                              |
| 403       | sudah login tetapi tidak berhak                | `{"detail": "..."}`                                              |
| 404       | tidak ada, atau milik pengguna lain            | `{"detail": "..."}`                                              |
| 429       | terlalu banyak percobaan (rekomendasi / login) | `{"detail": "..."}`                                              |
| 503       | data cuaca Open-Meteo gagal diambil            | `{"detail": "..."}`                                              |

### Endpoint

✅ = sudah diimplementasikan · 🕓 = rancangan

| Modul            | Endpoint                      | Method                               | Keterangan                                                                | Status |
| ---------------- | ----------------------------- | ------------------------------------ | ------------------------------------------------------------------------- | :----: |
| Autentikasi      | `/api/auth/register/`         | POST                                 | Registrasi akun baru, langsung login                                      |   ✅   |
|                  | `/api/auth/login/`            | POST                                 | Login (terkunci 15 menit setelah 5x gagal)                                |   ✅   |
|                  | `/api/auth/logout/`           | POST                                 | Logout                                                                    |   ✅   |
|                  | `/api/auth/me/`               | GET                                  | Data pengguna yang sedang login (cek sesi saat aplikasi dibuka)           |   ✅   |
|                  | `/api/auth/password/`         | POST                                 | Ganti kata sandi                                                          |   ✅   |
| Rekomendasi      | `/api/recommendations/`       | POST                                 | Generate rekomendasi dari input (guest & user)                            |   ✅   |
| Riwayat          | `/api/history/`               | GET, POST                            | Daftar riwayat user (`?q=` untuk cari); simpan hasil rekomendasi terakhir |   ✅   |
|                  | `/api/history/<id>/`          | GET, PATCH, DELETE                   | Detail, ubah nama lahan, hapus                                            |   ✅   |
| Profil           | `/api/profile/`               | GET, PATCH, DELETE                   | Profil sendiri (ubah nama, username, foto; hapus akun)                    |   🕓   |
|                  | `/api/profile/search/?q=`     | GET                                  | Cari pengguna berdasarkan username                                        |   🕓   |
|                  | `/api/profile/<username>/`    | GET                                  | Profil pengguna lain                                                      |   🕓   |
| Koleksi Tanaman  | `/api/collections/`           | GET, POST                            | Feed koleksi & buat postingan                                             |   🕓   |
|                  | `/api/collections/<id>/`      | GET, PATCH, DELETE (pemilik)         | Detail, ubah, hapus                                                       |   🕓   |
|                  | `/api/collections/<id>/like/` | POST                                 | Suka / batal suka                                                         |   🕓   |
| Katalog Tanaman  | `/api/plants/`                | GET, POST (admin)                    | Daftar, cari, filter & tambah tanaman                                     |   🕓   |
|                  | `/api/plants/<id>/`           | GET, PUT/PATCH, DELETE (admin)       | Detail, ubah, hapus                                                       |   🕓   |
| Panduan Budidaya | `/api/plants/<id>/guide/`     | GET, POST, PUT/PATCH, DELETE (admin) | Panduan budidaya untuk satu tanaman                                       |   🕓   |

> Simpan riwayat (`POST /api/history/`) tidak menerima daftar tanaman dari aplikasi. Server menyimpan hasil rekomendasi terakhir yang ia hitung sendiri, sehingga hasil tidak bisa dimanipulasi dari sisi klien.

---

## 🎨 Desain Figma

🎨 [**Buka desain Figma NANEM**](https://www.figma.com/design/cHfPMtY5z1b3hZdhOH6qLj/Untitled?t=8elytltRLo4KhqEf-1)

---

## 🚀 Deployment

- Setelah rilis terbit, buka [GitHub Releases](https://github.com/PBP-C13-25/NANEM-mobile/releases) dan unduh `app-release.apk` dari bagian **Assets** pada rilis terbaru.
- GitHub Actions membangun APK yang terhubung ke PWS. Tag `v*` seperti `v1.0.0` memicu workflow untuk menerbitkan APK di GitHub Releases.
- Aplikasi menggunakan **logo NANEM** milik kelompok sebagai ikon aplikasi.

---

## ⚙️ Menjalankan Secara Lokal

> Gunakan [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.50.1 agar sama dengan versi CI. Cek kesiapan Android SDK dan emulator dengan `flutter doctor`.

```bash
# 1. Clone repository
git clone https://github.com/PBP-C13-25/NANEM-mobile
cd NANEM-mobile

# 2. Install dependencies
flutter pub get

# 3. Generate model JSON
dart run build_runner build

# 4. Jalankan aplikasi di emulator atau perangkat
flutter run

# 5. Build APK
flutter build apk --release
```

Secara default aplikasi terhubung ke server PWS. Untuk menguji Django lokal dari emulator Android, jalankan `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000`. Untuk menguji UI memakai data mock, jalankan `flutter run --dart-define=USE_MOCK=true`.

---

## 🤖 Penggunaan AI

Selama pengembangan, tim menggunakan asisten AI (seperti Claude) sebagai teman diskusi dan alat bantu, antara lain untuk diskusi perancangan alur dan integrasi, perbaikan kode berdasarkan code review, penyusunan pesan commit dan komentar review, serta pengujian.

Keputusan akhir mengenai alur dan fitur tetap ditentukan oleh tim. Seluruh kode yang digunakan telah dipahami, disesuaikan, dan diuji sendiri oleh PIC masing-masing modul.

---

## 🔗 Tautan Penting

|                        | Tautan                                                                                                                                                                    |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 📱 **APK (Release)**   | [Unduh APK](https://github.com/PBP-C13-25/NANEM-mobile/releases/latest/download/app-release.apk) · [GitHub Releases](https://github.com/PBP-C13-25/NANEM-mobile/releases) |
| 🌐 **Web NANEM (PWS)** | https://jihan-nabiilah-nanem.pws.cs.ui.ac.id/                                                                                                                             |
| 💻 **Repositori Web**  | [Repositori Django PTS](https://github.com/PBP-C13-25/NANEM)                                                                                                              |
| 🎨 **Figma**           | [Buka Figma](https://www.figma.com/design/cHfPMtY5z1b3hZdhOH6qLj/Untitled?t=8elytltRLo4KhqEf-1)                                                                           |
| 🎬 **Video Promosi**   | [Tonton video NANEM di YouTube](https://youtu.be/W60vR6FZoH8)                                                                                                             |
