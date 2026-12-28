abstract interface class BackupRepository {
  Future<bool> export({required bool share});
  Future<bool> restore(Future<bool> Function() confirm);
}
