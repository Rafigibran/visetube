# ViseTube

ViseTube adalah aplikasi video original berbasis Flutter, versi 1.5.0+6, package `com.rafdevplay.visetube`, tanpa iklan dan tanpa login. Semua judul, nama channel, deskripsi, dan komentar di dalam mode contoh adalah data contoh karangan, bukan konten YouTube asli. Desainnya memakai tema gelap navy original, bukan aset, logo, atau kode YouTube. ViseTube bukan afiliasi NewPipe atau YouTube.

## Pemutaran video 1.5.0+6

Sejak versi ini, aplikasi bisa memutar video YouTube sungguhan, bukan hanya data contoh.

1. Daftar video, pencarian, dan Shorts tetap memakai pembacaan Innertube manual di `lib/data/newpipe_api.dart`, seperti NewPipe.
2. URL stream diambil oleh `lib/data/extractor_api.dart` memakai paket `youtube_explode_dart`. Paket ini memecahkan `signatureCipher` dan parameter `n`, jadi URL yang dihasilkan bisa diputar.
3. Urutan percobaan: client bawaan tanpa halaman tonton, lalu client IOS (sering memberi HLS), lalu rantai client manual ANDROID/VISIONOS/WEB, lalu data contoh.
4. Pemutar memakai `video_player`. Header tambahan (User-Agent) dikirim untuk manifest HLS.

Batasan yang jujur:

1. Stream gabungan YouTube dibatasi sekitar 360p. Kualitas lebih tinggi hanya tersedia sebagai video dan audio terpisah, dan penggabungan dua stream belum diimplementasikan.
2. YouTube membatasi permintaan dari alamat IP pusat data. Di VM ini, sebagian besar video menjawab "unplayable", sedangkan satu video uji (URL stream `itag=18`, jawaban HTTP 206 `video/mp4`) berhasil. Perilaku di HP dengan IP seluler bisa berbeda dan belum diuji di perangkat.
3. Tidak ada login, tidak ada poToken, dan tidak ada cookie akun. Video yang butuh login atau dibatasi usia tidak bisa diputar.
4. Di web, permintaan ekstraksi diblokir CORS, jadi aplikasi web memakai data contoh.

## Desain 1.5.0+6

Versi ini memakai susunan layar Beranda seperti referensi desain yang diminta:

1. Bilah atas: logo ViseTube merah, tombol cast, lonceng notifikasi dengan lencana merah `9+`, dan tombol cari.
2. Baris chip pil: satu chip ikon bulat, lalu `Semua`, `Game`, `Diviralkan`, `Podcast`, dan kategori lain. Chip terpilih berwarna putih dengan teks navy.
3. Shorts: dua petak per baris dengan judul di atas gradasi gelap, tinggi tetap 190 px agar tidak melebar di layar besar.
4. Satu kartu unggulan selebar layar dengan lencana durasi, avatar channel, judul, dan baris `channel · tayangan · waktu`.
5. Sisa feed dalam kisi dua kolom dengan thumbnail 16:9, lencana durasi, judul dua baris, dan baris meta satu baris.
6. Navigasi bawah: Beranda, Shorts, Buat, Subscription, Anda, dengan ikon terisi saat aktif.

Menarik layar ke bawah akan memuat ulang feed. Semua warna, sudut, dan jarak diatur di `lib/theme.dart`.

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

Beranda menampilkan label Live bila data berasal dari sumber Live, dan label Contoh beserta banner bila fallback ke data contoh sudah terjadi. Banner contoh menampilkan alasan gagal persis seperti yang disimpan `ApiClient` (`lastErrorMessage`) dan tombol Coba lagi yang memuat ulang feed Live. Data contoh tidak pernah berpura-pura menjadi feed normal. Up Next di halaman detail memakai video Live dari sumber yang sama bila sedang mode Live; mode contoh tetap memakai data contoh. Layar Profil menampilkan versi aplikasi yang terinstal, supaya screenshot bisa membuktikan versi APK. Pencarian, trending, dan Shorts memakai sumber yang sama. Thumbnail memakai `Image.network` dari URL API bila ada, dengan fallback ke blok gradasi warna lama bila gambar gagal dimuat.

