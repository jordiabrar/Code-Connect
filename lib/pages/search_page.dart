// lib/pages/search_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:drift/drift.dart'
    hide Column; // hide Column to avoid conflict with Flutter's Column widget
import 'package:shared_preferences/shared_preferences.dart';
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
  String? _selectedCategory = 'All';
  final Set<int> _favIds = {};
  int? _userId;
  late Future<List<Event>> _allEventsFuture;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() => _searchTerm = _searchCtrl.text.trim());
    });
    _loadUserAndFavorites();
    // Load all events on init
    _allEventsFuture = DBProvider.db.select(DBProvider.db.events).get();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUserAndFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('loggedInUserId');
    if (id != null) {
      _userId = id;
      final favEvents = await DBProvider.db.getFavoritesForUser(id);
      setState(() {
        _favIds.addAll(favEvents.map((e) => e.id));
      });
    }
  }

  Future<void> _toggleFavorite(Event e) async {
    if (_userId == null) return;
    if (_favIds.contains(e.id)) {
      await DBProvider.db.removeFavorite(_userId!, e.id);
      _favIds.remove(e.id);
    } else {
      await DBProvider.db.addFavorite(_userId!, e.id);
      _favIds.add(e.id);
    }
    setState(() {});
  }

  Future<List<User>> _searchUsers(String term) {
    final db = DBProvider.db;
    return (db.select(db.users)
          ..where((u) => u.username.like('%$term%') | u.email.like('%$term%')))
        .get();
  }

  List<Event> _filterEvents(List<Event> allEvents) {
    var filtered = allEvents;

    // Filter by search term if not empty
    if (_searchTerm.isNotEmpty) {
      filtered = filtered.where((e) {
        final titleMatch =
            e.title.toLowerCase().contains(_searchTerm.toLowerCase());
        final descMatch =
            e.description.toLowerCase().contains(_searchTerm.toLowerCase());
        return titleMatch || descMatch;
      }).toList();
    }

    // Filter by category
    if (_selectedCategory != null && _selectedCategory != 'All') {
      filtered = filtered.where((e) {
        final eventType = (e.eventType ?? 'pelatihan').toString().toLowerCase();
        return eventType == _selectedCategory!.toLowerCase();
      }).toList();
    }

    return filtered;
  }

  List<Event> _filterAndSortEvents(List<Event> events, bool isUpcoming) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    var filtered = events;

    // Filter berdasarkan upcoming atau finished
    if (isUpcoming) {
      filtered = filtered.where((e) {
        final eventDate = DateTime(e.date.year, e.date.month, e.date.day);
        return eventDate.isAfter(today) || eventDate.isAtSameMomentAs(today);
      }).toList();
      // Sort: tanggal terdekat dulu
      filtered.sort((a, b) => a.date.compareTo(b.date));
    } else {
      filtered = filtered.where((e) {
        final eventDate = DateTime(e.date.year, e.date.month, e.date.day);
        return eventDate.isBefore(today);
      }).toList();
      // Sort: tanggal terbaru dulu (yang baru lewat)
      filtered.sort((a, b) => b.date.compareTo(a.date));
    }

    return filtered;
  }

  void _openDetail(Event e) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _DetailPage(
        event: e,
        isFavorite: _favIds.contains(e.id),
        onFavorite: () => _toggleFavorite(e),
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

            // CATEGORY FILTER
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _CategoryChip(
                    label: 'All',
                    isSelected: _selectedCategory == 'All',
                    onTap: () => setState(() => _selectedCategory = 'All'),
                  ),
                  const SizedBox(width: 8),
                  _CategoryChip(
                    label: 'Workshop',
                    isSelected: _selectedCategory == 'Workshop',
                    onTap: () => setState(() => _selectedCategory = 'Workshop'),
                  ),
                  const SizedBox(width: 8),
                  _CategoryChip(
                    label: 'Webinar',
                    isSelected: _selectedCategory == 'Webinar',
                    onTap: () => setState(() => _selectedCategory = 'Webinar'),
                  ),
                  const SizedBox(width: 8),
                  _CategoryChip(
                    label: 'Lomba',
                    isSelected: _selectedCategory == 'Lomba',
                    onTap: () => setState(() => _selectedCategory = 'Lomba'),
                  ),
                  const SizedBox(width: 8),
                  _CategoryChip(
                    label: 'Pelatihan',
                    isSelected: _selectedCategory == 'Pelatihan',
                    onTap: () =>
                        setState(() => _selectedCategory = 'Pelatihan'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            Expanded(
              child: FutureBuilder<List<dynamic>>(
                future: _searchTerm.isNotEmpty
                    ? Future.wait([
                        _searchUsers(_searchTerm),
                        _allEventsFuture,
                      ])
                    : Future.wait([
                        Future.value(<User>[]), // Empty users when no search
                        _allEventsFuture,
                      ]),
                builder: (ctx, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(child: Text('Error: ${snap.error}'));
                  }

                  final users = snap.data![0] as List<User>;
                  final allEvents = snap.data![1] as List<Event>;

                  // Apply filters
                  final filteredEvents = _filterEvents(allEvents);
                  final upcomingEvents =
                      _filterAndSortEvents(filteredEvents, true);
                  final finishedEvents =
                      _filterAndSortEvents(filteredEvents, false);

                  if (users.isEmpty &&
                      upcomingEvents.isEmpty &&
                      finishedEvents.isEmpty) {
                    return Center(
                        child: Text(_selectedCategory == 'All'
                            ? 'No events found'
                            : 'No ${_selectedCategory} events found'));
                  }

                  return ListView(
                    children: [
                      // Show users only when searching
                      if (_searchTerm.isNotEmpty && users.isNotEmpty) ...[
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

                      // UPCOMING EVENTS
                      if (upcomingEvents.isNotEmpty) ...[
                        const Text('Upcoming Events',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        ...upcomingEvents.map((e) {
                          final isFav = _favIds.contains(e.id);
                          return ListTile(
                            leading: e.pamphlet.isNotEmpty
                                ? Image.file(
                                    File(e.pamphlet),
                                    width: 48,
                                    height: 48,
                                    fit: BoxFit.cover,
                                  )
                                : const Icon(Icons.event),
                            title: Text(e.title),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.date
                                    .toLocal()
                                    .toIso8601String()
                                    .split('T')
                                    .first),
                                const SizedBox(height: 4),
                                Chip(
                                  label: Text(
                                    e.eventType ?? 'pelatihan',
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 10),
                                  ),
                                  backgroundColor: _colorForEventType(
                                      e.eventType ?? 'pelatihan'),
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 0),
                                ),
                              ],
                            ),
                            trailing: IconButton(
                              icon: Icon(
                                isFav ? Icons.star : Icons.star_border,
                                color: const Color.fromARGB(255, 213, 135, 9),
                              ),
                              onPressed: () => _toggleFavorite(e),
                            ),
                            onTap: () => _openDetail(e),
                          );
                        }),
                        const Divider(),
                      ],

                      // FINISHED EVENTS
                      if (finishedEvents.isNotEmpty) ...[
                        const Text('Finished Events',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        ...finishedEvents.map((e) {
                          final isFav = _favIds.contains(e.id);
                          return Opacity(
                            opacity: 0.6,
                            child: ListTile(
                              leading: e.pamphlet.isNotEmpty
                                  ? Image.file(
                                      File(e.pamphlet),
                                      width: 48,
                                      height: 48,
                                      fit: BoxFit.cover,
                                    )
                                  : const Icon(Icons.event),
                              title: Text(e.title),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(e.date
                                      .toLocal()
                                      .toIso8601String()
                                      .split('T')
                                      .first),
                                  const SizedBox(height: 4),
                                  Chip(
                                    label: Text(
                                      e.eventType ?? 'pelatihan',
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 10),
                                    ),
                                    backgroundColor: _colorForEventType(
                                        e.eventType ?? 'pelatihan'),
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 0),
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: Icon(
                                  isFav ? Icons.star : Icons.star_border,
                                  color: const Color.fromARGB(255, 213, 135, 9),
                                ),
                                onPressed: () => _toggleFavorite(e),
                              ),
                              onTap: () => _openDetail(e),
                            ),
                          );
                        }),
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

  Color _colorForEventType(String type) {
    switch (type.toLowerCase()) {
      case 'workshop':
        return Colors.blue;
      case 'webinar':
        return Colors.purple;
      case 'lomba':
        return Colors.orange;
      case 'pelatihan':
      default:
        return Colors.green;
    }
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    Key? key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Chip(
        label: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        backgroundColor: isSelected ? Colors.blue : Colors.grey[200],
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
            icon: Icon(
              isFavorite ? Icons.star : Icons.star_border,
              color: const Color.fromARGB(255, 213, 135, 9),
            ),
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
                Row(
                  children: [
                    Expanded(
                      child: Text(event.title,
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 8),
                    Chip(
                      label: Text(
                        event.eventType ?? 'pelatihan',
                        style: const TextStyle(color: Colors.white),
                      ),
                      backgroundColor:
                          _colorForEventType(event.eventType ?? 'pelatihan'),
                    ),
                  ],
                ),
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

  Color _colorForEventType(String type) {
    switch (type.toLowerCase()) {
      case 'workshop':
        return Colors.blue;
      case 'webinar':
        return Colors.purple;
      case 'lomba':
        return Colors.orange;
      case 'pelatihan':
      default:
        return Colors.green;
    }
  }
}
