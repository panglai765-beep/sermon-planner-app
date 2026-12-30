import 'package:flutter/material.dart';

class CategoryColorOption {
  final String key;
  final String labelMy;
  final Color color;

  const CategoryColorOption(this.key, this.labelMy, this.color);
}

const List<CategoryColorOption> kCategoryColors = [
  CategoryColorOption('emerald', 'အစိမ်း', Color(0xFF059669)),
  CategoryColorOption('amber', 'ရွှေဝါ', Color(0xFFD97706)),
  CategoryColorOption('sky', 'အပြာ', Color(0xFF0284C7)),
  CategoryColorOption('violet', 'ခရမ်း', Color(0xFF7C3AED)),
  CategoryColorOption('rose', 'ပန်းနီ', Color(0xFFE11D48)),
  CategoryColorOption('teal', 'စိမ်းပြာ', Color(0xFF0D9488)),
  CategoryColorOption('slate', 'မီးခိုး', Color(0xFF475569)),
];

Color colorFromKey(String key) {
  for (final opt in kCategoryColors) {
    if (opt.key == key) return opt.color;
  }
  return const Color(0xFF059669);
}

class SermonCategory {
  final String id;
  final String name;
  final String colorKey;
  final String parentId; // empty = main category; non-empty = subcategory
  final int sortOrder;
  final String updatedAt;
  final bool isDeleted;

  const SermonCategory({
    required this.id,
    required this.name,
    required this.colorKey,
    this.parentId = '',
    this.sortOrder = 999,
    required this.updatedAt,
    this.isDeleted = false,
  });

  bool get isSubcategory => parentId.isNotEmpty;

