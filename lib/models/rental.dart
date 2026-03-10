import 'package:cloud_firestore/cloud_firestore.dart';

class RentalModel {
  final String rentalId;
  final String carId;
  final String carName;
  final String clientName;
  final String contactNumber;
  final DateTime startDate;
  final DateTime endDate;
  final int totalDays;
  final double dailyRate;
  final double totalPrice;
  final String paymentMethod;
  final double amountPaid;
  final DateTime createdAt;
  final String status;

  RentalModel({
    required this.rentalId,
    required this.carId,
    required this.carName,
    required this.clientName,
    required this.contactNumber,
    required this.startDate,
    required this.endDate,
    required this.totalDays,
    required this.dailyRate,
    required this.totalPrice,
    required this.paymentMethod,
    required this.amountPaid,
    required this.createdAt,
    this.status = 'active',
  });

  Map<String, dynamic> toMap() {
    return {
      'rental_id': rentalId,
      'car_id': carId,
      'car_name': carName,
      'client_name': clientName,
      'contact_number': contactNumber,
      'start_date': Timestamp.fromDate(startDate),
      'end_date': Timestamp.fromDate(endDate),
      'total_days': totalDays,
      'daily_rate': dailyRate,
      'total_price': totalPrice,
      'payment_method': paymentMethod,
      'amount_paid': amountPaid,
      'created_at': Timestamp.fromDate(createdAt),
      'status': status,
    };
  }

  factory RentalModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return RentalModel(
      rentalId: doc.id,
      carId: data['car_id'] ?? '',
      carName: data['car_name'] ?? '',
      clientName: data['client_name'] ?? '',
      contactNumber: data['contact_number'] ?? '',
      startDate: (data['start_date'] as Timestamp).toDate(),
      endDate: (data['end_date'] as Timestamp).toDate(),
      totalDays: data['total_days'] ?? 0,
      dailyRate: (data['daily_rate'] ?? 0).toDouble(),
      totalPrice: (data['total_price'] ?? 0).toDouble(),
      paymentMethod: data['payment_method'] ?? '',
      amountPaid: (data['amount_paid'] ?? 0).toDouble(),
      createdAt: (data['created_at'] as Timestamp).toDate(),
      status: data['status'] ?? 'active',
    );
  }
}
