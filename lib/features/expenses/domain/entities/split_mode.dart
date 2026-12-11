enum SplitMode {
  equal('equal', 'Bagi Rata'),
  custom('custom', 'Pilih Anggota');

  final String value;
  final String label;
  const SplitMode(this.value, this.label);

  static SplitMode fromValue(String value) {
    if (value == 'custom' || value == 'pilih') {
      return SplitMode.custom;
    }
    return SplitMode.equal;
  }
}
