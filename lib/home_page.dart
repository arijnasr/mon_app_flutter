import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';

import 'core/db_helper.dart';
import 'core/ai_helper.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final db = DBHelper();
  final picker = ImagePicker();

  List<Map<String, Object?>> data = [];
  List<Map<String, Object?>> filtered = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future load() async {
    final res = await db.getAll();
    setState(() {
      data = res;
      filtered = res;
    });
  }

  void search(String query) {
    try {
      if (query.isEmpty) {
        setState(() => filtered = data);
        return;
      }

      final qVec = AIHelper.embed(query);

      var result = data.map((e) {
        final vec = AIHelper.parse(e['embedding'] as String);
        final score = AIHelper.similarity(qVec, vec);
        return {...e, 'score': score};
      }).toList();

      result = result.where((e) => (e['score'] as double) > 0.1).toList();

      result.sort((a, b) =>
          (b['score'] as double).compareTo(a['score'] as double));

      setState(() => filtered = result);
    } catch (e) {
      print("SEARCH ERROR: $e");
    }
  }

  Future addImage() async {
    final img = await picker.pickImage(source: ImageSource.gallery);
    if (img == null) return;
    saveFile(img.path, 'image');
  }

  Future addFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null) return;

    final path = result.files.single.path!;
    final ext = path.split('.').last.toLowerCase();

    String type = 'doc';

    if (['mp4', 'mov'].contains(ext)) type = 'video';
    if (['mp3', 'wav'].contains(ext)) type = 'audio';

    saveFile(path, type);
  }

  void saveFile(String path, String type) {
    final TextEditingController c = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Ajouter une description"),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(
            hintText: "Ex: Voyage à Paris",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final desc = c.text.trim();

                if (desc.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Description obligatoire")),
                  );
                  return;
                }

                print("Saving...");

                // ✅ embedding sécurisé
                final embList = AIHelper.embed(desc);
                final embString = embList.join(',');

                await db.insert({
                  'path': path,
                  'type': type,
                  'description': desc,
                  'embedding': embString,
                  'date': DateTime.now().toString(),
                });

                print("Saved!");

                Navigator.pop(context);

                await load();

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Ajout réussi ✅")),
                );
              } catch (e) {
                print("SAVE ERROR: $e");

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Erreur: $e")),
                );
              }
            },
            child: const Text("Save"),
          )
        ],
      ),
    );
  }

  Icon getIcon(String type) {
    switch (type) {
      case 'video':
        return const Icon(Icons.videocam, size: 40);
      case 'audio':
        return const Icon(Icons.audiotrack, size: 40);
      case 'doc':
        return const Icon(Icons.description, size: 40);
      default:
        return const Icon(Icons.image, size: 40);
    }
  }

  Widget buildCard(Map<String, Object?> f) {
    return Card(
      child: Column(
        children: [
          Expanded(
            child: f['type'] == 'image'
                ? Image.file(File(f['path'] as String), fit: BoxFit.cover)
                : Center(child: getIcon(f['type'] as String)),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(f['description'] as String),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Smart Search")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(
              onChanged: search,
              decoration: InputDecoration(
                hintText: "Rechercher...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ),
          Expanded(
            child: GridView.builder(
              itemCount: filtered.length,
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2),
              itemBuilder: (_, i) => buildCard(filtered[i]),
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: addImage,
            heroTag: "img",
            child: const Icon(Icons.image),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            onPressed: addFile,
            heroTag: "file",
            child: const Icon(Icons.attach_file),
          ),
        ],
      ),
    );
  }
}