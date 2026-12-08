import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ParkingFormScreen extends StatefulWidget {
  final String spaceId, parkingSpace, operatingHours, ownerUid;
  final DateTime? date;

  const ParkingFormScreen({
    super.key,
    this.spaceId = '',
    this.parkingSpace = '',
    this.date,
    this.operatingHours = '',
    this.ownerUid = '',
  });

  @override
  State<ParkingFormScreen> createState() => _ParkingFormScreenState();
}

class _ParkingFormScreenState extends State<ParkingFormScreen> {
  static const Color _bg = Color(0xFF0A1029);
  static const Color _cardColor = Color(0xFF141B3A);
  static const Color _magenta = Color(0xFFFF00E5);
  static const Color _green = Color(0xFF16A34A);
  static const int _step = 30;

  final _formKey = GlobalKey<FormState>();
  final _spaceCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _timeInCtrl = TextEditingController();
  final _timeOutCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  late DateTime _date;
  String? _availStart, _availEnd, _timeIn, _timeOut;
  String? _availMessage, _activeMessage;
  String _ownerUid = '';
  List<List<int>> _booked = [];
  bool _loading = false, _loadingData = true;

  // ================= LIFECYCLE =================
  @override
  void initState() {
    super.initState();
    _date = widget.date ?? DateTime.now();
    _ownerUid = widget.ownerUid;
    _spaceCtrl.text =
        widget.parkingSpace.isNotEmpty ? widget.parkingSpace : widget.spaceId;
    _dateCtrl.text = _displayDate(_date);
    _init();
  }

  Future<void> _init() async {
    await _checkActiveBooking();
    await _loadAvailability();
    await _loadBookings();
    if (mounted) setState(() => _loadingData = false);
  }

