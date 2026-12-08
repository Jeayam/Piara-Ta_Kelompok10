import 'package:flutter/foundation.dart';

import '../../domain/models/pet.dart';
import '../../domain/repositories/game_clock_repository.dart';
import '../../domain/repositories/pet_repository.dart';
import '../../domain/use_cases/adopt_pet_use_case.dart';

class OnboardingViewModel extends ChangeNotifier {
  final AdoptPetUseCase _adoptPetUseCase;
  final PetRepository _petRepo;
  final GameClockRepository _clockRepo;

  PetSpecies _selectedSpecies = PetSpecies.cat;
  int _nameLength = 0;
  bool _showNameError = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  OnboardingViewModel({
    required this._adoptPetUseCase,
    required this._petRepo,
    required this._clockRepo,
  });

  PetSpecies get selectedSpecies => _selectedSpecies;
  int get nameLength => _nameLength;
  bool get showNameError => _showNameError;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  void selectSpecies(PetSpecies species) {
    if (_selectedSpecies == species) return;
    _selectedSpecies = species;
    notifyListeners();
  }

  void onNameChanged(String value) {
    _nameLength = value.length;
    if (value.trim().isNotEmpty && _showNameError) {
      _showNameError = false;
    }
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
  }

  Future<bool> submitAdoption(String rawName) async {
    if (_isSubmitting) return false;

    final trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      _showNameError = true;
      notifyListeners();
      return false;
    }

    _showNameError = false;
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    Pet? adoptedPet;
    try {
      final result = await _adoptPetUseCase.execute(
        name: trimmed,
        species: _selectedSpecies,
      );
      if (!result.isSuccess) {
        _errorMessage = result.errorMessage ?? 'Gagal mengadopsi peliharaan.';
        return false;
      }

      adoptedPet = result.pet;
      if (adoptedPet != null && _petRepo.selectedPetId != adoptedPet.id) {
        await _petRepo.selectPet(adoptedPet.id);
      }
      if (!_clockRepo.isGameStarted) {
        await _clockRepo.startGame();
      }
      return true;
    } catch (_) {
      if (adoptedPet != null) {
        try {
          await _petRepo.removePet(adoptedPet.id);
        } catch (_) {
          // Abaikan kegagalan kompensasi agar pesan error utama tetap tampil.
        }
      }
      _errorMessage = 'Terjadi kesalahan saat menyimpan data.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}