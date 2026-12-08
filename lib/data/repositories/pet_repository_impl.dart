import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../domain/models/pet.dart';
import '../../domain/repositories/pet_repository.dart';
import '../services/storage_service.dart';

class PetRepositoryImpl extends ChangeNotifier implements PetRepository {
  final StorageService _storage;

  List<Pet> _pets = const [];
  String? _selectedPetId;

  PetRepositoryImpl(this._storage);

  @override
  List<Pet> get pets => List.unmodifiable(_pets);

  @override
  String? get selectedPetId => _selectedPetId;

  @override
  Pet? get selectedPet {
    final id = _selectedPetId;
    if (id == null) return null;
    return getById(id);
  }

  @override
  Pet? getById(String id) {
    for (final pet in _pets) {
      if (pet.id == id) return pet;
    }
    return null;
  }

  @override
  bool isNameTaken(String name) {
    final normalized = name.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return _pets.any((pet) => pet.name.trim().toLowerCase() == normalized);
  }

  @override
  Future<void> selectPet(String petId) async {
    if (getById(petId) == null) {
      throw ArgumentError.value(
        petId,
        'petId',
        'Peliharaan dengan id "$petId" tidak ditemukan.',
      );
    }

    final saved = await _storage.setString(
      StorageService.keySelectedPetId,
      petId,
    );
    if (!saved) {
      throw StateError(
        'Gagal menyimpan peliharaan terpilih ke penyimpanan lokal.',
      );
    }

    _selectedPetId = petId;
    notifyListeners();
  }

  @override
  Future<void> addPet(Pet pet) async {
    if (getById(pet.id) != null) {
      throw ArgumentError.value(
        pet.id,
        'pet.id',
        'Peliharaan dengan id "${pet.id}" sudah ada.',
      );
    }

    final nextPets = [..._pets, pet];
    final nextSelectedId = _selectedPetId ?? pet.id;
    await _persistAndCommit(nextPets, nextSelectedId);
  }

  @override
  Future<void> updatePet(Pet updatedPet) async {
    final index = _pets.indexWhere((pet) => pet.id == updatedPet.id);
    if (index == -1) {
      throw StateError(
        'Peliharaan dengan id "${updatedPet.id}" tidak ditemukan.',
      );
    }

    final nextPets = List<Pet>.from(_pets);
    nextPets[index] = updatedPet;
    await _persistAndCommit(nextPets, _selectedPetId);
  }

  @override
  Future<void> updateAllPets(List<Pet> updatedPets) async {
    final nextPets = List<Pet>.from(updatedPets);
    final selectedStillExists =
        _selectedPetId != null &&
        nextPets.any((pet) => pet.id == _selectedPetId);
    final nextSelectedId = selectedStillExists
        ? _selectedPetId
        : (nextPets.isNotEmpty ? nextPets.first.id : null);

    await _persistAndCommit(nextPets, nextSelectedId);
  }

  @override
  Future<void> removePet(String petId) async {
    final nextPets = _pets.where((pet) => pet.id != petId).toList();
    if (nextPets.length == _pets.length) return;

    final nextSelectedId = _selectedPetId == petId
        ? (nextPets.isNotEmpty ? nextPets.first.id : null)
        : _selectedPetId;

    await _persistAndCommit(nextPets, nextSelectedId);
  }

  @override
  Future<void> load() async {
    final loadedPets = <Pet>[];
    final rawPets = _storage.getString(StorageService.keyPets);

    if (rawPets != null && rawPets.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawPets);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              try {
                loadedPets.add(Pet.fromJson(Map<String, dynamic>.from(item)));
              } catch (e) {
                // ADR-4: Lewati entri pet yang korup agar aplikasi tetap aman dibuka.
                debugPrint('Gagal memuat salah satu data pet: $e');
              }
            }
          }
        }
      } catch (e) {
        // ADR-4: Tangani string JSON korup dengan fallback daftar kosong.
        debugPrint('Gagal mendekode data pet dari storage: $e');
      }
    }

    final savedSelectedId = _storage.getString(StorageService.keySelectedPetId);
    final hasSavedSelection =
        savedSelectedId != null &&
        loadedPets.any((pet) => pet.id == savedSelectedId);

    _pets = loadedPets;
    _selectedPetId = hasSavedSelection
        ? savedSelectedId
        : (loadedPets.isNotEmpty ? loadedPets.first.id : null);

    notifyListeners();
  }

  Future<void> _persistAndCommit(
    List<Pet> nextPets,
    String? nextSelectedId,
  ) async {
    final encodedNextPets = jsonEncode(
      nextPets.map((pet) => pet.toJson()).toList(),
    );
    final petsSaved = await _storage.setString(
      StorageService.keyPets,
      encodedNextPets,
    );
    if (!petsSaved) {
      throw StateError('Gagal menyimpan data peliharaan ke penyimpanan lokal.');
    }

    if (nextSelectedId != _selectedPetId) {
      final selectedSaved = nextSelectedId == null
          ? await _storage.remove(StorageService.keySelectedPetId)
          : await _storage.setString(
              StorageService.keySelectedPetId,
              nextSelectedId,
            );
      if (!selectedSaved) {
        // Rollback keyPets agar storage tetap konsisten dengan state memori.
        final encodedPrevPets = jsonEncode(
          _pets.map((pet) => pet.toJson()).toList(),
        );
        var rollbackSaved = false;
        try {
          rollbackSaved = await _storage.setString(
            StorageService.keyPets,
            encodedPrevPets,
          );
        } catch (_) {
          rollbackSaved = false;
        }

        if (!rollbackSaved) {
          // Storage masih menyimpan nextPets; sinkronkan memori agar konsisten
          // dengan perilaku load() saat aplikasi dibuka ulang.
          final prevStillExists =
              _selectedPetId != null &&
              nextPets.any((pet) => pet.id == _selectedPetId);
          _pets = nextPets;
          _selectedPetId = prevStillExists
              ? _selectedPetId
              : (nextPets.isNotEmpty ? nextPets.first.id : null);
          notifyListeners();
          throw StateError(
            'Gagal menyimpan peliharaan terpilih dan gagal memulihkan data peliharaan sebelumnya.',
          );
        }

        throw StateError(
          'Gagal menyimpan peliharaan terpilih ke penyimpanan lokal.',
        );
      }
    }

    _pets = nextPets;
    _selectedPetId = nextSelectedId;
    notifyListeners();
  }
}