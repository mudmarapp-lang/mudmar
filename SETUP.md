# 🚀 Mudmar Project - Complete Setup Guide

## 📋 Table of Contents

- [Project Overview](#project-overview)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Backend Setup](#backend-setup)
- [Flutter App Setup](#flutter-app-setup)
- [Database Setup](#database-setup)
- [Running the Project](#running-the-project)
- [Project Structure](#project-structure)
- [Available Scripts](#available-scripts)
- [API Documentation](#api-documentation)
- [Troubleshooting](#troubleshooting)

---

## 📱 Project Overview

**Mudmar** is a full-stack mobile and web application built with:

- **Backend**: Node.js/Express with TypeScript, MongoDB, and real-time capabilities
- **Frontend**: Flutter cross-platform mobile app (iOS, Android, Web)
- **Architecture**: Modern microservices with API-driven approach

### Key Features

- User authentication with JWT tokens
- Real-time communication
- Location-based services (Geolocation, Geocoding, Maps)
- Image management and optimization
- Multi-language support (i18n)
- Role-based access control
- Email notifications
- Data persistence with Hive (local storage)

---

## 🏗️ Architecture

```
mudmar/
├── backend/                 # Node.js/Express API Server
│   ├── src/                # Source code
│   ├── dist/               # Compiled output
│   ├── shared/             # Shared types and utilities
│   ├── public/             # Static files & Flutter web build
│   ├── scripts/            # Build and setup scripts
│   └── package.json        # Dependencies
├── growth_world_app/       # Flutter Mobile App
│   ├── lib/                # Dart source code
│   ├── android/            # Android native code
│   ├── ios/                # iOS native code
│   ├── web/                # Web build
│   ├── windows/            # Windows build
│   └── pubspec.yaml        # Flutter dependencies
└── README.md               # Main documentation
```

**Architecture Style**:

- API-first approach
- Monorepo with independent builds
- Shared type definitions between frontend and backend

---

## 📦 Prerequisites

### Required

- **Node.js** v20+ (for backend)
- **npm** or **yarn** (for backend dependencies)
- **Flutter** SDK v3.12.2+ (for mobile app)
- **Dart** SDK (comes with Flutter)
- **MongoDB** Atlas or local MongoDB instance
- **Git** (for version control)

### Optional

- **Docker** (for containerized deployment)
- **Android Studio** (for Android emulator)
- **Xcode** (for iOS emulator on macOS)
- **VS Code** with Flutter and Dart extensions

### Verify Installation

```bash
# Check Node.js
node --version    # Should be v20+
npm --version

# Check Flutter/Dart
flutter --version
dart --version

# Check MongoDB
mongosh --version  # or mongo --version
```

---

## ⚡ Quick Start

### 1. Clone and Install Dependencies

```bash
# Clone the repository
git clone <repository-url>
cd mudmar

# Install backend dependencies
cd backend
npm install

# Install shared dependencies
npm install --prefix ./shared

# Back to root
cd ..
```

### 2. Configure Environment

```bash
# Create .env file in backend directory
cd backend
cp .env.example .env  # If available, or create manually

# Edit .env with your configuration
# Required variables:
# - MONGODB_URI
# - JWT_SECRET
# - CLOUDINARY_URL (for image uploads)
# - NODE_ENV
# - PORT
```

### 3. Setup Flutter App

```bash
cd growth_world_app

# Get dependencies
flutter pub get

# (Optional) Generate code
flutter pub run build_runner build
```

### 4. Start Development

```bash
# Terminal 1: Start backend
cd backend
npm run dev

# Terminal 2: Run Flutter app
cd growth_world_app
flutter run
```

---

## 🔧 Backend Setup

### Installation

```bash
cd backend

# Install all dependencies
npm run install:deps

# This runs:
# 1. npm install --prefix ./shared
# 2. npm install (in backend)
```

### Environment Configuration

Create a `.env` file in the `backend/` directory:

```env
# Server
NODE_ENV=development
PORT=3000
HOST=localhost

# Database
MONGODB_URI=mongodb+srv://username:password@cluster.mongodb.net/mudmar

# Authentication
JWT_SECRET=your_jwt_secret_key_here
JWT_EXPIRES_IN=7d

# Cloudinary (Image Storage)
CLOUDINARY_API_KEY=your_cloudinary_api_key
CLOUDINARY_API_SECRET=your_cloudinary_api_secret
CLOUDINARY_CLOUD_NAME=your_cloud_name

# Email Service
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=your_email@gmail.com
SMTP_PASS=your_app_password

# Frontend
FRONTEND_URL=http://localhost:5173
FLUTTER_WEB_URL=http://localhost:5000

# Optional
GOOGLE_MAPS_API_KEY=your_google_maps_api_key
```

### Running Backend

```bash
# Development (with hot reload)
npm run dev

# Production build
npm run build

# Start production server
npm start

# Run tests
npm test
```

---

## 📱 Flutter App Setup

### Installation

```bash
cd growth_world_app

# Get Flutter dependencies
flutter pub get

# Generate code (freezed, json_serializable, etc.)
flutter pub run build_runner build --delete-conflicting-outputs
```

### Platform-Specific Setup

#### Android

```bash
cd growth_world_app/android

# Generate local.properties
flutter config --android-studio-dir=/path/to/android/studio

# Run
flutter run -d android
```

#### iOS (macOS only)

```bash
cd growth_world_app/ios

# Install pods
pod install

# Run
flutter run -d ios
```

#### Web

```bash
# Run web version
flutter run -d chrome

# Build web
flutter build web
```

### API Configuration

Update `lib/core/config/` with backend API URL:

```dart
const String apiBaseUrl = 'http://localhost:3000/api';
```

---

## 🗄️ Database Setup

### MongoDB Atlas (Recommended)

1. Go to https://www.mongodb.com/cloud/atlas
2. Create a new account or sign in
3. Create a new cluster
4. Create database user with strong password
5. Add IP address to whitelist (0.0.0.0/0 for development)
6. Get connection string and update `.env`

### Local MongoDB

```bash
# macOS (with Homebrew)
brew tap mongodb/brew
brew install mongodb-community
brew services start mongodb-community

# Or start MongoDB manually
mongod --config /usr/local/etc/mongod.conf

# Windows
# Download and install from https://www.mongodb.com/try/download/community
```

### Seed Database

```bash
cd backend

# Seed categories
npm run seed:categories

# Seed development data
npm run seed:dev

# Repair listing images
npm run repair:listing-images
```

---

## 🏃 Running the Project

### Full Stack Development

**Terminal 1 - Backend:**

```bash
cd backend
npm run dev
# Server runs on http://localhost:3000
```

**Terminal 2 - Flutter App:**

```bash
cd growth_world_app

# Mobile emulator
flutter run

# Web
flutter run -d chrome

# iOS (macOS)
flutter run -d ios

# Android
flutter run -d android
```

### With Docker (Optional)

```bash
# Build and run with Docker Compose
docker-compose up

# Backend: http://localhost:3000
# Frontend: http://localhost:5000
```

---

## 📁 Project Structure

### Backend Structure

```
backend/
├── src/
│   ├── app.ts              # Express app setup
│   ├── index.ts            # Entry point
│   ├── config/             # Configuration files
│   ├── database/           # MongoDB models & migrations
│   ├── middleware/         # Express middleware
│   ├── modules/            # Feature modules (auth, users, etc.)
│   ├── routes/             # API routes
│   ├── lib/                # Shared utilities
│   ├── types/              # TypeScript type definitions
│   ├── i18n/               # Internationalization
│   └── __tests__/          # Test files
├── shared/                 # Shared code with frontend
│   ├── types/              # Shared TypeScript types
│   └── schemas/            # Validation schemas
├── scripts/
│   ├── ensure-deps.mjs     # Ensure dependencies
│   ├── copy-i18n.mjs       # Copy i18n files
│   └── generate-postman.ts # Generate API docs
└── public/                 # Static files & Flutter web
```

### Flutter App Structure

```
growth_world_app/
├── lib/
│   ├── main.dart           # App entry point
│   ├── app.dart            # App configuration
│   ├── core/               # Core functionality
│   │   ├── config/         # App configuration
│   │   ├── constants/      # App constants
│   │   ├── extensions/     # Dart extensions
│   │   ├── theme/          # UI theming
│   │   └── utils/          # Utilities
│   └── features/           # Feature modules
│       ├── auth/           # Authentication
│       ├── home/           # Home screen
│       ├── listings/       # Listings feature
│       └── profile/        # User profile
├── assets/
│   ├── icons/              # SVG/PNG icons
│   ├── images/             # Images
│   └── translations/       # i18n files
└── pubspec.yaml            # Flutter dependencies
```

---

## 🛠️ Available Scripts

### Backend Scripts

```bash
npm run dev              # Development with hot reload
npm run build            # Build TypeScript to JavaScript
npm start                # Run production build
npm test                 # Run Jest tests
npm run seed:categories  # Seed product categories
npm run seed:dev         # Seed development data
npm run repair:listing-images         # Repair image metadata
npm run migrate:local-to-atlas         # Migrate local DB to Atlas
```

### Flutter Scripts

```bash
flutter pub get                         # Get dependencies
flutter pub run build_runner build      # Generate code
flutter run                             # Run on emulator/device
flutter run -d chrome                   # Run on web
flutter run -d ios                      # Run on iOS
flutter run -d android                  # Run on Android
flutter build apk                       # Build Android APK
flutter build ios                       # Build iOS app
flutter build web                       # Build web
```

---

## 📚 API Documentation

### Postman Collections

Pre-built Postman collections are available:

- `backend/GrowthWorld_Postman_Collection.json`
- `backend/GrowthWorld_API_Postman.json`

### Import to Postman

1. Open Postman
2. Click "Import"
3. Select the JSON file
4. Collections will be loaded with all endpoints

### API Base URL

- **Development**: `http://localhost:3000/api`
- **Production**: `https://api.mudmar.com/api`

### Authentication

- Use JWT Bearer tokens
- Get token from `/auth/login` endpoint
- Include in header: `Authorization: Bearer <token>`

---

## 🔍 Troubleshooting

### Backend Issues

**Port already in use**

```bash
# Kill process on port 3000
# macOS/Linux
lsof -i :3000 | grep LISTEN | awk '{print $2}' | xargs kill -9

# Windows
netstat -ano | findstr :3000
taskkill /PID <PID> /F
```

**MongoDB connection error**

```bash
# Check MongoDB is running
mongosh

# Verify .env MONGODB_URI is correct
# Format: mongodb+srv://username:password@cluster.mongodb.net/database
```

**Dependencies issues**

```bash
# Clear npm cache
npm cache clean --force

# Reinstall all dependencies
rm -rf node_modules package-lock.json
npm install
```

### Flutter Issues

**Flutter doctor issues**

```bash
# Check environment
flutter doctor

# Fix issues
flutter doctor --android-licenses
```

**Hot reload not working**

```bash
# Run with verbose output
flutter run -v

# Try hot restart
# Press 'R' in terminal running flutter
```

**Build runner errors**

```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter pub run build_runner clean
flutter pub run build_runner build --delete-conflicting-outputs
```

**Emulator not starting**

```bash
# List available emulators
emulator -list-avds

# Start specific emulator
emulator -avd <emulator_name>

# Or use Android Studio to start emulator
```

---

## 🤝 Contributing

1. Create a feature branch: `git checkout -b feature/my-feature`
2. Make changes and commit: `git commit -am 'Add feature'`
3. Push to branch: `git push origin feature/my-feature`
4. Submit a pull request

### Code Style

- **Backend**: ESLint + Prettier configured
- **Flutter**: Flutter conventions + Analysis rules

### Before Committing

```bash
# Backend
npm run build
npm test

# Flutter
flutter analyze
flutter test
flutter format lib/
```

---

## 📝 Environment Variables Reference

### Backend (.env)

| Variable       | Description     | Example                 |
| -------------- | --------------- | ----------------------- |
| `NODE_ENV`     | Environment     | development, production |
| `PORT`         | Server port     | 3000                    |
| `MONGODB_URI`  | Database URL    | mongodb+srv://...       |
| `JWT_SECRET`   | JWT signing key | your_secret_key         |
| `CLOUDINARY_*` | Image storage   | Cloudinary credentials  |

### Flutter (lib/core/config/)

| Variable     | Description     |
| ------------ | --------------- |
| `apiBaseUrl` | Backend API URL |
| `apiTimeout` | Request timeout |
| `appVersion` | App version     |

---

## 📞 Support

For issues or questions:

1. Check this guide's Troubleshooting section
2. Review GitHub Issues
3. Contact the development team

---

## 📄 License

This project is proprietary. All rights reserved.

---

**Last Updated**: 2026-08-17  
**Version**: 1.0.0

Happy coding! 🎉