## API gaya NewPipe (Innertube WEB, tanpa akun)

Pendekatan ini mengikuti NewPipe Extractor, pustaka di balik aplikasi NewPipe (GPLv3), yang dibaca secara read-only dari repo TeamNewPipe/NewPipeExtractor. Tidak ada kode Java NewPipe yang disalin, tidak ada jar extractor yang dipakai, dan tidak ada judul atau thumbnail nyata yang disalin. Implementasi Dart di `lib/data/newpipe_api.dart` ditulis original berdasarkan perilaku yang didokumentasikan di kode extractor tersebut. Bila API resmi dibatasi atau proprietary, NewPipe mem-parse website atau memakai internal API, tanpa perlu akun. ViseTube mengikuti pola yang sama untuk sumber defaultnya, tanpa kredensial akun, tanpa cookie login, dan tanpa key pribadi.

### Endpoint dan client yang dipakai

Endpoint, semua di bawah `https://www.youtube.com/youtubei/v1/`, dengan POST JSON dan parameter `prettyPrint=false`, tanpa parameter `key`:

1. `search`, untuk pencarian, kategori, dan feed Beranda. Body memakai context client WEB ditambah `query`. Feed Beranda tidak memakai `browse` dengan `browseId` `FEtrending`: probe live 2026-12-08 membuktikan endpoint itu selalu 400 `INVALID_ARGUMENT` dari VM, dengan atau tanpa `params` extractor, jadi feed Semua memakai query `trending` dan Baru diupload memakai query `video terbaru` lewat `search`. Tanpa `params` pemfilter tipe, karena nilai `params` untuk filter video atau channel belum terverifikasi dari pembacaan dan ditandai unknown. Hasil dibaca dari `contents.twoColumnSearchResultsRenderer.primaryContents.sectionListRenderer.contents`, tiap `itemSectionRenderer.contents` berisi `videoRenderer`, `channelRenderer`, `playlistRenderer`, `showRenderer`, atau `lockupViewModel`.
2. `browse`, tidak dipakai lagi untuk feed. `FEwhat_to_watch` hanya mengembalikan nudge riwayat kosong tanpa video secara anonim, dan `FEtrending` selalu 400, jadi endpoint ini tidak dipakai di v1.5.0+6.
3. `player`, untuk detail video dan stream. Body memakai `videoId`, `contentCheckOk` true, `racyCheckOk` true, dan `cpn` 16 karakter; `playbackContext` hanya dipakai pada percobaan WEB. Endpoint ini tidak memakai satu client tetap: layanan streaming di `lib/data/newpipe_api.dart` (`YoutubeStreamingService`) mencoba rantai client, ANDROID dulu, lalu VISIONOS, lalu WEB, masing-masing dengan context dan header client-nya sendiri. Client VISIONOS memakai URL `youtubei.googleapis.com` dengan parameter `t` (12 karakter) dan `id`, header User-Agent visionOS, dan `X-Goog-Api-Format-Version` 2, sesuai extractor; poToken dan SABR tidak dipakai, lihat bagian Pola NewPipe yang ditiru.
4. Continuation, untuk halaman berikutnya. Token dibaca dari `continuationItemRenderer.continuationEndpoint.continuationCommand.token`. Halaman lanjutan diminta dengan POST ke endpoint `search` dengan body context ditambah `continuation`, dan dibaca dari `onResponseReceivedCommands[0].appendContinuationItemsAction.continuationItems`.

Context client WEB mengikuti pola client desktop di extractor: `context.client` berisi `hl` `id`, `gl` `ID`, `clientName` `WEB`, `clientVersion` dari hasil ekstraksi, `originalUrl` `https://www.youtube.com`, `platform` `DESKTOP`, dan `utcOffsetMinutes` 0; `context.request` berisi `internalExperimentFlags` kosong dan `useSsl` true; `context.user` berisi `lockedSafetyMode` false.

Header mengikuti `getYouTubeHeaders` di extractor: `Origin` dan `Referer` `https://www.youtube.com`, `X-YouTube-Client-Name` `1`, `X-YouTube-Client-Version` berisi versi client yang diekstrak, cookie `SOCS=CAE=` (cookie penolakan persetujuan default di extractor terbaru), dan `Content-Type` `application/json`.

