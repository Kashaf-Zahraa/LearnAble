
# LearnAble — RAG Setup

Complete the existing project setup in `SETUP.md` before following these steps.

## 1. Update Database

Run from the project root:

```powershell
psql -U postgres -d learnable -f backend/rag_schema.sql
psql -U postgres -d learnable -f backend/rag_seed.sql
psql -U postgres -d learnable -f backend/rag_quiz_seed.sql
```

## 2. Install Ollama

Download and install Ollama from https://ollama.com/download.

Download the required models:

```powershell
ollama pull llama3.1:8b
ollama pull nomic-embed-text
```

Ensure Ollama is running.

## 3. Update Backend Dependencies

```powershell
cd backend
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Use `venv` instead of `.venv` if that is your existing virtual environment name.

## 4. Generate Lesson Embeddings

```powershell
python index_lessons.py
```

New or modified lessons are also indexed automatically when accessed by the AI Tutor.

## 5. Start Backend

```powershell
python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

API documentation is available at:

http://localhost:8000/docs

## 6. Start Flutter

Open a separate terminal in the project root:

```powershell
flutter pub get
```

### Option A — Flutter Web

```powershell
flutter run -d web-server --web-port 5000
```

Open http://localhost:5000 in your browser.

### Option B — Android Emulator

```powershell
flutter devices
flutter run -d <device-id>
```

The Android emulator uses `http://10.0.2.2:8000` by default.

### Option C — Physical Android Device

Connect the laptop and Android device to the same Wi-Fi network.

Enable USB debugging or wireless debugging.

Check the laptop's IPv4 address:

```powershell
ipconfig
```

Check connected devices:

```powershell
flutter devices
```

Run Flutter using the laptop's IPv4 address:

```powershell
flutter run --dart-define=API_BASE_URL=http://<LAPTOP_IP>:8000
```

Replace `<LAPTOP_IP>` with the actual IPv4 address.

If multiple devices are connected, specify the Android device using `-d <device-id>`.

Ensure the Android device can access the backend through the local network. If necessary, allow inbound TCP port 8000 through the Windows Firewall on private networks.

Firebase Android configuration must also match the application's package name and signing fingerprints.

## 7. Access RAG Functionality

- Log in as a learner with Science selected.
- Open Science → Plants.
- Select any of the three available lessons:
  - Parts of a Plant
  - Photosynthesis
  - Plant Life Cycle
- Select **Ask Lumi** to access the AI Tutor.
- Select **Take Quiz** to attempt the lesson-specific adaptive quiz.

## 8. AI Tutor Features

- Lesson-specific retrieval-augmented generation (RAG).
- Age-appropriate and accessibility-aware responses.
- Conversational follow-up questions.
- Compound question handling.
- Out-of-scope question handling.
- Real-time token streaming.
- Saved conversation history.
- New conversation creation.
- Firebase authentication and learner-specific access control.
- PostgreSQL conversation persistence.

The AI Tutor streams generated text progressively instead of waiting for the complete answer.

Completed conversations are saved in PostgreSQL.

## 9. RAG API Endpoints

- `POST /ai/chat` — Complete-response generation.
- `POST /ai/chat/stream` — Real-time token streaming.
- `GET /lessons/{lesson_id}/chats` — Lesson conversation history.
- `GET /ai/chats/{chat_id}/messages` — Saved conversation messages.

The streaming endpoint uses newline-delimited JSON (NDJSON) events.

Both streaming and non-streaming endpoints are retained.

## 10. RAG Evaluation

From the backend directory with the virtual environment activated:

```powershell
python evaluate_rag.py
```

Evaluation results are stored in:

- `backend/rag_evaluation_results.json`
- `backend/rag_evaluation_results.csv`

Running the evaluation again may overwrite existing results. Back up the existing results before rerunning.

## Notes

- Keep Ollama, PostgreSQL and FastAPI running while using the AI Tutor.
- Responses may take longer on CPU-only laptops.
- Streaming improves perceived responsiveness but does not guarantee a fixed first-token response time.
- Do not commit Firebase credentials, database passwords or local environment files.
