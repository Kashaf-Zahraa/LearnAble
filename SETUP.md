# LearnAble: Setup

## Zaroorat
Flutter, Python, PostgreSQL

## 1. Database
Repo ke root folder se (psql ka poora path use karna par sakta hai):

    psql -U postgres -c "CREATE DATABASE learnable;"
    psql -U postgres -d learnable -f backend/schema.sql
    psql -U postgres -d learnable -f backend/seed.sql

## 2. Backend

    cd backend
    python -m venv venv
    venv\Scripts\activate
    pip install -r requirements.txt

- `.env.example` ko copy karke `.env` banayein aur apna PostgreSQL password likhein.
- `firebase-service-account.json` ko `backend` folder mein rakhein.

Server chalayein:

    python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000

## 3. App
- `lib/firebase_options.dart` repo mein nahi hai. Ise Kashaf se lein.
- Repo ke root se:

    flutter pub get
    flutter run -d web-server --web-port 5000

Phir browser mein http://localhost:5000 kholein.

## Rules
- `main` par seedha push nahi. Apni branch banayein aur PR kholein.
- `.env` aur `firebase-service-account.json` kabhi commit ya chat mein share na karein.
