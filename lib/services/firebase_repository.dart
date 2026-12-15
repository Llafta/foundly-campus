import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_notification.dart';
import '../models/report.dart';
import 'matching.dart';
import 'repository.dart';

class FirebaseRepository implements Repository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  bool get isDemo => false;

  // ---------------- Auth ----------------

  AppUser? _map(User? u) {
    if (u == null) return null;

    final email = u.email ?? '';
    final dn = u.displayName?.trim() ?? '';

    return AppUser(
      uid: u.uid,
      name: dn.isNotEmpty ? dn : email.split('@').first,
      email: email,
    );
  }

  @override
  Stream<AppUser?> authChanges() => _auth.userChanges().map(_map);

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  @override
  Future<void> signUp(String name, String email, String password,
      {String role = 'Student'}) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      try {
        await cred.user!.updateDisplayName(name.trim());
        await _db.collection('users').doc(cred.user!.uid).set({
          'name': name.trim(),
          'email': email.trim(),
          'createdAt': FieldValue.serverTimestamp(),
          'role': role,
        });
      } catch (_) {
        // Best-effort rollback. If deletion fails, sign out and make the
        // partial account state explicit so the user can retry sign-in.
        try {
          await cred.user?.delete();
        } catch (_) {
          await _auth.signOut();
        }
        throw RepoException(
          'Account setup could not be completed. If you can sign in, retry or contact campus support.',
        );
      }
    } on FirebaseAuthException catch (e) {
      throw RepoException(_authMessage(e.code));
    }
  }

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw RepoException(_authMessage(e.code));
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    final normalizedEmail = email.trim();
    if (normalizedEmail.isEmpty) {
      throw RepoException('Enter your campus email first.');
    }
    try {
      await _auth.sendPasswordResetEmail(email: normalizedEmail);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        // Keep the response generic to avoid revealing registered addresses.
        return;
      }
      throw RepoException(_authMessage(e.code));
    } catch (_) {
      throw RepoException('Could not send the reset email. Please try again.');
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  String _authMessage(String code) {
    switch (code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Password is too weak (use at least 6 characters).';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not enabled in the Firebase console.';
      default:
        return 'Authentication failed ($code).';
    }
  }

  String _fbMessage(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Not allowed by the security rules.';
      case 'unavailable':
        return 'No connection to the server. Please try again.';
      default:
        return e.message ?? 'Database error (${e.code}).';
    }
  }

  // ---------------- Reports ----------------

  DateTime _ts(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();

  Report _fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? <String, dynamic>{};

    return Report(
      id: d.id,
      type: (m['type'] ?? '') as String,
      ownerUid: (m['ownerUid'] ?? '') as String,
      ownerName: (m['ownerName'] ?? '') as String,
      category: (m['category'] ?? '') as String,
      title: (m['title'] ?? '') as String,
      description: (m['description'] ?? '') as String,
      location: (m['location'] ?? '') as String,
      eventTime: _ts(m['eventTime']),
      status: (m['status'] ?? ReportStatus.open) as String,
      activeClaimId: (m['activeClaimId'] ?? '') as String,
      handoverNote: (m['handoverNote'] ?? '') as String,
      createdAt: _ts(m['createdAt']),
      lat: (m['lat'] as num?)?.toDouble(),
      lng: (m['lng'] as num?)?.toDouble(),
      imageLabels: ((m['imageLabels'] ?? const <dynamic>[]) as List)
          .map((e) => '$e')
          .toList(),
      photoThumb: (m['photoThumb'] ?? '') as String,
    );
  }

  @override
  Stream<List<Report>> watchReports() => _db
      .collection('reports')
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map((s) => s.docs.map(_fromDoc).toList());

  @override
  Stream<Report?> watchReport(String id) => _db
      .collection('reports')
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? _fromDoc(d) : null);

  @override
  Future<CreateResult> createReport(
    Report r, {
    String privateDetail = '',
    List<String> verificationQuestions = const [],
    List<String> verificationAnswers = const [],
  }) async {
    final u = currentUser;

    if (u == null) {
      throw RepoException('Please sign in first.');
    }

    // Stable for an identical submission, so a retry after an ambiguous
    // network result cannot create a second report (and earn URP twice).
    final ref = _db.collection('reports').doc(_reportIdFor(u.uid, r));
    final saved = Report(
      id: ref.id,
      type: r.type,
      ownerUid: u.uid,
      ownerName: u.name,
      category: r.category,
      title: r.title.trim(),
      description: r.description.trim(),
      location: r.location,
      eventTime: r.eventTime,
      status: ReportStatus.open,
      handoverNote: r.handoverNote.trim(),
      createdAt: DateTime.now(),
      lat: r.lat,
      lng: r.lng,
      imageLabels: r.imageLabels,
      photoThumb: r.photoThumb,
    );

    try {
      final existing = await ref.get();
      if (existing.exists) {
        throw RepoException('This report was already submitted.');
      }

      final matches = await findMatchesFor(saved);
      final batch = _db.batch();
      batch.set(ref, {
        'type': r.type,
        'ownerUid': u.uid,
        'ownerName': u.name,
        'category': r.category,
        'title': r.title.trim(),
        'description': r.description.trim(),
        'location': r.location,
        'eventTime': Timestamp.fromDate(r.eventTime),
        'status': ReportStatus.open,
        'handoverNote': r.handoverNote.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        // Optional extras (allowed by firestore.rules)
        if (r.lat != null && r.lng != null) ...{'lat': r.lat, 'lng': r.lng},
        if (r.imageLabels.isNotEmpty) 'imageLabels': r.imageLabels,
        if (r.photoThumb.isNotEmpty) 'photoThumb': r.photoThumb,
      });

      if (privateDetail.trim().isNotEmpty ||
          (r.type == ReportType.found &&
              verificationQuestions.length == 3 &&
              verificationAnswers.length == 3)) {
        batch.set(ref.collection('private').doc('info'), {
          if (privateDetail.trim().isNotEmpty) 'detail': privateDetail.trim(),
          if (r.type == ReportType.found &&
              verificationQuestions.length == 3 &&
              verificationAnswers.length == 3)
            'questions': verificationQuestions.map((v) => v.trim()).toList(),
          if (r.type == ReportType.found &&
              verificationQuestions.length == 3 &&
              verificationAnswers.length == 3)
            'answers':
                verificationAnswers.map((v) => v.trim().toLowerCase()).toList(),
        });
      }

      if (r.type == ReportType.found &&
          verificationQuestions.length == 3 &&
          verificationAnswers.length == 3) {
        batch.set(ref.collection('public').doc('verification'), {
          'questions': verificationQuestions.map((v) => v.trim()).toList(),
        });
      }

      // The report and its private detail are atomic. MATCH notifications are
      // written after that commit because each rule validates referenced
      // reports, and one large notification batch can exceed Rules' access-call
      // limit. A notification failure must not turn a saved report into a UI
      // creation failure.
      await batch.commit();

      var notified = 0;

      for (final m in matches) {
        final lostId = saved.isLost ? saved.id : m.report.id;
        final foundId = saved.isLost ? m.report.id : saved.id;
        final nid = '${m.report.ownerUid}_${lostId}_$foundId';

        try {
          await _db.collection('notifications').doc(nid).set({
            'recipientUid': m.report.ownerUid,
            'fromUid': u.uid,
            'fromName': '',
            'fromEmail': '',
            'type': NotificationType.match,
            'title': 'Possible match for your ${m.report.type} report',
            'body': 'A new ${saved.type} report "${saved.title}" at ${saved.location} may match '
                '"${m.report.title}" (score ${m.score}/100). This is only a candidate - '
                'verify ownership before any handover.',
            'reportId': m.report.id,
            'otherReportId': saved.id,
            'score': m.score,
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
          notified++;
        } catch (_) {
          // Keep the already-committed report successful; a retry with this
          // stable report ID cannot create a duplicate report/reward.
          continue;
        }
      }
      return CreateResult(ref.id, matches, notified);
    } on RepoException {
      rethrow;
    } on FirebaseException catch (e) {
      throw RepoException(_fbMessage(e));
    }
  }

  String _reportIdFor(String uid, Report r) {
    final canonical = jsonEncode([
      uid,
      r.type,
      // The caller creates this timestamp once per submission attempt. It
      // stays stable when the same Report is retried, while separating a new
      // report with otherwise identical fields.
      r.createdAt.microsecondsSinceEpoch,
      r.category,
      r.title.trim(),
      r.description.trim(),
      r.location,
      r.eventTime.millisecondsSinceEpoch,
      r.handoverNote.trim(),
      r.lat,
      r.lng,
      r.imageLabels,
      r.photoThumb,
    ]);
    return 'r${_sha256Hex(utf8.encode(canonical))}';
  }

  String _sha256Hex(List<int> input) {
    const k = <int>[
      0x428a2f98,
      0x71374491,
      0xb5c0fbcf,
      0xe9b5dba5,
      0x3956c25b,
      0x59f111f1,
      0x923f82a4,
      0xab1c5ed5,
      0xd807aa98,
      0x12835b01,
      0x243185be,
      0x550c7dc3,
      0x72be5d74,
      0x80deb1fe,
      0x9bdc06a7,
      0xc19bf174,
      0xe49b69c1,
      0xefbe4786,
      0x0fc19dc6,
      0x240ca1cc,
      0x2de92c6f,
      0x4a7484aa,
      0x5cb0a9dc,
      0x76f988da,
      0x983e5152,
      0xa831c66d,
      0xb00327c8,
      0xbf597fc7,
      0xc6e00bf3,
      0xd5a79147,
      0x06ca6351,
      0x14292967,
      0x27b70a85,
      0x2e1b2138,
      0x4d2c6dfc,
      0x53380d13,
      0x650a7354,
      0x766a0abb,
      0x81c2c92e,
      0x92722c85,
      0xa2bfe8a1,
      0xa81a664b,
      0xc24b8b70,
      0xc76c51a3,
      0xd192e819,
      0xd6990624,
      0xf40e3585,
      0x106aa070,
      0x19a4c116,
      0x1e376c08,
      0x2748774c,
      0x34b0bcb5,
      0x391c0cb3,
      0x4ed8aa4a,
      0x5b9cca4f,
      0x682e6ff3,
      0x748f82ee,
      0x78a5636f,
      0x84c87814,
      0x8cc70208,
      0x90befffa,
      0xa4506ceb,
      0xbef9a3f7,
      0xc67178f2,
    ];
    final h = <int>[
      0x6a09e667,
      0xbb67ae85,
      0x3c6ef372,
      0xa54ff53a,
      0x510e527f,
      0x9b05688c,
      0x1f83d9ab,
      0x5be0cd19,
    ];
    final bytes = List<int>.from(input)..add(0x80);
    while (bytes.length % 64 != 56) {
      bytes.add(0);
    }
    final bitLength = input.length * 8;
    for (var shift = 56; shift >= 0; shift -= 8) {
      bytes.add((bitLength >> shift) & 0xff);
    }

    int rotateRight(int value, int bits) =>
        ((value >> bits) | (value << (32 - bits))) & 0xffffffff;

    for (var offset = 0; offset < bytes.length; offset += 64) {
      final w = List<int>.filled(64, 0);
      for (var i = 0; i < 16; i++) {
        final j = offset + i * 4;
        w[i] = (bytes[j] << 24) |
            (bytes[j + 1] << 16) |
            (bytes[j + 2] << 8) |
            bytes[j + 3];
      }
      for (var i = 16; i < 64; i++) {
        final x = w[i - 15];
        final y = w[i - 2];
        final s0 = rotateRight(x, 7) ^ rotateRight(x, 18) ^ (x >> 3);
        final s1 = rotateRight(y, 17) ^ rotateRight(y, 19) ^ (y >> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
      }

      var a = h[0];
      var b = h[1];
      var c = h[2];
      var d = h[3];
      var e = h[4];
      var f = h[5];
      var g = h[6];
      var hh = h[7];
      for (var i = 0; i < 64; i++) {
        final sum1 =
            rotateRight(e, 6) ^ rotateRight(e, 11) ^ rotateRight(e, 25);
        final choice = (e & f) ^ ((~e) & g);
        final temp1 = (hh + sum1 + choice + k[i] + w[i]) & 0xffffffff;
        final sum0 =
            rotateRight(a, 2) ^ rotateRight(a, 13) ^ rotateRight(a, 22);
        final majority = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (sum0 + majority) & 0xffffffff;
        hh = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }
      h[0] = (h[0] + a) & 0xffffffff;
      h[1] = (h[1] + b) & 0xffffffff;
      h[2] = (h[2] + c) & 0xffffffff;
      h[3] = (h[3] + d) & 0xffffffff;
      h[4] = (h[4] + e) & 0xffffffff;
      h[5] = (h[5] + f) & 0xffffffff;
      h[6] = (h[6] + g) & 0xffffffff;
      h[7] = (h[7] + hh) & 0xffffffff;
    }
    return h.map((v) => v.toRadixString(16).padLeft(8, '0')).join();
  }

  @override
  Future<void> updateStatus(String reportId, String newStatus) async {
    if (newStatus == ReportStatus.resolved) {
      throw RepoException(
          'Complete an approved QR handover to resolve this report.');
    }
    if (newStatus == ReportStatus.matched) {
      throw RepoException('Verify an ownership claim to match this report.');
    }
    try {
      final reportRef = _db.collection('reports').doc(reportId);
      if (newStatus == ReportStatus.open) {
        final current = await reportRef.get();
        final data = current.data();
        if (data?['status'] == ReportStatus.matched &&
            ((data?['activeClaimId'] as String?) ?? '').isNotEmpty) {
          throw RepoException(
              'This report cannot be reopened while a verified claim is active.');
        }
      }
      await reportRef.update({
        'status': newStatus,
      });
    } on RepoException {
      rethrow;
    } on FirebaseException catch (e) {
      throw RepoException(_fbMessage(e));
    }
  }

  @override
  Future<List<MatchResult>> findMatchesFor(Report r) async {
    try {
      final snap = await _db
          .collection('reports')
          .where('type', isEqualTo: ReportType.opposite(r.type))
          .where('category', isEqualTo: r.category)
          .where('status', isEqualTo: ReportStatus.open)
          .limit(50)
          .get();

      return Matcher.findMatches(r, snap.docs.map(_fromDoc));
    } on FirebaseException catch (e) {
      throw RepoException(_fbMessage(e));
    }
  }

  @override
  Future<String?> getPrivateDetail(String reportId) async {
    try {
      final d = await _db
          .collection('reports')
          .doc(reportId)
          .collection('private')
          .doc('info')
          .get();

      return d.exists ? (d.data()?['detail'] as String?) : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<String>> getVerificationQuestions(String reportId) async {
    final user = currentUser;
    if (user == null) return const [];
    try {
      final report = await _db.collection('reports').doc(reportId).get();
      final data = report.data();
      if (data == null || data['type'] != ReportType.found) {
        return const [];
      }

      final reportRef = _db.collection('reports').doc(reportId);
      final publicRef = reportRef.collection('public').doc('verification');
      final publicQuestions = await publicRef.get();
      if (publicQuestions.exists) {
        return List<String>.from(
            publicQuestions.data()?['questions'] ?? const []);
      }

      // Older reports stored both prompts and answers in the owner-only doc.
      // Publish only the non-sensitive prompts when their owner opens details,
      // so existing OPEN/MATCHED reports can continue accepting claims safely.
      if (data['ownerUid'] != user.uid) return const [];
      final privateInfo =
          await reportRef.collection('private').doc('info').get();
      final legacyQuestions =
          List<String>.from(privateInfo.data()?['questions'] ?? const []);
      if (legacyQuestions.length != 3) return const [];
      if (data['status'] == ReportStatus.open ||
          data['status'] == ReportStatus.matched) {
        await publicRef.set({'questions': legacyQuestions});
      }
      return legacyQuestions;
    } on FirebaseException catch (e) {
      throw RepoException(_fbMessage(e));
    }
  }

  @override
  Future<List<String>> getVerificationAnswers(String reportId) async {
    final user = currentUser;
    if (user == null) return const [];
    try {
      if ((await _db.collection('reports').doc(reportId).get())
              .data()?['ownerUid'] !=
          user.uid) {
        return const [];
      }
      final d = await _db
          .collection('reports')
          .doc(reportId)
          .collection('private')
          .doc('info')
          .get();
      return List<String>.from(d.data()?['answers'] ?? const []);
    } on FirebaseException catch (e) {
      throw RepoException(_fbMessage(e));
    }
  }

  @override
  Future<void> saveVerificationQuestions(
      String reportId, List<String> questions, List<String> answers) async {
    if (questions.length != 3 ||
        answers.length != 3 ||
        [...questions, ...answers]
            .any((v) => v.trim().isEmpty || v.trim().length > 100)) {
      throw RepoException('Add three private questions and answers.');
    }
    try {
      final reportRef = _db.collection('reports').doc(reportId);
      final batch = _db.batch();
      batch.set(
        reportRef.collection('private').doc('info'),
        {
          'questions': questions.map((v) => v.trim()).toList(),
          'answers': answers.map((v) => v.trim().toLowerCase()).toList(),
        },
        SetOptions(merge: true),
      );
      batch.set(reportRef.collection('public').doc('verification'), {
        'questions': questions.map((v) => v.trim()).toList(),
      });
      await batch.commit();
    } on FirebaseException catch (e) {
      throw RepoException(_fbMessage(e));
    }
  }

  OwnershipClaim _claimFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return OwnershipClaim(
        id: doc.id,
        reportId: d['reportId'] ?? '',
        claimantUid: d['claimantUid'] ?? '',
        claimantName: d['claimantName'] ?? '',
        dropPointId: d['dropPointId'] ?? '',
        status: d['status'] ?? ClaimStatus.submitted,
        answers: List<String>.from(d['answers'] ?? const []),
        score: (d['score'] as num?)?.toInt() ?? 0,
        createdAt: _ts(d['createdAt']));
  }

  @override
  Stream<List<OwnershipClaim>> watchClaims(String reportId) {
    final user = currentUser;
    if (user == null) return Stream.value(const <OwnershipClaim>[]);
    return _db
        .collection('reports')
        .doc(reportId)
        .get()
        .asStream()
        .asyncExpand((report) {
      if (report.data()?['ownerUid'] == user.uid) {
        return _db
            .collection('claims')
            .where('reportId', isEqualTo: reportId)
            .snapshots()
            .map((s) => s.docs.map(_claimFromDoc).toList());
      }
      return _db
          .collection('claims')
          .where('reportId', isEqualTo: reportId)
          .where('claimantUid', isEqualTo: user.uid)
          .snapshots()
          .map((s) => s.docs.map(_claimFromDoc).toList());
    });
  }

  @override
  Future<String> submitClaim(
      Report report, List<String> answers, String dropPointId) async {
    final user = currentUser;
    if (user == null ||
        report.ownerUid == user.uid ||
        report.type != ReportType.found ||
        report.status != ReportStatus.open ||
        answers.length != 3 ||
        answers.any(
            (answer) => answer.trim().isEmpty || answer.trim().length > 100) ||
        !const {'security', 'library', 'reception'}.contains(dropPointId)) {
      throw RepoException('This claim cannot be submitted.');
    }
    final ref = _db.collection('claims').doc('${report.id}_${user.uid}');
    try {
      await _db.runTransaction((tx) async {
        final reportSnap =
            await tx.get(_db.collection('reports').doc(report.id));
        final reportData = reportSnap.data();
        if (reportData == null ||
            reportData['type'] != ReportType.found ||
            reportData['status'] != ReportStatus.open ||
            reportData['ownerUid'] == user.uid) {
          throw RepoException('Only open found reports can be claimed.');
        }
        if ((await tx.get(ref)).exists) {
          throw RepoException('You already submitted a claim.');
        }
        tx.set(ref, {
          'reportId': reportSnap.id,
          'claimantUid': user.uid,
          'claimantName': user.name,
          'answers': answers.map((v) => v.trim()).toList(),
          'dropPointId': dropPointId,
          'score': 0,
          'status': ClaimStatus.submitted,
          'createdAt': FieldValue.serverTimestamp()
        });
      });
      try {
        await _db
            .collection('notifications')
            .doc('${report.ownerUid}_claim_new_${ref.id}')
            .set({
          'recipientUid': report.ownerUid,
          'fromUid': user.uid,
          'fromName': user.name,
          'fromEmail': '',
          'type': NotificationType.claimNew,
          'title': 'Ownership claim received',
          'body': 'Open your found report to review the private answers.',
          'reportId': report.id,
          'otherReportId': ref.id,
          'score': 0,
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {/* Claim is saved; the report screen also shows it live. */}
      return ref.id;
    } on FirebaseException catch (e) {
      throw RepoException(_fbMessage(e));
    }
  }

  @override
  Future<void> reviewClaim(String claimId, bool accepted, int score) async {
    final user = currentUser;
    if (user == null) throw RepoException('Please sign in first.');
    if (score < 0 || score > 3) {
      throw RepoException('Verification score must be between 0 and 3.');
    }
    final claimRef = _db.collection('claims').doc(claimId);
    try {
      await _db.runTransaction((tx) async {
        final claim = await tx.get(claimRef);
        if (!claim.exists || claim.data()?['status'] != ClaimStatus.submitted) {
          throw RepoException('This claim can no longer be reviewed.');
        }
        final rid = claim.data()!['reportId'] as String;
        final reportRef = _db.collection('reports').doc(rid);
        final report = await tx.get(reportRef);
        if (report.data()?['ownerUid'] != user.uid) {
          throw RepoException('Only the report owner can review this claim.');
        }
        if (accepted &&
            (report.data()?['type'] != ReportType.found ||
                report.data()?['status'] != ReportStatus.open ||
                ((report.data()?['activeClaimId'] as String?) ?? '')
                    .isNotEmpty)) {
          throw RepoException('This report already has an active claim.');
        }
        final status = accepted ? ClaimStatus.verified : ClaimStatus.rejected;
        tx.update(claimRef, {'status': status, 'score': score});
        if (accepted) {
          tx.update(reportRef,
              {'status': ReportStatus.matched, 'activeClaimId': claimId});
        }
      });
    } on FirebaseException catch (e) {
      throw RepoException(_fbMessage(e));
    }
  }

  @override
  Future<String> getHandoverToken(String claimId) async {
    final user = currentUser;
    if (user == null) throw RepoException('Please sign in first.');
    final claimRef = _db.collection('claims').doc(claimId);
    final claim = await claimRef.get();
    final d = claim.data();
    if (d?['status'] != ClaimStatus.verified) {
      throw RepoException('Verify the claim before preparing handover.');
    }
    final reportRef = _db.collection('reports').doc(d!['reportId'] as String);
    final report = await reportRef.get();
    if (report.data()?['ownerUid'] != user.uid) {
      throw RepoException('Only the item holder can create the QR code.');
    }
    if ((report.data()?['activeClaimId'] as String?) != claimId) {
      throw RepoException('Only the verified active claim can be handed over.');
    }
    final tokenRef = reportRef.collection('private').doc('handover_$claimId');
    final existing = await tokenRef.get();
    final existingToken = existing.data()?['token'] as String?;
    if (existing.exists && existing.data()?['used'] == true) {
      throw RepoException('This handover code is invalid or already used.');
    }
    if (existingToken != null && existingToken.length == 48) {
      return existingToken;
    }
    final token = List.generate(
            24,
            (_) =>
                Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'))
        .join();
    await tokenRef.set({'token': token, 'used': false});
    return token;
  }

  @override
  Future<void> scanHandoverToken(String claimId, String token) async {
    try {
      final claimRef = _db.collection('claims').doc(claimId);
      final claim = await claimRef.get();
      final d = claim.data();
      if (d == null ||
          d['claimantUid'] != currentUser?.uid ||
          d['status'] != ClaimStatus.verified) {
        throw RepoException('This QR is invalid or expired.');
      }
      final rid = d['reportId'] as String;
      final report = await _db.collection('reports').doc(rid).get();
      if ((report.data()?['activeClaimId'] as String?) != claimId) {
        throw RepoException('This QR is invalid or expired.');
      }
      // Validate token against the stored one-time token before writing.
      // The Firestore rule enforces the same check server-side, but a
      // client-side check surfaces a clear error without a round-trip rejection.
      final tokenDoc = await _db
          .collection('reports')
          .doc(rid)
          .collection('private')
          .doc('handover_$claimId')
          .get();
      final stored = tokenDoc.data()?['token'] as String?;
      final used = tokenDoc.data()?['used'] as bool? ?? false;
      if (stored == null || stored != token || used) {
        throw RepoException('This QR is invalid or expired.');
      }
      await claimRef
          .update({'scannedToken': token, 'status': ClaimStatus.scanned});
    } on RepoException {
      rethrow;
    } on FirebaseException catch (e) {
      throw RepoException(_fbMessage(e));
    }
  }

  @override
  Future<void> completeHandover(String claimId) async {
    final user = currentUser;
    if (user == null) throw RepoException('Please sign in first.');
    final claimRef = _db.collection('claims').doc(claimId);
    try {
      await _db.runTransaction((tx) async {
        final claim = await tx.get(claimRef);
        if (!claim.exists || claim.data()?['status'] != ClaimStatus.scanned) {
          throw RepoException(
              'Scan the one-time QR code before completing handover.');
        }
        final d = claim.data()!;
        final reportRef = _db.collection('reports').doc(d['reportId']);
        final report = await tx.get(reportRef);
        if (report.data()?['ownerUid'] != user.uid) {
          throw RepoException('Only the item holder can confirm handover.');
        }
        if ((report.data()?['activeClaimId'] as String?) != claimId) {
          throw RepoException(
              'Only the verified active claim can be handed over.');
        }
        final tokenRef =
            reportRef.collection('private').doc('handover_$claimId');
        final token = await tx.get(tokenRef);
        if (token.data()?['used'] == true ||
            token.data()?['token'] != d['scannedToken']) {
          throw RepoException('This handover code is invalid or already used.');
        }
        tx.update(tokenRef, {'used': true});
        tx.update(claimRef, {
          'status': ClaimStatus.completed,
          'scannedToken': FieldValue.delete()
        });
        tx.update(reportRef, {'status': ReportStatus.resolved});
      });
    } on FirebaseException catch (e) {
      throw RepoException(_fbMessage(e));
    }
  }

  // ---------------- Notifications ----------------

  AppNotification _notificationFromDoc(
    DocumentSnapshot<Map<String, dynamic>> d,
  ) {
    final m = d.data() ?? <String, dynamic>{};

    return AppNotification(
      id: d.id,
      recipientUid: (m['recipientUid'] ?? '') as String,
      fromUid: (m['fromUid'] ?? '') as String,
      fromName: (m['fromName'] ?? '') as String,
      fromEmail: (m['fromEmail'] ?? '') as String,
      type: (m['type'] ?? '') as String,
      title: (m['title'] ?? '') as String,
      body: (m['body'] ?? '') as String,
      reportId: (m['reportId'] ?? '') as String,
      otherReportId: (m['otherReportId'] ?? '') as String,
      score: ((m['score'] ?? 0) as num).toInt(),
      read: m['type'] == NotificationType.claim
          ? true
          : (m['read'] ?? false) as bool,
      createdAt: _ts(m['createdAt']),
      claimStatus: (m['claimStatus'] ?? ClaimStatus.pending) as String,
    );
  }

  @override
  Stream<List<AppNotification>> watchNotifications() {
    final u = currentUser;

    if (u == null) {
      return Stream.value(const <AppNotification>[]);
    }

    return _db
        .collection('notifications')
        .where('recipientUid', isEqualTo: u.uid)
        .snapshots()
        .map((s) {
      final list = s.docs.map(_notificationFromDoc).toList();

      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return list;
    });
  }

  @override
  Future<void> markRead(String id) async {
    try {
      final ref = _db.collection('notifications').doc(id);
      final snapshot = await ref.get();
      if (!snapshot.exists ||
          snapshot.data()?['type'] == NotificationType.claim) {
        return;
      }
      await ref.update({'read': true});
    } on FirebaseException catch (e) {
      throw RepoException(_fbMessage(e));
    }
  }

  @override
  Future<void> markAllRead(List<String> ids) async {
    for (final id in ids) {
      await markRead(id);
    }
  }
}
