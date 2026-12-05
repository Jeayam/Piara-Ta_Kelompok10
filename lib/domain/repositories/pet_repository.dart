import 'package:flutter/foundation.dart';

import '../models/pet.dart';

abstract class PetRepository implements Listenable {
  /// Daftar seluruh pet yang dimiliki saat ini (0..3).
  List<Pet> get pets;

  /// ID pet yang sedang aktif dipilih di layar Pets (FR-PET-01).
  String? get selectedPetId;

  /// Objek pet yang sedang aktif dipilih, atau null jika belum/tidak ada pet.
  Pet? get selectedPet;

  /// Mengambil pet berdasarkan [id], atau null jika tidak ditemukan.
  Pet? getById(String id);

  /// Mengecek apakah [name] sudah dipakai pet lain (case-insensitive, FR-PET-01).
  bool isNameTaken(String name);

  /// Memilih pet aktif berdasarkan [petId] (FR-PET-01).
  Future<void> selectPet(String petId);

  /// Menambahkan pet baru (saat mulai game UI-01 atau adopsi FR-PET-07/08) dan menyimpan ke storage.
  Future<void> addPet(Pet pet);

  /// Memperbarui satu pet (Feed, Play, Sleep, StartExpedition) dan menyimpan ke storage.
  Future<void> updatePet(Pet updatedPet);

  /// Memperbarui seluruh daftar pet sekaligus saat pergantian jam (FR-WKT-02/03).
  Future<void> updateAllPets(List<Pet> updatedPets);

  /// Menghapus pet yang kabur karena sakit 24 jam berturut-turut (FR-PET-09).
  Future<void> removePet(String petId);

  /// Memuat state pet dari StorageService saat aplikasi dibuka (NFR-DAT-01).
  Future<void> load();
}
