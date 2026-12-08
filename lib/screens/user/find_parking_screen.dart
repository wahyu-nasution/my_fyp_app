import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'parking_details_screen.dart';
import 'select_company_screen.dart';

class ParkingZone {
  final String name;
  final String block;
  final int availableSpaces;
  final int totalSpaces;
  final String operatingHours;
  final String parkingType;
  final String rate;
  final String status;
  final String note;

  final String spaceId;
  final String level;
  final String slotNo;
  final String company;

  const ParkingZone({
    required this.name,
    required this.block,
    required this.availableSpaces,
    required this.totalSpaces,
    this.operatingHours = '-',
    this.parkingType = 'Employee Sharing',
    this.rate = 'Free',
    this.status = 'unavailable',
    this.note = '',
    this.spaceId = '',
    this.level = '-',
    this.slotNo = '-',
    this.company = '',
  });

  bool get isOpen => status == 'available' || status == 'limited';
  bool get isFull => !isOpen || availableSpaces <= 0;

  String get label => '$block - $name';

  String get key => spaceId.isNotEmpty
      ? spaceId
      : label.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
}

class FindParkingScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final String selectedCompany;

  const FindParkingScreen({
    super.key,
    this.onBack,
    required this.selectedCompany,
  });

  @override
  State<FindParkingScreen> createState() => _FindParkingScreenState();
}

class _FindParkingScreenState extends State<FindParkingScreen> {
  static const Color _bg = Color(0xFF0B1426);
  static const Color _card = Color(0xFF0E1B33);
  static const Color _purple = Color(0xFF4A0E8F);
  static const Color _magenta = Color(0xFFE81CFF);
  static const Color _green = Color(0xFF16C60C);
  static const Color _red = Color(0xFFFF1A1A);
  static const Color _grey = Color(0xFF8A94A6);

  final TextEditingController _searchCtrl = TextEditingController();
  final _availCol =
      FirebaseFirestore.instance.collection('parking_availability');
  final _spaceCol = FirebaseFirestore.instance.collection('parking_spaces');