### Versi client WEB dan key publik

Extractor terbaru tidak lagi mengirim parameter `key` pada request Innertube WEB. Versi client lama memakai key publik yang tertanam di halaman web, tetapi perilaku terbaru yang diikuti ViseTube adalah tanpa key. Versi client WEB diperoleh dengan membaca `https://www.youtube.com/sw.js_data`, membuang prefix `)]}'`, mem-parse JSON, dan membaca indeks `[0][2][0][0][16]`. Bila ekstraksi sw.js_data gagal, dipakai fallback halaman HTML search, sesuai extractor: `ytInitialData` di halaman dibaca, lalu `serviceTrackingParams` dari respons CSI (`cver`) atau ECATCHER (`client.version`), lalu regex `INNERTUBE_CONTEXT_CLIENT_VERSION`, `innertube_context_client_version`, dan `client.version=`. Bila semua jalur gagal, dipakai konstanta fallback `2.20260805.01.00` dari `ClientsConstants.java` di extractor, yang dideskripsikan di sana sebagai fallback terakhir bila ekstraksi gagal. Versi WEB berubah berkala, jadi fallback ini bisa basi. Validasi versi hardcode lewat endpoint `guide`, yang dilakukan extractor, belum diimplementasikan di ViseTube dan ditandai unknown.

`visitorData` diperoleh dari POST `visitor_id` dengan context yang sama, dibaca dari `responseContext.visitorData`, sesuai extractor. Di ViseTube, `visitorData` dipakai untuk percobaan player VISIONOS, dan bersifat best-effort: bila fetch `visitor_id` gagal, percobaan VISIONOS tetap jalan tanpa `visitorData`, karena probe live membuktikan VISIONOS tetap OK tanpa `visitorData` dari VM. Untuk WEB, probe live membuktikan `visitorData` tidak mengubah hasil player (tetap UNPLAYABLE), jadi WEB tidak bergantung padanya.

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

Ekstraksi stream ada di `lib/data/stream_extraction.dart` (`ExtractedStreams`): daftar `formats` dan `adaptiveFormats` dibaca terpisah. Hanya format progresif (video+audio dalam satu file) yang boleh menjadi stream utama, dengan urutan itag 18, lalu itag 22, lalu mp4 progresif lain berdasarkan bitrate, lalu progresif lain. Format adaptive video-only (mis. itag 137 mp4 tanpa audio) tidak pernah dipilih sebagai stream utama, karena hasilnya video tanpa suara. Bila hanya adaptive yang ada, stream tetap null dan video ditandai `adaptiveOnly`. Bila tidak ada progresif, dipakai `hlsManifestUrl` bila ada, lalu `dashManifestUrl`. Jalur HLS ini penting untuk client VISIONOS, yang hanya mengembalikan format adaptive plus manifest HLS. Format yang hanya punya `signatureCipher` atau `cipher` tidak langsung menjadi jalan buntu: layanan streaming mencoba client berikutnya, dan baru ditandai `cipheredOnly` bila semua client yang dicoba hanya memberi format terenkripsi. ViseTube tidak mengimplementasikan decipher signature dan tidak mendekripsi parameter throttling `n`, karena URL ANDROID dan VISIONOS yang terverifikasi live memakai parameter `n` apa adanya dan tetap mengembalikan Range 206.

Status playability dipetakan setelah semua client fallback habis (`playabilityException`): alasan bot atau konfirmasi login, video privat, video dibatasi usia, dan status lain masing-masing mendapat pesan Indonesia yang jelas. Error client pertama tidak ditampilkan bila client berikutnya berhasil.

Komentar dan detail channel dari sumber Live belum diimplementasikan. Komentar yang tampil masih data contoh, dan halaman detail channel belum ada.

### Pola NewPipe yang ditiru, dan yang tidak ditiru

Yang ditiru, dalam bentuk kode Dart original (bukan salinan kode Java):

