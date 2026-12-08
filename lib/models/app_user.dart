import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? tsToDate(dynamic v) {
  if (v is Timestamp) return v.toDate();
  if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
  if (v is DateTime) return v;
  return null;
}

class AppUser {
  final String uid;
  final String displayName;
  final String email;
  final String avatar; // url hoặc data:image base64
  final String bio;
  final String phoneNumber;
  final bool phoneVerified;
  final bool emailVerified;
  final String birthDate; // dd/MM/yyyy
  final bool isUnder18;
  final int coins;
  final String role; // user | admin
  final bool banned;
  final int gamesPlayed;
  final int gamesWon;
  final int totalWinnings;
  final DateTime? createdAt;

  const AppUser({
    required this.uid,
    required this.displayName,
    required this.email,
    this.avatar = '',
    this.bio = '',
    this.phoneNumber = '',
    this.phoneVerified = false,
    this.emailVerified = false,
    this.birthDate = '',
    this.isUnder18 = false,
    this.coins = 0,
    this.role = 'user',
    this.banned = false,
    this.gamesPlayed = 0,
    this.gamesWon = 0,
    this.totalWinnings = 0,
    this.createdAt,
  });

  bool get isAdmin => role == 'admin';

  factory AppUser.fromMap(String id, Map<String, dynamic> m) => AppUser(
        uid: id,
        displayName: (m['displayName'] ?? 'Người chơi') as String,
        email: (m['email'] ?? '') as String,
        avatar: (m['avatar'] ?? '') as String,
        bio: (m['bio'] ?? '') as String,
        phoneNumber: (m['phoneNumber'] ?? '') as String,
        phoneVerified: (m['phoneVerified'] ?? false) as bool,
        emailVerified: (m['emailVerified'] ?? false) as bool,
        birthDate: (m['birthDate'] ?? '') as String,
        isUnder18: (m['isUnder18'] ?? false) as bool,
        coins: (m['coins'] ?? 0) as int,
        role: (m['role'] ?? 'user') as String,
        banned: (m['banned'] ?? false) as bool,
        gamesPlayed: (m['gamesPlayed'] ?? 0) as int,
        gamesWon: (m['gamesWon'] ?? 0) as int,
        totalWinnings: (m['totalWinnings'] ?? 0) as int,
        createdAt: tsToDate(m['createdAt']),
      );

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) =>
      AppUser.fromMap(d.id, d.data() ?? {});
}
