import 'package:flutter/material.dart';

import '../models.dart';

const List<String> homeCategories = <String>[
  'Semua',
  'Game',
  'Diviralkan',
  'Podcast',
  'Musik',
  'Live',
  'Baru diupload',
];

const List<Channel> sampleChannels = <Channel>[
  Channel(
    id: 'dapur-ceria',
    name: 'Dapur Ceria',
    subscribers: '128 rb subscriber',
    color: Color(0xFF2E7D6B),
    description: 'Resep rumahan yang mudah diikuti.',
  ),
  Channel(
    id: 'lab-game',
    name: 'Lab Game Nusantara',
    subscribers: '342 rb subscriber',
    color: Color(0xFF3A5A9C),
    description: 'Ulasan dan panduan game buatan komunitas.',
  ),
  Channel(
    id: 'cerita-pagi',
    name: 'Cerita Pagi',
    subscribers: '56 rb subscriber',
    color: Color(0xFF8A5A2B),
    description: 'Podcast pendek tentang kebiasaan dan fokus.',
  ),
  Channel(
    id: 'musik-santai',
    name: 'Musik Santai',
    subscribers: '89 rb subscriber',
    color: Color(0xFF5B4A8A),
    description: 'Musik instrumental untuk belajar dan bekerja.',
  ),
  Channel(
    id: 'sains-ringan',
    name: 'Sains Ringan',
    subscribers: '175 rb subscriber',
    color: Color(0xFF2B6B8A),
    description: 'Penjelasan sains dengan bahasa sehari-hari.',
  ),
  Channel(
    id: 'kreasi-kita',
    name: 'Kreasi Kita',
    subscribers: '97 rb subscriber',
    color: Color(0xFF8A2B5A),
    description: 'Proyek kerajinan dan miniatur dari bahan sederhana.',
  ),
];

const List<Video> sampleVideos = <Video>[
  Video(
    id: 'video-turnamen-mini',
    title: 'Turnamen Mini: Strategi Awal untuk Pemain Baru',
    channelName: 'Lab Game Nusantara',
    category: 'Game',
    duration: Duration(minutes: 12, seconds: 34),
    viewsLabel: '45 rb x ditonton',
    uploadedAgo: '2 hari lalu',
    description:
        'Panduan strategi awal untuk pemain baru, dari memilih peran sampai membaca peta. Semua contoh memakai skenario latihan yang dibuat sendiri.',
    gradientStart: Color(0xFF1F4E79),
    gradientEnd: Color(0xFF0A1828),
    viewCount: 45000,
    likeCount: 3200,
  ),
  Video(
    id: 'video-cerita-fokus',
    title: 'Cerita Pagi: Belajar Fokus di Tengah Notifikasi',
    channelName: 'Cerita Pagi',
    category: 'Podcast',
    duration: Duration(minutes: 28, seconds: 10),
    viewsLabel: '18 rb x ditonton',
    uploadedAgo: '5 hari lalu',
    description:
        'Obrolan tentang cara menyusun waktu fokus, mematikan gangguan, dan mencatat progres harian tanpa aplikasi tambahan.',
    gradientStart: Color(0xFF7A4A1F),
    gradientEnd: Color(0xFF0A1828),
    viewCount: 18000,
    likeCount: 940,
  ),
  Video(
    id: 'video-musik-belajar',
    title: 'Musik Santai untuk Belajar, 30 Menit Tanpa Lirik',
    channelName: 'Musik Santai',
    category: 'Musik',
    duration: Duration(minutes: 30),
    viewsLabel: '62 rb x ditonton',
    uploadedAgo: '1 minggu lalu',
    description:
        'Kompilasi musik instrumental yang dibuat untuk menemani sesi belajar. Putar dari awal sampai selesai tanpa jeda iklan di dalam daftar ini.',
    gradientStart: Color(0xFF4A3A7A),
    gradientEnd: Color(0xFF0A1828),
    viewCount: 62000,
    likeCount: 4100,
  ),
  Video(
    id: 'video-siaran-kamera',
    title: 'Siaran Langsung: Tanya Jawab Seputar Kamera HP',
    channelName: 'Sains Ringan',
    category: 'Live',
    duration: Duration.zero,
    viewsLabel: '1,2 rb sedang menonton',
    uploadedAgo: 'Sedang live',
    description:
        'Sesi tanya jawab langsung tentang cara memakai kamera HP untuk merekam video yang stabil dan terang.',
    gradientStart: Color(0xFF1F6B6B),
    gradientEnd: Color(0xFF0A1828),
    viewCount: 1200,
    likeCount: 210,
    isLive: true,
  ),
  Video(
    id: 'video-kota-karton',
    title: 'Kota Mini dari Karton, Dibangun Selama 7 Hari',
    channelName: 'Kreasi Kita',
    category: 'Diviralkan',
    duration: Duration(minutes: 9, seconds: 47),
    viewsLabel: '210 rb x ditonton',
    uploadedAgo: '3 hari lalu',
    description:
        'Proses membangun kota mini dari karton bekas, lengkap dengan jalan, lampu, dan rumah kecil. Setiap bagian dibuat bertahap selama tujuh hari.',
    gradientStart: Color(0xFF7A2B4A),
    gradientEnd: Color(0xFF0A1828),
    viewCount: 210000,
    likeCount: 15200,
  ),
  Video(
    id: 'video-robot-pembersih',
    title: 'Uji Coba Robot Pembersih Buatan Sendiri',
    channelName: 'Sains Ringan',
    category: 'Baru diupload',
    duration: Duration(minutes: 14, seconds: 5),
    viewsLabel: '8 rb x ditonton',
    uploadedAgo: '6 jam lalu',
    description:
        'Uji coba pertama robot pembersih rakitan sendiri di tiga jenis lantai. Hasilnya dicatat apa adanya, termasuk bagian yang belum rapi.',
    gradientStart: Color(0xFF2B5A3A),
    gradientEnd: Color(0xFF0A1828),
    viewCount: 8000,
    likeCount: 610,
    isNew: true,
  ),
  Video(
    id: 'video-level-platformer',
    title: 'Membuat Level Pertama di Game Platformer Sederhana',
    channelName: 'Lab Game Nusantara',
    category: 'Game',
    duration: Duration(minutes: 21, seconds: 18),
    viewsLabel: '27 rb x ditonton',
    uploadedAgo: '4 hari lalu',
    description:
        'Langkah membuat level pertama: menata platform, menempatkan rintangan, dan menguji alur sampai bisa diselesaikan tanpa jalan buntu.',
    gradientStart: Color(0xFF1F3A6B),
    gradientEnd: Color(0xFF0A1828),
    viewCount: 27000,
    likeCount: 1800,
  ),
  Video(
    id: 'video-anggaran-bulanan',
    title: 'Podcast: Cara Menyusun Anggaran Bulanan yang Realistis',
    channelName: 'Cerita Pagi',
    category: 'Podcast',
    duration: Duration(minutes: 33, seconds: 42),
    viewsLabel: '11 rb x ditonton',
    uploadedAgo: '2 minggu lalu',
    description:
        'Cara menyusun anggaran bulanan dari penghasilan nyata, memisahkan kebutuhan dan keinginan, dan menyiapkan dana darurat secara bertahap.',
    gradientStart: Color(0xFF6B4A1F),
    gradientEnd: Color(0xFF0A1828),
    viewCount: 11000,
    likeCount: 720,
  ),
];