1. Pemisahan lapisan: layanan streaming (`YoutubeStreamingService`), ekstraksi stream (`ExtractedStreams`, `parsePlayerResponse`), dan info item (`Video`) dipisah, seperti pemisahan service, extractor, dan info di NewPipe. Sumber data tetap bisa diganti lewat `VideoDataSource`.
2. Rantai client untuk player: setiap percobaan memakai context dan header client-nya sendiri, dan kegagalan (status bukan OK, HTTP 400/403, tidak ada stream, hanya cipher) dilanjutkan ke client berikutnya sebelum error ditampilkan. Urutannya ANDROID, VISIONOS (client stream extractor), lalu WEB (client metadata extractor).
3. Ekstraksi client WEB dari `sw.js_data` dengan fallback halaman HTML search, context dan header WEB, field player `videoId`, `contentCheckOk`, `racyCheckOk`, dan `cpn`.
4. Client VISIONOS untuk stream: field client dan device lengkap (VISIONOS 1.04, WATCH, MOBILE, Apple, RealityDevice17,1, visionOS 26.6.0.23O770), User-Agent visionOS, `X-Goog-Api-Format-Version` 2, URL gapis dengan parameter `t` dan `id`, dan `visitorData` yang diambil dari endpoint `visitor_id`, sesuai `YoutubeStreamHelper.java` dan `InnertubeClientRequestInfo.java` di extractor.
5. Feed lewat `search`, bukan `browse` trending, karena probe live membuktikan `FEtrending` selalu 400 dari VM; ini penyimpangan dari extractor yang didasarkan bukti, bukan tebakan.

Yang sengaja tidak ditiru:

1. poToken dan SABR/`serverAbrStreamingUrl` pada client VISIONOS: poToken dibuat oleh implementasi `PoTokenProvider` di aplikasi NewPipe, bukan di extractor, dan cara menghasilkannya adalah unknown dari pembacaan extractor saja. Probe live membuktikan VISIONOS tetap OK dan manifest HLS-nya bisa diambil tanpa poToken dari VM, jadi jalur ini tidak ditambahkan.
2. Decipher signature dari player JavaScript YouTube: tidak ditambahkan karena jalur ANDROID dan VISIONOS yang sudah terbukti tidak membutuhkannya, dan decipher butuh menjalankan kode player YouTube yang diekstrak di mesin JavaScript, yang rapuh dan di luar cakupan ronde ini.
3. Validasi versi hardcode lewat endpoint `guide`: belum diimplementasikan, ditandai unknown.
4. Client ANDROID itu sendiri bukan konstanta extractor terbaru yang dibaca (extractor terbaru yang dibaca hanya mendefinisikan WEB, WEB_REMIX, dan VISIONOS di `ClientsConstants.java`): ANDROID 20.10.38 adalah client yang diuji live secara terpisah dan terbukti, bukan salinan dari extractor.

### Bukti uji live client player dan feed

Diuji dari VM pada 2026-12-08 dengan video yang sama (`dQw4w9WgXcQ`), tanpa akun atau cookie login, hanya memakai context dan header masing-masing client. Versi WEB saat pengujian adalah `2.20261206.00.00` dari `sw.js_data`:

1. ANDROID 20.10.38: HTTP 200, playability OK, 27 sampai 30 format, semua ber-URL langsung, itag 18 hadir, probe HTTP Range `bytes=0-1023` ke URL itag 18 (dengan parameter `n` apa adanya) mengembalikan 206 `video/mp4` sepanjang 1024 byte. Dipakai sebagai client player pertama. Search dengan ANDROID mengembalikan 0 video, jadi ANDROID tidak dipakai untuk search.
2. VISIONOS 1.04: HTTP 200, playability OK, 27 format adaptive plus `hlsManifestUrl`, tanpa format progresif. Manifest HLS mengembalikan GET 200 `application/vnd.apple.mpegurl`, 34.397 byte. Bekerja dengan dan tanpa `visitorData`. Dipakai sebagai client player kedua; stream-nya lewat manifest HLS.
3. WEB 2.20261206.00.00: HTTP 200, playability UNPLAYABLE dengan alasan halaman perlu dimuat ulang, 0 format, tanpa HLS/DASH, dengan dan tanpa `visitorData`. Dipakai hanya sebagai fallback metadata. Search WEB bekerja: 12 video untuk "flutter tutorial", dan query kosong mengembalikan 0.
4. `browse` `FEtrending`: HTTP 400 `INVALID_ARGUMENT` di semua varian yang dicoba (tanpa params, dengan params extractor, dengan visitorData, dengan versi hardcode, `FEexplore`). Tidak dipakai. `FEwhat_to_watch` mengembalikan 200 tetapi hanya nudge riwayat tanpa video.
5. ANDROID 19.47.53 dan IOS 19.47.53: HTTP 400. ANDROID_EMBEDDED_PLAYER: 403. MWEB dan TVHTML5: UNPLAYABLE seperti WEB. Tidak dipakai.

