class ParkingLocation {
  final String name;
  final String block;
  final int totalSpaces;

  const ParkingLocation({
    required this.name,
    required this.block,
    required this.totalSpaces,
  });

  /// Teks yang tampil di dropdown staff, contoh: "Block A - Zone A, Level 1"
  String get label => '$block - $name';

  /// Key unik untuk Firestore, contoh: "Block_A_Zone_A_Level_1"
  String get key =>
      '${block}_$name'.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
}

const List<ParkingLocation> kParkingLocations = [
  ParkingLocation(name: 'Zone A, Level 1', block: 'Block A', totalSpaces: 20),
  ParkingLocation(name: 'Zone B, Level 1', block: 'Block A', totalSpaces: 20),
  ParkingLocation(name: 'Zone A, Level 2', block: 'Block A', totalSpaces: 20),
  ParkingLocation(name: 'Zone B, Level 2', block: 'Block A', totalSpaces: 20),
  ParkingLocation(name: 'Zone A, Level 3', block: 'Block A', totalSpaces: 15),
  ParkingLocation(name: 'Zone B, Level 3', block: 'Block A', totalSpaces: 15),
  ParkingLocation(name: 'Zone A, Level 1', block: 'Block B', totalSpaces: 20),
  ParkingLocation(name: 'Zone B, Level 1', block: 'Block B', totalSpaces: 20),
  ParkingLocation(name: 'Zone A, Level 2', block: 'Block B', totalSpaces: 20),
  ParkingLocation(name: 'Zone B, Level 2', block: 'Block B', totalSpaces: 20),
  ParkingLocation(name: 'Zone A, Level 3', block: 'Block B', totalSpaces: 15),
  ParkingLocation(name: 'Zone B, Level 3', block: 'Block B', totalSpaces: 15),
];
