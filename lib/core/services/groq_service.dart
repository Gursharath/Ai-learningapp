import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants/constants.dart';
import 'storage_service.dart';

class GroqService {
  final http.Client _client;

  GroqService({http.Client? client}) : _client = client ?? http.Client();

  // Helper to determine if we are in mock mode
  bool get _isMock => AppConstants.isMockMode;

  // Retrieve preferred model from Storage
  String get _currentModel => StorageService().preferredModel;

  /// Get direct completion
  Future<String> getChatCompletion(
    List<Map<String, String>> messages, {
    String? model,
    double temperature = 0.7,
    int? maxTokens,
  }) async {
    final activeModel = model ?? _currentModel;

    if (_isMock) {
      await Future.delayed(const Duration(seconds: 1));
      return _generateMockResponse(messages, activeModel);
    }

    try {
      final response = await _client.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${AppConstants.groqApiKey}',
        },
        body: jsonEncode({
          'model': activeModel,
          'messages': messages,
          'temperature': temperature,
          if (maxTokens != null) 'max_tokens': maxTokens,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return data['choices'][0]['message']['content'] ?? '';
      } else {
        throw Exception('Groq API Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      debugPrint('Groq request failed: $e. Falling back to mock.');
      return _generateMockResponse(messages, activeModel);
    }
  }

  /// Get streaming completion
  Stream<String> getChatCompletionStream(
    List<Map<String, String>> messages, {
    String? model,
    double temperature = 0.7,
  }) async* {
    final activeModel = model ?? _currentModel;

    if (_isMock) {
      final mockText = _generateMockResponse(messages, activeModel);
      final words = mockText.split(' ');
      for (var i = 0; i < words.length; i++) {
        await Future.delayed(Duration(milliseconds: 30 + (i % 3 == 0 ? 50 : 10)));
        yield words[i] + (i < words.length - 1 ? ' ' : '');
      }
      return;
    }

    final request = http.Request(
      'POST',
      Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
    );
    request.headers.addAll({
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${AppConstants.groqApiKey}',
    });
    request.body = jsonEncode({
      'model': activeModel,
      'messages': messages,
      'temperature': temperature,
      'stream': true,
    });

    try {
      final response = await _client.send(request);
      if (response.statusCode != 200) {
        throw Exception('Groq Stream Error: ${response.statusCode}');
      }

      // Parse the stream of lines
      final stream = response.stream.transform(utf8.decoder).transform(const LineSplitter());
      await for (final line in stream) {
        if (line.isEmpty) continue;
        if (!line.startsWith('data: ')) continue;
        
        final dataStr = line.substring(6).trim();
        if (dataStr == '[DONE]') break;

        try {
          final data = jsonDecode(dataStr);
          final choice = data['choices'][0];
          final delta = choice['delta'];
          if (delta != null && delta['content'] != null) {
            yield delta['content'] as String;
          }
        } catch (_) {
          // Skip invalid JSON lines
        }
      }
    } catch (e) {
      debugPrint('Stream failure: $e. Using local mock generator.');
      final mockText = _generateMockResponse(messages, activeModel);
      for (final chunk in mockText.split(' ')) {
        await Future.delayed(const Duration(milliseconds: 40));
        yield '$chunk ';
      }
    }
  }

  // Generates high-fidelity mock responses for learning, depending on prompt patterns
  String _generateMockResponse(List<Map<String, String>> messages, String model) {
    final lastMessage = messages.last['content']?.toLowerCase() ?? '';
    final modelNote = '\n\n*(Powered by mock simulator of ${model.toUpperCase()})*';

    // Check system prompt for specialized AI Notes prompts
    final systemMessageMap = messages.firstWhere(
      (m) => m['role'] == 'system',
      orElse: () => <String, String>{},
    );
    final systemContent = systemMessageMap['content'] ?? '';
    final systemContentLower = systemContent.toLowerCase();

    if (systemContentLower.contains('course generation agent') || systemContentLower.contains('mini-course')) {
      // Clean course topic name from the prompt context
      final topicIndex = systemContent.indexOf('about the topic "');
      String topicName = 'Custom Topic';
      if (topicIndex != -1) {
        final startIdx = topicIndex + 'about the topic "'.length;
        final endIdx = systemContent.indexOf('"', startIdx);
        if (endIdx != -1) {
          topicName = systemContent.substring(startIdx, endIdx);
        }
      }
      final titleIndex = systemContent.indexOf('with the title "');
      String titleName = 'Custom Course';
      if (titleIndex != -1) {
        final startIdx = titleIndex + 'with the title "'.length;
        final endIdx = systemContent.indexOf('"', startIdx);
        if (endIdx != -1) {
          titleName = systemContent.substring(startIdx, endIdx);
        }
      }

      return '''
{
  "title": "$titleName",
  "description": "Comprehensive generated syllabus for mastering $topicName.",
  "category": "Custom AI Courses",
  "image_url": "https://images.unsplash.com/photo-1516321318423-f06f85e504b3?w=500",
  "lessons": [
    {
      "title": "1.1 Introduction to $titleName Foundations",
      "module_name": "Module 1: Foundations of $topicName",
      "content_markdown": "### Foundations of $topicName\\n\\nWelcome to the foundational chapter. Modularity and predictability are key to mastering this topic.\\n\\n- **Abstraction**: Hiding low-level implementation details behind interfaces.\\n- **Encapsulation**: Guarding data states from direct external modifications.\\n\\n> **Key Takeaway**: Establishing a firm understanding of the basics sets a strong foundation for scaling complex logic workflows.\\n\\nThis introductory subdivision serves as an educational walkthrough. For instance, when beginning with $topicName, one must grasp that all downstream structures depend directly on these foundations. Take your time to review the core paradigms before moving on.",
      "order_index": 1
    },
    {
      "title": "1.2 Core structures and rules of $titleName",
      "module_name": "Module 1: Foundations of $topicName",
      "content_markdown": "### Core structures of $topicName\\n\\nIn this second subdivision, we deep dive into the primary structural components and rules of **$topicName**.\\n\\n- **Scope Boundaries**: Variables should only be declared in active scope blocks.\\n- **Data Modularity**: Keep structures separated into individual logical units.\\n\\n> **Key Takeaway**: Consistent variable declarations prevent compiler confusion and memory leaks.\\n\\nWe implement these rules to guarantee that as applications grow in size, components do not overlap or conflict. Consistent declarations ensure that other team members can easily read and extend your work.",
      "order_index": 2
    },
    {
      "title": "2.1 Control flow and practical execution of $titleName",
      "module_name": "Module 2: Advanced Topics",
      "content_markdown": "### Control flow and branching\\n\\nMastering execution branches allows designing highly reactive, dynamic systems.\\n\\n- **Branch Isolation**: Ensure all logical branches are mutually exclusive.\\n- **Defensive Error Handling**: Catch and resolve exceptions at logical borders.\\n\\n> **Key Takeaway**: Predictable branching patterns make code trace analysis straightforward.\\n\\nA robust implementation ensures that if one component fails, the rest of the application remains isolated. Testing branching statements is a critical phase of validation.",
      "order_index": 3
    },
    {
      "title": "2.2 Advanced performance and optimization of $titleName",
      "module_name": "Module 2: Advanced Topics",
      "content_markdown": "### Performance optimization\\n\\nFinally, we cover optimization techniques for production environments.\\n\\n- **Lazy Loading**: Initialize resources only when they are requested by users.\\n- **Local Caching**: Store expensive queries inside key-value stores (e.g. Hive) to reduce database overhead.\\n\\n> **Key Takeaway**: Regular performance profiling identifies execution bottlenecks early.\\n\\nFollowing these practices ensures high-performance execution. Always document design decisions and keep performance objectives aligned with standard user flows.",
      "order_index": 4
    }
  ]
}
''';
    }

    if (systemContentLower.contains('notes editor') || systemContentLower.contains('format')) {
      return '''
# Formatted Study Notes: Concept Mastery

This structured guide optimizes the raw notes provided. It covers definitions, core theoretical rules, and best practices.

---

## 1. Core Principles & Definitions
- **Foundational Concepts**: Separation of concerns and single-responsibility structures are central to mastery.
- **State Integrity**: Keep system modifications predictable and localized to clear boundaries.

> **Key Rule**: Maintain simple declarations. Do not write nested logic structures or redundant checks.

## 2. Advanced Implementations & Examples
Here is a standardized logic workflow:
```dart
class OptimizedNode<T> {
  final String id;
  final T data;
  
  OptimizedNode(this.id, this.data);
}
```

## 3. Best Practices
* **Perform Profiling**: Regularly monitor the complexity of operations.
* **Cache Results**: Cache expensive operations locally inside key-value stores (e.g. Hive).
$modelNote''';
    }

    if (systemContentLower.contains('summarization') || systemContentLower.contains('summarize')) {
      return '''
### 📝 Bullet Summary: Key Takeaways

* **Core Modularity**: Partitioning complex workflows into smaller, isolated components improves testability and ease of maintenance.
* **Control Flows**: Establishing unidirectional control flow ensures predictability and simplifies tracing state changes during execution.
* **Performance Rule**: Caching expensive remote API calls and utilizing lazy initialization are the most critical practices for scaling systems.
$modelNote''';
    }

    if (systemContentLower.contains('task extraction') || systemContentLower.contains('action items')) {
      return '''
### ✅ Action Items Checklist

- [ ] **Review Foundations**: Read the primary definitions and summarize the core principles in under 3 sentences.
- [ ] **Write Test Suites**: Implement at least 3 unit tests verifying the correctness of the logical edge cases.
- [ ] **Optimize Iterations**: Locate and refactor any nested loops or synchronous blocking commands.
- [ ] **Deploy Sandbox**: Create local config scripts to isolate the development environment from production.
$modelNote''';
    }

    if (systemContentLower.contains('quiz generator') || systemContentLower.contains('mcqs')) {
      return '''
1. **What is the primary benefit of modular application architecture?**
   - A) Increases memory overhead
   - B) Makes code harder to read
   - C) Promotes concern isolation and easier testing
   - D) Requires database migrations
   *Correct: C. Explanation: Separating code into modules isolates changes and allows targeted testing.*

2. **Why is caching expensive queries locally highly recommended?**
   - A) It guarantees server crashes
   - B) It reduces network latency and API charges
   - C) It is required for SQL compilation
   - D) It formats syntax errors
   *Correct: B. Explanation: Local cache reads avoid hitting the remote database, saving resources and network speed.*

3. **What does Single Responsibility Principle (SRP) imply?**
   - A) A class should have only one reason to change
   - B) A variable can only be read once
   - C) A function must return an integer
   - D) A database can only hold one table
   *Correct: A. Explanation: SRP states a module or class should serve one single actor or distinct function.*
$modelNote''';
    }

    // If the system prompt has grounded context, use it to simulate grounded generation
    if (systemMessageMap.isNotEmpty && systemContent.contains('Retrieved Context:')) {
      final systemContentVal = systemMessageMap['content'] ?? '';
      if (systemContentVal.contains('Source:') && !systemContentVal.contains('Retrieved Context:\n\n')) {
        final contextStartIndex = systemContentVal.indexOf('Retrieved Context:');
        final retrievedContext = systemContentVal.substring(contextStartIndex);
        
        return '''
### 🔍 Grounded AI Response
Based on your uploaded reference documents:

${retrievedContext.replaceAll('Retrieved Context:', '').trim()}

*(Grounded answer synthesized from your uploaded PDF notes).*
$modelNote''';
      } else {
        return '''
I couldn't find any relevant context in your uploaded notes to answer the question: "$lastMessage" directly. 

Based on general concepts:
Make sure your notes contain terms matching your search (like "Clean Architecture" or "Riverpod") and are fully uploaded.

Try uploading a relevant PDF note to ground this answer!
$modelNote''';
      }
    }

    if (lastMessage.contains('quiz') || lastMessage.contains('question')) {
      return '''
Here is an adaptive quiz generated based on your learning request:

1. **Which data structure uses the LIFO (Last In First Out) principle?**
   - A) Queue
   - B) Stack
   - C) Binary Tree
   - D) Hash Map
   *Correct: B. Explanation: Stacks insert and remove elements from the same end, satisfying Last In First Out.*

2. **In Clean Architecture, which layer contains the core Business Rules?**
   - A) Presentation Layer
   - B) Data Layer
   - C) Entities/Domain Layer
   - D) Frameworks Layer
   *Correct: C. Explanation: The Domain Layer is the innermost circle containing entities and business logic, independent of external frameworks.*
$modelNote''';
    }

    if (lastMessage.contains('plan') || lastMessage.contains('schedule')) {
      return '''
Here is your optimized AI study plan:

### 🗓️ Daily LearnFlow Schedule
* **Session 1 (Morning - 45 mins)**: Core concept walkthrough and reading (Domain entities & services).
* **Session 2 (Midday - 30 mins)**: AI Tutor Chat and context clarification.
* **Session 3 (Evening - 45 mins)**: Quick Quiz testing & spaced repetition flashcard deck revision (Boxes 1 & 2).

### 🏆 Weekly Milestones
- **Monday-Wednesday**: Dive deep into Flutter Clean Architecture.
- **Thursday-Friday**: Vector DB setup & chunk retrieve workflows.
- **Saturday**: Full Mock Exam & Motivated recap.
$modelNote''';
    }

    if (lastMessage.contains('explain') || lastMessage.contains('what is') || lastMessage.contains('how does')) {
      return '''
### 🧠 AI Tutor Concept Explanation

Let's break down this topic into easy-to-understand parts:

1. **The Core Principle**: Think of this concept like an assembly line. Each component has one distinct responsibility, ensuring that if one part breaks, the entire factory doesn't shut down.
2. **Real-world Analogy**:
   - *The UI (Frontend)* is like the waiter taking orders.
   - *The API/Services* is like the kitchen preparing meals.
   - *The Database (Supabase)* is the pantry storage.
3. **Code Implementation Example**:
```dart
// Standard implementation pattern
class ConceptService {
  final ApiClient client;
  ConceptService(this.client);

  Future<void> execute() async {
    final rawData = await client.fetch();
    process(rawData);
  }
}
```

Do you want me to expand on the coding sample or generate a flashcard for this topic?
$modelNote''';
    }

    return '''
Hello! I am your **LearnFlow AI Tutor** (running model: **$model**). 

I can help you:
1. Explain complex computer science/engineering subjects.
2. Run vector searches on your uploaded notes and PDFs.
3. Generate practice quizzes (MCQs and Fill-in-the-blanks) dynamically.
4. Auto-generate study cards for spaced repetition.

What subject are we mastering today?
$modelNote''';
  }
}
