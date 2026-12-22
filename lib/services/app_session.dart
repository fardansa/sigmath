import 'package:flutter/foundation.dart';

import '../models/blueprint.dart';
import '../models/soal_input.dart';
import '../models/video_job.dart';

/// Menyimpan input dan revisi lokal selama sesi aplikasi.
class AppSession extends ChangeNotifier {
  SoalInputMode inputMode = SoalInputMode.foto;
  String typedFormula = '';
  String? selectedExampleFormula;
  Uint8List? photoBytes;
  String? photoFileName;
  String? confirmedFormula;
  Blueprint? blueprint;
  VideoJob? currentVideoJob;
  bool hasUnsavedChanges = false;

  void setInputMode(SoalInputMode mode) {
    inputMode = mode;
    notifyListeners();
  }

  void setTypedFormula(String value) {
    typedFormula = value;
    notifyListeners();
  }

  void setSelectedExample(String formula) {
    selectedExampleFormula = formula;
    notifyListeners();
  }

  void setPhoto(Uint8List bytes, String fileName) {
    photoBytes = bytes;
    photoFileName = fileName;
    notifyListeners();
  }

  void setConfirmedFormula(String formula) {
    confirmedFormula = formula;
    notifyListeners();
  }

  void setBlueprint(Blueprint value) {
    blueprint = value;
    hasUnsavedChanges = false;
    notifyListeners();
  }

  void updateSceneInBlueprint(int index, BlueprintScene scene) {
    final current = blueprint;
    if (current == null || index < 0 || index >= current.scenes.length) return;
    final updatedScenes = [...current.scenes]..[index] = scene;
    blueprint = current.copyWith(scenes: updatedScenes);
    hasUnsavedChanges = true;
    currentVideoJob = null;
    notifyListeners();
  }

  void updateSubstitution(int x, String narration) {
    final current = blueprint;
    if (current == null) return;
    final scenes = [...current.scenes];
    scenes[0] = scenes[0].copyWith(
      narration: narration,
      screenText: 'Substitusi nilai x',
    );
    blueprint = current.copyWith(
      math: current.math.withExample(x),
      scenes: scenes,
    );
    hasUnsavedChanges = true;
    currentVideoJob = null;
    notifyListeners();
  }

  void setVideoJob(VideoJob job) {
    currentVideoJob = job;
    notifyListeners();
  }

  void resetBlueprintAndVideo() {
    blueprint = null;
    currentVideoJob = null;
    hasUnsavedChanges = false;
    notifyListeners();
  }

  void resetAll() {
    inputMode = SoalInputMode.foto;
    typedFormula = '';
    selectedExampleFormula = null;
    photoBytes = null;
    photoFileName = null;
    confirmedFormula = null;
    resetBlueprintAndVideo();
  }
}
