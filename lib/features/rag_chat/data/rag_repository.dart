import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:drift/drift.dart';
import '../../../core/models/models.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/services/embedding_service.dart';
import '../../../core/services/database.dart';
import 'package:uuid/uuid.dart';

class RagRepository {
  final SupabaseService _supabaseService;
  final StorageService _storageService;
  final EmbeddingService _embeddingService;

  RagRepository({
    SupabaseService? supabaseService,
    StorageService? storageService,
    EmbeddingService? embeddingService,
  })  : _supabaseService = supabaseService ?? SupabaseService(),
        _storageService = storageService ?? StorageService(),
        _embeddingService = embeddingService ?? EmbeddingService();

  Future<List<RagDocument>> getDocuments() async {
    final db = _storageService.database;

    Future<List<RagDocument>> getLocalDocuments() async {
      final rows = await (db.select(db.ragDocuments)
            ..orderBy([
              (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)
            ]))
          .get();
      return rows.map((r) => RagDocument(
        id: r.id,
        userId: r.userId,
        name: r.name,
        fileType: r.fileType,
        fileUrl: r.fileUrl,
        fileSize: r.fileSize,
        status: r.status,
        createdAt: r.createdAt,
      )).toList();
    }

    if (_supabaseService.useMockMode) {
      return getLocalDocuments();
    }

    try {
      final userId = _supabaseService.currentUserId;
      if (userId == null) return getLocalDocuments();

      final response = await _supabaseService.client
          .from('documents')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final List<dynamic> data = response;
      final docs = data.map((e) => RagDocument.fromJson(e)).toList();

      // Cache locally
      await db.transaction(() async {
        for (var d in docs) {
          await db.into(db.ragDocuments).insertOnConflictUpdate(
            LocalRagDocument(
              id: d.id,
              userId: d.userId,
              name: d.name,
              fileType: d.fileType,
              fileUrl: d.fileUrl,
              fileSize: d.fileSize,
              status: d.status,
              createdAt: d.createdAt,
            ),
          );
        }
      });

      return docs;
    } catch (e) {
      debugPrint('Error getting documents: $e. Falling back to local cache.');
      return getLocalDocuments();
    }
  }

  /// Upload, parse, chunk, and embed a document
  Future<RagDocument> processDocument(String name, String content, String fileType, int size) async {
    final userId = _supabaseService.currentUserId ?? 'mock-user-123';
    final docId = const Uuid().v4();
    final db = _storageService.database;

    final doc = RagDocument(
      id: docId,
      userId: userId,
      name: name,
      fileType: fileType,
      fileSize: size,
      status: 'completed',
      createdAt: DateTime.now(),
    );

    // Save document record to SQLite database
    await db.into(db.ragDocuments).insertOnConflictUpdate(
      LocalRagDocument(
        id: doc.id,
        userId: doc.userId,
        name: doc.name,
        fileType: doc.fileType,
        fileUrl: doc.fileUrl,
        fileSize: doc.fileSize,
        status: doc.status,
        createdAt: doc.createdAt,
      ),
    );

    if (!_supabaseService.useMockMode) {
      try {
        await _supabaseService.client.from('documents').insert(doc.toJson());
      } catch (e) {
        debugPrint('Error inserting document record to Supabase: $e');
      }
    }

    // Perform sliding window chunking
    final chunks = _chunkText(content);
    final List<DocumentChunk> docChunks = [];

    for (var i = 0; i < chunks.length; i++) {
      final chunkText = chunks[i];
      final embedding = await _embeddingService.getEmbedding(chunkText);
      
      final chunk = DocumentChunk(
        id: const Uuid().v4(),
        documentId: docId,
        userId: userId,
        content: chunkText,
        embedding: embedding,
        metadata: {'chunk_index': i, 'source_name': name},
      );
      docChunks.add(chunk);
    }

    // Save chunks to SQLite database
    await db.transaction(() async {
      for (var c in docChunks) {
        await db.into(db.documentChunks).insertOnConflictUpdate(
          LocalDocumentChunk(
            id: c.id,
            documentId: c.documentId,
            userId: c.userId,
            content: c.content,
            embedding: c.embedding,
            metadata: c.metadata,
          ),
        );
      }
    });

    if (!_supabaseService.useMockMode) {
      try {
        await _supabaseService.client.from('document_chunks').insert(
          docChunks.map((c) => c.toJson()).toList()
        );
      } catch (e) {
        debugPrint('Error inserting document chunks to Supabase: $e');
      }
    }

    return doc;
  }

