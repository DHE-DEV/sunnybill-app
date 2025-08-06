// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'solar_plant.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SolarPlant _$SolarPlantFromJson(Map<String, dynamic> json) => SolarPlant(
      id: (json['id'] as num?)?.toInt(),
      plantNumber: json['plant_number'] as String?,
      name: json['name'] as String,
      location: json['location'] as String?,
      totalCapacityKw: (json['total_capacity_kw'] as num?)?.toDouble(),
      status: json['status'] as String,
      customerId: (json['customer_id'] as num?)?.toInt(),
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );

Map<String, dynamic> _$SolarPlantToJson(SolarPlant instance) =>
    <String, dynamic>{
      'id': instance.id,
      'plant_number': instance.plantNumber,
      'name': instance.name,
      'location': instance.location,
      'total_capacity_kw': instance.totalCapacityKw,
      'status': instance.status,
      'customer_id': instance.customerId,
      'created_at': instance.createdAt,
      'updated_at': instance.updatedAt,
    };
