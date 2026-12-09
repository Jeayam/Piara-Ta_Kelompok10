import 'package:flutter/material.dart';

import '../../domain/models/pet.dart';
import 'expedition_view_model.dart';

class ExpeditionScreen extends StatefulWidget {
  final ExpeditionViewModel viewModel;

  const ExpeditionScreen({
    super.key,
    required this.viewModel,
  });

  @override
  State<ExpeditionScreen> createState() => _ExpeditionScreenState();
}

class _ExpeditionScreenState extends State<ExpeditionScreen> {
  String? selectedPetId;

  String getStageLabel(PetStage stage) {
    switch (stage) {
      case PetStage.bayi:
        return 'Bayi';
      case PetStage.remaja:
        return 'Remaja';
      case PetStage.dewasa:
        return 'Dewasa';
    }
  }

  @override
  void initState() {
    super.initState();
    widget.viewModel.loadDestinations();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, child) {
        final pets = vm.pets;
        final selectedPet = pets.where((pet) => pet.id == selectedPetId).isEmpty
            ? null
            : pets.firstWhere((pet) => pet.id == selectedPetId);

        return Scaffold(
          body: RefreshIndicator(
            onRefresh: vm.loadDestinations,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Jelajahi Dunia!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kirim peliharaanmu berpetualang dan dapatkan hadiah.',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 20),

                _sectionTitle('Pilih Peliharaan'),
                const SizedBox(height: 10),

                if (pets.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Kamu belum memiliki peliharaan.'),
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    value: selectedPetId,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Peliharaan',
                      prefixIcon: Icon(Icons.pets),
                    ),
                    items: pets.map((pet) {
                      return DropdownMenuItem<String>(
                        value: pet.id,
                        child: Text(
                          '${pet.name} (${pet.stageLabel})',
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => selectedPetId = value);
                    },
                  ),

                if (selectedPet != null) ...[
                  const SizedBox(height: 12),
                  _petInfo(selectedPet),
                ],

                const SizedBox(height: 24),
                _sectionTitle('Destinasi Ekspedisi'),
                const SizedBox(height: 10),

                if (vm.destinations.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Belum ada destinasi tersedia.'),
                    ),
                  )
                else
                  ...vm.destinations.map((destination) {
                    final eligible = selectedPet != null &&
                        selectedPet.energy >= destination.minEnergy &&
                        selectedPet.stage.index >=
                            destination.minStage.index &&
                        !vm.isPetOnExpedition(selectedPet.id);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.explore,
                                  color: Colors.green,
                                  size: 30,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    destination.name,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _infoRow(
                              Icons.schedule,
                              'Durasi: ${destination.durationHours} jam',
                            ),
                            _infoRow(
                              Icons.bolt,
                              'Energi minimum: ${destination.minEnergy}',
                            ),
                            _infoRow(
                              Icons.battery_charging_full,
                              'Biaya energi: ${destination.energyCost}',
                            ),
                            _infoRow(
                              Icons.star,
                              'Tahap minimum: ${getStageLabel(destination.minStage)}',
                            ),
                            _infoRow(
                              Icons.monetization_on,
                              'Hadiah: ${destination.minCoins}-${destination.maxCoins} koin',
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: eligible && !vm.isBusy
                                    ? () => vm.startExpedition(
                                          petId: selectedPet.id,
                                          destinationId: destination.id,
                                        )
                                    : null,
                                child: Text(
                                  vm.isBusy
                                      ? 'Memproses...'
                                      : 'Mulai Ekspedisi',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                const SizedBox(height: 20),
                _sectionTitle('Ekspedisi Berlangsung'),
                const SizedBox(height: 10),

                if (vm.runningExpeditions.isEmpty)
                  _emptyMessage('Belum ada ekspedisi yang berlangsung.')
                else
                  ...vm.runningExpeditions.map((expedition) {
                    final remaining = vm.remainingHours(expedition.id);

                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.directions_walk),
                        ),
                        title: Text(expedition.destinationName),
                        subtitle: Text(
                          'Peliharaan: ${expedition.petName}\n'
                          'Sisa waktu: $remaining jam',
                        ),
                        trailing: remaining == 0
                            ? const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                              )
                            : const Icon(Icons.hourglass_top),
                      ),
                    );
                  }),

                const SizedBox(height: 20),
                _sectionTitle('Hadiah Menunggu'),
                const SizedBox(height: 10),

                if (vm.pendingRewards.isEmpty)
                  _emptyMessage('Belum ada hadiah untuk diklaim.')
                else
                  ...vm.pendingRewards.map((reward) {
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.card_giftcard),
                        ),
                        title: Text(reward.destinationName),
                        subtitle: Text(
                          'Peliharaan: ${reward.petName}',
                        ),
                        trailing: FilledButton(
                          onPressed: vm.isBusy
                              ? null
                              : () => vm.claimReward(reward.id),
                          child: const Text('Klaim'),
                        ),
                      ),
                    );
                  }),

                if (vm.feedbackMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    vm.feedbackMessage!,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _petInfo(Pet pet) {
    return Card(
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pet.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Energi: ${pet.energy}/100'),
            Text('Tahap: ${pet.stageLabel}'),
            Text('Status: ${pet.statusLabel}'),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade700),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Widget _emptyMessage(String message) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(message),
      ),
    );
  }
}