  @override
  void dispose() {
    for (final c in [
      _spaceCtrl,
      _dateCtrl,
      _timeInCtrl,
      _timeOutCtrl,
      _plateCtrl,
      _phoneCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ================= HELPERS =================
  String _two(int n) => n.toString().padLeft(2, '0');
  String get _dateKey => '${_date.year}-${_two(_date.month)}-${_two(_date.day)}';
  String _displayDate(DateTime d) =>
      '${_two(d.day)}/${_two(d.month)}/${d.year}';
  String _fmt(int m) => '${_two(m ~/ 60)}:${_two(m % 60)}';

  int _toMinutes(String hhmm) {
    final p = hhmm.replaceAll('.', ':').split(':');
    if (p.length < 2) return 0;
    return (int.tryParse(p[0].trim()) ?? 0) * 60 +
        (int.tryParse(p[1].trim()) ?? 0);
  }

  bool get noAvail =>
      _availMessage != null ||
      _availStart == null ||
      _availEnd == null ||
      _toMinutes(_availEnd!) <= _toMinutes(_availStart!);

  bool get _blocked => noAvail || _activeMessage != null;
  String get _blockMessage =>
      _activeMessage ?? _availMessage ?? 'Invalid slot availability hours.';

  bool get _isToday {
    final n = DateTime.now();
    return n.year == _date.year && n.month == _date.month && n.day == _date.day;
  }

  Future<void> _showSuccessBriefDialog() async {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: _green.withOpacity(0.6), width: 1.5),
        ),
        content: const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_rounded, color: _green, size: 54),
              SizedBox(height: 12),
              Text(
                'Booking Confirmed!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Your parking space has been successfully reserved.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13.5),
              ),
            ],
          ),
        ),
      ),
    );

    await Future.delayed(const Duration(milliseconds: 1300));
    if (mounted && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _showMessageDialog(
    String title,
    String msg, {
    bool isError = true,
  }) {
    if (!mounted) return Future.value();
    final accentColor = isError ? Colors.redAccent : _magenta;
    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardColor,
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
                color: _magenta,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _parseOperatingHours(String raw) {
    final m = RegExp(r'(\d{1,2})[:.](\d{2})').allMatches(raw).toList();
    if (m.length >= 2) {
      String f(RegExpMatch x) => '${x.group(1)!.padLeft(2, '0')}:${x.group(2)}';
      _availStart = f(m[0]);
      _availEnd = f(m[1]);
    }
  }

  // ================= ACTIVE BOOKING (1 account = 1 booking) =================
  Future _findActiveBooking(String uid) async {
    final snap = await FirebaseFirestore.instance
        .collection('bookings')
        .where('userId', isEqualTo: uid)
        .get();
    final now = DateTime.now();
    for (final doc in snap.docs) {
      final d = doc.data();
      final st = (d['status'] ?? '').toString().toLowerCase();
      if (st != 'booked' && st != 'active') continue;
      final parts = (d['dateKey'] ?? '').toString().split('-');
      if (parts.length != 3) return d;
      final mins = _toMinutes((d['timeOut'] ?? '').toString());
      final end = DateTime(
        int.tryParse(parts[0]) ?? 0,
        int.tryParse(parts[1]) ?? 0,
        int.tryParse(parts[2]) ?? 0,
        mins ~/ 60,
        mins % 60,
      );
      if (end.isAfter(now)) return d;
    }
    return null;
  }

  String _activeText(Map a) =>
      'You still have an active booking at ${a['parkingSpace'] ?? '-'} '
      '(${a['timeIn'] ?? '-'} - ${a['timeOut'] ?? '-'}). '
      'Each account can only hold one active booking at a time.';

  Future<void> _checkActiveBooking() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final a = await _findActiveBooking(user.uid);
      if (a != null) _activeMessage = _activeText(a);
    } catch (e) {
      debugPrint('Failed to check active booking: $e');
    }
  }

  // ================= FIRESTORE =================
  Future<void> _loadAvailability() async {
    if (widget.spaceId.isEmpty) {
      _parseOperatingHours(widget.operatingHours);
      if (_availStart == null) {
        _availMessage = 'Slot details were not passed to the form.';
      }
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('parking_availability')
          .doc('${widget.spaceId}_$_dateKey')
          .get();
      final d = doc.data();
      if (d == null) {
        _parseOperatingHours(widget.operatingHours);
        if (_availStart == null) {
          _availMessage =
              'Staff has not opened this slot for ${_displayDate(_date)}.';
        }
        return;
      }
      if ((d['status'] ?? 'available').toString().toLowerCase() !=
          'available') {
        _availMessage =
            'This slot is unavailable on ${_displayDate(_date)}.';
        return;
      }
      final s = d['startTime']?.toString(), e = d['endTime']?.toString();
      if (s == null || e == null) {
        _availMessage = 'Available hours have not been set by staff.';
        return;
      }
      _availStart = s;
      _availEnd = e;
      if (_ownerUid.isEmpty) _ownerUid = (d['ownerUid'] ?? '').toString();
    } catch (e) {
      _availMessage = 'Failed to load available hours: $e';
    }
  }

  Future<void> _loadBookings() async {
    if (widget.spaceId.isEmpty) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('bookings')
          .where('spaceId', isEqualTo: widget.spaceId)
          .where('dateKey', isEqualTo: _dateKey)
          .get();
      final list = <List<int>>[];
      for (final doc in snap.docs) {
        final d = doc.data();
        final st = (d['status'] ?? '').toString().toLowerCase();
        if (st == 'cancelled' || st == 'canceled') continue;
        final a = d['timeIn']?.toString(), b = d['timeOut']?.toString();
        if (a == null || b == null) continue;
        list.add([_toMinutes(a), _toMinutes(b)]);
      }
      list.sort((x, y) => x[0].compareTo(y[0]));
      _booked = list;
    } catch (e) {
      await _showMessageDialog('Load Failed', 'Failed to load bookings: $e');
    }
  }

  // ================= TIME CONSTRAINTS =================
  bool _isFree(int s, int e) {
    for (final b in _booked) {
      if (s < b[1] && e > b[0]) return false;
    }
    return true;
  }

  List<String> get _timeInOptions {
    if (_blocked) return [];
    final start = _toMinutes(_availStart!), end = _toMinutes(_availEnd!);
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    final res = <String>[];
    for (int m = start; m + _step <= end; m += _step) {
      if (_isToday && m <= nowMin) continue;
      if (_isFree(m, m + _step)) res.add(_fmt(m));
    }
    return res;
  }

  List<String> get _timeOutOptions {
    if (_blocked || _timeIn == null) return [];
    final tin = _toMinutes(_timeIn!), end = _toMinutes(_availEnd!);
    final res = <String>[];
    for (int m = tin + _step; m <= end; m += _step) {
      if (!_isFree(tin, m)) break;
      res.add(_fmt(m));
    }
    return res;
  }

  String? _validateRange() {
    if (_blocked) return _blockMessage;
    if (_timeIn == null || _timeOut == null) {
      return 'Please select both Time In and Time Out.';
    }
    final s = _toMinutes(_timeIn!), e = _toMinutes(_timeOut!);
    if (s < _toMinutes(_availStart!) || e > _toMinutes(_availEnd!)) {
      return 'Selected time must be between $_availStart and $_availEnd.';
    }
    if (e <= s) return 'Time Out must be after Time In.';
    if (!_isFree(s, e)) return 'This time slot has already been booked.';
    return null;
  }

  Future<String?> _pick(String title, List<String> options) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Available: $_availStart - $_availEnd',
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (_, i) => ListTile(
                  leading: const Icon(Icons.access_time, color: _magenta),
                  title: Text(
                    options[i],
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () => Navigator.pop(ctx, options[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTimeIn() async {
    final opts = _timeInOptions;
    if (opts.isEmpty) {
      await _showMessageDialog(
        'No Time Available',
        _blocked ? _blockMessage : 'No available time slots for this date.',
        isError: false,
      );
      return;
    }
    final v = await _pick('Select Time In', opts);
    if (v == null) return;
    setState(() {
      _timeIn = v;
      _timeInCtrl.text = v;
      _timeOut = null;
      _timeOutCtrl.clear();
    });
  }

  Future<void> _pickTimeOut() async {
    if (_timeIn == null) {
      await _showMessageDialog(
        'Select Time In',
        'Please select Time In first.',
        isError: false,
      );
      return;
    }
    final opts = _timeOutOptions;
    if (opts.isEmpty) {
      await _showMessageDialog(
        'No Time Out Available',
        'No available Time Out slots for the selected start time.',
        isError: false,
      );
      return;
    }
    final v = await _pick('Select Time Out', opts);
    if (v == null) return;
    setState(() {
      _timeOut = v;
      _timeOutCtrl.text = v;
    });
  }

  // ================= SUBMIT =================
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await _showMessageDialog('Session Expired', 'Please log in first.');
      return;
    }

    setState(() => _loading = true);
    try {
      final active = await _findActiveBooking(user.uid);
      if (active != null) {
        setState(() => _activeMessage = _activeText(active));
        await _showMessageDialog('Active Booking Exists', _activeMessage!);
        return;
      }
      await _loadBookings();
      final err = _validateRange();
      if (err != null) {
        await _showMessageDialog('Invalid Time Selection', err);
        return;
      }
      await FirebaseFirestore.instance.collection('bookings').add({
        'userId': user.uid,
        'userEmail': user.email,
        'ownerUid': _ownerUid,
        'spaceId': widget.spaceId,
        'parkingSpace': _spaceCtrl.text,
        'dateKey': _dateKey,
        'date':
            Timestamp.fromDate(DateTime(_date.year, _date.month, _date.day)),
        'timeIn': _timeIn,
        'timeOut': _timeOut,
        'plateNumber': _plateCtrl.text.trim().toUpperCase(),
        'phone': _phoneCtrl.text.trim(),
        'status': 'booked',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      setState(() => _loading = false);
      await _showSuccessBriefDialog();
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;
      await _showMessageDialog('Booking Failed', 'Booking failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ================= UI =================
  OutlineInputBorder _border(Color c, [double w = 1.2]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );

  Widget _field({
    required String label,
    required TextEditingController controller,
    bool readOnly = false,
    bool enabled = true,
    VoidCallback? onTap,
    TextInputType? keyboard,
    String? Function(String?)? validator,
    IconData? icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        readOnly: readOnly || onTap != null,
        onTap: onTap,
        keyboardType: keyboard,
        validator: validator,
        cursorColor: _magenta,
        style: const TextStyle(color: Colors.white, fontSize: 17),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white, fontSize: 17),
          floatingLabelStyle:
              const TextStyle(color: Colors.white70, fontSize: 14),
          suffixIcon: icon != null ? Icon(icon, color: Colors.white54) : null,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          errorStyle: const TextStyle(color: Colors.redAccent),
          border: _border(Colors.white70),
          enabledBorder: _border(Colors.white70),
          disabledBorder: _border(Colors.white24),
          focusedBorder: _border(_magenta, 1.6),
          errorBorder: _border(Colors.redAccent),
          focusedErrorBorder: _border(Colors.redAccent, 1.6),
        ),
      ),
    );
  }

  String? _required(String? v, String name) =>
      (v == null || v.trim().isEmpty) ? '$name is required' : null;

  String? _phoneValidator(String? v) {
    final r = _required(v, 'Phone Number');
    if (r != null) return r;
    if (!RegExp(r'^[0-9+]{9,15}$').hasMatch(v!.trim())) {
      return 'Please enter a valid phone number';
    }
    return null;
  }

  Widget _header() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 30),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Parking Usage Form',
              style: TextStyle(
                color: Colors.white,
                fontSize: 38,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
          ),
        ],
      );

  Widget _errorBox() => Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.redAccent.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.redAccent),
        ),
        child: Text(_blockMessage, style: const TextStyle(color: Colors.white)),
      );

  Widget _submitButton() => Center(
        child: SizedBox(
          width: 340,
          height: 70,
          child: ElevatedButton(
            onPressed: (_loading || _blocked) ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: _magenta,
              disabledBackgroundColor: _magenta.withOpacity(0.4),
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white70,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _loading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : const Text(
                    'Submit Form',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_loadingData) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(child: CircularProgressIndicator(color: _magenta)),
      );
    }
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(),
                    const SizedBox(height: 28),
                    const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Text(
                        'Please fill in your parking details',
                        style: TextStyle(color: Colors.white, fontSize: 17),
                      ),
                    ),
                    const SizedBox(height: 22),
                    if (_blocked) _errorBox(),
                    _field(
                      label: 'Parking Space',
                      controller: _spaceCtrl,
                      readOnly: true,
                    ),
                    _field(
                      label: 'Date',
                      controller: _dateCtrl,
                      readOnly: true,
                    ),
                    _field(
                      label: 'Time In',
                      controller: _timeInCtrl,
                      onTap: _blocked ? null : _pickTimeIn,
                      readOnly: true,
                      icon: Icons.access_time,
                      validator: (v) => _required(v, 'Time In'),
                    ),
                    _field(
                      label: 'Time Out (estimated)',
                      controller: _timeOutCtrl,
                      onTap: _blocked ? null : _pickTimeOut,
                      readOnly: true,
                      icon: Icons.access_time,
                      validator: (v) => _required(v, 'Time Out'),
                    ),
                    _field(
                      label: 'Plate Number',
                      controller: _plateCtrl,
                      enabled: !_blocked,
                      validator: (v) => _required(v, 'Plate Number'),
                    ),
                    _field(
                      label: 'Phone Number',
                      controller: _phoneCtrl,
                      enabled: !_blocked,
                      keyboard: TextInputType.phone,
                      validator: _phoneValidator,
                    ),
                    const SizedBox(height: 26),
                    _submitButton(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}