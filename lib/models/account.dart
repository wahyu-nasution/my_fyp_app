enum UserRole { user, staff }

class Account {
  final String name;
  final String email;
  final String password;
  final UserRole role;

  const Account({
    required this.name,
    required this.email,
    required this.password,
    required this.role,
  });
}

const List<Account> kAccounts = [
  Account(
    name: 'Aidid',
    email: 'user@gmail.com',
    password: '123456',
    role: UserRole.user,
  ),
  Account(
    name: 'Dr, Alex Tan',
    email: 'staff@gmail.com',
    password: '123456',
    role: UserRole.staff,
  ),
];

Account? findAccount(String email, String password) {
  for (final a in kAccounts) {
    if (a.email.toLowerCase() == email.toLowerCase() &&
        a.password == password) {
      return a;
    }
  }
  return null;
}
