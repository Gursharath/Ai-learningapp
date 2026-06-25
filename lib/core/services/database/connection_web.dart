import 'package:drift/drift.dart';
import 'package:drift/web.dart';

QueryExecutor openConnection() {
  return WebDatabase('learnflow_db');
}

QueryExecutor openInMemoryConnection() {
  return WebDatabase('learnflow_in_memory');
}
