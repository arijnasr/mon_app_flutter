import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

import 'core/db_helper.dart';
import 'core/ai_helper.dart';

class HomePage extends StatefulWidget {
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final db = DBHelper();
  final picker = ImagePicker();
  final TextEditingController searchController = TextEditingController();

  List<Map<String, dynamic>> data = [];
  List<Map<String, dynamic>> filtered = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final res = await db.getAll();
    setState(() {
      data = res;
      filtered = res;
    });
  }

  void search(String query) {
    if (query.isEmpty) {
      setState(() => filtered = data);
      return;
    }

    final qVec = AIHelper.embed(query);

    var result = data.map((e) {
      final vec = AIHelper.parse(e['embedding']);
      final score = AIHelper.similarity(qVec, vec);
      return {...e, 'score': score};
    }).toList();

    result.sort((a, b) => b['score'].compareTo(a['score']));

    setState(() {
      filtered = result;
    });
  }

  Future<void> add() async {
    final img = await picker.pickImage(source: ImageSource.gallery);
    if (img == null) return;

    TextEditingController c = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Ajouter description"),
        content: TextField(controller: c),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("Annuler"),
          ),
          ElevatedButton(
            onPressed: () async {
              final desc = c.text.trim();
              if (desc.isEmpty) return;

              final emb = AIHelper.embed(desc).toString();

              await db.insert(img.path, desc, emb);

              Navigator.pop(ctx);
              load();
            },
            child: Text("Enregistrer"),
          ),
        ],
      ),
    );
  }

  void confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Supprimer ?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("Annuler"),
          ),
          ElevatedButton(
            onPressed: () async {
              await db.delete(id);
              Navigator.pop(ctx);
              load();
            },
            child: Text("Supprimer"),
          ),
        ],
      ),
    );
  }

  void openImage(String path) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.black),
          body: Center(
            child: Image.file(File(path)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Smart Media AI"),
        centerTitle: true,
      ),

      body: Column(
        children: [
          /// 🔍 SEARCH
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: searchController,
              onChanged: search,
              decoration: InputDecoration(
                hintText: "Rechercher...",
                prefixIcon: Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          /// 🖼️ GRID
          Expanded(
            child: GridView.builder(
              padding: EdgeInsets.all(10),
              itemCount: filtered.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemBuilder: (context, index) {
                final file = filtered[index];

                return GestureDetector(
                  onTap: () => openImage(file['path']),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 6,
                        )
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Image.file(
                              File(file['path']),
                              fit: BoxFit.cover,
                            ),
                          ),

                          /// Gradient overlay
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Colors.black54,
                                    Colors.transparent
                                  ],
                                ),
                              ),
                            ),
                          ),

                          /// Description
                          Positioned(
                            bottom: 8,
                            left: 8,
                            right: 8,
                            child: Text(
                              file['description'],
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),

                          /// Delete
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () => confirmDelete(file['id']),
                              child: CircleAvatar(
                                backgroundColor: Colors.black54,
                                child: Icon(Icons.delete, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: add,
        child: Icon(Icons.add),
      ),
    );
  }
}