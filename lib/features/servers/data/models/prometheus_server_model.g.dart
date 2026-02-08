// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'prometheus_server_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PrometheusServerModelAdapter extends TypeAdapter<PrometheusServerModel> {
  @override
  final int typeId = 0;

  @override
  PrometheusServerModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PrometheusServerModel(
      id: fields[0] as String,
      url: fields[1] as String,
      name: fields[2] as String,
      isAvailable: fields[3] as bool,
      lastChecked: fields[4] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, PrometheusServerModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.url)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.isAvailable)
      ..writeByte(4)
      ..write(obj.lastChecked);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrometheusServerModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
