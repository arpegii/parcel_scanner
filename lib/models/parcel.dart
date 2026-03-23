class Parcel {
  final int parcelId;
  final String? assignedRiderId;
  final String? recipientName;
  final String? recipientPhone;
  final String? address;
  final String? senderName;
  final String? senderPhone;
  final String? status;

  const Parcel({
    required this.parcelId,
    this.assignedRiderId,
    this.recipientName,
    this.recipientPhone,
    this.address,
    this.senderName,
    this.senderPhone,
    this.status,
  });

  factory Parcel.fromMap(Map<String, dynamic> map) {
    return Parcel(
      parcelId: map['parcel_id'] as int,
      assignedRiderId: map['assigned_rider_id'] as String?,
      recipientName: map['recipient_name'] as String?,
      recipientPhone: map['recipient_phone'] as String?,
      address: map['address'] as String?,
      senderName: map['sender_name'] as String?,
      senderPhone: map['sender_phone'] as String?,
      status: map['status'] as String?,
    );
  }

  bool get isAlreadyAssigned => assignedRiderId != null;
}
