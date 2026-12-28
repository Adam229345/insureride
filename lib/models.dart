const claimStages = ['Submitted', 'Under review', 'Approved', 'Settled'];

/// Today with the time removed (UTC avoids daylight saving errors).
DateTime today() {
  final n = DateTime.now();
  return DateTime.utc(n.year, n.month, n.day);
}

String formatDate(DateTime d) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

class Vehicle {
  Vehicle({
    required this.id,
    required this.plate,
    required this.make,
    required this.model,
    required this.year,
    required this.value,
  });

  final String id;
  String plate, make, model;
  int year;
  double value;

  String get title => '$plate · $make $model';

  Map<String, dynamic> toJson() => {
    'id': id,
    'plate': plate,
    'make': make,
    'model': model,
    'year': year,
    'value': value,
  };

  factory Vehicle.fromJson(Map<String, dynamic> j) => Vehicle(
    id: j['id'],
    plate: j['plate'],
    make: j['make'],
    model: j['model'],
    year: j['year'],
    value: (j['value'] as num).toDouble(),
  );
}

class PolicyDocument {
  PolicyDocument(this.name, this.path);

  final String name, path;

  Map<String, dynamic> toJson() => {'name': name, 'path': path};

  factory PolicyDocument.fromJson(Map<String, dynamic> j) =>
      PolicyDocument(j['name'], j['path']);
}

class Policy {
  Policy({
    required this.id,
    required this.vehicleId,
    required this.insurer,
    required this.number,
    required this.coverage,
    required this.premium,
    required this.start,
    required this.end,
    List<PolicyDocument>? documents,
  }) : documents = documents ?? [];

  final String id, vehicleId;
  String insurer, number, coverage;
  double premium;
  DateTime start, end;
  final List<PolicyDocument> documents;

  int get daysLeft => end.difference(today()).inDays;

  String get status {
    if (daysLeft < 0) return 'Expired';
    if (start.isAfter(today())) return 'Upcoming';
    if (daysLeft <= 30) return 'Expiring soon';
    return 'Active';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'vehicleId': vehicleId,
    'insurer': insurer,
    'number': number,
    'coverage': coverage,
    'premium': premium,
    'start': start.toIso8601String(),
    'end': end.toIso8601String(),
    'documents': documents.map((d) => d.toJson()).toList(),
  };

  factory Policy.fromJson(Map<String, dynamic> j) => Policy(
    id: j['id'],
    vehicleId: j['vehicleId'],
    insurer: j['insurer'],
    number: j['number'],
    coverage: j['coverage'],
    premium: (j['premium'] as num).toDouble(),
    start: DateTime.parse(j['start']),
    end: DateTime.parse(j['end']),
    documents: (j['documents'] as List)
        .map((d) => PolicyDocument.fromJson(d))
        .toList(),
  );
}

class Claim {
  Claim({
    required this.id,
    required this.vehicleId,
    required this.date,
    required this.location,
    required this.description,
    required this.photos,
    this.stage = 0,
    this.rejected = false,
    List<String>? history,
  }) : history = history ?? [];

  final String id, vehicleId, location, description;
  final DateTime date;
  final List<String> photos;
  final List<String> history;
  int stage;
  bool rejected;

  String get status => rejected ? 'Rejected' : claimStages[stage];
  bool get closed => rejected || stage == claimStages.length - 1;

  Map<String, dynamic> toJson() => {
    'id': id,
    'vehicleId': vehicleId,
    'date': date.toIso8601String(),
    'location': location,
    'description': description,
    'photos': photos,
    'history': history,
    'stage': stage,
    'rejected': rejected,
  };

  factory Claim.fromJson(Map<String, dynamic> j) => Claim(
    id: j['id'],
    vehicleId: j['vehicleId'],
    date: DateTime.parse(j['date']),
    location: j['location'],
    description: j['description'],
    photos: List<String>.from(j['photos']),
    history: List<String>.from(j['history']),
    stage: j['stage'],
    rejected: j['rejected'],
  );
}
