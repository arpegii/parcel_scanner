class Rider {
  final String userId;
  final String? fname;
  final String? mname;
  final String? lname;
  final String? username;
  final String? pnumber;
  final String? status;
  final String? profileUrl;

  const Rider({
    required this.userId,
    this.fname,
    this.mname,
    this.lname,
    this.username,
    this.pnumber,
    this.status,
    this.profileUrl,
  });

  factory Rider.fromMap(Map<String, dynamic> map) {
    return Rider(
      userId: map['user_id'] as String,
      fname: map['fname'] as String?,
      mname: map['mname'] as String?,
      lname: map['lname'] as String?,
      username: map['username'] as String?,
      pnumber: map['pnumber'] as String?,
      status: map['status'] as String?,
      profileUrl: map['profile_url'] as String?,
    );
  }

  String get fullName {
    final parts =
        [fname, mname, lname].where((p) => p != null && p.isNotEmpty).toList();
    return parts.join(' ');
  }

  String get initials {
    final f = fname?.isNotEmpty == true ? fname![0].toUpperCase() : '';
    final l = lname?.isNotEmpty == true ? lname![0].toUpperCase() : '';
    return '$f$l';
  }
}
