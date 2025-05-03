// lib/pages/calendar_page.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:rpl/data/db_provider.dart';
import 'package:rpl/data/database.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({Key? key}) : super(key: key);

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  /// Map untuk menampung event per-tanggal
  late final Map<DateTime, List<Event>> _eventsByDate;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _eventsByDate = {};
    _loadEvents();
  }

  /// Load semua event dari database dan group by date (YYYY-MM-DD)
  Future<void> _loadEvents() async {
    final allEvents = await DBProvider.db
        .select(DBProvider.db.events)
        .get(); // :contentReference[oaicite:1]{index=1}
    final map = <DateTime, List<Event>>{};

    for (final e in allEvents) {
      final dateKey = DateTime(e.date.year, e.date.month, e.date.day);
      map.putIfAbsent(dateKey, () => []).add(e);
    }

    setState(() => _eventsByDate.addAll(map));
  }

  /// Mengembalikan list event untuk hari tertentu
  List<Event> _getEventsForDay(DateTime day) {
    final key = DateTime(day.year, day.month, day.day);
    return _eventsByDate[key] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    final events = _selectedDay != null ? _getEventsForDay(_selectedDay!) : [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedules'),
        centerTitle: true,
        leading: const BackButton(),
      ),
      body: Column(
        children: [
          TableCalendar<Event>(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            eventLoader:
                _getEventsForDay, // :contentReference[oaicite:2]{index=2}
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            calendarStyle: const CalendarStyle(
              markerDecoration:
                  BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
            ),
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
          ),

          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'All Events', // label diubah
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),

          // Tampilkan event untuk tanggal yang dipilih
          Expanded(
            child: events.isEmpty
                ? const Center(child: Text('No events'))
                : ListView.builder(
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final ev = events[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        child: ListTile(
                          leading: Image.file(
                            File(ev.pamphlet),
                            width: 56,
                            fit: BoxFit.cover,
                          ),
                          title: Text(ev.title),
                          subtitle: Text(
                            MaterialLocalizations.of(context)
                                .formatFullDate(ev.date),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
