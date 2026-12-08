# ViseTube

ViseTube adalah aplikasi video original berbasis Flutter, versi 1.2.0+3, package `com.rafdevplay.visetube`, tanpa iklan dan tanpa login. Semua judul, nama channel, deskripsi, dan komentar di dalam mode contoh adalah data contoh karangan, bukan konten YouTube asli. Desainnya memakai tema gelap navy original, bukan aset, logo, atau kode YouTube. ViseTube bukan afiliasi NewPipe atau YouTube.

## Hasil dry-run Reverse API Engineer

Reverse API Engineer (rae) 0.17.0 sudah terpasang di venv lokal dan sudah dijalankan sampai tahap dry-run saja. Dry-run headless untuk youtube.com berstatus ok, dengan satu peringatan bahwa `ANTHROPIC_API_KEY` tidak diset. Dry-run headed gagal dengan `config_invalid` karena Chrome remote debugging tidak aktif di VM.

Tidak ada capture RAE sungguhan yang dijalankan. Alasannya:

1. Tidak ada auth model yang tersedia untuk menjalankan capture agent.
2. YouTube memakai deteksi bot yang agresif, sehingga capture browser berisiko diblokir.
3. API privat YouTube (Innertube) bukan API resmi.

## Urutan sumber data

`ApiClient` di `lib/data/youtube_api.dart` mencoba sumber data dengan urutan berikut:

1. API resmi, bila `--dart-define=YOUTUBE_API_KEY` terisi. Sumber ini memakai `YoutubeDataApiSource`.
2. API gaya NewPipe, sebagai default tanpa key. Sumber ini memakai `NewPipeStyleDataSource` di `lib/data/newpipe_api.dart`.
3. Data contoh lokal, sebagai fallback otomatis bila sumber 1 atau 2 gagal. Sumber ini memakai `SampleDataSource` di `lib/data/sample_data.dart`.

Beranda menampilkan label Live bila data berasal dari sumber Live, dan label Contoh beserta banner bila fallback ke data contoh sudah terjadi. Pencarian, trending, dan Shorts memakai sumber yang sama. Thumbnail memakai `Image.network` dari URL API bila ada, dengan fallback ke blok gradasi warna lama bila gambar gagal dimuat.

## API gaya NewPipe (Innertube WEB, tanpa akun)

Pendekatan ini mengikuti NewPipe Extractor, pustaka di balik aplikasi NewPipe (GPLv3), yang dibaca secara read-only dari repo TeamNewPipe/NewPipeExtractor. Tidak ada kode Java NewPipe yang disalin, tidak ada jar extractor yang dipakai, dan tidak ada judul atau thumbnail nyata yang disalin. Implementasi Dart di `lib/data/newpipe_api.dart` ditulis original berdasarkan perilaku yang didokumentasikan di kode extractor tersebut. Bila API resmi dibatasi atau proprietary, NewPipe mem-parse website atau memakai internal API, tanpa perlu akun. ViseTube mengikuti pola yang sama untuk sumber defaultnya, tanpa kredensial akun, tanpa cookie login, dan tanpa key pribadi.

### Endpoint dan client yang dipakai

Endpoint, semua di bawah `https://www.youtube.com/youtubei/v1/`, dengan POST JSON dan parameter `prettyPrint=false`, tanpa parameter `key`:

