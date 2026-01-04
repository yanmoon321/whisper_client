enum TransferType { upload, download }

enum TransferStatus {
  pending,
  uploading, // or downloading
  completed,
  failed,
  paused,
}

class TransferTask {
  final String id;
  final TransferType type;
  final String filePath; // Source path for upload, dest path for download
  final String targetPath; // Dest path for upload
  final String fileName;
  final int fileSize;
  final DateTime createdAt;
  final String storageName;

  // Mutable state (in a real app, maybe use copyWith for immutability in Riverpod)
  TransferStatus status;
  double progress; // 0.0 - 1.0
  String speed;
  String message;
  int completedChunks;
  int totalChunks;

  TransferTask({
    required this.id,
    required this.type,
    required this.filePath,
    required this.targetPath,
    required this.fileName,
    required this.fileSize,
    required this.createdAt,
    required this.storageName,
    this.status = TransferStatus.pending,
    this.progress = 0.0,
    this.speed = '0 KB/s',
    this.message = '等待中...',
    this.completedChunks = 0,
    this.totalChunks = 0,
  });

  // Helper to create copy with updates (if needed for immutable state state management)
  TransferTask copyWith({
    TransferStatus? status,
    double? progress,
    String? speed,
    String? message,
    int? completedChunks,
    int? totalChunks,
  }) {
    return TransferTask(
      id: id,
      type: type,
      filePath: filePath,
      targetPath: targetPath,
      fileName: fileName,
      fileSize: fileSize,
      createdAt: createdAt,
      storageName: storageName,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      speed: speed ?? this.speed,
      message: message ?? this.message,
      completedChunks: completedChunks ?? this.completedChunks,
      totalChunks: totalChunks ?? this.totalChunks,
    );
  }
}
