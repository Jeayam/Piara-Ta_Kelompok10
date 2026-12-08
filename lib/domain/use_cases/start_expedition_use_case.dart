
import '../models/running_expedition.dart';
import '../repositories/expedition_repository.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/pet_repository.dart';

class StartExpeditionUseCase {
  StartExpeditionUseCase({
    required this._petRepository,
    required this._gameClockRepository,
    required this._expeditionRepository,
  });

  final PetRepository _petRepository;
  final GameClockRepository _gameClockRepository;
  final ExpeditionRepository _expeditionRepository;

  Future<RunningExpedition> call({
    required String petId,
    required String destinationId,
  }) async {
    // 1. Pastikan game sudah dimulai.
    if (!_gameClockRepository.isGameStarted) {
      throw StateError('Game belum dimulai.');
    }

    // 2. Ambil data pet.
    final pet = _petRepository.getById(petId);

    if (pet == null) {
      throw StateError('Pet tidak ditemukan.');
    }

    // 3. Pastikan pet tidak sedang ekspedisi.
    if (_expeditionRepository.isPetOnExpedition(petId)) {
      throw StateError('Pet sedang menjalani ekspedisi.');
    }

    // 4. Cari destinasi.
    final destination = _expeditionRepository.destinations
        .where((item) => item.id == destinationId)
        .firstOrNull;

    if (destination == null) {
      throw StateError('Destinasi ekspedisi tidak ditemukan.');
    }

    // 5. Validasi energi.
    if (pet.energy < destination.minEnergy) {
      throw StateError('Energi pet tidak mencukupi.');
    }

    if (pet.energy < destination.energyCost) {
      throw StateError('Energi pet tidak cukup untuk ekspedisi.');
    }

    // 6. Validasi stage.
    if (pet.stage.index < destination.minStage.index) {
      throw StateError('Stage pet belum memenuhi persyaratan.');
    }

    final currentHour = _gameClockRepository.currentHour;

    final expedition = RunningExpedition(
      id: 'expedition_${pet.id}_$currentHour',
      petId: pet.id,
      petName: pet.name,
      destinationId: destination.id,
      destinationName: destination.name,
      startHour: currentHour,
      endHour: currentHour + destination.durationHours,
    );

    // 7. Kurangi energi pet.
    final updatedPet = pet.copyWith(
      energy: pet.energy - destination.energyCost,
    );

    await _petRepository.updatePet(updatedPet);

    try {
      // 8. Simpan ekspedisi.
      await _expeditionRepository.startExpedition(expedition);

      return expedition;
    } catch (error) {
      // Pulihkan energi jika penyimpanan ekspedisi gagal.
      await _petRepository.updatePet(pet);
      rethrow;
    }
  }
}