1. `search`, untuk pencarian dan kategori. Body memakai context client WEB ditambah `query`. Tanpa `params` pemfilter tipe, karena nilai `params` untuk filter video atau channel belum terverifikasi dari pembacaan dan ditandai unknown. Hasil dibaca dari `contents.twoColumnSearchResultsRenderer.primaryContents.sectionListRenderer.contents`, tiap `itemSectionRenderer.contents` berisi `videoRenderer`, `channelRenderer`, `playlistRenderer`, `showRenderer`, atau `lockupViewModel`.
2. `browse`, untuk trending, dengan `browseId` `FEtrending` dan tanpa `params`. Nilai `params` trending dari extractor belum terverifikasi dan ditandai unknown, jadi tidak dipakai. Respons di-parse secara rekursif dan toleran terhadap dua layout, `richGridRenderer` dan `twoColumnBrowseResultsRenderer`, karena layout trending saat ini belum terkonfirmasi dari file feed extractor terbaru.
3. `player`, untuk detail video dan stream. Body memakai `videoId`, `contentCheckOk` true, `racyCheckOk` true, `cpn` 16 karakter, dan `playbackContext` dengan referer halaman watch. Endpoint ini tidak memakai satu client tetap: layanan streaming di `lib/data/newpipe_api.dart` (`YoutubeStreamingService`) mencoba rantai client, ANDROID dulu lalu WEB, masing-masing dengan context dan header client-nya sendiri. Client VISIONOS di extractor memakai poToken dan SABR, dan itu tidak dipakai di ViseTube, lihat bagian Atribusi dan risiko.
4. Continuation, untuk halaman berikutnya. Token dibaca dari `continuationItemRenderer.continuationEndpoint.continuationCommand.token`. Halaman lanjutan diminta dengan POST ke endpoint yang sama (`search` atau `browse`) dengan body context ditambah `continuation`, dan dibaca dari `onResponseReceivedCommands[0].appendContinuationItemsAction.continuationItems`.

Context client WEB mengikuti pola client desktop di extractor: `context.client` berisi `hl` `id`, `gl` `ID`, `clientName` `WEB`, `clientVersion` dari hasil ekstraksi, `originalUrl` `https://www.youtube.com`, `platform` `DESKTOP`, dan `utcOffsetMinutes` 0; `context.request` berisi `internalExperimentFlags` kosong dan `useSsl` true; `context.user` berisi `lockedSafetyMode` false.

Header mengikuti `getYouTubeHeaders` di extractor: `Origin` dan `Referer` `https://www.youtube.com`, `X-YouTube-Client-Name` `1`, `X-YouTube-Client-Version` berisi versi client yang diekstrak, cookie `SOCS=CAE=` (cookie penolakan persetujuan default di extractor terbaru), dan `Content-Type` `application/json`.

### Versi client WEB dan key publik

Extractor terbaru tidak lagi mengirim parameter `key` pada request Innertube WEB. Versi client lama memakai key publik yang tertanam di halaman web, tetapi perilaku terbaru yang diikuti ViseTube adalah tanpa key. Versi client WEB diperoleh dengan membaca `https://www.youtube.com/sw.js_data`, membuang prefix `)]}'`, mem-parse JSON, dan membaca indeks `[0][2][0][0][16]`. Bila ekstraksi gagal, dipakai konstanta fallback `2.20260805.01.00` dari `ClientsConstants.java` di extractor, yang dideskripsikan di sana sebagai fallback terakhir bila ekstraksi gagal. Versi WEB berubah berkala, jadi fallback ini bisa basi. Fallback HTML dari halaman search untuk ekstraksi versi, yang ada di extractor, belum diimplementasikan di ViseTube dan ditandai unknown.

Tidak ada kredensial akun, cookie login, atau key pribadi yang di-hardcode di mana pun. Satu-satunya cookie yang dikirim adalah cookie penolakan persetujuan publik `SOCS=CAE=` di atas.

### Parsing

