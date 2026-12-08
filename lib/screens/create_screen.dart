import 'package:flutter/material.dart';

import '../data/sample_data.dart';
import '../models.dart';
import '../theme.dart';

class CreateScreen extends StatefulWidget {
  const CreateScreen({super.key});

  @override
  State<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends State<CreateScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  String _category = 'Game';
  final List<Video> _myVideos = <Video>[];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Judul video wajib diisi.')),
      );
      return;
    }
    setState(() {
      _myVideos.insert(
        0,
        Video(
          id: 'local-${DateTime.now().millisecondsSinceEpoch}',
          title: title,
          channelName: 'Kamu',
          category: _category,
          duration: Duration.zero,
          viewsLabel: '0 x ditonton',
          uploadedAgo: 'Baru saja',
          description: _descriptionController.text.trim().isEmpty
              ? 'Video lokal yang baru dibuat di sesi ini.'
              : _descriptionController.text.trim(),
          gradientStart: const Color(0xFF2E5A8A),
          gradientEnd: const Color(0xFF0A1828),
        ),
      );
      _titleController.clear();
      _descriptionController.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Video ditambahkan ke Video Saya.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Video'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Video baru ini hanya tersimpan di memori sesi ini. Tutup aplikasi dan daftar ini akan kembali kosong.',
              style: TextStyle(color: ViseTubeTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Judul video',
                hintText: 'Tulis judul video',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Deskripsi',
                hintText: 'Ceritakan isi video ini',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: homeCategories
                  .where((category) => category != 'Semua')
                  .map(
                    (category) => DropdownMenuItem<String>(
                      value: category,
                      child: Text(category),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _category = value;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: ViseTubeTheme.background,
                ),
                child: const Text('Tambahkan Video'),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Video Saya',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (_myVideos.isEmpty)
              const Text(
                'Belum ada video. Isi formulir di atas untuk menambahkan video pertama.',
                style: TextStyle(color: ViseTubeTheme.textSecondary),
              ),
            for (final video in _myVideos)
              Card(
                child: ListTile(
                  title: Text(video.title),
                  subtitle: Text('${video.category} . ${video.description}'),
                  trailing: IconButton(
                    onPressed: () {
                      setState(() {
                        _myVideos.remove(video);
                      });
                    },
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Hapus video',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
