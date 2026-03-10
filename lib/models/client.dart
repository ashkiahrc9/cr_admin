import 'package:cloud_firestore/cloud_firestore.dart';

class ClientModel {
  final String id;
  final String name;
  final int age;
  final String email;
  final String phone;
  final String nationality;
  final String validID; // Or path/link to ID
  final String address;
  final String work;
  final String driversLicense;
  final String appointmentType; // Face to Face / Online
  final String paymentMethod;
  final String emergencyContact;
  final String? licensePhotoUrl;

  ClientModel({
    required this.id,
    required this.name,
    required this.age,
    required this.email,
    required this.phone,
    required this.nationality,
    required this.validID,
    required this.address,
    required this.work,
    required this.driversLicense,
    required this.appointmentType,
    required this.paymentMethod,
    required this.emergencyContact,
    this.licensePhotoUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'age': age,
      'email': email,
      'phone': phone,
      'nationality': nationality,
      'validID': validID,
      'address': address,
      'work': work,
      'driversLicense': driversLicense,
      'appointmentType': appointmentType,
      'paymentMethod': paymentMethod,
      'emergencyContact': emergencyContact,
      'licensePhotoUrl': licensePhotoUrl,
    };
  }

  factory ClientModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return ClientModel(
      id: doc.id,
      name: data['name'] ?? '',
      age: data['age'] ?? 0,
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      nationality: data['nationality'] ?? '',
      validID: data['validID'] ?? '',
      address: data['address'] ?? '',
      work: data['work'] ?? '',
      driversLicense: data['driversLicense'] ?? '',
      appointmentType: data['appointmentType'] ?? '',
      paymentMethod: data['paymentMethod'] ?? '',
      emergencyContact: data['emergencyContact'] ?? '',
      licensePhotoUrl: data['licensePhotoUrl'],
    );
  }
}
