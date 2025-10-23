class UsbDeviceInfo {
  UsbDeviceInfo({
    required this.deviceId,
    required this.vendorId,
    required this.productId,
    required this.manufacturer,
    required this.productName,
  });

  final String deviceId;
  final int vendorId;
  final int productId;
  final String? manufacturer;
  final String? productName;

  @override
  String toString() {
    final manufacturerLabel = manufacturer ?? 'Unknown';
    final nameLabel = productName ?? 'Device';
    return '$nameLabel ($manufacturerLabel) [${vendorId.toRadixString(16)}:${productId.toRadixString(16)}]';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is UsbDeviceInfo && other.deviceId == deviceId;
  }

  @override
  int get hashCode => deviceId.hashCode;
}