### Atribusi dan risiko

Pendekatan Innertube di ViseTube mengikuti NewPipe Extractor, yang berlisensi GPLv3, dan ViseTube bukan afiliasi NewPipe atau YouTube. YouTube bisa mengubah struktur JSON, memutar versi client, atau memblokir akses anonim kapan saja, dan bila itu terjadi sumber Live akan gagal dan aplikasi jatuh ke mode contoh dengan alasan yang ditampilkan. Versi ANDROID 20.10.38 yang dipin bisa basi; tanda basinya adalah respons HTTP 400, yang akan memicu fallback ke VISIONOS lalu WEB, dan versi itu harus diperbarui bila 400 terjadi terus. SABR dan `serverAbrStreamingUrl` tidak dipakai, jadi stream yang hanya tersedia lewat jalur itu tidak akan diputar. poToken tidak dipakai, jadi sebagian format bisa tidak tersedia bila YouTube mewajibkannya. Sesuai peringatan di README NewPipe, NewPipe tidak tersedia di Play Store, dan aplikasi yang mengaku NewPipe di sana bukan dari tim NewPipe. ViseTube tidak boleh dipasarkan sebagai NewPipe atau sebagai YouTube.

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

1. Pemutaran memakai `video_player` untuk stream progresif, HLS, atau DASH yang didapat dari rantai client. Video adaptive-only (hanya format video/audio terpisah, tanpa manifest HLS/DASH) belum didukung, dan video yang di semua client hanya punya format `signatureCipher` tidak bisa diputar. Stream live HLS belum diuji live secara khusus, dan poToken tidak dipakai.
2. Tidak ada login, tidak ada upload ke server, dan tidak ada iklan.
3. Thumbnail memakai gambar jaringan dari URL API bila tersedia, dengan fallback ke blok gradasi warna dan ikon play bila gambar gagal dimuat. Avatar memakai lingkaran berisi inisial, bukan foto orang.
4. Komentar dari sumber Live belum diimplementasikan. Komentar yang tampil adalah data contoh. Detail channel dari sumber Live belum diimplementasikan.
5. Pemutaran di HP belum terverifikasi. Test yang lolos memakai fixture JSON buatan dan MockClient, bukan pemutaran di perangkat, dan probe live di atas hanya membuktikan URL itag 18 bisa diambil sebagian (Range 206) dan manifest HLS VISIONOS bisa diambil, bukan pemutaran penuh di HP. YouTube bisa mengubah atau memblokir pendekatan ini kapan saja. Perilaku di HP bisa berbeda dari VM karena IP, jaringan, dan versi client yang dipin.
6. APK tidak dibuat di VM ini. APK dibuat lewat CI dari source ini.
7. Validasi versi WEB hardcode lewat endpoint `guide` belum diimplementasikan, dan generasi poToken adalah unknown dari pembacaan extractor saja.

## Cara melaporkan kegagalan

Bila video Live masih tidak bisa ditonton di HP, kirim:

1. Screenshot Beranda yang menunjukkan chip Live atau Contoh, beserta alasan error dan tombol Coba lagi bila banner contoh tampil.
2. Versi aplikasi dari layar Profil (mis. "ViseTube 1.5.0+6").
3. Satu judul video Live yang dicoba, dan apa yang terjadi setelah judul itu diketuk (memutar, placeholder, atau pesan error).

## Menjalankan test dan build

```sh
flutter analyze
flutter test
flutter build web --release
```
