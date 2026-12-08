import '../../../domain/models/pet.dart';

class PetAssets {
  PetAssets._();

  static const String dashboardHero = 'assets/images/gambarAwal.jpg';

  static String profileImage(PetSpecies species) {
    switch (species) {
      case PetSpecies.cat:
        return 'assets/images/Profile_Kucing.jpg';
      case PetSpecies.dog:
        return 'assets/images/Profile_Anjing.jpg';
      case PetSpecies.rabbit:
        return 'assets/images/Profile_Kelinci.jpg';
    }
  }

  static String homeImage(PetSpecies species, PetStage stage) {
    final speciesKey = _speciesFileKey(species);
    final stageKey = _stageFileKey(stage);
    return 'assets/images/${speciesKey}_$stageKey.jpeg';
  }

  static String fallbackHomeImage(PetSpecies species) {
    return 'assets/images/${_speciesFileKey(species)}_bayi.jpeg';
  }

  static String _speciesFileKey(PetSpecies species) {
    switch (species) {
      case PetSpecies.cat:
        return 'kucing';
      case PetSpecies.dog:
        return 'anjing';
      case PetSpecies.rabbit:
        return 'kelinci';
    }
  }

  static String _stageFileKey(PetStage stage) {
    switch (stage) {
      case PetStage.bayi:
        return 'bayi';
      case PetStage.remaja:
        return 'remaja';
      case PetStage.dewasa:
        return 'dewasa';
    }
  }

  static String speciesLabel(PetSpecies species) {
    switch (species) {
      case PetSpecies.cat:
        return 'Kucing';
      case PetSpecies.dog:
        return 'Anjing';
      case PetSpecies.rabbit:
        return 'Kelinci';
    }
  }

  static String statusLabel(PetStatus status) {
    switch (status) {
      case PetStatus.sehat:
        return 'Sehat';
      case PetStatus.lapar:
        return 'Lapar';
      case PetStatus.lelah:
        return 'Lelah';
      case PetStatus.sakit:
        return 'Sakit';
    }
  }

  static String stageLabel(PetStage stage) {
    switch (stage) {
      case PetStage.bayi:
        return 'Bayi';
      case PetStage.remaja:
        return 'Remaja';
      case PetStage.dewasa:
        return 'Dewasa';
    }
  }
}