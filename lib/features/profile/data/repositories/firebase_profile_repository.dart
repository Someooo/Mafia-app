import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/player_profile.dart';
import '../../domain/repositories/profile_repository.dart';

class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    SharedPreferences? sharedPreferences,
  })  : _firebaseAuth = firebaseAuth,
        _firestore = firestore,
        _sharedPreferences = sharedPreferences;

  static const String defaultDisplayName = 'لاعب جديد';
  static const int maxDisplayNameLength = 20;

  static const String _uidCacheKey = 'obsidian_syndicate_profile_uid';
  static const String _nameCacheKey = 'obsidian_syndicate_profile_display_name';
  static const String _tagCacheKey = 'obsidian_syndicate_profile_player_tag';
  static const String _createdAtCacheKey =
      'obsidian_syndicate_profile_created_at';

  static const String _tagChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  final FirebaseAuth? _firebaseAuth;
  final FirebaseFirestore? _firestore;
  final SharedPreferences? _sharedPreferences;

  final StreamController<PlayerProfile> _profileController =
      StreamController<PlayerProfile>.broadcast();

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _firestoreSubscription;
  PlayerProfile? _latestProfile;

  FirebaseAuth? _resolveAuth() {
    if (_firebaseAuth != null) {
      return _firebaseAuth;
    }
    try {
      return FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  FirebaseFirestore? _resolveFirestore() {
    if (_firestore != null) {
      return _firestore;
    }
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  Future<SharedPreferences> _resolvePrefs() async {
    return _sharedPreferences ?? await SharedPreferences.getInstance();
  }

  static String validateAndNormalizeName(String rawName) {
    final String trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Display name cannot be empty.');
    }
    if (trimmed.runes.length > maxDisplayNameLength) {
      throw ArgumentError(
        'Display name cannot exceed $maxDisplayNameLength characters.',
      );
    }
    return trimmed;
  }

  static String generateCandidateTag([Random? random]) {
    final Random rng = random ?? Random.secure();
    final StringBuffer buffer = StringBuffer('MAF');
    for (int i = 0; i < 3; i++) {
      buffer.write(_tagChars[rng.nextInt(_tagChars.length)]);
    }
    return buffer.toString();
  }

  Future<String> _generateUniqueFirestoreTag(
    CollectionReference<Map<String, dynamic>> usersRef,
  ) async {
    final Random rng = Random.secure();
    for (int attempt = 0; attempt < 6; attempt++) {
      final String candidate = generateCandidateTag(rng);
      final QuerySnapshot<Map<String, dynamic>> existing = await usersRef
          .where('playerTag', isEqualTo: candidate)
          .limit(1)
          .get();
      if (existing.docs.isEmpty) {
        return candidate;
      }
    }
    final StringBuffer fallback = StringBuffer();
    for (int i = 0; i < 6; i++) {
      fallback.write(_tagChars[rng.nextInt(_tagChars.length)]);
    }
    return fallback.toString();
  }

  Future<PlayerProfile> _loadOrCreateCachedProfile({
    String? preferredUid,
    bool isOnline = false,
  }) async {
    final SharedPreferences prefs = await _resolvePrefs();
    final String uid =
        preferredUid ?? prefs.getString(_uidCacheKey) ?? _generateLocalUid();
    final String displayName =
        prefs.getString(_nameCacheKey) ?? defaultDisplayName;
    final String playerTag =
        prefs.getString(_tagCacheKey) ?? generateCandidateTag();
    final int? createdAtMillis = prefs.getInt(_createdAtCacheKey);
    final DateTime createdAt = createdAtMillis != null
        ? DateTime.fromMillisecondsSinceEpoch(createdAtMillis)
        : DateTime.now();

    final PlayerProfile profile = PlayerProfile(
      uid: uid,
      displayName: displayName,
      playerTag: playerTag,
      isOnline: isOnline,
      createdAt: createdAt,
    );
    await _cacheProfile(profile);
    return profile;
  }

  String _generateLocalUid() {
    final Random rng = Random.secure();
    final StringBuffer buffer = StringBuffer('local_');
    for (int i = 0; i < 16; i++) {
      buffer.write(_tagChars[rng.nextInt(_tagChars.length)]);
    }
    return buffer.toString();
  }

  Future<void> _cacheProfile(PlayerProfile profile) async {
    final SharedPreferences prefs = await _resolvePrefs();
    await prefs.setString(_uidCacheKey, profile.uid);
    await prefs.setString(_nameCacheKey, profile.displayName);
    await prefs.setString(_tagCacheKey, profile.playerTag);
    await prefs.setInt(
      _createdAtCacheKey,
      profile.createdAt.millisecondsSinceEpoch,
    );
    _latestProfile = profile;
    if (!_profileController.isClosed) {
      _profileController.add(profile);
    }
  }

  void _subscribeToUserDoc(
    DocumentReference<Map<String, dynamic>> docRef,
    String uid,
  ) {
    _firestoreSubscription?.cancel();
    _firestoreSubscription = docRef.snapshots().listen(
      (DocumentSnapshot<Map<String, dynamic>> snapshot) {
        final Map<String, dynamic>? data = snapshot.data();
        if (data == null) {
          return;
        }
        final PlayerProfile parsed = _mapDocToProfile(uid, data);
        unawaited(_cacheProfile(parsed));
      },
      onError: (_) {},
    );
  }

  PlayerProfile _mapDocToProfile(String uid, Map<String, dynamic> data) {
    final String rawName =
        (data['displayName'] as String?)?.trim() ?? defaultDisplayName;
    final String displayName =
        rawName.isEmpty ? defaultDisplayName : rawName;
    final String rawTag =
        (data['playerTag'] as String?)?.trim().toUpperCase() ?? '';
    final String playerTag =
        rawTag.length == 6 ? rawTag : generateCandidateTag();
    final bool isOnline = (data['isOnline'] as bool?) ?? true;
    final Object? rawCreatedAt = data['createdAt'];
    DateTime createdAt = DateTime.now();
    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is int) {
      createdAt = DateTime.fromMillisecondsSinceEpoch(rawCreatedAt);
    } else if (rawCreatedAt is String) {
      createdAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    }

    return PlayerProfile(
      uid: uid,
      displayName: displayName,
      playerTag: playerTag,
      isOnline: isOnline,
      createdAt: createdAt,
    );
  }

  @override
  Future<PlayerProfile> ensureAuthenticatedProfile() async {
    final FirebaseAuth? auth = _resolveAuth();
    final FirebaseFirestore? firestore = _resolveFirestore();

    if (auth == null || firestore == null) {
      return _loadOrCreateCachedProfile(isOnline: false);
    }

    try {
      User? user = auth.currentUser;
      if (user == null) {
        final UserCredential credential = await auth.signInAnonymously();
        user = credential.user;
      }

      if (user == null) {
        return _loadOrCreateCachedProfile(isOnline: false);
      }

      final String uid = user.uid;
      final CollectionReference<Map<String, dynamic>> usersRef =
          firestore.collection('users');
      final DocumentReference<Map<String, dynamic>> docRef = usersRef.doc(uid);
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await docRef.get();

      if (snapshot.exists && snapshot.data() != null) {
        final PlayerProfile existing =
            _mapDocToProfile(uid, snapshot.data()!).copyWith(isOnline: true);
        await docRef.set(
          <String, dynamic>{'isOnline': true},
          SetOptions(merge: true),
        );
        await _cacheProfile(existing);
        _subscribeToUserDoc(docRef, uid);
        return existing;
      }

      final SharedPreferences prefs = await _resolvePrefs();
      final String? cachedName = prefs.getString(_nameCacheKey);
      final String initialName =
          (cachedName != null && cachedName.trim().isNotEmpty)
              ? cachedName.trim()
              : defaultDisplayName;
      final String uniqueTag = await _generateUniqueFirestoreTag(usersRef);
      final DateTime now = DateTime.now();

      final PlayerProfile created = PlayerProfile(
        uid: uid,
        displayName: initialName,
        playerTag: uniqueTag,
        isOnline: true,
        createdAt: now,
      );

      await docRef.set(<String, dynamic>{
        'uid': created.uid,
        'displayName': created.displayName,
        'playerTag': created.playerTag,
        'isOnline': created.isOnline,
        'createdAt': Timestamp.fromDate(created.createdAt),
      });

      await _cacheProfile(created);
      _subscribeToUserDoc(docRef, uid);
      return created;
    } catch (_) {
      return _loadOrCreateCachedProfile(
        preferredUid: auth.currentUser?.uid,
        isOnline: false,
      );
    }
  }

  @override
  Future<PlayerProfile> updateDisplayName(String newName) async {
    final String normalizedName = validateAndNormalizeName(newName);
    final PlayerProfile current =
        _latestProfile ?? await _loadOrCreateCachedProfile();
    final PlayerProfile updated = current.copyWith(displayName: normalizedName);

    await _cacheProfile(updated);

    final FirebaseAuth? auth = _resolveAuth();
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String? activeUid = auth?.currentUser?.uid;

    if (firestore != null && activeUid != null) {
      try {
        await firestore.collection('users').doc(activeUid).set(
          <String, dynamic>{
            'uid': activeUid,
            'displayName': normalizedName,
            'playerTag': updated.playerTag,
            'isOnline': true,
          },
          SetOptions(merge: true),
        );
        final PlayerProfile synced = updated.copyWith(
          uid: activeUid,
          isOnline: true,
        );
        await _cacheProfile(synced);
        return synced;
      } catch (_) {
        return updated;
      }
    }

    return updated;
  }

  @override
  Stream<PlayerProfile> watchCurrentProfile() async* {
    if (_latestProfile != null) {
      yield _latestProfile!;
    }
    yield* _profileController.stream;
  }
}