1. `videoRenderer`: `videoId`, judul dari teks `title` (runs digabung, atau `simpleText`), channel dari `longBylineText` lalu `ownerText` lalu `shortBylineText`, `channelId` dari `browseEndpoint.browseId` di byline, durasi dari `lengthText` lalu `lengthSeconds` lalu overlay thumbnail, status live dari badge `BADGE_STYLE_TYPE_LIVE_NOW` atau overlay `LIVE`, tanggal dari `publishedTimeText`, jumlah tayang dari `viewCountText` lalu `shortViewCountText`, thumbnail terakhir dari `thumbnail.thumbnails` (URL dinormalkan ke https), dan deskripsi singkat dari `detailedMetadataSnippets` atau `descriptionSnippet`.
2. `reelItemRenderer` untuk Shorts: judul dari `headline`, `videoId`, jumlah tayang dari `viewCountText`, dan thumbnail. Sesuai extractor, renderer ini tidak membawa nama channel, tanggal, atau durasi, jadi Shorts dari sumber Live menampilkan channel sebagai Tidak diketahui.
3. `shortsLockupViewModel`: judul dari `overlayMetadata.primaryText.content`, jumlah tayang dari `overlayMetadata.secondaryText.content`, `videoId` dari `reelWatchEndpoint` lalu `watchEndpoint` di `inlinePlayerData`, dan thumbnail dari `thumbnail.sources` atau `thumbnailViewModel`.
4. `lockupViewModel` untuk video reguler ada di hasil search, tetapi layout field-nya belum terverifikasi dan ditandai unknown, jadi renderer ini dilewati di ViseTube.
5. Durasi di-parse dari bentuk `12:34`, `1:02:03`, dan detik mentah. Jumlah tayang di-parse secara toleran untuk bentuk K, M, B, dan bentuk Indonesia rb dan jt, termasuk koma desimal seperti `1,2 rb`. Bentuk rb dan jt belum terverifikasi di kode extractor dan ditandai unknown, jadi parser bisa salah baca sebagian label.
6. Parsing toleran terhadap field hilang. Respons yang tidak dikenali, respons HTML, respons terlalu pendek, dan alert error dari YouTube ditolak dengan `YoutubeApiException` berbahasa Indonesia. Status 403 dan 429 mendapat pesan khusus. Status playability bukan OK, termasuk alasan bot, ditolak dengan pesan yang menyebut alasannya.

### Stream, pemutaran, dan signatureCipher

Pemutaran sudah diimplementasikan di v1.2 dengan `video_player`, tanpa chewie, lewat widget buatan sendiri di `lib/widgets/video_player_widget.dart`. Setelah inisialisasi berhasil, video langsung diputar (autoplay) di halaman detail dan Shorts. Widget menampilkan status memuat, error dengan tombol coba lagi, tombol putar/jeda, slider seek dengan posisi dan durasi, dan tombol suara. Controller di-dispose saat widget dilepas, dan di Shorts hanya halaman aktif yang membangun pemutar.

Ekstraksi stream ada di `lib/data/stream_extraction.dart` (`ExtractedStreams`): daftar `formats` dan `adaptiveFormats` dibaca terpisah. Hanya format progresif (video+audio dalam satu file) yang boleh menjadi stream utama, dengan urutan itag 18, lalu itag 22, lalu mp4 progresif lain berdasarkan bitrate, lalu progresif lain. Format adaptive video-only (mis. itag 137 mp4 tanpa audio) tidak pernah dipilih sebagai stream utama, karena hasilnya video tanpa suara. Bila hanya adaptive yang ada, stream tetap null dan video ditandai `adaptiveOnly`. Bila tidak ada progresif, dipakai `hlsManifestUrl` bila ada, lalu `dashManifestUrl`. Format yang hanya punya `signatureCipher` atau `cipher` tidak langsung menjadi jalan buntu: layanan streaming mencoba client berikutnya, dan baru ditandai `cipheredOnly` bila semua client yang dicoba hanya memberi format terenkripsi. ViseTube tidak mengimplementasikan decipher signature dan tidak mendekripsi parameter throttling `n`.

Status playability dipetakan setelah semua client fallback habis (`playabilityException`): alasan bot atau konfirmasi login, video privat, video dibatasi usia, dan status lain masing-masing mendapat pesan Indonesia yang jelas. Error client pertama tidak ditampilkan bila client berikutnya berhasil.

Komentar dan detail channel dari sumber Live belum diimplementasikan. Komentar yang tampil masih data contoh, dan halaman detail channel belum ada.

### Pola NewPipe yang ditiru, dan yang tidak ditiru

Yang ditiru, dalam bentuk kode Dart original (bukan salinan kode Java):