  String _filter = 'All';
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _goToSelectCompany() {
    final userName =
        FirebaseAuth.instance.currentUser?.displayName?.trim().isNotEmpty ==
                true
            ? FirebaseAuth.instance.currentUser!.displayName!.trim()
            : 'User';

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => SelectCompanyScreen(userName: userName),
      ),
    );
  }

  String _two(int n) => n.toString().padLeft(2, '0');
  String _dateKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

  Map _parseSpaceId(String id) {
    final m = RegExp(r'([A-Za-z]+)_L(\d+)_(\d+)$').firstMatch(id);
    if (m != null) {
      return {
        'block': m.group(1) ?? '-',
        'level': m.group(2) ?? '-',
        'slot': m.group(3) ?? '-',
      };
    }
    final p = id.split('_');
    return {
      'block': p.isNotEmpty ? p[0] : '-',
      'level': p.length > 1 ? p[1].replaceAll(RegExp(r'[^0-9]'), '') : '-',
      'slot': p.length > 2 ? p.sublist(2).join('_') : '-',
    };
  }

  String? _docDate(dynamic doc) {
    final d = (doc.data() as Map?)?['date'];
    if (d is String && d.isNotEmpty) return d.trim();
    if (d is Timestamp) return _dateKey(d.toDate());
    final m = RegExp(r'(\d{4}-\d{2}-\d{2})$').firstMatch(doc.id);
    return m?.group(1);
  }

  String _docSpaceId(dynamic doc) {
    final s = (doc.data() as Map?)?['spaceId'];
    if (s is String && s.isNotEmpty) return s.trim();
    return doc.id.replaceAll(RegExp(r'_?\d{4}-\d{2}-\d{2}$'), '');
  }

  String? _fmtTime(dynamic v) {
    if (v == null) return null;
    if (v is String) return v.trim().isEmpty ? null : v.trim();
    if (v is int) return '${_two(v ~/ 60)}:${_two(v % 60)}';
    if (v is Map) {
      return '${_two(v['hour'] as int? ?? 0)}:${_two(v['minute'] as int? ?? 0)}';
    }
    if (v is Timestamp) {
      final t = v.toDate();
      return '${_two(t.hour)}:${_two(t.minute)}';
    }
    return v.toString();
  }

  int? _toMin(String? s) {
    if (s == null || !s.contains(':')) return null;
    final p = s.split(':');
    final h = int.tryParse(p[0].trim());
    final m = int.tryParse(p[1].replaceAll(RegExp(r'[^0-9]'), ''));
    return (h == null || m == null) ? null : h * 60 + m;
  }

  String _normStatus(Map d) {
    final raw = d['status'] ?? d['isAvailable'];
    if (raw is bool) return raw ? 'available' : 'unavailable';
    final s = (raw ?? '').toString().toLowerCase();
    if (s.contains('unavail') || s.contains('not')) return 'unavailable';
    if (s.contains('limited')) return 'limited';
    if (s.contains('closed')) return 'closed';
    if (s.contains('avail')) return 'available';
    return 'unavailable';
  }

  Map _bookedMap(List docs) {
    final map = {};
    for (final doc in docs) {
      final d = doc.data() as Map? ?? {};
      final st = (d['status'] ?? '').toString().toLowerCase();
      if (st == 'cancelled' || st == 'canceled' || st == 'completed') continue;
      final sid = (d['spaceId'] ?? '').toString();
      final a = _toMin(_fmtTime(d['timeIn']));
      final b = _toMin(_fmtTime(d['timeOut']));
      if (sid.isEmpty || a == null || b == null) continue;
      (map.putIfAbsent(sid, () => []) as List).add([a, b]);
    }
    return map;
  }

  bool _hasFreeSlot(int s, int e, List booked) {
    final now = DateTime.now();
    final cur = now.hour * 60 + now.minute;
    for (int m = s; m + 30 <= e; m += 30) {
      if (m <= cur) continue;
      final free = booked.every((b) {
        final pair = b as List;
        return !(m < (pair[1] as int) && m + 30 > (pair[0] as int));
      });
      if (free) return true;
    }
    return false;
  }

  ParkingZone _buildSlot(
    String spaceId,
    Map? space,
    Map? avail,
    List booked,
  ) {
    final parsed = _parseSpaceId(spaceId);
    final src = {...?space, ...?avail};

    final blockRaw = (src['block'] ?? parsed['block']).toString();
    final block =
        blockRaw.toLowerCase().startsWith('block') ? blockRaw : 'Block $blockRaw';
    final level = (src['level'] ?? parsed['level'])
        .toString()
        .replaceAll(RegExp(r'[^0-9]'), '');
    final slotNo = (src['number'] ??
            src['slotNo'] ??
            src['slotNumber'] ??
            src['slot'] ??
            parsed['slot'])
        .toString();

    if (avail == null) {
      return ParkingZone(
        name: 'Slot No. $slotNo, Level $level',
        block: block,
        availableSpaces: 0,
        totalSpaces: 1,
        status: 'unavailable',
        spaceId: spaceId,
        level: level,
        slotNo: slotNo,
        company: (src['company'] ?? '').toString(),
      );
    }

    String status = _normStatus(avail);
    final start = _fmtTime(avail['startTime']);
    final end = _fmtTime(avail['endTime']);
    final s = _toMin(start), e = _toMin(end);

    if (status != 'unavailable' && s != null && e != null && e > s) {
      final now = DateTime.now();
      final cur = now.hour * 60 + now.minute;
      if (cur < s || cur >= e) status = 'closed';
    }

    if ((status == 'available' || status == 'limited') &&
        s != null &&
        e != null &&
        e > s) {
      if (!_hasFreeSlot(s, e, booked)) {
        status = 'full';
      } else if (booked.isNotEmpty) {
        status = 'limited';
      }
    }

    final isOpen = status == 'available' || status == 'limited';

    return ParkingZone(
      name: 'Slot No. $slotNo, Level $level',
      block: block,
      availableSpaces: isOpen ? 1 : 0,
      totalSpaces: 1,
      operatingHours: (start != null && end != null) ? '$start - $end' : '-',
      status: status,
      note: ((avail['note'] ?? avail['notes']) as String?)?.trim() ?? '',
      spaceId: spaceId,
      level: level,
      slotNo: slotNo,
      company: (src['company'] ?? '').toString(),
    );
  }

  List<ParkingZone> _merge(
    List spaceDocs,
    List availDocs,
    List bookDocs,
  ) {
    final today = _dateKey(DateTime.now());

    final availToday = {};
    for (final doc in availDocs) {
      final date = _docDate(doc);
      if (date != today) continue;
      availToday[_docSpaceId(doc)] = doc.data() as Map? ?? {};
    }

    final spaces = {
      for (final d in spaceDocs) d.id: d.data() as Map? ?? {},
    };

    final ids = {...spaces.keys, ...availToday.keys}.toList();
    final booked = _bookedMap(bookDocs);

    final result = [
      for (final id in ids)
        _buildSlot(
          id.toString(),
          spaces[id],
          availToday[id] as Map?,
          (booked[id] as List?) ?? [],
        ),
    ];

    int rank(ParkingZone z) {
      if (z.isOpen) return 0;
      if (z.status == 'full') return 1;
      if (z.status == 'closed') return 2;
      return 3;
    }

    result.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      final bl = a.block.compareTo(b.block);
      if (bl != 0) return bl;
      final lv = a.level.compareTo(b.level);
      if (lv != 0) return lv;
      return (int.tryParse(a.slotNo) ?? 0)
          .compareTo(int.tryParse(b.slotNo) ?? 0);
    });

    return result;
  }

  List<ParkingZone> _applyFilter(List<ParkingZone> all) {
    final q = _query.trim().toLowerCase();
    return all.where((z) {
      final matchFilter = _filter == 'All' || z.block == _filter;
      final searchable =
          '${z.name} ${z.block} level ${z.level} slot ${z.slotNo} ${z.spaceId} ${z.status} ${z.note}'
              .toLowerCase();
      final matchQuery = q.isEmpty || searchable.contains(q);
      return matchFilter && matchQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(),
            _searchBar(),
            const SizedBox(height: 16),
            _filters(),
            const SizedBox(height: 18),
            Expanded(
              child: StreamBuilder(
                stream: _spaceCol
                    .where('company', isEqualTo: widget.selectedCompany)
                    .snapshots(),
                builder: (context, AsyncSnapshot spaceSnap) {
                  if (spaceSnap.hasError) {
                    debugPrint('parking_spaces error: ${spaceSnap.error}');
                  }
                  final spaceDocs =
                      spaceSnap.hasData ? spaceSnap.data.docs as List : [];

                  return StreamBuilder(
                    stream: _availCol
                        .where('company', isEqualTo: widget.selectedCompany)
                        .snapshots(),
                    builder: (context, AsyncSnapshot snap) {
                      if (snap.hasError) {
                        return _message(
                            'Failed to load: ${snap.error}\n\nCek Firestore Rules (read).');
                      }
                      if (!snap.hasData) {
                        return const Center(
                            child: CircularProgressIndicator(color: _magenta));
                      }
                      final availDocs = snap.data.docs as List;

                      return StreamBuilder(
                        stream: FirebaseFirestore.instance
                            .collection('bookings')
                            .where('dateKey',
                                isEqualTo: _dateKey(DateTime.now()))
                            .snapshots(),
                        builder: (context, AsyncSnapshot bookSnap) {
                          if (bookSnap.hasError) {
                            debugPrint('bookings error: ${bookSnap.error}');
                          }
                          final bookDocs = bookSnap.hasData
                              ? bookSnap.data.docs as List
                              : [];

                          final slots = _applyFilter(
                              _merge(spaceDocs, availDocs, bookDocs));

                          if (slots.isEmpty) {
                            return _message(
                              _query.trim().isNotEmpty
                                  ? 'No parking slot matches "$_query"'
                                  : 'No parking slot found for ${widget.selectedCompany}',
                            );
                          }

                          return ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                            itemCount: slots.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 14),
                            itemBuilder: (_, i) => _zoneCard(slots[i]),
                          );
                        },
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
  }

  Widget _message(String text) => Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 15)),
        ),
      );

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 20, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 30),
            onPressed: () {
              if (widget.onBack != null) {
                widget.onBack!();
              } else {
                Navigator.maybePop(context);
              }
            },
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Find Parking',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _goToSelectCompany,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _purple.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _magenta.withOpacity(0.75)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.apartment, color: _magenta, size: 15),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            widget.selectedCompany,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.swap_horiz, color: _magenta, size: 16),
                        const SizedBox(width: 3),
                        const Text(
                          'Change',
                          style: TextStyle(
                            color: _magenta,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: const Color(0xFF4A505C),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white24),
        ),
        child: TextField(
          controller: _searchCtrl,
          textAlignVertical: TextAlignVertical.center,
          style: const TextStyle(color: Colors.white, fontSize: 15),
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: 'Search slot, level or block...',
            hintStyle: const TextStyle(color: Colors.white70, fontSize: 15),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 16, right: 10),
              child: Icon(Icons.search, color: Colors.white, size: 24),
            ),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close,
                        color: Colors.white70, size: 20),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
          ),
        ),
      ),
    );
  }

  Widget _filters() {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          _chip('All', showIcon: false, width: 100),
          const SizedBox(width: 14),
          _chip('Block A'),
          const SizedBox(width: 14),
          _chip('Block B'),
          const SizedBox(width: 14),
          _chip('Block C'),
          const SizedBox(width: 14),
          _chip('Block D'),
        ],
      ),
    );
  }

  Widget _chip(String label, {bool showIcon = true, double? width}) {
    final selected = _filter == label;
    return GestureDetector(
      onTap: () => setState(() => _filter = label),
      child: Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? _purple : Colors.white,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showIcon) ...[
              Icon(Icons.apartment,
                  size: 22, color: selected ? _magenta : Colors.black),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? _magenta : Colors.black,
                fontSize: 15,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _zoneCard(ParkingZone zone) {
    String label = 'Available';
    Color color = _green;
    switch (zone.status) {
      case 'closed':
        label = 'Closed';
        color = _grey;
        break;
      case 'unavailable':
        label = 'Unavailable';
        color = _red;
        break;
      case 'limited':
        label = 'Full';
        color = const Color.fromARGB(255, 255, 0, 0);
        break;
      case 'full':
        label = 'Full';
        color = _red;
        break;
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ParkingDetailsScreen(zone: zone)),
        );
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white30, width: 1),
          boxShadow: const [
            BoxShadow(
                color: Colors.black38, blurRadius: 8, offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 68,
                height: 68,
                child: Image.asset(
                  'assets/images/park.jpeg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.local_parking,
                      color: Colors.white54,
                      size: 36,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Slot No. ${zone.slotNo}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('${zone.block} - Level ${zone.level}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 14),
                  Row(children: [
                    const Icon(Icons.access_time,
                        color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(zone.operatingHours,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 14)),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Row(children: [
                    const Icon(Icons.badge_outlined,
                        color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(zone.parkingType,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 14,
                              fontWeight: FontWeight.w500)),
                    ),
                  ]),
                  if (zone.note.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.notes, color: Colors.white, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(zone.note,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white60, fontSize: 14)),
                      ),
                    ]),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              children: [
                Container(
                  width: 62,
                  height: 58,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        zone.slotNo,
                        style: TextStyle(
                            color: color,
                            fontSize: 34,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: 106,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                        color: color,
                        fontSize: 16,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}