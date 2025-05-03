// lib/pages/profile_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:drift/drift.dart' show Value;
import 'package:rpl/data/db_provider.dart';
import 'package:rpl/data/database.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({Key? key}) : super(key: key);
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _picker = ImagePicker();
  late Future<int?> _userIdFut;
  late Future<User?> _userFut;
  late Future<List<Event>> _favEventsFut;

  @override
  void initState() {
    super.initState();
    _userIdFut = _loadUserId();
    _userFut = _userIdFut.then((id) async {
      if (id == null) return null;
      final query = DBProvider.db.select(DBProvider.db.users)
        ..where((u) => u.id.equals(id));
      return await query.getSingleOrNull();
    });
    _favEventsFut = _userIdFut.then((id) {
      if (id == null) return <Event>[];
      return DBProvider.db.getFavoritesForUser(id);
    });
  }

  Future<int?> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('loggedInUserId');
  }

  Future<void> _changeProfilePic(User user) async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    // 1) Update DB: gunakan UsersCompanion dengan Value<String?>
    await (DBProvider.db.update(DBProvider.db.users)
          ..where((u) => u.id.equals(user.id)))
        .write(
      UsersCompanion(
        profilePicture: Value(picked.path),
      ),
    );

    // 2) Refresh Future untuk UI: wrap juga dengan Value(...)
    setState(() {
      _userFut = Future.value(
        user.copyWith(profilePicture: Value(picked.path)),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        leading: BackButton(),
      ),
      body: FutureBuilder<User?>(
        future: _userFut,
        builder: (ctx, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final user = snap.data;
          if (user == null) {
            return const Center(child: Text('User not found'));
          }
          return _buildContent(user);
        },
      ),
    );
  }

  Widget _buildContent(User user) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      children: [
        Center(
          child: GestureDetector(
            onTap: () => _changeProfilePic(user),
            child: CircleAvatar(
              radius: 50,
              backgroundImage: user.profilePicture != null
                  ? FileImage(File(user.profilePicture!))
                  : null,
              child: user.profilePicture == null
                  ? const Icon(Icons.person, size: 64)
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            user.username,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            user.email,
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ),
        const SizedBox(height: 32),
        const Center(
          child: Text(
            'Favourite Events',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Event>>(
          future: _favEventsFut,
          builder: (ctx, favSnap) {
            if (favSnap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final events = favSnap.data ?? [];
            if (events.isEmpty) {
              return const Center(child: Text('No favorites yet'));
            }
            return SizedBox(
              height: 200,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: events.length,
                separatorBuilder: (_, __) => const SizedBox(width: 16),
                itemBuilder: (_, i) {
                  final e = events[i];
                  return _EventCard(
                    imagePath: e.pamphlet,
                    title: e.title,
                    date: e.date,
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}

class _EventCard extends StatelessWidget {
  final String imagePath;
  final String title;
  final DateTime date;

  const _EventCard({
    Key? key,
    required this.imagePath,
    required this.title,
    required this.date,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final formatted = '${date.day.toString().padLeft(2, '0')} '
        '${_monthName(date.month)} ${date.year}';
    return SizedBox(
      width: 300,
      child: Card(
        clipBehavior: Clip.hardEdge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Stack(fit: StackFit.expand, children: [
          Image.file(File(imagePath), fit: BoxFit.cover),
          Positioned(
            bottom: 12,
            left: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
                const SizedBox(height: 4),
                Text(formatted,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          )
        ]),
      ),
    );
  }

  String _monthName(int m) {
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return names[m - 1];
  }
}