1. Pemisahan lapisan: layanan streaming (`YoutubeStreamingService`), ekstraksi stream (`ExtractedStreams`, `parsePlayerResponse`), dan info item (`Video`) dipisah, seperti pemisahan service, extractor, dan info di NewPipe. Sumber data tetap bisa diganti lewat `VideoDataSource`.
2. Rantai client untuk player: setiap percobaan memakai context dan header client-nya sendiri, dan kegagalan (status bukan OK, HTTP 400/403, tidak ada stream, hanya cipher) dilanjutkan ke client berikutnya sebelum error ditampilkan.
3. Ekstraksi client WEB dari `sw.js_data`, context dan header WEB, serta field player `videoId`, `contentCheckOk`, `racyCheckOk`, `cpn`, dan `playbackContext`.

Yang sengaja tidak ditiru:

1. Client VISIONOS beserta poToken, SABR, dan `serverAbrStreamingUrl`: butuh visitorData dan token tambahan, di luar cakupan ronde ini, dan tidak diperlukan karena ANDROID sudah memberi format progresif.
2. Decipher signature dari player JavaScript YouTube: tidak ditambahkan karena jalur ANDROID yang sudah terbukti tidak membutuhkannya, dan decipher yang tidak teruji akan menambah kerapuhan.
3. `visitorData` untuk client WEB: tidak dipakai; WEB hanya fallback, dan ANDROID tidak membutuhkannya untuk respons yang terverifikasi di bawah.
4. Client ANDROID itu sendiri bukan konstanta extractor terbaru yang dibaca (extractor terbaru yang dibaca hanya mendefinisikan WEB, WEB_REMIX, dan VISIONOS di `ClientsConstants.java`): ANDROID 20.10.38 adalah client yang diuji live secara terpisah dan terbukti, bukan salinan dari extractor.

### Bukti uji live client player

Diuji ulang dari VM pada 2026-12-08 dengan video yang sama (`dQw4w9WgXcQ`), tanpa akun atau cookie login, hanya memakai context dan header masing-masing client:

1. ANDROID 20.10.38: HTTP 200, playability OK, 1 format progresif dan 26 adaptive, itag 18 ber-URL langsung, probe HTTP Range `bytes=0-1023` ke URL itag 18 mengembalikan 206 `video/mp4` sepanjang 1024 byte. Dipakai sebagai client player pertama.
2. WEB 2.20261206.00.00 (versi dari `sw.js_data` saat pengujian): HTTP 200, playability UNPLAYABLE dengan alasan halaman perlu dimuat ulang, 0 format, tanpa HLS/DASH. Dipakai hanya sebagai fallback.
3. ANDROID 19.47.53: HTTP 400. Tidak dipakai.
4. MWEB, TVHTML5, IOS, dan ANDROID versi lain tidak diuji live dengan bukti yang sama, jadi tidak ditambahkan dan tidak diklaim.

### Atribusi dan risiko

Pendekatan Innertube di ViseTube mengikuti NewPipe Extractor, yang berlisensi GPLv3, dan ViseTube bukan afiliasi NewPipe atau YouTube. YouTube bisa mengubah struktur JSON, memutar versi client, atau memblokir akses anonim kapan saja, dan bila itu terjadi sumber Live akan gagal dan aplikasi jatuh ke mode contoh. Versi ANDROID 20.10.38 yang dipin bisa basi; tanda basinya adalah respons HTTP 400, yang akan memicu fallback ke WEB, dan versi itu harus diperbarui bila 400 terjadi terus. SABR dan `serverAbrStreamingUrl` tidak dipakai, jadi stream yang hanya tersedia lewat jalur itu tidak akan diputar. Sesuai peringatan di README NewPipe, NewPipe tidak tersedia di Play Store, dan aplikasi yang mengaku NewPipe di sana bukan dari tim NewPipe. ViseTube tidak boleh dipasarkan sebagai NewPipe atau sebagai YouTube.

## Cara setup API resmi

Langkah setup API resmi:

