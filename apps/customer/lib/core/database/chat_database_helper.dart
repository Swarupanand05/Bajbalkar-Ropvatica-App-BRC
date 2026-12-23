import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../features/chat/models/message_model.dart';

/// SQLite Local-First database helper.
/// Caches conversations, messages, and maintains an offline outbox queue
/// so farmers can read chats without internet and messages queue reliably.
class ChatDatabaseHelper {
  static final ChatDatabaseHelper instance = ChatDatabaseHelper._internal();
  static Database? _database;

  ChatDatabaseHelper._internal();

  Future<Database?> get database async {
    if (_database != null) return _database;
    try {
      _database = await _initDatabase();
      return _database;
    } catch (_) {
      return null;
    }
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'ropvatika_chat_local.db');

    return await openDatabase(
      path,
      version: 8,
      onConfigure: (db) async {
        await db.execute('PRAGMA journal_mode = WAL');
        await db.execute('PRAGMA synchronous = NORMAL');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          try { await db.execute('ALTER TABLE messages ADD COLUMN isViewOnce INTEGER DEFAULT 0'); } catch (_) {}
          try { await db.execute('ALTER TABLE messages ADD COLUMN isOpened INTEGER DEFAULT 0'); } catch (_) {}
        }
        if (oldVersion < 3) {
          try { await db.execute('ALTER TABLE messages ADD COLUMN expires_at TEXT'); } catch (_) {}
        }
        if (oldVersion < 4) {
          try { await db.execute('ALTER TABLE outbox ADD COLUMN localFilePath TEXT'); } catch (_) {}
        }
        if (oldVersion < 5) {
          try { await db.execute('ALTER TABLE messages ADD COLUMN replyTo TEXT'); } catch (_) {}
        }
        if (oldVersion < 6) {
          try {
            await db.execute(
              'CREATE INDEX IF NOT EXISTS idx_msg_starred ON messages (isStarred, createdAt DESC)'
            );
          } catch (_) {}
        }
        if (oldVersion < 7) {
          try {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS phone_contacts (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                phone TEXT NOT NULL,
                normalizedPhone TEXT NOT NULL,
                isRegistered INTEGER DEFAULT 0,
                userId TEXT,
                avatarKey TEXT,
                role TEXT,
                about TEXT,
                isOnline INTEGER DEFAULT 0,
                lastSeenAt TEXT,
                lastSyncedAt TEXT
              )
            ''');
            await db.execute('CREATE INDEX IF NOT EXISTS idx_phone_contacts_norm ON phone_contacts (normalizedPhone)');
          } catch (_) {}
        }
        if (oldVersion < 8) {
          try { await db.execute('ALTER TABLE messages ADD COLUMN isKept INTEGER DEFAULT 0'); } catch (_) {}
        }
      },
      onCreate: (db, version) async {
        // 1. Conversations table
        await db.execute('''
          CREATE TABLE conversations (
            id TEXT PRIMARY KEY,
            type TEXT,
            title TEXT,
            avatarKey TEXT,
            lastMessageText TEXT,
            lastMessageTime TEXT,
            unreadCount INTEGER,
            isOnline INTEGER
          )
        ''');

        // 2. Messages table
        await db.execute('''
          CREATE TABLE messages (
            id TEXT PRIMARY KEY,
            clientMessageId TEXT,
            conversationId TEXT,
            senderId TEXT,
            type INTEGER,
            text TEXT,
            mediaStorageKey TEXT,
            mediaFileName TEXT,
            mediaMimeType TEXT,
            mediaSize INTEGER,
            audioDurationSeconds INTEGER,
            latitude REAL,
            longitude REAL,
            locationAddress TEXT,
            contactName TEXT,
            contactPhone TEXT,
            replyTo TEXT,
            deliveryStatus TEXT,
            reactions TEXT,
            isStarred INTEGER,
            isEdited INTEGER,
            isDeleted INTEGER,
            isForwarded INTEGER,
            isViewOnce INTEGER DEFAULT 0,
            isOpened INTEGER DEFAULT 0,
            isKept INTEGER DEFAULT 0,
            expires_at TEXT,
            createdAt TEXT
          )
        ''');

        await db.execute('CREATE INDEX idx_msg_conv ON messages (conversationId, createdAt DESC)');
        await db.execute('CREATE INDEX idx_msg_starred ON messages (isStarred, createdAt DESC)');

        // 3. Offline Outbox table
        await db.execute('''
          CREATE TABLE outbox (
            clientMessageId TEXT PRIMARY KEY,
            conversationId TEXT,
            payloadJson TEXT,
            localFilePath TEXT,
            attempts INTEGER DEFAULT 0,
            createdAt TEXT
          )
        ''');

        // 4. Synchronized Phone Contacts table
        await db.execute('''
          CREATE TABLE IF NOT EXISTS phone_contacts (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            phone TEXT NOT NULL,
            normalizedPhone TEXT NOT NULL,
            isRegistered INTEGER DEFAULT 0,
            userId TEXT,
            avatarKey TEXT,
            role TEXT,
            about TEXT,
            isOnline INTEGER DEFAULT 0,
            lastSeenAt TEXT,
            lastSyncedAt TEXT
          )
        ''');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_phone_contacts_norm ON phone_contacts (normalizedPhone)');
      },
    );
  }

  // ── Conversations ─────────────────────────────────────────────────

  Future<void> saveConversations(List<ConversationSummary> convs) async {
    final db = await database;
    if (db == null) return;
    final batch = db.batch();
    for (final c in convs) {
      batch.insert(
        'conversations',
        {
          'id': c.id,
          'type': c.type,
          'title': c.title,
          'avatarKey': c.avatarKey,
          'lastMessageText': c.lastMessageText,
          'lastMessageTime': c.lastMessageTime?.toIso8601String(),
          'unreadCount': c.unreadCount,
          'isOnline': c.isOnline ? 1 : 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<ConversationSummary>> getCachedConversations() async {
    final db = await database;
    if (db == null) return [];
    final rows = await db.query('conversations', orderBy: 'lastMessageTime DESC');
    return rows.map((r) => ConversationSummary(
      id: r['id'] as String,
      type: (r['type'] as String?) ?? 'Direct',
      title: (r['title'] as String?) ?? 'Chat',
      avatarKey: r['avatarKey'] as String?,
      lastMessageText: r['lastMessageText'] as String?,
      lastMessageTime: r['lastMessageTime'] != null ? DateTime.tryParse(r['lastMessageTime'] as String) : null,
      unreadCount: (r['unreadCount'] as int?) ?? 0,
      isOnline: (r['isOnline'] as int?) == 1,
    )).toList();
  }

  // ── Messages ──────────────────────────────────────────────────────

  Future<void> saveMessages(List<ChatMessage> msgs) async {
    final db = await database;
    if (db == null) return;
    final batch = db.batch();
    for (final m in msgs) {
      batch.insert(
        'messages',
        {
          'id': m.id,
          'clientMessageId': m.clientMessageId,
          'conversationId': m.conversationId,
          'senderId': m.senderId,
          'type': m.type.index,
          'text': m.text,
          'mediaStorageKey': m.mediaStorageKey,
          'mediaFileName': m.mediaFileName,
          'mediaMimeType': m.mediaMimeType,
          'mediaSize': m.mediaSize,
          'audioDurationSeconds': m.audioDurationSeconds,
          'latitude': m.latitude,
          'longitude': m.longitude,
          'locationAddress': m.locationAddress,
          'contactName': m.contactName,
          'contactPhone': m.contactPhone,
          'replyTo': m.replyTo != null ? jsonEncode(m.replyTo!.toJson()) : null,
          'deliveryStatus': m.deliveryStatus,
          'reactions': jsonEncode(m.reactions),
          'isStarred': m.isStarred ? 1 : 0,
          'isEdited': m.isEdited ? 1 : 0,
          'isDeleted': m.isDeleted ? 1 : 0,
          'isForwarded': m.isForwarded ? 1 : 0,
          'isViewOnce': m.isViewOnce ? 1 : 0,
          'isOpened': m.isOpened ? 1 : 0,
          'isKept': m.isKept ? 1 : 0,
          'expires_at': m.expiresAt?.toIso8601String(),
          'createdAt': m.createdAt.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<ChatMessage>> getCachedMessages(String convId) async {
    final db = await database;
    if (db == null) return [];
    final rows = await db.query(
      'messages',
      where: 'conversationId = ?',
      whereArgs: [convId],
      orderBy: 'createdAt DESC',
      limit: 100,
    );

    return rows.map((r) {
      List<String> reactions = [];
      try {
        if (r['reactions'] != null) {
          final decoded = jsonDecode(r['reactions'] as String);
          if (decoded is List) reactions = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}

      ReplyReference? replyTo;
      if (r['replyTo'] != null) {
        try {
          final decoded = jsonDecode(r['replyTo'] as String);
          if (decoded is Map<String, dynamic>) {
            replyTo = ReplyReference.fromJson(decoded);
          }
        } catch (_) {}
      }

      final typeIdx = (r['type'] as int?) ?? 0;
      final type = (typeIdx >= 0 && typeIdx < ChatMessageType.values.length)
          ? ChatMessageType.values[typeIdx]
          : ChatMessageType.text;

      return ChatMessage(
        id: r['id'] as String,
        clientMessageId: (r['clientMessageId'] as String?) ?? '',
        conversationId: r['conversationId'] as String,
        senderId: (r['senderId'] as String?) ?? '',
        type: type,
        text: r['text'] as String?,
        mediaStorageKey: r['mediaStorageKey'] as String?,
        mediaFileName: r['mediaFileName'] as String?,
        mediaMimeType: r['mediaMimeType'] as String?,
        mediaSize: r['mediaSize'] as int?,
        audioDurationSeconds: r['audioDurationSeconds'] as int?,
        latitude: r['latitude'] as double?,
        longitude: r['longitude'] as double?,
        locationAddress: r['locationAddress'] as String?,
        contactName: r['contactName'] as String?,
        contactPhone: r['contactPhone'] as String?,
        replyTo: replyTo,
        deliveryStatus: (r['deliveryStatus'] as String?) ?? 'Sent',
        reactions: reactions,
        isStarred: (r['isStarred'] as int?) == 1,
        isEdited: (r['isEdited'] as int?) == 1,
        isDeleted: (r['isDeleted'] as int?) == 1,
        isForwarded: (r['isForwarded'] as int?) == 1,
        isViewOnce: (r['isViewOnce'] as int?) == 1,
        isOpened: (r['isOpened'] as int?) == 1,
        isKept: (r['isKept'] as int?) == 1,
        expiresAt: r['expires_at'] != null ? DateTime.tryParse(r['expires_at'] as String) : null,
        createdAt: DateTime.tryParse(r['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
    }).toList();
  }

  /// Delete all messages whose expires_at < now, unless they are kept in chat.
  Future<void> deleteExpiredMessages() async {
    final db = await database;
    if (db == null) return;
    final nowIso = DateTime.now().toIso8601String();
    try {
      await db.delete(
        'messages',
        where: "expires_at IS NOT NULL AND expires_at < ? AND (isKept IS NULL OR isKept = 0)",
        whereArgs: [nowIso],
      );
    } catch (e) {
      debugPrint('[ChatDatabaseHelper] deleteExpiredMessages error: $e');
    }
  }

  Future<void> updateMessageKept(String messageId, bool isKept) async {
    final db = await database;
    if (db == null) return;
    try {
      await db.update(
        'messages',
        {'isKept': isKept ? 1 : 0},
        where: 'id = ?',
        whereArgs: [messageId],
      );
    } catch (_) {}
  }

  Future<void> updateViewOnceOpened(String messageId) async {
    final db = await database;
    if (db == null) return;
    try {
      await db.update(
        'messages',
        {'isOpened': 1},
        where: 'id = ?',
        whereArgs: [messageId],
      );
    } catch (_) {}
  }

  // ── Offline Outbox ────────────────────────────────────────────────

  Future<void> enqueueOutbox({
    required String clientMessageId,
    required String conversationId,
    required Map<String, dynamic> payload,
    String? localFilePath,
  }) async {
    final db = await database;
    if (db == null) return;
    await db.insert(
      'outbox',
      {
        'clientMessageId': clientMessageId,
        'conversationId': conversationId,
        'payloadJson': jsonEncode(payload),
        'localFilePath': localFilePath,
        'attempts': 0,
        'createdAt': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getPendingOutbox() async {
    final db = await database;
    if (db == null) return [];
    return await db.query('outbox', orderBy: 'createdAt ASC');
  }

  Future<void> removeOutbox(String clientMessageId) async {
    final db = await database;
    if (db == null) return;
    await db.delete('outbox', where: 'clientMessageId = ?', whereArgs: [clientMessageId]);
  }

  Future<void> deleteConversation(String conversationId) async {
    final db = await database;
    if (db == null) return;
    await db.delete('conversations', where: 'id = ?', whereArgs: [conversationId]);
    await db.delete('messages', where: 'conversationId = ?', whereArgs: [conversationId]);
    await db.delete('outbox', where: 'conversationId = ?', whereArgs: [conversationId]);
  }

  Future<void> clearConversationMessages(String conversationId) async {
    final db = await database;
    if (db == null) return;
    await db.delete('messages', where: 'conversationId = ?', whereArgs: [conversationId]);
    await db.update(
      'conversations',
      {
        'lastMessageText': '',
        'unreadCount': 0,
      },
      where: 'id = ?',
      whereArgs: [conversationId],
    );
  }

  Future<void> updateMessageText(String messageId, String newText) async {
    final db = await database;
    if (db == null) return;
    await db.update(
      'messages',
      {
        'text': newText,
        'isEdited': 1,
      },
      where: 'id = ?',
      whereArgs: [messageId],
    );
  }

  Future<List<ChatMessage>> getStarredMessages() async {
    final db = await database;
    if (db == null) return [];
    final rows = await db.query(
      'messages',
      where: 'isStarred = 1',
      orderBy: 'createdAt DESC',
    );
    return rows.map((r) {
      List<String> reactions = [];
      try {
        if (r['reactions'] != null) {
          final decoded = jsonDecode(r['reactions'] as String);
          if (decoded is List) reactions = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}

      final typeIdx = (r['type'] as int?) ?? 0;
      final type = (typeIdx >= 0 && typeIdx < ChatMessageType.values.length)
          ? ChatMessageType.values[typeIdx]
          : ChatMessageType.text;

      return ChatMessage(
        id: r['id'] as String,
        clientMessageId: (r['clientMessageId'] as String?) ?? '',
        conversationId: r['conversationId'] as String,
        senderId: (r['senderId'] as String?) ?? '',
        type: type,
        text: r['text'] as String?,
        mediaStorageKey: r['mediaStorageKey'] as String?,
        mediaFileName: r['mediaFileName'] as String?,
        mediaMimeType: r['mediaMimeType'] as String?,
        mediaSize: r['mediaSize'] as int?,
        audioDurationSeconds: r['audioDurationSeconds'] as int?,
        latitude: r['latitude'] as double?,
        longitude: r['longitude'] as double?,
        locationAddress: r['locationAddress'] as String?,
        contactName: r['contactName'] as String?,
        contactPhone: r['contactPhone'] as String?,
        deliveryStatus: (r['deliveryStatus'] as String?) ?? 'Sent',
        reactions: reactions,
        isStarred: true,
        isEdited: (r['isEdited'] as int?) == 1,
        isDeleted: (r['isDeleted'] as int?) == 1,
        isForwarded: (r['isForwarded'] as int?) == 1,
        createdAt: DateTime.tryParse(r['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
    }).toList();
  }

  Future<void> markAllConversationsRead() async {
    final db = await database;
    if (db == null) return;
    await db.update(
      'conversations',
      {'unreadCount': 0},
    );
  }

  /// Wipes all local conversations, messages, and offline outbox items.
  /// Called when user explicitly skips backup restore or starts a fresh session.
  Future<void> clearAllData() async {
    final db = await database;
    if (db == null) return;
    await db.delete('messages');
    await db.delete('conversations');
    await db.delete('outbox');
    await db.delete('phone_contacts');
  }

  // ── Phone Contacts ───────────────────────────────────────────────

  Future<void> savePhoneContacts(List<Map<String, dynamic>> contacts) async {
    final db = await database;
    if (db == null || contacts.isEmpty) return;

    final batch = db.batch();
    final now = DateTime.now().toIso8601String();
    for (final c in contacts) {
      final normPhone = (c['normalizedPhone'] ?? c['phone'] ?? '').toString();
      if (normPhone.isEmpty) continue;
      final id = (c['id'] ?? normPhone).toString();
      batch.insert(
        'phone_contacts',
        {
          'id': id,
          'name': (c['name'] ?? '').toString(),
          'phone': (c['phone'] ?? '').toString(),
          'normalizedPhone': normPhone,
          'isRegistered': (c['isRegistered'] == true || c['isRegistered'] == 1) ? 1 : 0,
          'userId': c['userId']?.toString(),
          'avatarKey': c['avatarKey']?.toString(),
          'role': c['role']?.toString(),
          'about': c['about']?.toString(),
          'isOnline': (c['isOnline'] == true || c['isOnline'] == 1) ? 1 : 0,
          'lastSeenAt': c['lastSeenAt']?.toString(),
          'lastSyncedAt': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> getPhoneContacts({bool registeredOnly = false}) async {
    final db = await database;
    if (db == null) return [];

    final where = registeredOnly ? 'isRegistered = 1' : null;
    final res = await db.query(
      'phone_contacts',
      where: where,
      orderBy: 'isRegistered DESC, name ASC',
    );
    return res;
  }

  Future<List<Map<String, dynamic>>> searchPhoneContacts(String query) async {
    final db = await database;
    if (db == null) return [];

    final clean = query.trim();
    if (clean.isEmpty) return getPhoneContacts();

    return await db.query(
      'phone_contacts',
      where: 'name LIKE ? OR phone LIKE ? OR normalizedPhone LIKE ?',
      whereArgs: ['%$clean%', '%$clean%', '%$clean%'],
      orderBy: 'isRegistered DESC, name ASC',
    );
  }

  Future<void> saveSingleContact({
    required String name,
    required String phone,
    required String normalizedPhone,
    bool isRegistered = false,
    String? userId,
    String? role,
    String? about,
  }) async {
    final db = await database;
    if (db == null) return;

    await db.insert(
      'phone_contacts',
      {
        'id': normalizedPhone,
        'name': name,
        'phone': phone,
        'normalizedPhone': normalizedPhone,
        'isRegistered': isRegistered ? 1 : 0,
        'userId': userId,
        'role': role,
        'about': about,
        'lastSyncedAt': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}

