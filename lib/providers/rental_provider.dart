import 'package:flutter/material.dart';
import '../models/car.dart';
import '../models/client.dart';
import '../models/rental.dart';

class RentalProvider extends ChangeNotifier {
  final List<CarModel> _cars = [
    CarModel(
      id: '1',
      name: 'Tesla Model S Plaid',
      brand: 'Tesla',
      model: 'Model S',
      year: 2024,
      rentRate: 250,
      seats: 5,
      doors: 4,
      transmission: 'Automatic',
      fuelType: 'Electric',
      hasAC: true,
      hasBluetooth: true,
      hasGPS: true,
      availabilityStatus: 'Available',
      penaltyRate: 50,
      dateAdded: DateTime.now(),
      lastUpdated: DateTime.now(),
      vehicleType: 'Sedan',
      maintenanceHistory: [],
    ),
    CarModel(
      id: '2',
      name: 'Toyota Land Cruiser 300',
      brand: 'Toyota',
      model: 'Land Cruiser',
      year: 2023,
      rentRate: 180,
      seats: 7,
      doors: 5,
      transmission: 'Automatic',
      fuelType: 'Diesel',
      hasAC: true,
      hasBluetooth: true,
      hasGPS: true,
      availabilityStatus: 'Rented',
      penaltyRate: 40,
      dateAdded: DateTime.now(),
      lastUpdated: DateTime.now(),
      vehicleType: 'SUV',
      maintenanceHistory: [],
    ),
  ];

  final List<ClientModel> _clients = [
    ClientModel(
      id: '101',
      name: 'John Doe',
      age: 32,
      email: 'john.doe@email.com',
      phone: '09171234567',
      nationality: 'Filipino',
      validID: 'Drivers License',
      address: '123 Quezon St, Manila',
      work: 'Software Engineer',
      driversLicense: 'N01-23-456789',
      appointmentType: 'Face to Face',
      paymentMethod: 'Credit Card',
      emergencyContact: 'Jane Doe (09181234567)',
    ),
  ];

  final List<RentalModel> _rentals = [];

  List<CarModel> get cars => _cars;
  List<ClientModel> get clients => _clients;
  List<RentalModel> get rentals => _rentals;

  double get totalRevenue =>
      _rentals.fold(0, (sum, rental) => sum + rental.totalPrice);

  void addCar(CarModel car) {
    _cars.insert(0, car);
    notifyListeners();
  }

  void updateCar(int index, CarModel car) {
    _cars[index] = car;
    notifyListeners();
  }

  void deleteCar(int index) {
    _cars.removeAt(index);
    notifyListeners();
  }

  void addClient(ClientModel client) {
    _clients.insert(0, client);
    notifyListeners();
  }

  void updateClient(int index, ClientModel client) {
    _clients[index] = client;
    notifyListeners();
  }

  void deleteClient(int index) {
    _clients.removeAt(index);
    notifyListeners();
  }

  void addRental(RentalModel rental) {
    _rentals.insert(0, rental);

    // Update car status locally if it exists in _cars
    final carIndex = _cars.indexWhere((c) => c.id == rental.carId);
    if (carIndex != -1) {
      final oldCar = _cars[carIndex];
      _cars[carIndex] = CarModel(
        id: oldCar.id,
        name: oldCar.name,
        brand: oldCar.brand,
        model: oldCar.model,
        year: oldCar.year,
        vehicleType: oldCar.vehicleType,
        rentRate: oldCar.rentRate,
        seats: oldCar.seats,
        doors: oldCar.doors,
        hasAC: oldCar.hasAC,
        hasBluetooth: oldCar.hasBluetooth,
        hasGPS: oldCar.hasGPS,
        transmission: oldCar.transmission,
        fuelType: oldCar.fuelType,
        availabilityStatus: 'Rented',
        penaltyRate: oldCar.penaltyRate,
        maintenanceHistory: oldCar.maintenanceHistory,
        dateAdded: oldCar.dateAdded,
        lastUpdated: DateTime.now(),
        imageUrl: oldCar.imageUrl,
      );
    }
    notifyListeners();
  }
}
