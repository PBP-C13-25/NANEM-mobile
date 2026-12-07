# Modul Katalog Tanaman (Bobby)

## Cakupan

- Katalog: gambar/fallback, nama, pencarian nama/nama ilmiah, kategori,
  filter media/cahaya/ruang, sorting, pagination, pull-to-refresh.
- Detail tanaman: deskripsi, kebutuhan lingkungan/media/perawatan, data yang
  belum diketahui, dan `GuideSection(plantId: plant.id)` milik Nicholas.
- Admin: daftar kelola, tambah/edit semua field yang diizinkan API,
  konfirmasi hapus, feedback sukses/error, dan reload daftar setelah perubahan.
- Tampilan mengikuti theme dan komponen bersama. Route dan access guard
  tetap memakai `lib/app/routes.dart`; tidak ada login atau role baru.

## Backend dan data

Memakai API plants pada repo Django NANEM (PR #40):

| Fungsi | Request |
| --- | --- |
| Daftar | `GET /api/plants/?q=&category=&medium=&sunlight=&space=&sort=&page=1` |
| Detail | `GET /api/plants/<id>/` |
| Tambah | `POST /api/plants/` |
| Edit | `PATCH /api/plants/<id>/` |
| Hapus | `DELETE /api/plants/<id>/` |

Daftar membaca envelope DRF `count`, `next`, `previous`, `results`.
Navigasi halaman tetap mengirim filter dan nomor halaman ke server asal;
tidak mengikuti URL respons ke host lain.

Form tidak mengirim `id`, `perenual_id`, atau timestamp. Nilai angka kosong
menjadi null; boolean nullable tetap membedakan true, false, dan null.
List sunlight dapat berisi beberapa pilihan. Validasi UI memberi feedback
cepat; validasi API tetap berlaku, termasuk nama duplikat.

Rainfall adalah ekuivalen harian dari curah hujan optimal tahunan, bukan
kebutuhan penyiraman. Panduan budidaya tidak disalin ke modul katalog.
DELETE mengikuti cascade backend, termasuk menghapus panduan terkait.

## Autentikasi dan koneksi

`CatalogService` memakai `AppServices.client` untuk mengirim token dari login
bersama. User yang sudah login dapat membuka daftar dan detail tanaman. Admin
(`is_staff`) dapat menambah, mengedit, dan menghapus melalui Kelola Tanaman.
Penanganan HTTP 401 dan error validasi mengikuti `ApiClient` dan `ApiException`
yang dipakai modul lain.

Katalog membaca data dari API Django. Jalankan dengan `USE_MOCK=false` dan
masuk dengan akun dari server yang dipakai. Untuk Django lokal, tambahkan
`--dart-define=API_BASE_URL=http://localhost:8000` di Chrome atau
`http://10.0.2.2:8000` di emulator Android. Tulis base URL tanpa `/api`
dan tanpa garis miring di akhir.

## Cara tes dengan PWS

Gunakan Flutter 3.50.1, sesuai CI repo mobile. Dari folder repo:

```sh
flutter pub get
dart run build_runner build
flutter run -d chrome --web-port 5000 --dart-define=USE_MOCK=false
```

PWS mengizinkan origin `http://localhost:5000` untuk pengujian Chrome. Pastikan
port 5000 kosong. Untuk HP atau emulator Android, pilih perangkat dari
`flutter devices` dan jalankan `flutter run -d <device-id> --dart-define=USE_MOCK=false`.

1. Login dengan akun user PWS, lalu buka **Katalog**. Cari nama tanaman,
   terapkan filter, dan pindah halaman. Buka detail lalu kembali. Kata kunci,
   filter, halaman, dan posisi scroll seharusnya tetap sama.
2. Di detail, cek bagian panduan jika PR Panduan Budidaya sudah ikut digabung.
3. Login dengan akun admin PWS dan buka **Profil → Kelola Tanaman**.
   Gunakan satu tanaman uji untuk tambah, edit, dan hapus. Muat ulang katalog
   web setelah tiap perubahan untuk memastikan kedua aplikasi memakai data yang sama.
4. Login ulang dengan akun user biasa dan pastikan menu Kelola Tanaman
   tidak tersedia.

## Tes otomatis

```sh
flutter analyze --no-fatal-infos
flutter test test/features/catalog
```

Tes katalog memakai fixture dan `MockClient` untuk memeriksa request, token,
validasi, navigasi, serta alur kelola tanpa mengakses PWS.
