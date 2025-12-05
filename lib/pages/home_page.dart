// lib/pages/home_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:rpl/data/db_provider.dart';
import 'package:rpl/data/database.dart';

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<User?> _userFuture;
  late Future<List<Event>> _eventsFuture;
  final Set<int> _favIds = {};
  int? _userId;

  @override
  void initState() {
    super.initState();
    _userFuture = _loadUserAndFavorites();
    _eventsFuture = DBProvider.db.select(DBProvider.db.events).get();
  }

  Future<User?> _loadUserAndFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('loggedInUserId');
    if (id == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacementNamed(context, '/login');
      });
      return null;
    }
    _userId = id;
    final favEvents = await DBProvider.db.getFavoritesForUser(id);
    _favIds.addAll(favEvents.map((e) => e.id));
    final query = DBProvider.db.select(DBProvider.db.users)
      ..where((u) => u.id.equals(id));
    return query.getSingleOrNull();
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
    return FutureBuilder<User?>(
      future: _userFuture,
      builder: (ctx, userSnap) {
        if (userSnap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = userSnap.data;
        if (user == null) {
          return const SizedBox.shrink();
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Home')),
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundImage: user.profilePicture != null
                          ? FileImage(File(user.profilePicture!))
                          : const AssetImage('assets/avatar_placeholder.png')
                              as ImageProvider,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: const TextStyle(
                              fontSize: 20, color: Colors.black),
                          children: [
                            const TextSpan(text: 'Welcome back, '),
                            TextSpan(
                              text: user.username,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // UPCOMING EVENTS
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Upcoming Events',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Expanded(
                  child: FutureBuilder<List<Event>>(
                    future: _eventsFuture,
                    builder: (ctx, evSnap) {
                      if (evSnap.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final events = evSnap.data ?? [];
                      if (events.isEmpty) {
                        return const Center(child: Text('No events'));
                      }
                      return ListView.builder(
                        itemCount: events.length,
                        itemBuilder: (ctx, i) {
                          final e = events[i];
                          final isFav = _favIds.contains(e.id);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: GestureDetector(
                              onTap: () => _openDetail(e),
                              child: _EventCard(
                                event: e,
                                isFavorite: isFav,
                                onFavorite: () => _toggleFavorite(e),
                                onOpenLink: (link) =>
                                    _launchLink(context, link),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _launchLink(BuildContext context, String? link) async {
    if (link == null || link.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Link tidak tersedia')));
      return;
    }
    final uri = Uri.tryParse(link.trim());
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Format URL salah')));
      return;
    }

    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Gagal membuka link')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Gagal membuka link')));
    }
  }
}

class _EventCard extends StatelessWidget {
  final Event event;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final void Function(String? link) onOpenLink;

  const _EventCard({
    Key? key,
    required this.event,
    required this.isFavorite,
    required this.onFavorite,
    required this.onOpenLink,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final dateStr = event.date.toLocal().toIso8601String().split('T').first;
    final eventType = (event.eventType ?? 'pelatihan').toString();
    final hasLink =
        (event.eventLink != null && event.eventLink!.trim().isNotEmpty);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 3 / 2,
            child: event.pamphlet.isNotEmpty
                ? Image.file(File(event.pamphlet), fit: BoxFit.cover)
                : Container(color: Colors.grey),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // event type chip + title
                      Row(
                        children: [
                          Chip(
                            label: Text(
                              eventType,
                              style: const TextStyle(color: Colors.white),
                            ),
                            backgroundColor: _colorForEventType(eventType),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(event.title,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(dateStr,
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      icon: Icon(
                        isFavorite ? Icons.star : Icons.star_border,
                        color: const Color.fromARGB(255, 213, 135, 9),
                      ),
                      onPressed: onFavorite,
                    ),
                    if (hasLink)
                      IconButton(
                        icon: const Icon(Icons.open_in_new),
                        tooltip: 'Open event link',
                        onPressed: () => onOpenLink(event.eventLink),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _colorForEventType(String type) {
    switch (type) {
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

  Future<void> _launchLink(BuildContext context, String? link) async {
    if (link == null || link.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Link tidak tersedia')));
      return;
    }
    final uri = Uri.tryParse(link.trim());
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Format URL salah')));
      return;
    }

    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Gagal membuka link')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Gagal membuka link')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventType = (event.eventType ?? 'pelatihan').toString();
    final hasLink =
        (event.eventLink != null && event.eventLink!.trim().isNotEmpty);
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
          Image.file(File(event.pamphlet), fit: BoxFit.cover),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // title + event type
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        event.title,
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Chip(
                      label: Text(eventType,
                          style: const TextStyle(color: Colors.white)),
                      backgroundColor: _colorForEventType(eventType),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(event.date.toLocal().toIso8601String().split('T').first),
                const SizedBox(height: 16),
                const Text('About', style: TextStyle(fontSize: 18)),
                const SizedBox(height: 8),
                Text(event.description),
                const SizedBox(height: 16),
                Text('Location: ${event.location}'),
                const SizedBox(height: 8),
                Text('Contact: ${event.contact}'),
                const SizedBox(height: 16),
                if (hasLink)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _launchLink(context, event.eventLink),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Open Event Link'),
                    ),
                  ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Color _colorForEventType(String type) {
    switch (type) {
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
