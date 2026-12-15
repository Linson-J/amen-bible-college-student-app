import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'env.dart';

final sessionStoreProvider = Provider((_) => SessionStore());
final apiProvider = Provider((_) => ApiClient());

enum AuthStatus { loading, signedOut, signedIn, mustChangePassword }

class AuthState {
  final AuthStatus status;
  final Map<String, dynamic>? user;
  final String? notice;
  const AuthState(this.status, {this.user, this.notice});
}

Map<String, dynamic> _data(dynamic r) => Map<String, dynamic>.from((r is Map ? (r['data'] ?? r) : {}) as Map);

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    final api = ref.read(apiProvider);
    api.onUnauthorized = () => signOut(notice: 'err_unauth', callApi: false);
    api.onInactive = () => signOut(notice: 'err_inactive', callApi: false);
    api.onPasswordChangeRequired = () {
      if (state.status == AuthStatus.signedIn) state = AuthState(AuthStatus.mustChangePassword, user: state.user);
    };
    Future.microtask(_restore);
    return const AuthState(AuthStatus.loading);
  }

  Future<void> _restore() async {
    final s = await ref.read(sessionStoreProvider).read();
    if (s == null) {
      state = const AuthState(AuthStatus.signedOut);
      return;
    }
    ref.read(apiProvider).token = s.token;
    try {
      state = AuthState(AuthStatus.signedIn, user: _data(await ref.read(apiProvider).get('/me')));
    } on ApiError catch (e) {
      if (e.code == 'password_change_required') {
        state = const AuthState(AuthStatus.mustChangePassword);
      } else if (e.code == 'network' || e.code == 'server_error') {
        state = const AuthState(AuthStatus.signedIn); // keep session; screens show their own errors
      } else {
        await signOut(callApi: false);
      }
    }
  }

  Future<void> login(String login, String password) async {
    final api = ref.read(apiProvider);
    final r = await api.post('/auth/login', {
      'login': login.contains('@') ? login.trim() : login.replaceAll(RegExp(r'\s+'), ''),
      'password': password,
      'device_name': 'Student app',
    });
    await ref.read(sessionStoreProvider).save('${r['token']}', r['expires_at']?.toString());
    api.token = '${r['token']}';
    if (r['must_change_password'] == true) {
      state = AuthState(AuthStatus.mustChangePassword, user: Map<String, dynamic>.from(r['user'] ?? {}));
      return;
    }
    state = AuthState(AuthStatus.signedIn, user: _data(await api.get('/me')));
  }

  Future<void> passwordChanged() async {
    state = AuthState(AuthStatus.signedIn, user: _data(await ref.read(apiProvider).get('/me')));
  }

  /// Works offline too: wipes locally even if the call fails.
  Future<void> signOut({String? notice, bool callApi = true}) async {
    final api = ref.read(apiProvider);
    if (callApi) {
      try {
        await api.post('/auth/logout');
      } catch (_) {}
    }
    api.token = null;
    await ref.read(sessionStoreProvider).clear();
    state = AuthState(AuthStatus.signedOut, notice: notice);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

// ---------------- data ----------------

List<Map<String, dynamic>> _list(dynamic r) =>
    ((r is Map ? r['data'] : r) as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

final meProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  ref.watch(authProvider.select((a) => a.status == AuthStatus.signedIn));
  return _data(await ref.read(apiProvider).get('/me'));
});

final enrollmentsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (ref) async => _list(await ref.read(apiProvider).get('/enrollments')));

final coursesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final l = _list(await ref.read(apiProvider).get('/courses'));
  // enrolled first, then keep the server's sort_order
  final enrolled = l.where((c) => c['is_enrolled'] == true).toList();
  return [...enrolled, ...l.where((c) => c['is_enrolled'] != true)];
});

final courseProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>(
    (ref, uuid) async => _data(await ref.read(apiProvider).get('/courses/$uuid')));

/// One entry per course: `{enrollment_uuid, course, status, fee, payments[]}`. The server computes every amount.
final feesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (ref) async => _list(await ref.read(apiProvider).get('/fees')));

final paymentsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (ref) async => _list(await ref.read(apiProvider).get('/payments', q: {'page': 1, 'per_page': 20})));

final paymentProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>(
    (ref, uuid) async => _data(await ref.read(apiProvider).get('/payments/$uuid')));

final announcementsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (ref) async => _list(await ref.read(apiProvider).get('/announcements')));

final notificationsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
    (ref) async => _list(await ref.read(apiProvider).get('/notifications', q: {'page': 1})));

/// Contact details: live → cached on device → built-in fallback from `.env`.
final contactProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final signedIn = ref.watch(authProvider.select((a) => a.status == AuthStatus.signedIn));
  final prefs = await SharedPreferences.getInstance();
  final fallback = <String, dynamic>{
    'email': Env.fallbackEmail,
    'whatsapp': Env.fallbackWhatsapp,
    'whatsapp_message': '',
    'office_hours': '',
  };
  Map<String, dynamic> cached() {
    final raw = prefs.getString('contact');
    if (raw == null) return fallback;
    return {...fallback, ...Map<String, dynamic>.from(jsonDecode(raw) as Map)};
  }

  if (!signedIn) return cached(); // /contact needs a token today
  try {
    final c = _data(await ref.read(apiProvider).get('/contact'));
    await prefs.setString('contact', jsonEncode(c));
    return {...fallback, ...c};
  } catch (_) {
    return cached();
  }
});
