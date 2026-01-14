import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_page.dart';
import 'note_form_page.dart';

class Note {
  final String id;
  final String title;
  final String content;
  final DateTime date;

  Note({
    required this.id,
    required this.title,
    required this.content,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'date': date.toIso8601String(),
    };
  }

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id'] as String,
      title: map['title'] as String,
      content: map['content'] as String,
      date: DateTime.parse(map['date'] as String),
    );
  }
}

enum DateFilter { all, today, week }

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Note> _notes = [];
  List<Note> _filteredNotes = [];
  bool _isLoading = true;
  String _searchQuery = '';
  DateFilter _dateFilter = DateFilter.all;

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final notesJson = prefs.getString('notes') ?? '[]';
    final List<dynamic> decoded = jsonDecode(notesJson) as List<dynamic>;

    _notes = decoded
        .map((e) => Note.fromMap(Map<String, dynamic>.from(e)))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    _applyFilters();
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _saveNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_notes.map((e) => e.toMap()).toList());
    await prefs.setString('notes', encoded);
  }

  void _applyFilters() {
    List<Note> temp = List.of(_notes);

    if (_searchQuery.isNotEmpty) {
      temp = temp.where((note) {
        final q = _searchQuery.toLowerCase();
        return note.title.toLowerCase().contains(q) ||
            note.content.toLowerCase().contains(q);
      }).toList();
    }

    final now = DateTime.now();
    if (_dateFilter == DateFilter.today) {
      temp = temp.where((note) {
        return note.date.year == now.year &&
            note.date.month == now.month &&
            note.date.day == now.day;
      }).toList();
    } else if (_dateFilter == DateFilter.week) {
      final weekAgo = now.subtract(const Duration(days: 7));
      temp = temp.where((note) => note.date.isAfter(weekAgo)).toList();
    }

    setState(() {
      _filteredNotes = temp;
    });
  }

  Future<void> _addNote() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NoteFormPage(),
      ),
    );

    if (result is Note) {
      setState(() {
        _notes.add(result);
        _notes.sort((a, b) => b.date.compareTo(a.date));
      });
      await _saveNotes();
      _applyFilters();
    }
  }

  Future<void> _editNote(Note note) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteFormPage(note: note),
      ),
    );

    if (result is Note) {
      setState(() {
        final index = _notes.indexWhere((n) => n.id == note.id);
        if (index != -1) {
          _notes[index] = result;
          _notes.sort((a, b) => b.date.compareTo(a.date));
        }
      });
      await _saveNotes();
      _applyFilters();
    }
  }

  Future<void> _deleteNote(Note note) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Catatan'),
        content: const Text(
          'Catatan yang dihapus tidak dapat dikembalikan.\nYakin ingin menghapus?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _notes.removeWhere((n) => n.id == note.id);
      });
      await _saveNotes();
      _applyFilters();
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', false);

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.year}';
  }

  String _initials() {
    // Sederhana: inisial DN
    return 'DN';
  }

  Widget _buildDateFilterChip(DateFilter value, String label) {
    final bool selected = _dateFilter == value;
    final theme = Theme.of(context);
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() {
          _dateFilter = value;
        });
        _applyFilters();
      },
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        color: selected
            ? theme.colorScheme.onPrimary
            : const Color(0xFF4B5563),
      ),
      selectedColor: theme.colorScheme.primary,
      backgroundColor: const Color(0xFFE5E7EB),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        titleSpacing: 0,
        toolbarHeight: 80,
        title: Padding(
          padding: const EdgeInsets.only(left: 16, right: 8),
          child: Row(
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: Text(
                    _initials(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Daily Notes',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Catatan harian Anda',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF6B7280),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Logout',
                onPressed: _logout,
                icon: const Icon(
                  Icons.logout_rounded,
                  color: Color(0xFFEF4444),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF3F4F6),
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: TextField(
                onChanged: (value) {
                  _searchQuery = value;
                  _applyFilters();
                },
                decoration: InputDecoration(
                  hintText: 'Cari catatan berdasarkan judul atau isi...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchQuery = '';
                            _applyFilters();
                          },
                        )
                      : null,
                ),
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  _buildDateFilterChip(DateFilter.all, 'Semua'),
                  const SizedBox(width: 8),
                  _buildDateFilterChip(DateFilter.today, 'Hari ini'),
                  const SizedBox(width: 8),
                  _buildDateFilterChip(DateFilter.week, '7 hari terakhir'),
                  const Spacer(),
                  Text(
                    '${_filteredNotes.length} catatan',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredNotes.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              'Belum ada catatan yang cocok.\nTambah catatan baru atau ubah filter pencarian.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF6B7280),
                                fontSize: 14,
                              ),
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
                          itemCount: _filteredNotes.length,
                          itemBuilder: (context, index) {
                            final note = _filteredNotes[index];
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOut,
                              margin:
                                  const EdgeInsets.symmetric(vertical: 6),
                              child: GestureDetector(
                                onTap: () => _editNote(note),
                                child: Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                        0xFFEEF2FF)
                                                    .withOpacity(0.9),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: const Icon(
                                                Icons.note_alt_outlined,
                                                color: Color(0xFF4F46E5),
                                                size: 20,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment
                                                        .start,
                                                children: [
                                                  Text(
                                                    note.title,
                                                    style:
                                                        const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          Color(0xFF111827),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    _formatDate(note.date),
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color:
                                                          Color(0xFF6B7280),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.more_vert_rounded,
                                                size: 20,
                                              ),
                                              onPressed: () async {
                                                final selected =
                                                    await showModalBottomSheet<
                                                        String>(
                                                  context: context,
                                                  shape:
                                                      const RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.vertical(
                                                      top:
                                                          Radius.circular(20),
                                                    ),
                                                  ),
                                                  builder: (_) {
                                                    return SafeArea(
                                                      child: Column(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          ListTile(
                                                            leading:
                                                                const Icon(
                                                              Icons.edit,
                                                              color: Color(
                                                                  0xFF4F46E5),
                                                            ),
                                                            title:
                                                                const Text(
                                                              'Edit catatan',
                                                            ),
                                                            onTap: () =>
                                                                Navigator.pop(
                                                                    context,
                                                                    'edit'),
                                                          ),
                                                          ListTile(
                                                            leading:
                                                                const Icon(
                                                              Icons
                                                                  .delete_outline,
                                                              color:
                                                                  Colors.red,
                                                            ),
                                                            title:
                                                                const Text(
                                                              'Hapus catatan',
                                                            ),
                                                            onTap: () =>
                                                                Navigator.pop(
                                                                    context,
                                                                    'delete'),
                                                          ),
                                                        ],
                                                      ),
                                                    );
                                                  },
                                                );

                                                if (selected == 'edit') {
                                                  _editNote(note);
                                                } else if (selected ==
                                                    'delete') {
                                                  _deleteNote(note);
                                                }
                                              },
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          note.content,
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            color: Color(0xFF4B5563),
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addNote,
        icon: const Icon(Icons.add),
        label: const Text('Catatan baru'),
      ),
    );
  }
}
