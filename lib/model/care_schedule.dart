class CareSchedule {
  const CareSchedule({
    required this.id,
    required this.petName,
    required this.petType,
    required this.activity,
    required this.scheduledAt,
    this.note = '',
    this.isCompleted = false,
    this.reminderEnabled = false,
  });

  final String id;
  final String petName;
  final String petType;
  final String activity;
  final DateTime scheduledAt;
  final String note;
  final bool isCompleted;
  final bool reminderEnabled;

  CareSchedule copyWith({
    String? id,
    String? petName,
    String? petType,
    String? activity,
    DateTime? scheduledAt,
    String? note,
    bool? isCompleted,
    bool? reminderEnabled,
  }) => CareSchedule(
    id: id ?? this.id,
    petName: petName ?? this.petName,
    petType: petType ?? this.petType,
    activity: activity ?? this.activity,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    note: note ?? this.note,
    isCompleted: isCompleted ?? this.isCompleted,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
  );
}

const schedulePetGroups = <String, List<String>>{
  'Mamalia': ['Kucing', 'Anjing', 'Kelinci', 'Hamster', 'Marmut'],
  'Unggas & Burung': ['Burung Kicau', 'Ayam Hias', 'Bebek'],
  'Akuatik & Ikan': [
    'Ikan Cupang',
    'Ikan Mas Koki',
    'Ikan Guppy',
    'Kura-kura Air',
  ],
  'Reptil & Eksotis': ['Gecko', 'Sugar Glider', 'Landak Mini'],
};

const schedulePetTypes = [
  'Kucing',
  'Anjing',
  'Kelinci',
  'Hamster',
  'Marmut',
  'Burung Kicau',
  'Ayam Hias',
  'Bebek',
  'Ikan Cupang',
  'Ikan Mas Koki',
  'Ikan Guppy',
  'Kura-kura Air',
  'Gecko',
  'Sugar Glider',
  'Landak Mini',
];
const scheduleActivities = [
  'Memberi makan',
  'Mengganti air minum',
  'Menyikat bulu',
  'Membersihkan kandang',
  'Jalan bersama',
  'Kunjungan dokter hewan',
  'Perawatan lainnya',
];

String scheduleTime(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

String scheduleDate(DateTime date, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final day = DateTime(date.year, date.month, date.day);
  final today = DateTime(reference.year, reference.month, reference.day);
  if (day == today) return 'Hari ini';
  if (day == DateTime(today.year, today.month, today.day + 1)) return 'Besok';
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  return '${date.day} ${months[date.month - 1]}${date.year == reference.year ? '' : ' ${date.year}'}';
}
