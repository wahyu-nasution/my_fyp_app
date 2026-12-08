import 'package:flutter/foundation.dart';

class Booking {
  final String id;
  final String location;
  final String date;
  final String time;
  final String plateNumber;
  final String phoneNumber;
  final bool isUpcoming;

  Booking({
    required this.id,
    required this.location,
    required this.date,
    required this.time,
    required this.plateNumber,
    required this.phoneNumber,
    this.isUpcoming = true,
  });
}

class BookingStore {
  static final ValueNotifier<List<Booking>> bookings =
      ValueNotifier<List<Booking>>([
    Booking(
      id: 'dummy1',
      location: 'Block A - Zone 1',
      date: '01/10/2026',
      time: '08:00 - 12:00',
      plateNumber: 'B 1234 XYZ',
      phoneNumber: '081234567890',
      isUpcoming: false,
    ),
  ]);

  static void add(Booking b) {
    bookings.value = [b, ...bookings.value];
  }

  static void remove(String id) {
    bookings.value = bookings.value.where((b) => b.id != id).toList();
  }
}
