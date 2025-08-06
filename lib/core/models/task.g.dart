// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Task _$TaskFromJson(Map<String, dynamic> json) => Task(
      id: (json['id'] as num?)?.toInt(),
      taskNumber: json['task_number'] as String?,
      title: json['title'] as String,
      description: json['description'] as String?,
      status: json['status'] as String,
      priority: json['priority'] as String,
      dueDate: json['due_date'] as String?,
      dueTime: json['due_time'] as String?,
      assignedToUser: json['assigned_to'] as Map<String, dynamic>?,
      customerId: (json['customer_id'] as num?)?.toInt(),
      supplierId: (json['supplier_id'] as num?)?.toInt(),
      projectId: (json['project_id'] as num?)?.toInt(),
      solarPlantId: json['solar_plant_id'] as String?,
      taskTypeId: (json['task_type_id'] as num?)?.toInt(),
      estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt(),
      actualMinutes: (json['actual_minutes'] as num?)?.toInt(),
      sortOrder: (json['sort_order'] as num?)?.toInt(),
      isRecurring: json['is_recurring'] as bool?,
      labels: json['labels'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );

Map<String, dynamic> _$TaskToJson(Task instance) => <String, dynamic>{
      'id': instance.id,
      'task_number': instance.taskNumber,
      'title': instance.title,
      'description': instance.description,
      'status': instance.status,
      'priority': instance.priority,
      'due_date': instance.dueDate,
      'due_time': instance.dueTime,
      'assigned_to': instance.assignedToUser,
      'customer_id': instance.customerId,
      'supplier_id': instance.supplierId,
      'project_id': instance.projectId,
      'solar_plant_id': instance.solarPlantId,
      'task_type_id': instance.taskTypeId,
      'estimated_minutes': instance.estimatedMinutes,
      'actual_minutes': instance.actualMinutes,
      'sort_order': instance.sortOrder,
      'is_recurring': instance.isRecurring,
      'labels': instance.labels,
      'created_at': instance.createdAt,
      'updated_at': instance.updatedAt,
    };
