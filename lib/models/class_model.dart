class ClassModel {
  final String id;
  final String code;
  final String label;

  ClassModel({
    required this.id,
    required this.code,
    required this.label,
  });

  factory ClassModel.fromMap(Map<String, dynamic> map) {
    return ClassModel(
      id: map['id']?.toString() ?? '',
      code: map['code']?.toString() ?? '',
      label: map['label']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'code': code,
      'label': label,
    };
  }
}