1. Buka Google Cloud Console dan buat atau pilih sebuah project.
2. Aktifkan YouTube Data API v3 untuk project tersebut.
3. Buat API key di bagian Credentials. Batasi key hanya untuk YouTube Data API v3 dan, bila memungkinkan, batasi pemakaiannya.
4. Jangan pernah menulis API key ke dalam kode, file `.env`, atau repo. Key hanya diberikan saat build atau run lewat define berikut.
5. Jalankan aplikasi dengan define:

```sh
flutter run --dart-define=YOUTUBE_API_KEY=KEY_ANDA
```

Untuk build web:

```sh
flutter build web --release --dart-define=YOUTUBE_API_KEY=KEY_ANDA
```

Dengan define tersebut, sumber resmi dipakai lebih dulu dan sumber gaya NewPipe tidak dipakai kecuali sumber resmi gagal. Tanpa define, sumber gaya NewPipe dipakai lebih dulu dan data contoh hanya muncul bila sumber Live gagal.

## Endpoint resmi yang dipakai

Bila mode API resmi aktif, `YoutubeDataApiSource` memakai endpoint berikut:

1. `GET https://www.googleapis.com/youtube/v3/search`, dengan field `part=snippet`, `type=video`, `maxResults`, dan `q` untuk kata kunci. Respons dipakai untuk mengambil `id.videoId`, `snippet.title`, `snippet.channelTitle`, `snippet.description`, dan `snippet.publishedAt`.
2. `GET https://www.googleapis.com/youtube/v3/videos`, dengan field `part=snippet,statistics,contentDetails` dan `id` berupa daftar id dari langkah search. Respons dipakai untuk mengambil `statistics.viewCount`, `statistics.likeCount`, dan `contentDetails.duration` dalam format ISO8601.

Penanganan error ada di `YoutubeDataApiException`. Status bukan 200 menghasilkan pesan yang menyebut status, API key, dan kuota. Status 403 ditandai sebagai kemungkinan kuota habis lewat `isQuotaExceeded`. Bila API key kosong, sumber resmi melempar error yang meminta key lewat define, dan tidak pernah memakai key hardcode.

## Mode contoh

Mode contoh tidak memakai jaringan. Filter chip di Beranda memfilter data contoh berdasarkan kategori. Tab Cari memfilter data contoh berdasarkan judul dan nama channel. Tab Buat menambahkan video hanya ke daftar Video Saya di memori sesi. Tab Anda menampilkan profil, statistik contoh, riwayat contoh, dan toggle notifikasi lokal. Mode contoh adalah fallback otomatis, bukan mode yang dipilih manual, dan label Contoh di Beranda menandai bila fallback sudah terjadi.

## Batasan yang jujur

1. Pemutaran memakai `video_player` untuk stream progresif, HLS, atau DASH yang didapat dari rantai client. Video adaptive-only (hanya format video/audio terpisah) belum didukung, dan video yang di semua client hanya punya format `signatureCipher` tidak bisa diputar. Stream live HLS belum diuji live secara khusus.
2. Tidak ada login, tidak ada upload ke server, dan tidak ada iklan.
3. Thumbnail memakai gambar jaringan dari URL API bila tersedia, dengan fallback ke blok gradasi warna dan ikon play bila gambar gagal dimuat. Avatar memakai lingkaran berisi inisial, bukan foto orang.
4. Komentar dari sumber Live belum diimplementasikan. Komentar yang tampil adalah data contoh. Detail channel dari sumber Live belum diimplementasikan.
5. Pemutaran di HP belum terverifikasi. Test yang lolos memakai fixture JSON buatan dan MockClient, bukan pemutaran di perangkat, dan probe live di atas hanya membuktikan URL itag 18 bisa diambil sebagian (Range 206), bukan pemutaran penuh di HP. YouTube bisa mengubah atau memblokir pendekatan ini kapan saja.
6. APK tidak dibuat di VM ini. APK dibuat lewat CI dari source ini.

## Menjalankan test dan build

```sh
flutter analyze
flutter test
flutter build web --release
```
