import 'package:json_annotation/json_annotation.dart';

part 'solar_plant.g.dart';

@JsonSerializable()
class SolarPlant {
  final int? id;
  @JsonKey(name: 'plant_number')
  final String? plantNumber;
  final String name;
  final String? location;
  @JsonKey(name: 'total_capacity_kw')
  final double? totalCapacityKw;
  final String status;
  @JsonKey(name: 'customer_id')
  final int? customerId;
  @JsonKey(name: 'created_at')
  final String? createdAt;
  @JsonKey(name: 'updated_at')
  final String? updatedAt;
  
  // Lokale Felder für Offline-Funktionalität
  @JsonKey(includeFromJson: false, includeToJson: false)
  final bool isLocal;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final bool needsSync;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? localId;

  const SolarPlant({
    this.id,
    this.plantNumber,
    required this.name,
    this.location,
    this.totalCapacityKw,
    required this.status,
    this.customerId,
    this.createdAt,
    this.updatedAt,
    this.isLocal = false,
    this.needsSync = false,
    this.localId,
  });

  factory SolarPlant.fromJson(Map<String, dynamic> json) => _$SolarPlantFromJson(json);
  Map<String, dynamic> toJson() => _$SolarPlantToJson(this);

  SolarPlant copyWith({
    int? id,
    String? plantNumber,
    String? name,
    String? location,
    double? totalCapacityKw,
    String? status,
    int? customerId,
    String? createdAt,
    String? updatedAt,
    bool? isLocal,
    bool? needsSync,
    String? localId,
  }) {
    return SolarPlant(
      id: id ?? this.id,
      plantNumber: plantNumber ?? this.plantNumber,
      name: name ?? this.name,
      location: location ?? this.location,
      totalCapacityKw: totalCapacityKw ?? this.totalCapacityKw,
      status: status ?? this.status,
      customerId: customerId ?? this.customerId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isLocal: isLocal ?? this.isLocal,
      needsSync: needsSync ?? this.needsSync,
      localId: localId ?? this.localId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SolarPlant &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name;

  @override
  int get hashCode => id.hashCode ^ name.hashCode;

  @override
  String toString() {
    return 'SolarPlant{id: $id, name: $name, status: $status, capacity: ${totalCapacityKw}kW}';
  }
}

// Enum für SolarPlant Status
enum SolarPlantStatus {
  active('active', 'Aktiv'),
  inactive('inactive', 'Inaktiv'),
  maintenance('maintenance', 'Wartung'),
  planning('planning', 'Planung'),
  construction('construction', 'Bau');

  const SolarPlantStatus(this.value, this.displayName);
  final String value;
  final String displayName;

  static SolarPlantStatus fromString(String value) {
    return SolarPlantStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => SolarPlantStatus.planning,
    );
  }
}