  /// Queries the vector database for matching semantic text chunks
  Future<List<Map<String, dynamic>>> querySimilarChunks(String queryText, {int matchCount = 3}) async {
    final userId = _supabaseService.currentUserId ?? 'mock-user-123';
    final queryVector = await _embeddingService.getEmbedding(queryText);
    final db = _storageService.database;

    if (_supabaseService.useMockMode) {
      final rows = await (db.select(db.documentChunks)..where((t) => t.userId.equals(userId))).get();
      final allChunks = rows.map((r) => DocumentChunk(
        id: r.id,
        documentId: r.documentId,
        userId: r.userId,
        content: r.content,
        embedding: r.embedding,
        metadata: r.metadata,
      )).toList();
      
      final List<Map<String, dynamic>> scored = [];

      for (var chunk in allChunks) {
        if (chunk.embedding == null) continue;
        final score = _calculateCosineSimilarity(queryVector, chunk.embedding!);
        
        if (score >= 0.15) {
          scored.add({
            'content': chunk.content,
            'metadata': chunk.metadata,
            'similarity': score,
          });
        }
      }

      scored.sort((a, b) => (b['similarity'] as double).compareTo(a['similarity'] as double));
      final results = scored.take(matchCount).toList();

      if (results.isEmpty) {
        return _localKeywordFallback(queryText, matchCount);
      }
      return results;
    }

    try {
      final response = await _supabaseService.client.rpc(
        'match_document_chunks',
        params: {
          'query_embedding': queryVector,
          'match_threshold': 0.15,
          'match_count': matchCount,
          'filter_user_id': userId,
        },
      );

      final List<dynamic> data = response;
      final results = data.map((e) => Map<String, dynamic>.from(e)).toList();

      if (results.isEmpty) {
        debugPrint('Similarity RPC returned 0 results. Falling back to local keyword scanner.');
        return _localKeywordFallback(queryText, matchCount);
      }
      return results;
    } catch (e) {
      debugPrint('Similarity RPC failed: $e. Falling back to local keyword scanning.');
      return _localKeywordFallback(queryText, matchCount);
    }
  }

  List<String> _chunkText(String text, {int chunkSize = 800, int overlap = 150}) {
    if (text.length <= chunkSize) return [text];
    
    final List<String> chunks = [];
    int start = 0;

    while (start < text.length) {
      int end = start + chunkSize;
      if (end > text.length) {
        end = text.length;
      }
      chunks.add(text.substring(start, end));
      start += chunkSize - overlap;
    }

    return chunks;
  }

  double _calculateCosineSimilarity(List<double> v1, List<double> v2) {
    if (v1.length != v2.length) return 0.0;
    
    double dotProduct = 0.0;
    double norm1 = 0.0;
    double norm2 = 0.0;

    for (int i = 0; i < v1.length; i++) {
      dotProduct += v1[i] * v2[i];
      norm1 += v1[i] * v1[i];
      norm2 += v2[i] * v2[i];
    }

    if (norm1 == 0.0 || norm2 == 0.0) return 0.0;
    return dotProduct / (sqrt(norm1) * sqrt(norm2));
  }

  // Real keyword token scanning fallback when vector search fails or returns 0 results
  Future<List<Map<String, dynamic>>> _localKeywordFallback(String query, int limit) async {
    try {
      final userId = _supabaseService.currentUserId ?? 'mock-user-123';
      final db = _storageService.database;
      
      final rows = await (db.select(db.documentChunks)..where((t) => t.userId.equals(userId))).get();
      List<DocumentChunk> allChunks = rows.map((r) => DocumentChunk(
        id: r.id,
        documentId: r.documentId,
        userId: r.userId,
        content: r.content,
        embedding: r.embedding,
        metadata: r.metadata,
      )).toList();
      
      if (allChunks.isEmpty && !_supabaseService.useMockMode) {
        try {
          final response = await _supabaseService.client
              .from('document_chunks')
              .select()
              .eq('user_id', userId);
          final List<dynamic> data = response;
          allChunks = data.map((e) => DocumentChunk.fromJson(e)).toList();
        } catch (dbErr) {
          debugPrint('Error loading document chunks from Supabase inside keyword fallback: $dbErr');
        }
      }
      
      if (allChunks.isEmpty) return [];

      // Tokenize query words
      final queryWords = query
          .toLowerCase()
          .replaceAll(RegExp(r'[^\w\s]'), '')
          .split(RegExp(r'\s+'))
          .where((w) => w.length > 2)
          .toList();
      
      if (queryWords.isEmpty) {
        return allChunks.take(limit).map((c) => {
          'content': c.content,
          'metadata': c.metadata,
          'similarity': 0.5,
        }).toList();
      }

      final List<Map<String, dynamic>> scored = [];
      
      for (var chunk in allChunks) {
        final contentLower = chunk.content.toLowerCase();
        int matches = 0;
        
        for (var word in queryWords) {
          if (contentLower.contains(word)) {
            matches++;
          }
        }
        
        if (matches > 0) {
          final similarity = matches / queryWords.length;
          scored.add({
            'content': chunk.content,
            'metadata': chunk.metadata,
            'similarity': similarity,
          });
        }
      }

      scored.sort((a, b) => (b['similarity'] as double).compareTo(a['similarity'] as double));
      
      if (scored.isNotEmpty) {
        return scored.take(limit).toList();
      }
      
      // Complete fallback: return first user chunks
      return allChunks.take(limit).map((c) => {
        'content': c.content,
        'metadata': c.metadata,
        'similarity': 0.1,
      }).toList();
    } catch (e) {
      debugPrint('Local keyword fallback failed: $e');
      return [];
    }
  }

  /// Deletes a document and all associated chunks
  Future<void> deleteDocument(String docId) async {
    final db = _storageService.database;

    // Delete document from local Drift SQLite.
    // Relational ON DELETE CASCADE auto-removes all documentChunks referencing this document.
    await (db.delete(db.ragDocuments)..where((t) => t.id.equals(docId))).go();

    if (!_supabaseService.useMockMode) {
      try {
        await _supabaseService.client.from('document_chunks').delete().eq('document_id', docId);
        await _supabaseService.client.from('documents').delete().eq('id', docId);
      } catch (e) {
        debugPrint('Error deleting document from Supabase: $e');
      }
    }
  }
}
