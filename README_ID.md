# MSA Studio Online — Panduan Deploy (Indonesia)

Paket ini menyiapkan MSA Studio untuk URL publik dengan login multi-user dan penyimpanan cloud melalui Supabase.

## Isi paket
- `index.html` — aplikasi MSA Studio.
- `config.js` — tempat Project URL dan anon/publishable key Supabase.
- `supabase/schema.sql` — tabel, trigger audit, dan Row Level Security (RLS).

## Penting tentang akses publik
URL website dapat dibuka publik, tetapi data aplikasi tetap memerlukan login. Akun baru otomatis berstatus **viewer** (hanya melihat). Admin dapat mengubah anggota yang boleh menginput menjadi **editor**. Jangan pernah memasukkan `service_role` key ke `config.js`.

## Langkah 1 — Buat database Supabase
1. Buat project di https://supabase.com/.
2. Buka SQL Editor.
3. Jalankan seluruh isi `supabase/schema.sql`.
4. Buka Project Settings → API dan salin Project URL serta anon/publishable key.
5. Isi dua nilai tersebut di `config.js`.

## Langkah 2 — Buat akun admin pertama
1. Jalankan aplikasi melalui hosting HTTPS (langkah 3), lalu pilih Daftar Akun.
2. Konfirmasi email jika Supabase meminta verifikasi.
3. Di Supabase → Table Editor → `profiles`, ubah role akun pertama menjadi `admin`; atau jalankan SQL berikut dengan email akun Anda:

```sql
update public.profiles set role='admin' where email='email-admin@perusahaan.com';
```

4. Untuk memberi akses input ke user lain:

```sql
update public.profiles set role='editor' where email='qc-member@perusahaan.com';
```

Akun baru default `viewer`. Editor dapat membuat dan mengubah study bersama. Admin juga dapat menghapus study dan mengelola role melalui database.

## Langkah 3 — Deploy ke Vercel
1. Buat akun Vercel dan repository GitHub baru.
2. Upload seluruh isi folder ini ke repository (root harus berisi `index.html` dan `config.js`).
3. Import repository di https://vercel.com/ dan deploy sebagai static site (tanpa build command; output directory `.`).
4. Tambahkan domain Vercel ke Supabase → Authentication → URL Configuration → Site URL dan Redirect URLs.
5. Buka URL Vercel dari laptop/HP, login, buat study online.

Alternatif: deploy folder ini sebagai static site di hosting HTTPS lain.

## Cara pakai cloud
1. Login dengan akun yang sudah dibuat.
2. Pilih modul Attribute Repeat / Attribute No Repeat / Gage R&R.
3. Isi nama study di Cloud Study Records.
4. Klik **Buat Study Online**. Study ini menjadi record cloud aktif.
5. Setiap perubahan input akan otomatis disinkronkan setelah jeda singkat. Klik **Simpan Sekarang** untuk memaksa simpan.
6. Dari perangkat lain, login dengan akun yang berhak, pilih study di riwayat, lalu klik **Buka Study**.

## Backup dan pemulihan
- Perubahan study disimpan ke PostgreSQL Supabase; tabel audit mencatat insert/update/delete.
- Ketersediaan backup database otomatis dan retensinya bergantung pada paket/fitur Supabase yang dipilih. Pastikan paket yang digunakan menyediakan backup yang sesuai kebutuhan perusahaan.
- Tetap gunakan Export JSON sebagai backup tambahan sebelum perubahan besar.
- Lakukan uji restore berkala. Jangan menganggap audit log sebagai pengganti backup database.

## Catatan validasi perhitungan
Aplikasi mempertahankan metrik Attribute yang diminta. Agreement Between Appraisers dihitung dari pasangan judgement pada part yang sama; pada Repeat, pasangan Trial 1–Trial 2 dari appraiser yang sama dikeluarkan dari numerator dan denominator, mengikuti sheet `MSACalc (Attribute)` pada workbook yang diberikan.

Gage R&R menggunakan Average & Range Method dan konstanta K1/K2/K3 yang ditampilkan di form. Nilai konstanta harus sesuai dengan desain study yang digunakan. Template sumber menyediakan contoh default 10 parts × 3 appraisers × 2 trials; jika desain diubah, pastikan konstanta yang dimasukkan memang sesuai.

## Batasan versi awal
- Aplikasi ini merupakan starter deployment. Uji silang seluruh dataset terhadap workbook Excel sebelum dipakai sebagai rekaman mutu resmi.
- Akun user dikelola melalui Supabase Auth dan tabel `profiles`; manajemen user berbasis UI belum disediakan.
- Jangan memasukkan data rahasia perusahaan ke project publik tanpa persetujuan IT/InfoSec dan penilaian kebijakan perusahaan.
