import 'dart:convert';
import 'dart:typed_data';

class UserModel {
  final String gender;
  final String address;
  final String bio;
  final DateTime dateOfBirth;

  UserModel({
    required this.gender,
    required this.address,
    required this.bio,
    required this.dateOfBirth,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      gender: (json['genderDTO'] ?? '').isNotEmpty
          ? json['genderDTO']
          : 'Not provided',
      address: (json['addressDTO'] ?? '').isNotEmpty
          ? json['addressDTO']
          : 'Not provided',
      bio: (json['bioDTO'] ?? '').isNotEmpty ? json['bioDTO'] : '',
      dateOfBirth:
          DateTime.tryParse(json['dateOfBirthDTO'] ?? '') ??
          DateTime(2000, 1, 1),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'genderDTO': gender,
      'addressDTO': address,
      'bioDTO': bio,
      'dateOfBirthDTO': dateOfBirth.toIso8601String(),
    };
  }
}
