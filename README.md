<div align="center">

<br/>

```
██╗     ███████╗ █████╗ ██████╗ ███╗   ██╗███████╗██╗      ██████╗ ██╗    ██╗     █████╗ ██╗
██║     ██╔════╝██╔══██╗██╔══██╗████╗  ██║██╔════╝██║     ██╔═══██╗██║    ██║    ██╔══██╗██║
██║     █████╗  ███████║██████╔╝██╔██╗ ██║█████╗  ██║     ██║   ██║██║ █╗ ██║    ███████║██║
██║     ██╔══╝  ██╔══██║██╔══██╗██║╚██╗██║██╔══╝  ██║     ██║   ██║██║███╗██║    ██╔══██║██║
███████╗███████╗██║  ██║██║  ██║██║ ╚████║██║     ███████╗╚██████╔╝╚███╔███╔╝    ██║  ██║██║
╚══════╝╚══════╝╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═══╝╚═╝     ╚══════╝ ╚═════╝  ╚══╝╚══╝     ╚═╝  ╚═╝╚═╝
```

**An AI-powered, offline-first learning platform that adapts to *you*.**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter)](https://flutter.dev)
[![Supabase](https://img.shields.io/badge/Supabase-pgvector-3ECF8E?style=flat-square&logo=supabase)](https://supabase.com)
[![Groq](https://img.shields.io/badge/Groq-LLaMA_3.3_70B-F55036?style=flat-square)](https://groq.com)
[![License](https://img.shields.io/badge/License-MIT-purple?style=flat-square)](./LICENSE)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen?style=flat-square)](./CONTRIBUTING.md)

</div>

---

## What is LearnFlow AI?

LearnFlow AI is a **personalized study platform** that combines multi-agent AI, spaced-repetition science, and RAG-powered document search — all in a beautiful Flutter app that works **completely offline**.

You bring the curiosity. LearnFlow brings the intelligence.

---

## ✨ Features

### 🧠 Multi-Agent AI Orchestrator
Routes your questions to specialized AI agents — a Knowledge Agent that cites your own documents, a Motivation Agent that checks your streak, a Quiz Agent that grades responses, and a Revision Agent that hunts your weakest flashcards.

### 🃏 Spaced Repetition Flashcards
Full Leitner box system (boxes 1–5). Correct answers promote cards up; wrong answers send them back to Box 1. Auto-generate entire decks from any topic using Groq. Features interactive 3D card flip animations.

### 📄 RAG Document Chat
Upload a PDF or text file, and chat with it. Your document is chunked, embedded with `all-MiniLM-L6-v2` (384 dimensions), and stored in pgvector. Falls back to keyword matching when offline.

### 📝 Adaptive Quiz Engine
Select a topic + difficulty → Groq generates a fresh MCQ set with rationale for every answer. Earn 20 XP per correct answer. Difficulty actually adapts.

### 🎙️ Vocal Mock Interviews
Pick a role (Flutter Engineer, Data Scientist, etc.), answer questions out loud, and get scored on Accuracy, Communication, and Confidence by a Recruiter agent.

### 🎬 Video Researcher
Input an educational topic → get a structured breakdown: summary, concept map, curated YouTube links, and reference docs. Turn a 2-hour lecture into a 5-minute guide.

### 🗓️ Study Planner + Pomodoro
Define your exam date, subjects, and daily availability. Groq generates a weekly schedule with Pomodoro blocks. Sessions are logged and visualized as weekly charts.

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────┐
│                     Flutter Frontend                     │
│  Riverpod (state)  ·  GoRouter (nav)  ·  Drift (SQLite) │
└───────────────────────────┬─────────────────────────────┘
                            │
          ┌─────────────────┼─────────────────┐
          ▼                 ▼                 ▼
   ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐
   │ Groq API    │  │  Supabase   │  │  HuggingFace    │
   │ LLaMA 3.3   │  │ PostgreSQL  │  │  all-MiniLM-L6  │
   │ 70B         │  │ + pgvector  │  │  384d embeddings│
   └─────────────┘  └─────────────┘  └─────────────────┘
```

**Clean Architecture** · Feature-first folder structure · Offline-first with mock mode fallback

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| **Frontend** | Flutter / Dart, `flutter_riverpod`, `go_router` |
| **Local DB** | Drift (SQLite), Hive (key-value) |
| **Backend** | Supabase (PostgreSQL + RLS + Realtime) |
| **Vector Store** | pgvector (`vector(384)`, HNSW index, cosine distance) |
| **LLM** | Groq API — `llama-3.3-70b-versatile`, Llama 4 Scout, Qwen 3 |
| **Embeddings** | HuggingFace Inference API — `all-MiniLM-L6-v2` |
| **Charts** | `fl_chart` |
| **Animations** | `flutter_animate` |
| **Voice** | `flutter_tts` + `speech_to_text` |

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK `>=3.0.0`
- Dart `>=3.0.0`
- A [Supabase](https://supabase.com) project
- A [Groq API](https://console.groq.com) key
- A [HuggingFace](https://huggingface.co/settings/tokens) inference token

### Installation

```bash
# 1. Clone the repo
git clone https://github.com/your-username/learnflow-ai.git
cd learnflow-ai

# 2. Install dependencies
flutter pub get

# 3. Set up environment variables
cp .env.example .env
# Fill in your keys (see below)

# 4. Run the database migrations
# Apply supabase/schema.sql to your Supabase project

# 5. Launch
flutter run
```

### Environment Variables

```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key
GROQ_API_KEY=your-groq-key
HUGGINGFACE_API_KEY=your-hf-token
```

> **No keys? No problem.** LearnFlow runs in **Mock Mode** automatically when credentials are missing — full app functionality using local SQLite only.

---

## 🗄️ Database Setup

Run `supabase/schema.sql` against your Supabase project. This creates all tables, Row Level Security policies, the pgvector extension, the HNSW index, and the two PL/pgSQL trigger functions.

The semantic search RPC (`match_document_chunks`) is included and uses cosine similarity:

```sql
-- Similarity search over your document chunks
SELECT * FROM match_document_chunks(
  query_embedding  => '[0.12, 0.34, ...]'::vector(384),
  match_threshold  => 0.7,
  match_count      => 5,
  filter_user_id   => auth.uid()
);
```

---

## 📁 Project Structure

```
lib/
├── core/
│   ├── services/          # GroqService, EmbeddingService, VoiceService, ...
│   ├── database/          # Drift database & DAOs
│   └── router/            # GoRouter + RouterNotifier
├── features/
│   ├── agentic_ai/        # Multi-agent orchestrator
│   ├── flashcards/        # Leitner spaced repetition
│   ├── rag_chat/          # Document upload + vector chat
│   ├── quiz/              # Adaptive MCQ engine
│   ├── mock_interview/    # Vocal interview simulator
│   ├── video_researcher/  # Video-to-study-guide pipeline
│   └── study_planner/     # Scheduler + Pomodoro
└── main.dart

supabase/
└── schema.sql             # Full DB schema, RLS policies, triggers, pgvector
```

---

## 🤖 AI Agents

| Agent | Trigger | What it does |
|---|---|---|
| `KnowledgeAgent` | `KNOWLEDGE` intent | Semantic search over your docs, cites sources |
| `MotivationAgent` | `MOTIVATION` intent | Reads your streak + level, sends encouragement |
| `QuizAgent` | Quiz submission | Grades MCQ answers with detailed explanations |
| `RevisionAgent` | Weak card review | Scans Leitner boxes 1 & 2, surfaces gaps |

Intent classification is handled by Groq before dispatch — zero manual routing.

---

## 🔒 Security

- **Row Level Security** on every Supabase table: `auth.uid() = user_id`
- API keys never stored client-side in production — use `--dart-define` or a secrets manager
- pgvector queries are always scoped to the authenticated user's `filter_user_id`

---

## 🗺️ Roadmap

- [ ] Collaborative study rooms (multi-user Realtime)
- [ ] Native iOS / Android offline TTS improvements
- [ ] Support for more document types (DOCX, EPUB)
- [ ] LangGraph-style agent memory across sessions
- [ ] Gamified leaderboard with weekly challenges

---

## 🤝 Contributing

Pull requests are welcome! Please open an issue first to discuss what you'd like to change.

```bash
git checkout -b feature/your-feature-name
# make your changes
git commit -m "feat: your feature description"
git push origin feature/your-feature-name
```

---

## 📄 License

MIT — see [LICENSE](./LICENSE) for details.

---

<div align="center">

Built with ❤️ using Flutter, Supabase, and Groq.

*Stop passive reading. Start active learning.*

</div>