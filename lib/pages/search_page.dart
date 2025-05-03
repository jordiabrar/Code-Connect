// lib/pages/search_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:drift/drift.dart'
    hide Column; // hide Column to avoid conflict with Flutter's Column widget
import 'package:rpl/data/db_provider.dart';
import 'package:rpl/data/database.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({Key? key}) : super(key: key);

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchTerm = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() => _searchTerm = _searchCtrl.text.trim());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<List<User>> _searchUsers(String term) {
    final db = DBProvider.db;
    return (db.select(db.users)
          ..where((u) => u.username.like('%$term%') | u.email.like('%$term%')))
        .get();
  }

  Future<List<Event>> _searchEvents(String term) {
    final db = DBProvider.db;
    return (db.select(db.events)
          ..where(
              (e) => e.title.like('%$term%') | e.description.like('%$term%')))
        .get();
  }

  void _openDetail(Event e) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _DetailPage(
        event: e,
        isFavorite: false,
        onFavorite: () {},
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search users or events...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_searchTerm.isEmpty)
              const Expanded(
                child: Center(child: Text('Type to search')),
              )
            else
              Expanded(
                child: FutureBuilder<List<dynamic>>(
                  future: Future.wait([
                    _searchUsers(_searchTerm),
                    _searchEvents(_searchTerm),
                  ]),
                  builder: (ctx, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snap.hasError) {
                      return Center(child: Text('Error: \${snap.error}'));
                    }
                    final users = snap.data![0] as List<User>;
                    final events = snap.data![1] as List<Event>;
                    if (users.isEmpty && events.isEmpty) {
                      return const Center(child: Text('No matches found'));
                    }
                    return ListView(
                      children: [
                        if (users.isNotEmpty) ...[
                          const Text('Users',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          ...users.map((u) => ListTile(
                                leading: u.profilePicture != null
                                    ? CircleAvatar(
                                        backgroundImage:
                                            FileImage(File(u.profilePicture!)),
                                      )
                                    : const Icon(Icons.person),
                                title: Text(u.username),
                                subtitle: Text(u.email),
                              )),
                          const Divider(),
                        ],
                        if (events.isNotEmpty) ...[
                          const Text('Events',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          ...events.map((e) => ListTile(
                                leading: e.pamphlet.isNotEmpty
                                    ? Image.file(
                                        File(e.pamphlet),
                                        width: 48,
                                        height: 48,
                                        fit: BoxFit.cover,
                                      )
                                    : const Icon(Icons.event),
                                title: Text(e.title),
                                subtitle: Text(e.date
                                    .toLocal()
                                    .toIso8601String()
                                    .split('T')
                                    .first),
                                onTap: () => _openDetail(e),
                              )),
                        ],
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DetailPage extends StatelessWidget {
  final Event event;
  final bool isFavorite;
  final VoidCallback onFavorite;

  const _DetailPage({
    Key? key,
    required this.event,
    required this.isFavorite,
    required this.onFavorite,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final dateStr = event.date.toLocal().toIso8601String().split('T').first;

    return Scaffold(
      appBar: AppBar(
        title: Text(event.title),
        actions: [
          IconButton(
            icon: Icon(isFavorite ? Icons.star : Icons.star_border),
            onPressed: onFavorite,
          )
        ],
      ),
      body: ListView(
        children: [
          if (event.pamphlet.isNotEmpty)
            Image.file(File(event.pamphlet), fit: BoxFit.cover)
          else
            Container(height: 200, color: Colors.grey),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.title,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(dateStr),
                const SizedBox(height: 16),
                const Text('About', style: TextStyle(fontSize: 18)),
                const SizedBox(height: 8),
                Text(event.description),
                const SizedBox(height: 16),
                Text('Location: ${event.location}'),
                const SizedBox(height: 8),
                Text('Contact: ${event.contact}'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
