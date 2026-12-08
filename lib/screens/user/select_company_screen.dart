import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'user_main_screen.dart';

class SelectCompanyScreen extends StatefulWidget {
  final String userName;

  const SelectCompanyScreen({super.key, required this.userName});

  @override
  State<SelectCompanyScreen> createState() => _SelectCompanyScreenState();
}

class _SelectCompanyScreenState extends State<SelectCompanyScreen> {
  Position? _userPosition;
  bool _isLoadingLocation = true;

  @override
  void initState() {
    super.initState();
    _fetchUserLocation();
  }

  Future<void> _fetchUserLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) setState(() => _isLoadingLocation = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) setState(() => _isLoadingLocation = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => _isLoadingLocation = false);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (mounted) {
        setState(() {
          _userPosition = position;
          _isLoadingLocation = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  double? _calculateDistanceKm(double companyLat, double companyLng) {
    if (_userPosition == null) return null;
    final meters = Geolocator.distanceBetween(
      _userPosition!.latitude,
      _userPosition!.longitude,
      companyLat,
      companyLng,
    );
    return meters / 1000;
  }

  void _navigateToMain(BuildContext context, String companyName) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => UserMainScreen(
          userName: widget.userName,
          selectedCompany: companyName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFF0F1423);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            children: [
              const SizedBox(height: 28),
              const Text(
                'Select Company',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose the building you are visiting to\nfind available parking spaces.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 32),
              _buildCompanyCard(
                context,
                companyName: 'Kulliyah of ICT',
                address:
                    'Kulliyah of Information &\nCommunication Technology, IIUM',
                imagePath: 'assets/images/kict.jpeg',
                latitude: 3.2535,
                longitude: 101.7346,
              ),
              _buildCompanyCard(
                context,
                companyName: 'Carsome',
                address:
                    'KYM Tower, Mutiara Damansara,\nPetaling Jaya, Selangor',
                imagePath: 'assets/images/carsome.jpeg',
                latitude: 3.1578,
                longitude: 101.6114,
              ),
              _buildCompanyCard(
                context,
                companyName: 'AIA berhad',
                address: 'Wisma AIA, Jalan Ampang,\nKuala Lumpur',
                imagePath: 'assets/images/AIA.jpeg',
                latitude: 3.1516,
                longitude: 101.7037,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompanyCard(
    BuildContext context, {
    required String companyName,
    required String address,
    required String imagePath,
    required double latitude,
    required double longitude,
  }) {
    const accentColor = Color(0xFFFF00D4);
    final double? distanceKm = _calculateDistanceKm(latitude, longitude);
    final bool isNear = distanceKm != null && distanceKm < 3.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    imagePath,
                    width: 80,
                    height: 100,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 80,
                        height: 100,
                        color: Colors.white.withOpacity(0.1),
                        child: const Icon(
                          Icons.apartment,
                          size: 50,
                          color: Colors.white54,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        companyName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: Colors.white54,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              address,
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 13,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_isLoadingLocation)
                        const Text(
                          'Calculating distance...',
                          style: TextStyle(
                            color: Colors.white38,
                            fontSize: 12,
                          ),
                        )
                      else if (distanceKm != null)
                        Row(
                          children: [
                            const Icon(
                              Icons.near_me_outlined,
                              color: Colors.white70,
                              size: 15,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${distanceKm.toStringAsFixed(1)} km',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: (isNear
                                        ? Colors.greenAccent
                                        : Colors.redAccent)
                                    .withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isNear
                                      ? Colors.greenAccent
                                      : Colors.redAccent,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                isNear ? 'Nearby' : 'Far',
                                style: TextStyle(
                                  color: isNear
                                      ? Colors.greenAccent
                                      : Colors.redAccent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () => _navigateToMain(context, companyName),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accentColor, width: 1.5),
                  color: Colors.transparent,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Select Company',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.white,
                      size: 14,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}