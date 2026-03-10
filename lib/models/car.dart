import 'package:cloud_firestore/cloud_firestore.dart';

class CarModel {
  final String id;
  final String name;
  final String brand;
  final String model;
  final int year;
  final String vehicleType;
  final double rentRate;
  final int seats;
  final int doors;
  final bool hasAC;
  final bool hasBluetooth;
  final bool hasGPS;
  final String transmission; // Automatic / Manual
  final String fuelType; // Electric / Gas
  final String availabilityStatus; // Available, Rented, Maintenance
  final double penaltyRate;
  final List<String> maintenanceHistory;
  final DateTime dateAdded;
  final DateTime lastUpdated;
  final String? imageUrl;

  CarModel({
    required this.id,
    required this.name,
    required this.brand,
    required this.model,
    required this.year,
    required this.vehicleType,
    required this.rentRate,
    required this.seats,
    required this.doors,
    required this.hasAC,
    required this.hasBluetooth,
    required this.hasGPS,
    required this.transmission,
    required this.fuelType,
    required this.availabilityStatus,
    required this.penaltyRate,
    required this.maintenanceHistory,
    required this.dateAdded,
    required this.lastUpdated,
    this.imageUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'brand': brand,
      'model': model,
      'year': year,
      'vehicleType': vehicleType,
      'rentRate': rentRate,
      'seats': seats,
      'doors': doors,
      'hasAC': hasAC,
      'hasBluetooth': hasBluetooth,
      'hasGPS': hasGPS,
      'transmission': transmission,
      'fuelType': fuelType,
      'availabilityStatus': availabilityStatus,
      'penaltyRate': penaltyRate,
      'maintenanceHistory': maintenanceHistory,
      'dateAdded': Timestamp.fromDate(dateAdded),
      'lastUpdated': Timestamp.fromDate(lastUpdated),
      'imageUrl': imageUrl,
    };
  }

  factory CarModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return CarModel(
      id: doc.id,
      name: data['name'] ?? '',
      brand: data['brand'] ?? '',
      model: data['model'] ?? '',
      year: data['year'] ?? 0,
      vehicleType: data['vehicleType'] ?? '',
      rentRate: (data['rentRate'] ?? 0).toDouble(),
      seats: data['seats'] ?? 0,
      doors: data['doors'] ?? 0,
      hasAC: data['hasAC'] ?? false,
      hasBluetooth: data['hasBluetooth'] ?? false,
      hasGPS: data['hasGPS'] ?? false,
      transmission: data['transmission'] ?? '',
      fuelType: data['fuelType'] ?? '',
      availabilityStatus: data['availabilityStatus'] ?? '',
      penaltyRate: (data['penaltyRate'] ?? 0).toDouble(),
      maintenanceHistory: List<String>.from(data['maintenanceHistory'] ?? []),
      dateAdded: (data['dateAdded'] as Timestamp).toDate(),
      lastUpdated: (data['lastUpdated'] as Timestamp).toDate(),
      imageUrl: data['imageUrl'],
    );
  }
}
