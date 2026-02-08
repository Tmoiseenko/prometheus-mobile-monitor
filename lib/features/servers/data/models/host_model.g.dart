// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'host_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class HostModelAdapter extends TypeAdapter<HostModel> {
  @override
  final int typeId = 1;

  @override
  HostModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HostModel(
      id: fields[0] as String,
      serverId: fields[1] as String,
      name: fields[2] as String,
      instance: fields[3] as String,
      labels: (fields[4] as Map).cast<String, String>(),
    );
  }

  @override
  void write(BinaryWriter writer, HostModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.serverId)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.instance)
      ..writeByte(4)
      ..write(obj.labels);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HostModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
