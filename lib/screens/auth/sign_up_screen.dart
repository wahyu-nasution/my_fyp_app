import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'role_selection_screen.dart'; // Sesuaikan path jika berbeda

/// Exception khusus jika slot parkir sudah dimiliki staff lain di company yang sama
class SlotTakenException implements Exception {
  final String message;
  SlotTakenException(this.message);
  @override
  String toString() => message;
}

class SignUpScreen extends StatefulWidget {
  final UserRole role;

  const SignUpScreen({super.key, required this.role});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  // Controller khusus Staff
  final _staffRegCodeCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _slotNumberCtrl = TextEditingController();

  bool _loading = false;

  // Daftar Company khusus Staff
  static const List<String> _companies = [
    'Kulliyah of ICT',
    'Carsome',
    'AIA berhad'
  ];
  String? _selectedCompany;

  // Pilihan slot parkir
  static const List<String> _blocks = ['A', 'B', 'C', 'D'];
  static const List<int> _levels = [1, 2, 3];
  String? _selectedBlock;
  int? _selectedLevel;

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  bool get _isStaff => widget.role == UserRole.staff;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _staffRegCodeCtrl.dispose();
    _phoneCtrl.dispose();
    _slotNumberCtrl.dispose();
    super.dispose();
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  String _authErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Email sudah terdaftar, silakan Sign In';
      case 'invalid-email':
        return 'Format email tidak valid';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 6 karakter)';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet';
      default:
        return 'Pendaftaran gagal: ${e.message}';
    }
  }

  String _companySlug(String company) =>
      company.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]+'), '_');

  String _buildSpaceId(String company, String block, int level, int number) =>
      '${_companySlug(company)}_${block.toUpperCase()}_L${level}_$number';

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final staffRegCode = _staffRegCodeCtrl.text.trim();

    // ==========================================
    // VALIDASI KHUSUS STAFF REGISTRATION CODE
    // ==========================================
    if (_isStaff) {
      bool isCodeValid = false;

      if (_selectedCompany == 'Kulliyah of ICT' && staffRegCode == '001') {
        isCodeValid = true;
      } else if (_selectedCompany == 'Carsome' && staffRegCode == '002') {
        isCodeValid = true;
      } else if (_selectedCompany == 'AIA berhad' && staffRegCode == '003') {
        isCodeValid = true;
      }

      if (!isCodeValid) {
        _showMessage(
            'Sign up failed: Invalid Staff Registration Code for the selected company.');
        return;
      }
    }

    setState(() => _loading = true);

    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final phone = _phoneCtrl.text.trim();

    User? createdUser;

    try {
      // 1. Buat akun di Firebase Auth
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      createdUser = cred.user!;
      await createdUser.updateDisplayName(name);
      final uid = createdUser.uid;

      // 2. Siapkan data dasar untuk disimpan ke Firestore
      final data = <String, dynamic>{
        'uid': uid,
        'name': name,
        'email': email,
        'role': _isStaff ? 'staff' : 'user',
        'createdAt': FieldValue.serverTimestamp(),
      };

      if (_isStaff) {
        // 3a. Proses khusus STAFF dengan Transaction
        final company = _selectedCompany!;
        final block = _selectedBlock!;
        final level = _selectedLevel!;
        final number = int.parse(_slotNumberCtrl.text.trim());
        final spaceId = _buildSpaceId(company, block, level, number);

        data['company'] = company;
        data['staffRegistrationCode'] = staffRegCode;
        data['phone'] = phone;
        data['points'] = 0;
        data['spaceId'] = spaceId;

        final spaceRef = _db.collection('parking_spaces').doc(spaceId);
        final userRef = _db.collection('users').doc(uid);

        await _db.runTransaction((tx) async {
          final snap = await tx.get(spaceRef);
          // Cek apakah slot di company tersebut sudah ada yang punya
          if (snap.exists && snap.data()?['ownerUid'] != null) {
            throw SlotTakenException(
              'Slot Block $block Level $level No. $number at $company is already taken by another staff',
            );
          }

          // Simpan data slot parkir
          tx.set(spaceRef, {
            'spaceId': spaceId,
            'block': block,
            'level': level,
            'number': number,
            'ownerUid': uid,
            'ownerName': name,
            'company': company, // WAJIB untuk multi-company rules
            'createdAt': FieldValue.serverTimestamp(),
          });

          // Simpan data user
          tx.set(userRef, data);
        });
      } else {
        // 3b. Proses khusus USER biasa
        data['phone'] = '';
        await _db.collection('users').doc(uid).set(data);
      }

      // 4. Logout otomatis agar user login manual setelah daftar
      await _auth.signOut();

      if (!mounted) return;
      _showMessage(
        'Akun ${_isStaff ? "Staff" : "User"} berhasil dibuat, silakan Sign In',
      );
      Navigator.popUntil(context, (route) => route.isFirst);
    } on SlotTakenException catch (e) {
      await createdUser?.delete(); // Batalkan Auth jika slot penuh
      if (mounted) _showMessage('$e. Please select a different slot.');
    } on FirebaseAuthException catch (e) {
      if (mounted) _showMessage(_authErrorMessage(e));
    } on FirebaseException catch (e) {
      await createdUser?.delete();
      if (mounted) _showMessage('Gagal menyimpan data: ${e.message}');
    } catch (e) {
      await createdUser?.delete();
      if (mounted) _showMessage('Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Desain Input Decoration
  InputDecoration _inputDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white70, fontSize: 14),
      filled: true,
      fillColor: Colors.transparent,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.white38, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.white, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFF0F1423);
    const accentColor = Color(0xFFFF00D4);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                const Center(
                  child: Text(
                    'Sign Up',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    _isStaff
                        ? 'Create your staff account'
                        : 'Create your user account',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // 1. Full Name
                TextFormField(
                  controller: _nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDeco('Full Name'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                ),
                const SizedBox(height: 16),

                // ==========================================
                // FIELD KHUSUS STAFF
                // ==========================================
                if (_isStaff) ...[
                  // Company Dropdown
                  DropdownButtonFormField<String>(
                    value: _selectedCompany,
                    dropdownColor: bgColor,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDeco('Company'),
                    icon: const Icon(Icons.keyboard_arrow_down,
                        color: Colors.white70),
                    items: _companies.map((c) {
                      return DropdownMenuItem(value: c, child: Text(c));
                    }).toList(),
                    onChanged: (v) => setState(() => _selectedCompany = v),
                    validator: (v) =>
                        v == null ? 'Please select a company' : null,
                  ),
                  const SizedBox(height: 16),

                  // Staff Registration Code
                  TextFormField(
                    controller: _staffRegCodeCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDeco('Staff Registration Code'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Code is required'
                        : null,
                  ),
                  const SizedBox(height: 16),
                ],

                // 2. Email
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDeco('Email'),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Email is required';
                    }
                    if (!v.contains('@')) return 'Invalid email format';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // 3. Phone Number (KHUSUS STAFF)
                if (_isStaff) ...[
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDeco('Phone Number'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Phone number is required'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  // 4. Parking Space Selection (KHUSUS STAFF)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8.0),
                    child: Text(
                      'Your Parking Slot',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedBlock,
                          dropdownColor: bgColor,
                          style: const TextStyle(color: Colors.white),
                          decoration: _inputDeco('Block'),
                          items: _blocks
                              .map((b) => DropdownMenuItem(
                                  value: b, child: Text('Block $b')))
                              .toList(),
                          onChanged: (v) => setState(() => _selectedBlock = v),
                          validator: (v) => v == null ? 'Required' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: _selectedLevel,
                          dropdownColor: bgColor,
                          style: const TextStyle(color: Colors.white),
                          decoration: _inputDeco('Level'),
                          items: _levels
                              .map((l) => DropdownMenuItem(
                                  value: l, child: Text('Level $l')))
                              .toList(),
                          onChanged: (v) => setState(() => _selectedLevel = v),
                          validator: (v) => v == null ? 'Required' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _slotNumberCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _inputDeco('Slot Number (e.g. 100)'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Slot number is required';
                      }
                      final n = int.tryParse(v.trim());
                      if (n == null || n <= 0) return 'Invalid number';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                // ==========================================

                // 5. Password
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDeco('Password'),
                  validator: (v) => (v == null || v.length < 6)
                      ? 'Password must be at least 6 characters'
                      : null,
                ),
                const SizedBox(height: 16),

                // 6. Confirm Password
                TextFormField(
                  controller: _confirmCtrl,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDeco('Confirm Password'),
                  validator: (v) =>
                      v != _passwordCtrl.text ? 'Passwords do not match' : null,
                ),
                const SizedBox(height: 32),

                // Terms & Conditions
                RichText(
                  textAlign: TextAlign.center,
                  text: const TextSpan(
                    style: TextStyle(
                        color: Colors.white70, fontSize: 12, height: 1.5),
                    children: [
                      TextSpan(text: 'By signing up, you agree to our\n'),
                      TextSpan(
                        text: 'Terms & Conditions',
                        style: TextStyle(
                            color: accentColor, fontWeight: FontWeight.bold),
                      ),
                      TextSpan(text: ' and '),
                      TextSpan(
                        text: 'Privacy Policy.',
                        style: TextStyle(
                            color: accentColor, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Sign Up Button
                SizedBox(
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _signUp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Text(
                            'Sign Up',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}