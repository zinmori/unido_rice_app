/// User profile model for the rice quality assessment app
class UserProfile {
  final String id;
  final String name;
  final String username;
  final String role;
  final String? organization;
  final DateTime createdAt;
  final bool hasAcceptedDisclaimer;

  UserProfile({
    required this.id,
    required this.name,
    required this.username,
    required this.role,
    this.organization,
    required this.createdAt,
    this.hasAcceptedDisclaimer = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'username': username,
      'role': role,
      'organization': organization,
      'created_at': createdAt.toIso8601String(),
      'has_accepted_disclaimer': hasAcceptedDisclaimer ? 1 : 0,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      name: map['name'] as String,
      username: map['username'] as String,
      role: map['role'] as String,
      organization: map['organization'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      hasAcceptedDisclaimer: (map['has_accepted_disclaimer'] as int) == 1,
    );
  }

  UserProfile copyWith({
    String? id,
    String? name,
    String? username,
    String? role,
    String? organization,
    DateTime? createdAt,
    bool? hasAcceptedDisclaimer,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      username: username ?? this.username,
      role: role ?? this.role,
      organization: organization ?? this.organization,
      createdAt: createdAt ?? this.createdAt,
      hasAcceptedDisclaimer:
          hasAcceptedDisclaimer ?? this.hasAcceptedDisclaimer,
    );
  }

  /// Available user roles
  static const List<String> availableRoles = [
    'Paddy Rice Buyer',
    'Milled Rice Buyer',
    'Rice Mill Operator',
    'Quality Inspector',
    'Trader',
    'Farmer',
    'Other',
  ];
}