  SermonCategory copyWith({
    String? name,
    String? colorKey,
    String? parentId,
    int? sortOrder,
    String? updatedAt,
    bool? isDeleted,
  }) {
    return SermonCategory(
      id: id,
      name: name ?? this.name,
      colorKey: colorKey ?? this.colorKey,
      parentId: parentId ?? this.parentId,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toDbMap() => {
        'id': id,
        'name': name,
        'color_key': colorKey,
        'parent_id': parentId,
        'sort_order': sortOrder,
        'updated_at': updatedAt,
        'is_deleted': isDeleted ? 1 : 0,
      };

  factory SermonCategory.fromDbMap(Map<String, dynamic> map) => SermonCategory(
        id: (map['id'] ?? '').toString(),
        name: (map['name'] ?? '').toString(),
        colorKey: (map['color_key'] ?? map['colorKey'] ?? 'emerald').toString(),
        parentId: (map['parent_id'] ?? map['parentId'] ?? '').toString(),
        sortOrder: int.tryParse((map['sort_order'] ?? map['sortOrder'] ?? '999').toString()) ?? 999,
        updatedAt: (map['updated_at'] ?? map['updatedAt'] ?? '').toString(),
        isDeleted: map['is_deleted'] == 1 ||
            map['is_deleted'] == true ||
            map['isDeleted'] == true ||
            map['is_deleted']?.toString().toLowerCase() == 'true',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color_key': colorKey,
        'parent_id': parentId,
        'sort_order': sortOrder,
        'updated_at': updatedAt,
        'is_deleted': isDeleted,
      };
}

class Sermon {
  final String id;
  final String title;
  final String categoryId;
  final String subcategoryId;
  final String reference;
  final String quote;
  final String outline;
  final String notes;
  final String createdAt;
  final String updatedAt;
  final bool isHighlighted;
  final bool isDeleted;

  const Sermon({
    required this.id,
    required this.title,
    required this.categoryId,
    this.subcategoryId = '',
    this.reference = '',
    this.quote = '',
    this.outline = '',
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.isHighlighted = false,
    this.isDeleted = false,
  });

  Sermon copyWith({
    String? id,
    String? title,
    String? categoryId,
    String? subcategoryId,
    String? reference,
    String? quote,
    String? outline,
    String? notes,
    String? createdAt,
    String? updatedAt,
    bool? isHighlighted,
    bool? isDeleted,
  }) {
    return Sermon(
      id: id ?? this.id,
      title: title ?? this.title,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      reference: reference ?? this.reference,
      quote: quote ?? this.quote,
      outline: outline ?? this.outline,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isHighlighted: isHighlighted ?? this.isHighlighted,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toDbMap() => {
        'id': id,
        'title': title,
        'category_id': categoryId,
        'subcategory_id': subcategoryId,
        'reference': reference,
        'quote': quote,
        'outline': outline,
        'notes': notes,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'is_highlighted': isHighlighted ? 1 : 0,
        'is_deleted': isDeleted ? 1 : 0,
      };

  factory Sermon.fromDbMap(Map<String, dynamic> map) => Sermon(
        id: (map['id'] ?? '').toString(),
        title: (map['title'] ?? '').toString(),
        categoryId: (map['category_id'] ?? map['categoryId'] ?? '').toString(),
        subcategoryId: (map['subcategory_id'] ?? map['subcategoryId'] ?? '').toString(),
        reference: (map['reference'] ?? '').toString(),
        quote: (map['quote'] ?? '').toString(),
        outline: (map['outline'] ?? '').toString(),
        notes: (map['notes'] ?? '').toString(),
        createdAt: (map['created_at'] ?? map['createdAt'] ?? '').toString(),
        updatedAt: (map['updated_at'] ?? map['updatedAt'] ?? '').toString(),
        isHighlighted: map['is_highlighted'] == 1 ||
            map['is_highlighted'] == true ||
            map['isHighlighted'] == true ||
            map['is_highlighted']?.toString().toLowerCase() == 'true',
        isDeleted: map['is_deleted'] == 1 ||
            map['is_deleted'] == true ||
            map['isDeleted'] == true ||
            map['is_deleted']?.toString().toLowerCase() == 'true',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category_id': categoryId,
        'subcategory_id': subcategoryId,
        'reference': reference,
        'quote': quote,
        'outline': outline,
        'notes': notes,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'is_highlighted': isHighlighted,
        'is_deleted': isDeleted,
      };
}

class PreachSchedule {
  final String id;
  final String sermonId;
  final String date; // YYYY-MM-DD
  final String time; // HH:mm
  final String location;
  final String occasion;
  final String notes;
  final String status; // 'upcoming' | 'completed'
  final String updatedAt;
  final bool isDeleted;

  const PreachSchedule({
    required this.id,
    required this.sermonId,
    required this.date,
    this.time = '09:30',
    required this.location,
    this.occasion = '',
    this.notes = '',
    this.status = 'upcoming',
    required this.updatedAt,
    this.isDeleted = false,
  });

  bool get isCompleted => status == 'completed';

  PreachSchedule copyWith({
    String? sermonId,
    String? date,
    String? time,
    String? location,
    String? occasion,
    String? notes,
    String? status,
    String? updatedAt,
    bool? isDeleted,
  }) {
    return PreachSchedule(
      id: id,
      sermonId: sermonId ?? this.sermonId,
      date: date ?? this.date,
      time: time ?? this.time,
      location: location ?? this.location,
      occasion: occasion ?? this.occasion,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toDbMap() => {
        'id': id,
        'sermon_id': sermonId,
        'date': date,
        'time': time,
        'location': location,
        'occasion': occasion,
        'notes': notes,
        'status': status,
        'updated_at': updatedAt,
        'is_deleted': isDeleted ? 1 : 0,
      };

  factory PreachSchedule.fromDbMap(Map<String, dynamic> map) => PreachSchedule(
        id: (map['id'] ?? '').toString(),
        sermonId: (map['sermon_id'] ?? map['sermonId'] ?? '').toString(),
        date: (map['date'] ?? '').toString(),
        time: (map['time'] ?? '09:30').toString(),
        location: (map['location'] ?? '').toString(),
        occasion: (map['occasion'] ?? '').toString(),
        notes: (map['notes'] ?? '').toString(),
        status: (map['status'] ?? 'upcoming').toString(),
        updatedAt: (map['updated_at'] ?? map['updatedAt'] ?? '').toString(),
        isDeleted: map['is_deleted'] == 1 ||
            map['is_deleted'] == true ||
            map['isDeleted'] == true ||
            map['is_deleted']?.toString().toLowerCase() == 'true',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sermon_id': sermonId,
        'date': date,
        'time': time,
        'location': location,
        'occasion': occasion,
        'notes': notes,
        'status': status,
        'updated_at': updatedAt,
        'is_deleted': isDeleted,
      };
}

String formatDateMy(String dateStr) {
  final parts = dateStr.split('-');
  if (parts.length != 3) return dateStr;
  const months = [
    'ဇန်', 'ဖေ', 'မတ်', 'ဧပြီ', 'မေ', 'ဇွန်',
    'ဇူ', 'သြ', 'စက်', 'အောက်', 'နို', 'ဒီ'
  ];
  final m = int.tryParse(parts[1]) ?? 1;
  final d = int.tryParse(parts[2]) ?? 1;
  final mName = (m >= 1 && m <= 12) ? months[m - 1] : parts[1];
  return '$d $mName ${parts[0]}';
}

String nowIso() => DateTime.now().toUtc().toIso8601String();
