import 'package:json_annotation/json_annotation.dart';

part 'task.g.dart';

@JsonSerializable()
class Task {
  final int? id;
  @JsonKey(name: 'task_number')
  final String? taskNumber;
  final String title;
  final String? description;
  final String status;
  final String priority;
  @JsonKey(name: 'due_date')
  final String? dueDate;
  @JsonKey(name: 'due_time')
  final String? dueTime;
  @JsonKey(name: 'assigned_to')
  final Map<String, dynamic>? assignedToUser;
  @JsonKey(name: 'customer_id')
  final int? customerId;
  @JsonKey(name: 'supplier_id')
  final int? supplierId;
  @JsonKey(name: 'project_id')
  final int? projectId;
  @JsonKey(name: 'solar_plant_id')
  final String? solarPlantId;
  @JsonKey(name: 'task_type_id')
  final int? taskTypeId;
  @JsonKey(name: 'estimated_minutes')
  final int? estimatedMinutes;
  @JsonKey(name: 'actual_minutes')
  final int? actualMinutes;
  @JsonKey(name: 'sort_order')
  final int? sortOrder;
  @JsonKey(name: 'is_recurring')
  final bool? isRecurring;
  final String? labels;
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

  const Task({
    this.id,
    this.taskNumber,
    required this.title,
    this.description,
    required this.status,
    required this.priority,
    this.dueDate,
    this.dueTime,
    this.assignedToUser,
    this.customerId,
    this.supplierId,
    this.projectId,
    this.solarPlantId,
    this.taskTypeId,
    this.estimatedMinutes,
    this.actualMinutes,
    this.sortOrder,
    this.isRecurring,
    this.labels,
    this.createdAt,
    this.updatedAt,
    this.isLocal = false,
    this.needsSync = false,
    this.localId,
  });

  /// Getter für die assigned_to ID (rückwärtskompatibel)
  int? get assignedTo => assignedToUser?['id'] as int?;
  
  /// Getter für den assigned_to Namen
  String? get assignedToName => assignedToUser?['name'] as String?;

  factory Task.fromJson(Map<String, dynamic> json) => _$TaskFromJson(json);
  Map<String, dynamic> toJson() => _$TaskToJson(this);

  Task copyWith({
    int? id,
    String? taskNumber,
    String? title,
    String? description,
    String? status,
    String? priority,
    String? dueDate,
    String? dueTime,
    Map<String, dynamic>? assignedToUser,
    int? customerId,
    int? supplierId,
    int? projectId,
    String? solarPlantId,
    int? taskTypeId,
    int? estimatedMinutes,
    int? actualMinutes,
    int? sortOrder,
    bool? isRecurring,
    String? labels,
    String? createdAt,
    String? updatedAt,
    bool? isLocal,
    bool? needsSync,
    String? localId,
  }) {
    return Task(
      id: id ?? this.id,
      taskNumber: taskNumber ?? this.taskNumber,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      dueDate: dueDate ?? this.dueDate,
      dueTime: dueTime ?? this.dueTime,
      assignedToUser: assignedToUser ?? this.assignedToUser,
      customerId: customerId ?? this.customerId,
      supplierId: supplierId ?? this.supplierId,
      projectId: projectId ?? this.projectId,
      solarPlantId: solarPlantId ?? this.solarPlantId,
      taskTypeId: taskTypeId ?? this.taskTypeId,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      actualMinutes: actualMinutes ?? this.actualMinutes,
      sortOrder: sortOrder ?? this.sortOrder,
      isRecurring: isRecurring ?? this.isRecurring,
      labels: labels ?? this.labels,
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
      other is Task &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          status == other.status;

  @override
  int get hashCode => id.hashCode ^ title.hashCode ^ status.hashCode;

  @override
  String toString() {
    return 'Task{id: $id, title: $title, status: $status, priority: $priority}';
  }
}

// Enums für Status und Priority
enum TaskStatus {
  open('open', 'Offen'),
  inProgress('in_progress', 'In Bearbeitung'),
  completed('completed', 'Abgeschlossen'),
  cancelled('cancelled', 'Abgebrochen');

  const TaskStatus(this.value, this.displayName);
  final String value;
  final String displayName;

  static TaskStatus fromString(String value) {
    return TaskStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => TaskStatus.open,
    );
  }
}

enum TaskPriority {
  low('low', 'Niedrig'),
  medium('medium', 'Mittel'),
  high('high', 'Hoch'),
  urgent('urgent', 'Dringend');

  const TaskPriority(this.value, this.displayName);
  final String value;
  final String displayName;

  static TaskPriority fromString(String value) {
    return TaskPriority.values.firstWhere(
      (priority) => priority.value == value,
      orElse: () => TaskPriority.medium,
    );
  }
}
