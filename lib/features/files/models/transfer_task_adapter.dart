import 'package:hive/hive.dart';
import 'transfer_task.dart';

class TransferTaskAdapter extends TypeAdapter<TransferTask> {
  @override
  final int typeId = 0;

  @override
  TransferTask read(BinaryReader reader) {
    // Read fields in fixed order
    final id = reader.readString();
    final typeName = reader.readString();
    final filePath = reader.readString();
    final targetPath = reader.readString();
    final fileName = reader.readString();
    final fileSize = reader.readInt();
    final createdAtMillis = reader.readInt();
    final statusName = reader.readString();
    final progress = reader.readDouble();
    final speed = reader.readString();
    final message = reader.readString();
    final completedChunks = reader.readInt();
    final totalChunks = reader.readInt();
    final storageName = reader.readString();

    return TransferTask(
      id: id,
      type: TransferType.values.firstWhere((e) => e.name == typeName),
      filePath: filePath,
      targetPath: targetPath,
      fileName: fileName,
      fileSize: fileSize,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtMillis),
      storageName: storageName,
      status: TransferStatus.values.firstWhere(
        (e) => e.name == statusName,
        orElse: () => TransferStatus.failed,
      ),
      progress: progress,
      speed: speed,
      message: message,
      completedChunks: completedChunks,
      totalChunks: totalChunks,
    );
  }

  @override
  void write(BinaryWriter writer, TransferTask obj) {
    // Write fields in fixed order
    writer.writeString(obj.id);
    writer.writeString(obj.type.name);
    writer.writeString(obj.filePath);
    writer.writeString(obj.targetPath);
    writer.writeString(obj.fileName);
    writer.writeInt(obj.fileSize);
    writer.writeInt(obj.createdAt.millisecondsSinceEpoch);
    writer.writeString(obj.status.name);
    writer.writeDouble(obj.progress);
    writer.writeString(obj.speed);
    writer.writeString(obj.message);
    writer.writeInt(obj.completedChunks);
    writer.writeInt(obj.totalChunks);
    writer.writeString(obj.storageName);
  }
}
