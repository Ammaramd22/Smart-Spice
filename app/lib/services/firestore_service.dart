import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.auctionId,
    this.isRead = false,
  });

  final String id;
  final String type;
  final String title;
  final String message;
  final DateTime? createdAt;
  final String? auctionId;
  final bool isRead;

  factory AppNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return AppNotification(
      id: doc.id,
      type: (data['type'] ?? 'general').toString(),
      title: (data['title'] ?? 'Notification').toString(),
      message: (data['message'] ?? '').toString(),
      auctionId: data['auctionId']?.toString(),
      isRead: (data['isRead'] as bool?) ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Firestore wrapper for auctions, user profiles, and in-app notifications.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _auctions =>
      _db.collection('auctions');

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  CollectionReference<Map<String, dynamic>> get _notifications =>
      _db.collection('notifications');

  /// Shows active auctions to everyone, plus ended auctions created by the
  /// current signed-in user.
  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> watchAuctions() {
    final user = _auth.currentUser;
    if (user == null) {
      return const Stream.empty();
    }

    final publicStream = _auctions
        .where('status', whereIn: ['scheduled', 'live'])
        .orderBy('updatedAt', descending: true)
        .snapshots();

    final mineStream = _auctions
        .where('creatorUid', isEqualTo: user.uid)
        .orderBy('updatedAt', descending: true)
        .snapshots();

    late final StreamController<List<QueryDocumentSnapshot<Map<String, dynamic>>>> controller;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? publicSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? mineSub;

    QuerySnapshot<Map<String, dynamic>>? latestPublic;
    QuerySnapshot<Map<String, dynamic>>? latestMine;

    void emitMerged() {
      final map = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
      for (final doc in latestPublic?.docs ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[]) {
        map[doc.id] = doc;
      }
      for (final doc in latestMine?.docs ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[]) {
        map[doc.id] = doc;
      }
      final docs = map.values.toList()
        ..sort((a, b) {
          final aTs = a.data()['updatedAt'];
          final bTs = b.data()['updatedAt'];
          final aMs = aTs is Timestamp ? aTs.millisecondsSinceEpoch : 0;
          final bMs = bTs is Timestamp ? bTs.millisecondsSinceEpoch : 0;
          return bMs.compareTo(aMs);
        });
      controller.add(docs);
    }

    controller = StreamController<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      onListen: () {
        publicSub = publicStream.listen(
          (snap) {
            latestPublic = snap;
            emitMerged();
          },
          onError: controller.addError,
        );
        mineSub = mineStream.listen(
          (snap) {
            latestMine = snap;
            emitMerged();
          },
          onError: controller.addError,
        );
      },
      onCancel: () async {
        await publicSub?.cancel();
        await mineSub?.cancel();
      },
    );

    return controller.stream;
  }

  Stream<List<AppNotification>> watchMyNotifications() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _notifications
        .where('userUid', isEqualTo: user.uid)
        .snapshots()
        .map((snap) {
          final items = snap.docs
              .map(AppNotification.fromDoc)
              .toList()
            ..sort((a, b) {
              final aMs = a.createdAt?.millisecondsSinceEpoch ?? 0;
              final bMs = b.createdAt?.millisecondsSinceEpoch ?? 0;
              return bMs.compareTo(aMs);
            });
          return items;
        });
  }

  Stream<int> watchUnreadNotificationCount() {
    return watchMyNotifications().map(
      (items) => items.where((n) => !n.isRead).length,
    );
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _notifications.doc(notificationId).update({
      'isRead': true,
      'readAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> upsertCurrentUserProfile({
    required String displayName,
    required String phone,
    required String district,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Not logged in');
    }

    await _users.doc(user.uid).set({
      'email': user.email,
      'displayName': displayName.trim(),
      'phone': phone.trim(),
      'district': district.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>?> getCurrentUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final doc = await _users.doc(user.uid).get();
    return doc.data();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>?> watchCurrentUserProfile() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _users.doc(user.uid).snapshots();
  }

  Future<void> seedIfEmpty() async {
    final snap = await _auctions.limit(1).get();
    if (snap.docs.isNotEmpty) return;

    final now = DateTime.now();
    await createAuction(
      title: 'Cinnamon Grade A',
      unit: 'kg',
      startPrice: 4200,
      reservePrice: 5000,
      bidIncrement: 100,
      startAt: now.subtract(const Duration(minutes: 1)),
      endAt: now.add(const Duration(hours: 1)),
    );
  }

  Future<void> createAuction({
    required String title,
    required String unit,
    required num startPrice,
    required num reservePrice,
    required num bidIncrement,
    required DateTime startAt,
    required DateTime endAt,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Not logged in');
    }

    final status = DateTime.now().isBefore(startAt) ? 'scheduled' : 'live';

    await _auctions.add({
      'title': title.trim(),
      'unit': unit.trim(),
      'startPrice': startPrice,
      'currentBid': startPrice,
      'reservePrice': reservePrice,
      'bidIncrement': bidIncrement,
      'startAt': Timestamp.fromDate(startAt),
      'endAt': Timestamp.fromDate(endAt),
      'status': status,
      'creatorUid': user.uid,
      'creatorEmail': user.email,
      'highestBidderUid': null,
      'winnerUid': null,
      'winningBid': null,
      'winnerContact': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<bool> placeBid({
    required String auctionId,
    required num newBid,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final auctionRef = _auctions.doc(auctionId);
    final bidRef = auctionRef.collection('bids').doc();

    return _db.runTransaction<bool>((tx) async {
      final doc = await tx.get(auctionRef);
      if (!doc.exists) return false;

      final data = doc.data() ?? <String, dynamic>{};
      final status = (data['status'] as String?) ?? 'live';
      if (status == 'ended') return false;

      final startAt = (data['startAt'] as Timestamp?)?.toDate();
      final endAt = (data['endAt'] as Timestamp?)?.toDate();
      final now = DateTime.now();
      if (startAt != null && now.isBefore(startAt)) return false;
      if (endAt != null && now.isAfter(endAt)) return false;

      var nextStatus = status;
      if (status == 'scheduled' && startAt != null && !now.isBefore(startAt)) {
        nextStatus = 'live';
      }
      if (nextStatus != 'live') return false;

      final current = (data['currentBid'] as num?) ?? 0;
      final inc = (data['bidIncrement'] as num?) ?? 1;
      if (newBid < current + inc) return false;

      final previousBidderUid = data['highestBidderUid'] as String?;
      final title = (data['title'] ?? 'your auction').toString();

      tx.update(auctionRef, {
        'status': nextStatus,
        'currentBid': newBid,
        'highestBidderUid': user.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      tx.set(bidRef, {
        'amount': newBid,
        'bidderUid': user.uid,
        'bidderEmail': user.email,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (previousBidderUid != null && previousBidderUid != user.uid) {
        final notificationRef = _notifications.doc();
        tx.set(notificationRef, {
          'userUid': previousBidderUid,
          'type': 'outbid',
          'title': 'You were outbid',
          'message': 'Another bidder placed a higher bid on $title.',
          'auctionId': auctionId,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      return true;
    });
  }

  Future<void> finalizeIfEnded({required String auctionId}) async {
    final auctionRef = _auctions.doc(auctionId);

    await _db.runTransaction<void>((tx) async {
      final doc = await tx.get(auctionRef);
      if (!doc.exists) return;

      final data = doc.data() ?? <String, dynamic>{};
      final status = (data['status'] as String?) ?? 'live';
      if (status == 'ended') return;

      final endAt = (data['endAt'] as Timestamp?)?.toDate();
      if (endAt == null || DateTime.now().isBefore(endAt)) return;

      final currentBid = (data['currentBid'] as num?) ?? 0;
      final reserve = (data['reservePrice'] as num?) ?? 0;
      final topUid = data['highestBidderUid'] as String?;
      final title = (data['title'] ?? 'Auction item').toString();
      final creatorUid = data['creatorUid'] as String?;

      if (currentBid >= reserve && topUid != null) {
        final winnerSnap = await tx.get(_users.doc(topUid));
        final winnerData = winnerSnap.data() ?? <String, dynamic>{};

        tx.update(auctionRef, {
          'status': 'ended',
          'winnerUid': topUid,
          'winningBid': currentBid,
          'winnerContact': {
            'displayName': winnerData['displayName'],
            'phone': winnerData['phone'],
            'email': winnerData['email'],
            'district': winnerData['district'],
          },
          'updatedAt': FieldValue.serverTimestamp(),
        });

        final winnerNotificationRef = _notifications.doc();
        tx.set(winnerNotificationRef, {
          'userUid': topUid,
          'type': 'auction_win',
          'title': 'You won the auction',
          'message': 'You won $title with a bid of LKR $currentBid.',
          'auctionId': auctionId,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });

        if (creatorUid != null) {
          final sellerNotificationRef = _notifications.doc();
          tx.set(sellerNotificationRef, {
            'userUid': creatorUid,
            'type': 'winner_ready',
            'title': 'Winner contact available',
            'message': 'The winner details for $title are now available.',
            'auctionId': auctionId,
            'isRead': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      } else {
        tx.update(auctionRef, {
          'status': 'ended',
          'winnerUid': null,
          'winningBid': null,
          'winnerContact': null,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (creatorUid != null) {
          final noSaleNotificationRef = _notifications.doc();
          tx.set(noSaleNotificationRef, {
            'userUid': creatorUid,
            'type': 'auction_closed',
            'title': 'Auction closed without sale',
            'message': '$title ended without meeting the reserve price.',
            'auctionId': auctionId,
            'isRead': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
    });
  }
}
