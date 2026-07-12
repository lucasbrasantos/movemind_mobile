class AuthStore {
  AuthStore._();

  static final AuthStore instance = AuthStore._();

  bool _isAuthenticated = false;
  String? _userEmail;

  bool get isAuthenticated => _isAuthenticated;
  String? get userEmail => _userEmail;

  void signIn({required String email}) {
    _isAuthenticated = true;
    _userEmail = email;
  }

  void signOut() {
    _isAuthenticated = false;
    _userEmail = null;
  }
}
