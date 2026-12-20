/// User — a staff account that can sign in to the Khmer Eats register.
/// (KH) User គឺជាគណនីបុគ្គលិកដែលអាចចូលប្រើម៉ាស៊ីនគិតលុយរបស់ Khmer Eats។
class User {
  final String name;

  /// (EN) Login id of the account (an email address in production).
  /// (KH) អត្តសញ្ញាណចូលប្រើរបស់គណនី (ជាទូទៅជាអ៊ីមែល)។
  final String email;

  /// (EN) Demo only — a real app must store a hash, never the raw password.
  /// (KH) សម្រាប់ demo ប៉ុណ្ណោះ — កម្មវិធីពិតត្រូវរក្សាទុកជា hash មិនមែនអក្សរធម្មតា។
  final String password;

  /// 'Admin' or 'Cashier'.
  final String role;

  const User({
    required this.name,
    required this.email,
    required this.password,
    this.role = 'Cashier',
  });

  /// (EN) First letter of the name, used for the avatar placeholder.
  /// (KH) អក្សរដំបូងនៃឈ្មោះ សម្រាប់បង្ហាញក្នុង avatar។
  String get initials =>
      name.trim().isEmpty ? '?' : name.trim().split(' ').first[0].toUpperCase();

  /// (EN) One row of the `users` table in local storage.
  /// (KH) ជា row មួយនៃតារាង `users` ក្នុង storage។
  Map<String, dynamic> toMap() {
    return {'name': name, 'email': email, 'password': password, 'role': role};
  }

  /// (EN) Rebuild an account from a stored row.
  /// (KH) បង្កើតគណនីឡើងវិញពី row ដែលបានរក្សាទុក។
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      password: map['password'] as String? ?? '',
      role: map['role'] as String? ?? 'Cashier',
    );
  }
}