const List<ShortItem> sampleShorts = <ShortItem>[
  ShortItem(
    id: 'short-lompat-ganda',
    title: 'Trik Lompat Ganda yang Sering Terlewat',
    channelName: 'Lab Game Nusantara',
    category: 'Game',
    likes: 8200,
    commentsCount: 143,
    gradientStart: Color(0xFF2E5A8A),
    gradientEnd: Color(0xFF7A2B4A),
  ),
  ShortItem(
    id: 'short-kucing-robot',
    title: 'Kucing dan Robot Mainan, Siapa Menang?',
    channelName: 'Kreasi Kita',
    category: 'Diviralkan',
    likes: 21400,
    commentsCount: 512,
    gradientStart: Color(0xFF8A5A2B),
    gradientEnd: Color(0xFF2E7D6B),
  ),
  ShortItem(
    id: 'short-piano-pagi',
    title: 'Melodi Piano 15 Detik untuk Pagi Hari',
    channelName: 'Musik Santai',
    category: 'Musik',
    likes: 4300,
    commentsCount: 67,
    gradientStart: Color(0xFF5B4A8A),
    gradientEnd: Color(0xFF2B6B8A),
  ),
  ShortItem(
    id: 'short-menunda',
    title: 'Satu Menit: Kenapa Kita Suka Menunda?',
    channelName: 'Cerita Pagi',
    category: 'Podcast',
    likes: 6100,
    commentsCount: 98,
    gradientStart: Color(0xFF7A4A1F),
    gradientEnd: Color(0xFF3A5A9C),
  ),
  ShortItem(
    id: 'short-miniatur-rumah',
    title: 'Proses Cetak Miniatur Rumah, Bagian 1',
    channelName: 'Kreasi Kita',
    category: 'Baru diupload',
    likes: 9800,
    commentsCount: 201,
    gradientStart: Color(0xFF2B6B4A),
    gradientEnd: Color(0xFF8A2B5A),
  ),
  ShortItem(
    id: 'short-mode-balap',
    title: 'Reaksi Pertama Mencoba Mode Balap Baru',
    channelName: 'Lab Game Nusantara',
    category: 'Game',
    likes: 11200,
    commentsCount: 234,
    gradientStart: Color(0xFF1F4E79),
    gradientEnd: Color(0xFF5B4A8A),
  ),
];

const List<Comment> sampleComments = <Comment>[
  Comment(
    id: 'comment-1',
    author: 'Rina',
    text:
        'Penjelasannya runtut dan mudah diikuti. Ditunggu bagian lanjutannya.',
    likes: 124,
    timeAgo: '2 jam lalu',
  ),
  Comment(
    id: 'comment-2',
    author: 'Budi Santoso',
    text:
        'Saya coba langkah keduanya dan langsung terasa bedanya. Terima kasih.',
    likes: 86,
    timeAgo: '5 jam lalu',
  ),
  Comment(
    id: 'comment-3',
    author: 'Sari',
    text:
        'Bagian tengahnya paling membantu. Semoga dibuat versi yang lebih panjang.',
    likes: 41,
    timeAgo: '1 hari lalu',
  ),
  Comment(
    id: 'comment-4',
    author: 'Agus',
    text: 'Kualitas gambarnya bersih dan suaranya jelas. Lanjutkan.',
    likes: 19,
    timeAgo: '2 hari lalu',
  ),
];

Channel channelForVideo(Video video) {
  return sampleChannels.firstWhere(
    (channel) => channel.name == video.channelName,
    orElse: () => Channel(
      id: 'channel-lain',
      name: video.channelName,
      subscribers: 'Belum ada data subscriber',
      color: const Color(0xFF2A3648),
    ),
  );
}
