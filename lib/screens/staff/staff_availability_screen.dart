import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/staff_points_service.dart';

enum AvailabilityStatus { available, unavailable }

enum DateSelectionMode { custom, range }

class StaffAvailabilityScreen extends StatefulWidget {
  final VoidCallback? onBack;
  const StaffAvailabilityScreen({super.key, this.onBack});

  @override
  State<StaffAvailabilityScreen> createState() =>
      _StaffAvailabilityScreenState();
}

class _StaffAvailabilityScreenState extends State<StaffAvailabilityScreen> {
  static const Color _bg = Color(0xFF0B1220);
  static const Color _card = Color(0xFF151D2E);
  static const Color _purple = Color(0xFF7C3AED);
  static const Color _green = Color(0xFF16A34A);
  static const Color _red = Color(0xFFDC2626);

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const List<String> _weekDays = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference get _col => _db.collection('parking_availability');

  StreamSubscription? _sub;
  Map<String, AvailabilityStatus> _savedDates = {};

  String? _spaceId;
  String _company = '';
  String _block = '';
  int _level = 0;
  int _number = 0;
  bool _loadingSpace = true;
  String? _spaceError;

  late DateTime _focusedMonth;
  late DateTime _activeDate;
  DateSelectionMode _selectionMode = DateSelectionMode.custom;
  DateTime? _rangeStart;
  DateTime? _rangeEnd;
  final Set<String> _selectedDateKeys = {};

