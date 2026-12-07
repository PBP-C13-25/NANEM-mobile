import 'package:json_annotation/json_annotation.dart';

part 'app_user.g.dart';

/// User yang sedang login, dari objek `user` di respons API.
/// `{"id": 3, "username": "jihan", "first_name": "Jihan", "is_staff": false}`
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    this.firstName = '',
    this.isStaff = false,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) =>
      _$AppUserFromJson(json);

  final int id;

  @JsonKey(defaultValue: '')
  final String username;

  @JsonKey(defaultValue: '')
  final String firstName;

  /// `is_staff` di Django: true = admin.
  @JsonKey(defaultValue: false)
  final bool isStaff;

  /// Nama untuk sapaan: nama depan, atau username kalau kosong.
  String get displayName => firstName.isNotEmpty ? firstName : username;
}
