class PetProfile {
  const PetProfile({
    required this.id,
    required this.name,
    required this.type,
    this.note = '',
  });

  static const maxNoteLength = 300;
  final String id;
  final String name;
  final String type;
  final String note;
}
