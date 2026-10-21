# Fix V5.1

Memperbaiki Android resource linking error:

`'#0B0B0F' is incompatible with attribute drawable (attr) reference`

Penyebabnya adalah warna literal dipasang langsung pada atribut `android:drawable`.
Sekarang launch background menggunakan `<shape>` + `<solid android:color="#0B0B0F" />`,
yang valid untuk `drawable` dan `drawable-v21`.

Fitur V5 tetap:
- Profil tanpa notifikasi.
- Profil tanpa pilihan tema.
- Tema tetap gelap.
- Splash Monaco/F1 HISTORY.
- Loading skeleton yang mengikuti Figma.