  AvailabilityStatus _status = AvailabilityStatus.available;
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 17, minute: 0);
  bool _saving = false;
  bool _loadingDoc = false;
  DateTime? _lastUpdated;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _activeDate = DateTime(now.year, now.month, now.day);
    _focusedMonth = DateTime(now.year, now.month);
    _selectedDateKeys.add(_dateKey(_activeDate));
    _loadMySpace();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  // ================== HELPERS ==================
  String _two(int n) => n.toString().padLeft(2, '0');
  String _dateKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';
  String _docIdForKey(String key) => '${_spaceId}_$key';
  String get _slotLabel => 'Block $_block • Level $_level • Slot No. $_number';

  DateTime _parseDateKey(String key) {
    final p = key.split('-');
    return DateTime(
      int.parse(p[0]),
      int.parse(p[1]),
      int.parse(p[2]),
    );
  }

  List<String> get _sortedSelectedKeys {
    final list = _selectedDateKeys.toList()..sort();
    return list;
  }

  List<String> get _savedSelectedKeys =>
      _sortedSelectedKeys.where((k) => _savedDates.containsKey(k)).toList();

  int get _newSelectedCount =>
      _selectedDateKeys.where((k) => !_savedDates.containsKey(k)).length;

  String _formatDate(DateTime d) =>
      '${d.day} ${_monthNames[d.month - 1]} ${d.year}';

  String _formatShortDate(DateTime d) =>
      '${d.day} ${_monthNames[d.month - 1].substring(0, 3)}';

  String _formatSelectedDatesSummary(List<String> keys) {
    if (keys.isEmpty) return 'No date selected';
    if (keys.length == 1) return _formatDate(_parseDateKey(keys.first));
    final preview =
        keys.take(4).map((k) => _formatShortDate(_parseDateKey(k))).join(', ');
    if (keys.length > 4) {
      return '$preview +${keys.length - 4} more';
    }
    return preview;
  }

  String _formatDateTime(DateTime d) =>
      '${d.day} ${_monthNames[d.month - 1].substring(0, 3)} ${d.year}, '
      '${_two(d.hour)}:${_two(d.minute)}';

  String _timeToString(TimeOfDay t) => '${_two(t.hour)}:${_two(t.minute)}';
  int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _formatTime(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    return '$h:${_two(t.minute)} ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
  }

  TimeOfDay _stringToTime(String? s, TimeOfDay fb) {
    if (s == null || !s.contains(':')) return fb;
    final p = s.split(':');
    return TimeOfDay(
      hour: int.tryParse(p[0]) ?? fb.hour,
      minute: int.tryParse(p[1]) ?? fb.minute,
    );
  }

  AvailabilityStatus _statusFromString(String? s) => s == 'available'
      ? AvailabilityStatus.available
      : AvailabilityStatus.unavailable;

  String _statusLabel(AvailabilityStatus s) =>
      s == AvailabilityStatus.available ? 'Available' : 'Unavailable';

  Color _statusColor(AvailabilityStatus s) =>
      s == AvailabilityStatus.available ? _green : _red;

  IconData _statusIcon(AvailabilityStatus s) =>
      s == AvailabilityStatus.available ? Icons.check_circle : Icons.cancel;

  Future<void> _showMessageDialog(
    String title,
    String msg, {
    bool isError = true,
  }) {
    if (!mounted) return Future.value();
    final accentColor = isError ? _red : Colors.orange;
    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: accentColor.withOpacity(0.6)),
        ),
        title: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.info_outline,
              color: accentColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          msg,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'OK',
              style: TextStyle(
                color: _purple,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================== LOAD STAFF SLOT ==================
  Future<void> _loadMySpace() async {
    setState(() {
      _loadingSpace = true;
      _spaceError = null;
    });
    try {
      final user = _auth.currentUser;
      if (user == null) {
        setState(() {
          _spaceError = 'Session expired. Please sign in again.';
          _loadingSpace = false;
        });
        return;
      }

      final userDoc = await _db.collection('users').doc(user.uid).get();
      final userData = userDoc.data();
      final spaceId = userData?['spaceId'] as String?;
      if (spaceId == null || spaceId.isEmpty) {
        if (!mounted) return;
        setState(() {
          _spaceError =
              'This account does not have a parking slot yet.\nPlease sign up again as Staff and select a slot.';
          _loadingSpace = false;
        });
        return;
      }

      final spaceDoc =
          await _db.collection('parking_spaces').doc(spaceId).get();
      final s = spaceDoc.data();
      if (s == null) {
        if (!mounted) return;
        setState(() {
          _spaceError = 'Slot data $spaceId was not found.';
          _loadingSpace = false;
        });
        return;
      }

      final company =
          (userData?['company'] ?? s['company'] ?? '').toString().trim();
      if (company.isEmpty) {
        if (!mounted) return;
        setState(() {
          _spaceError =
              'Company data is not registered on this account.\nPlease sign up again as Staff.';
          _loadingSpace = false;
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        _spaceId = spaceId;
        _company = company;
        _block = (s['block'] ?? '').toString();
        _level = (s['level'] as num?)?.toInt() ?? 0;
        _number = (s['number'] as num?)?.toInt() ?? 0;
        _loadingSpace = false;
      });

      _listenMySpace();
      _loadExistingForKey(_dateKey(_activeDate));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _spaceError = 'Failed to load slot: $e';
        _loadingSpace = false;
      });
    }
  }

  // ================== FIRESTORE ==================
  void _listenMySpace() {
    if (_spaceId == null) return;
    _sub?.cancel();
    _sub = _col.where('spaceId', isEqualTo: _spaceId).snapshots().listen(
      (snap) {
        final map = <String, AvailabilityStatus>{};
        for (final doc in snap.docs) {
          final data = doc.data() as Map?;
          final date = data?['date'] as String?;
          if (date != null) {
            map[date] = _statusFromString(data?['status'] as String?);
          }
        }
        if (mounted) setState(() => _savedDates = map);
      },
      onError: (e) => debugPrint('Listen error: $e'),
    );
  }

  Future<void> _loadExistingForKey(String key) async {
    if (_spaceId == null) return;
    final token = ++_loadToken;
    setState(() => _loadingDoc = true);
    try {
      final doc = await _col.doc(_docIdForKey(key)).get();
      if (!mounted || token != _loadToken) return;
      final d = doc.data() as Map?;
      setState(() {
        if (doc.exists && d != null) {
          _status = _statusFromString(d['status'] as String?);
          _startTime = _stringToTime(
              d['startTime'] as String?, const TimeOfDay(hour: 8, minute: 0));
          _endTime = _stringToTime(
              d['endTime'] as String?, const TimeOfDay(hour: 17, minute: 0));
          _lastUpdated = (d['updatedAt'] as Timestamp?)?.toDate();
        } else {
          _lastUpdated = null;
        }
      });
    } catch (e) {
      if (mounted) {
        await _showMessageDialog('Load Failed', 'Failed to load data: $e');
      }
    } finally {
      if (mounted && token == _loadToken) {
        setState(() => _loadingDoc = false);
      }
    }
  }

  // ================== DATE SELECTION LOGIC ==================
  void _onDateTap(DateTime date) {
    final key = _dateKey(date);

    if (_selectionMode == DateSelectionMode.custom) {
      setState(() {
        _rangeStart = null;
        _rangeEnd = null;
        if (_selectedDateKeys.contains(key)) {
          _selectedDateKeys.remove(key);
          if (_selectedDateKeys.isNotEmpty) {
            _activeDate = _parseDateKey(_sortedSelectedKeys.last);
          }
        } else {
          _selectedDateKeys.add(key);
          _activeDate = date;
        }
      });

      if (_selectedDateKeys.length == 1) {
        _loadExistingForKey(_selectedDateKeys.first);
      } else if (_selectedDateKeys.contains(key) &&
          _savedDates.containsKey(key)) {
        _loadExistingForKey(key);
      }
    } else {
      setState(() {
        if (_rangeStart == null || _rangeEnd != null) {
          _rangeStart = date;
          _rangeEnd = null;
          _selectedDateKeys
            ..clear()
            ..add(key);
          _activeDate = date;
        } else {
          DateTime start = _rangeStart!;
          DateTime end = date;
          if (end.isBefore(start)) {
            final tmp = start;
            start = end;
            end = tmp;
          }
          _rangeStart = start;
          _rangeEnd = end;
          _selectedDateKeys.clear();
          for (DateTime d = start;
              !d.isAfter(end);
              d = d.add(const Duration(days: 1))) {
            _selectedDateKeys.add(_dateKey(d));
          }
          _activeDate = end;
        }
      });

      if (_selectedDateKeys.length == 1) {
        _loadExistingForKey(_selectedDateKeys.first);
      }
    }
  }

  void _selectNextDays(int days) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(Duration(days: days - 1));
    setState(() {
      _rangeStart = start;
      _rangeEnd = end;
      _selectedDateKeys.clear();
      for (int i = 0; i < days; i++) {
        _selectedDateKeys.add(_dateKey(start.add(Duration(days: i))));
      }
      _focusedMonth = DateTime(start.year, start.month);
      _activeDate = start;
    });
  }

  void _clearSelectedDates() {
    setState(() {
      _rangeStart = null;
      _rangeEnd = null;
      _selectedDateKeys.clear();
      _lastUpdated = null;
    });
  }

  // ================== SAVE MULTI-DAY + POINTS ==================
  Future<void> _save() async {
    if (_spaceId == null || _company.isEmpty) return;
    final keys = _sortedSelectedKeys;
    if (keys.isEmpty) {
      await _showMessageDialog(
        'No Date Selected',
        'Please select at least one date.',
        isError: false,
      );
      return;
    }
    if (_toMinutes(_endTime) <= _toMinutes(_startTime)) {
      await _showMessageDialog(
        'Invalid Time Range',
        'End time must be after start time.',
        isError: false,
      );
      return;
    }
    final user = _auth.currentUser;
    if (user == null) {
      await _showMessageDialog(
        'Session Expired',
        'Session expired. Please sign in again.',
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final batch = _db.batch();
      for (final key in keys) {
        final ref = _col.doc(_docIdForKey(key));
        batch.set(ref, {
          'spaceId': _spaceId,
          'company': _company,
          'block': _block,
          'level': _level,
          'number': _number,
          'ownerUid': user.uid,
          'ownerEmail': user.email,
          'date': key,
          'status': _status.name,
          'startTime': _timeToString(_startTime),
          'endTime': _timeToString(_endTime),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();

      int earned = 0;
      bool pointsError = false;
      try {
        earned = await StaffPointsService.awardForAvailabilityDates(keys);
      } catch (e) {
        pointsError = true;
        debugPrint('Points error: $e');
      }

      if (!mounted) return;
      setState(() {
        _saving = false;
        _lastUpdated = DateTime.now();
      });

      String pointsText;
      Color pointsColor;
      if (pointsError) {
        pointsText = 'Failed to add points (check Firestore rules).';
        pointsColor = _red;
      } else if (earned > 0) {
        pointsText = '+$earned points earned! (+10 pts/day)';
        pointsColor = _green;
      } else {
        pointsText = '0 points added (selected date(s) already rewarded).';
        pointsColor = Colors.orange;
      }

      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: _card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: _green.withOpacity(0.6)),
          ),
          title: const Row(children: [
            Icon(Icons.check_circle, color: _green),
            SizedBox(width: 8),
            Text('Updated!', style: TextStyle(color: Colors.white)),
          ]),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Slot: $_slotLabel\n'
                'Dates (${keys.length} ${keys.length == 1 ? 'day' : 'days'}): ${_formatSelectedDatesSummary(keys)}\n'
                'Time: ${_formatTime(_startTime)} - ${_formatTime(_endTime)}\n'
                'Status: ${_statusLabel(_status)}',
                style: const TextStyle(color: Colors.white70, height: 1.4),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: pointsColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: pointsColor.withOpacity(0.6)),
                ),
                child: Row(children: [
                  Icon(Icons.stars_rounded, color: pointsColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(pointsText,
                        style: TextStyle(
                            color: pointsColor, fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'OK',
                style: TextStyle(color: _purple, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      await _showMessageDialog(
        'Save Failed',
        e.code == 'permission-denied'
            ? 'Access denied. Please check Firestore rules.'
            : 'Failed to save: ${e.message}',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      await _showMessageDialog('Save Failed', 'Failed to save: $e');
    }
  }

  // ================== CANCEL AVAILABILITY + DEDUCT POINTS ==================
  Future<void> _cancelSelected() async {
    final keysToCancel = _savedSelectedKeys;
    if (keysToCancel.isEmpty || _spaceId == null) return;

    final dayLabel = keysToCancel.length == 1 ? 'day' : 'days';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Colors.white24),
        ),
        title: const Text(
          'Cancel Availability?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Availability for $_slotLabel on ${_formatSelectedDatesSummary(keysToCancel)} '
          '(${keysToCancel.length} $dayLabel) will be cancelled.\n\n'
          'Users will see this slot as NOT AVAILABLE, and any points earned for '
          'these date(s) (-10 pts/day) will be deducted.',
          style: const TextStyle(color: Colors.white70, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep', style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel Availability',
                style: TextStyle(color: _red, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _saving = true);
    try {
      final batch = _db.batch();
      for (final key in keysToCancel) {
        batch.delete(_col.doc(_docIdForKey(key)));
      }
      await batch.commit();

      int deducted = 0;
      bool pointsError = false;
      try {
        deducted =
            await StaffPointsService.revokeForCancelledDates(keysToCancel);
      } catch (e) {
        pointsError = true;
        debugPrint('Revoke points error: $e');
      }

      if (!mounted) return;
      setState(() {
        _saving = false;
        _lastUpdated = null;
      });

      String pointsText;
      Color pointsColor;
      if (pointsError) {
        pointsText = 'Failed to deduct points (check Firestore rules).';
        pointsColor = _red;
      } else if (deducted > 0) {
        pointsText = '-$deducted points deducted (-10 pts/day)';
        pointsColor = _red;
      } else {
        pointsText = 'No points deducted.';
        pointsColor = Colors.orange;
      }

      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: _card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: _red.withOpacity(0.6)),
          ),
          title: const Row(children: [
            Icon(Icons.cancel, color: _red),
            SizedBox(width: 8),
            Text('Cancelled!', style: TextStyle(color: Colors.white)),
          ]),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Slot: $_slotLabel\n'
                'Cancelled (${keysToCancel.length} $dayLabel): ${_formatSelectedDatesSummary(keysToCancel)}',
                style: const TextStyle(color: Colors.white70, height: 1.4),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: pointsColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: pointsColor.withOpacity(0.6)),
                ),
                child: Row(children: [
                  Icon(Icons.remove_circle_outline, color: pointsColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(pointsText,
                        style: TextStyle(
                            color: pointsColor, fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'OK',
                style: TextStyle(color: _purple, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      await _showMessageDialog(
        'Cancellation Failed',
        'Failed to cancel availability: $e',
      );
    }
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
  }

  // ================== BUILD ==================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
          children: [
            Row(children: [
              IconButton(
                onPressed: widget.onBack ?? () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back,
                    color: Colors.white, size: 28),
              ),
              const Expanded(
                child: Text('Update Availability',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold)),
              ),
            ]),
            const SizedBox(height: 16),
            _title('My Parking Slot'),
            _mySpaceCard(),
            const SizedBox(height: 20),
            if (_spaceId != null) ..._formSection(),
          ],
        ),
      ),
    );
  }

  List<Widget> _formSection() {
    final selectedCount = _selectedDateKeys.length;
    final savedSelectedCount = _savedSelectedKeys.length;
    final estimatedEarn = _newSelectedCount * StaffPointsService.pointsPerDay;
    final estimatedDeduct =
        savedSelectedCount * StaffPointsService.pointsPerDay;

    final dayLabel = selectedCount == 1 ? 'day' : 'days';
    final cancelDayLabel = savedSelectedCount == 1 ? 'day' : 'days';

    String saveButtonText;
    if (selectedCount == 0) {
      saveButtonText = 'Select Date(s) to Save';
    } else if (estimatedEarn > 0) {
      saveButtonText =
          'Save Availability ($selectedCount $dayLabel • +$estimatedEarn pts)';
    } else {
      saveButtonText = 'Update Availability ($selectedCount $dayLabel)';
    }

    final cancelButtonText =
        'Cancel Availability ($savedSelectedCount $cancelDayLabel • -$estimatedDeduct pts)';

    return [
      _title('Select Dates'),
      _modeSelector(),
      const SizedBox(height: 10),
      _calendarCard(),
      const SizedBox(height: 10),
      _quickSelectRow(),
      const SizedBox(height: 16),
      _detailCard(),
      const SizedBox(height: 20),
      _title('Availability Status'),
      Row(
        children: AvailabilityStatus.values.map((s) {
          final sel = _status == s;
          final c = _statusColor(s);
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                  right: s == AvailabilityStatus.unavailable ? 0 : 10),
              child: InkWell(
                onTap: () => setState(() => _status = s),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: sel ? c.withOpacity(0.2) : _card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: sel ? c : Colors.white12, width: sel ? 1.8 : 1),
                  ),
                  child: Column(children: [
                    Icon(_statusIcon(s), color: sel ? c : Colors.white54),
                    const SizedBox(height: 6),
                    Text(_statusLabel(s),
                        style: TextStyle(
                            color: sel ? c : Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
          );
        }).toList(),
      ),
      const SizedBox(height: 20),
      _title('Operating Time'),
      Row(children: [
        Expanded(
            child: _timeBox('Start Time', _startTime, () => _pickTime(true))),
        const SizedBox(width: 12),
        Expanded(child: _timeBox('End Time', _endTime, () => _pickTime(false))),
      ]),
      const SizedBox(height: 28),
      SizedBox(
        height: 52,
        child: ElevatedButton(
          onPressed: (_saving || _loadingDoc || selectedCount == 0)
              ? null
              : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: _purple,
            disabledBackgroundColor: _purple.withOpacity(0.6),
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: _saving
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
              : Text(saveButtonText,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700)),
        ),
      ),
      if (savedSelectedCount > 0) ...[
        const SizedBox(height: 12),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _saving ? null : _cancelSelected,
            icon: const Icon(Icons.cancel_outlined, color: _red),
            label: Text(cancelButtonText,
                style: const TextStyle(color: _red, fontSize: 14)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: _red),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ],
    ];
  }

  // ================== MODE SELECTOR & QUICK SELECT ==================
  Widget _modeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          _modeTab(
            label: 'Custom Dates',
            icon: Icons.touch_app_outlined,
            selected: _selectionMode == DateSelectionMode.custom,
            onTap: () => setState(() {
              _selectionMode = DateSelectionMode.custom;
              _rangeStart = null;
              _rangeEnd = null;
            }),
          ),
          const SizedBox(width: 6),
          _modeTab(
            label: 'Date Range',
            icon: Icons.date_range_outlined,
            selected: _selectionMode == DateSelectionMode.range,
            onTap: () => setState(() {
              _selectionMode = DateSelectionMode.range;
              _rangeStart = null;
              _rangeEnd = null;
            }),
          ),
        ],
      ),
    );
  }

  Widget _modeTab({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? _purple : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 16, color: selected ? Colors.white : Colors.white60),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white60,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickSelectRow() {
    return Row(
      children: [
        _quickChip('Next 3 Days', () => _selectNextDays(3)),
        const SizedBox(width: 8),
        _quickChip('Next 7 Days', () => _selectNextDays(7)),
        const SizedBox(width: 8),
        _quickChip('Clear', _clearSelectedDates, isDestructive: true),
      ],
    );
  }

  Widget _quickChip(String label, VoidCallback onTap,
      {bool isDestructive = false}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isDestructive ? _red.withOpacity(0.12) : _card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDestructive ? _red.withOpacity(0.5) : Colors.white12,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isDestructive ? _red : Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  // ================== SECTION WIDGETS ==================
  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700)),
      );

  BoxDecoration _boxDeco() => BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      );

  Widget _mySpaceCard() {
    if (_loadingSpace) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: _boxDeco(),
        child: const Center(child: CircularProgressIndicator(color: _purple)),
      );
    }
    if (_spaceError != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _red.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _red.withOpacity(0.6)),
        ),
        child: Column(children: [
          Row(children: [
            const Icon(Icons.error_outline, color: _red),
            const SizedBox(width: 8),
            Expanded(
                child: Text(_spaceError!,
                    style: const TextStyle(color: Colors.white))),
          ]),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _loadMySpace,
            icon: const Icon(Icons.refresh, color: _purple),
            label: const Text('Try Again', style: TextStyle(color: _purple)),
          ),
        ]),
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _purple.withOpacity(0.6)),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _purple.withOpacity(0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.local_parking, color: _purple, size: 28),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Block $_block',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('Level $_level • Slot No. $_number',
                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
            ],
          ),
        ),
        if (_company.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _purple.withOpacity(0.16),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _purple.withOpacity(0.45)),
            ),
            child: Text(
              _company,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ]),
    );
  }

  // ================== CALENDAR ==================
  Widget _calendarCard() {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final offset = firstDay.weekday % 7;
    final totalCells = ((offset + daysInMonth) / 7).ceil() * 7;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(children: [
        Row(children: [
          IconButton(
            onPressed: () => setState(() => _focusedMonth =
                DateTime(_focusedMonth.year, _focusedMonth.month - 1)),
            icon: const Icon(Icons.chevron_left, color: Colors.white),
          ),
          Expanded(
            child: Text(
              '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _focusedMonth =
                DateTime(_focusedMonth.year, _focusedMonth.month + 1)),
            icon: const Icon(Icons.chevron_right, color: Colors.white),
          ),
        ]),
        const SizedBox(height: 6),
        Row(
          children: _weekDays
              .map((d) => Expanded(
                    child: Center(
                      child: Text(d,
                          style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: totalCells,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7, mainAxisSpacing: 4, crossAxisSpacing: 4),
          itemBuilder: (_, i) {
            final dayNum = i - offset + 1;
            if (dayNum < 1 || dayNum > daysInMonth) return const SizedBox();

            final date =
                DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
            final key = _dateKey(date);
            final isPast = date.isBefore(todayDate);
            final isSel = _selectedDateKeys.contains(key);
            final isToday = _isSameDay(date, todayDate);
            final saved = _savedDates[key];

            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: isPast ? null : () => _onDateTap(date),
              child: Container(
                decoration: BoxDecoration(
                  color: isSel ? _purple : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border:
                      isToday && !isSel ? Border.all(color: _purple) : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('$dayNum',
                        style: TextStyle(
                          color: isPast
                              ? Colors.white24
                              : (isSel ? Colors.white : Colors.white70),
                          fontWeight:
                              isSel ? FontWeight.w700 : FontWeight.w500,
                        )),
                    const SizedBox(height: 3),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: saved == null
                            ? Colors.transparent
                            : _statusColor(saved),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _legend(_green, 'Available'),
          const SizedBox(width: 16),
          _legend(_red, 'Unavailable'),
        ]),
      ]),
    );
  }

  Widget _legend(Color c, String t) => Row(children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(t, style: const TextStyle(color: Colors.white60, fontSize: 12)),
      ]);

  // ================== SELECTED DATE DETAILS ==================
  Widget _detailCard() {
    final keys = _sortedSelectedKeys;
    final count = keys.length;

    String titleText;
    String subtitleText;
    Color subtitleColor = Colors.white54;

    if (count == 0) {
      titleText = 'No Date Selected';
      subtitleText = _selectionMode == DateSelectionMode.range
          ? 'Tap a start date, then tap an end date'
          : 'Tap one or more dates on the calendar above';
    } else if (count == 1) {
      titleText = _formatDate(_parseDateKey(keys.first));
      final savedStatus = _savedDates[keys.first];
      if (savedStatus != null) {
        subtitleText = 'Saved: ${_statusLabel(savedStatus)}'
            '${_lastUpdated != null ? ' • ${_formatDateTime(_lastUpdated!)}' : ''}';
        subtitleColor = _statusColor(savedStatus);
      } else {
        subtitleText = _selectionMode == DateSelectionMode.range
            ? 'Tap an end date to select a range (or save 1 day • +10 pts)'
            : 'No data saved for this date yet (+10 pts)';
      }
    } else {
      titleText = '$count Dates Selected';
      subtitleText = _formatSelectedDatesSummary(keys);
      subtitleColor = Colors.white70;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _boxDeco(),
      child: _loadingDoc
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(color: _purple),
              ),
            )
          : Row(children: [
              const Icon(Icons.event, color: _purple),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titleText,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      subtitleText,
                      style: TextStyle(color: subtitleColor, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ]),
    );
  }

  // ================== TIME BOX ==================
  Widget _timeBox(String label, TimeOfDay t, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _boxDeco(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.access_time, color: _purple, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(_formatTime(t),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600)),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded,
                  color: Colors.white38, size: 20),
            ]),
          ],
        ),
      ),
    );
  }
}