# 🌍 Mudmar - Full Stack Mobile & Web Application

## Quick Links

- **[Laravel Backend & Filament Admin](laravel-backend/README.md)** - PostgreSQL, Redis, whole-riyal pricing, Asia/Riyadh timezone

- **🎨 [New Figma design reference — مضمار، تجربة العميل](https://www.figma.com/design/wJ4KBeALN4oejeI5DDuM0d/?node-id=0-1&p=f&m=dev)** - Current reference for mobile and desktop customer experience designs (confirmed December 8, 2026)
- **📖 [Complete Setup Guide](SETUP.md)** - Detailed instructions for all environments
- **🔗 [Backend Setup](backend/README.md)** - Node.js/Express configuration
- **📱 [Flutter App Setup](growth_world_app/README.md)** - Mobile app setup

---

## 📋 Project Summary

**Mudmar** is a comprehensive full-stack application that combines:

### 🎯 Core Platform

- **Backend API**: Enterprise-grade Node.js/Express server with TypeScript
- **Mobile App**: Cross-platform Flutter application (iOS, Android, Web)
- **Database**: MongoDB for scalable data storage
- **Real-time**: WebSocket support for live updates
- **Cloud Storage**: Cloudinary integration for media management

### ✨ Key Features

✅ User authentication & authorization (JWT)  
✅ Role-based access control (RBAC)  
✅ Location services (Geolocation, Geocoding, Maps)  
✅ Image upload & optimization  
✅ Multi-language support (i18n)  
✅ Email notifications  
✅ Real-time communication  
✅ Local data persistence  
✅ Responsive design across all platforms

### 👥 Use Cases

- Marketplace/Listings platform
- Social commerce
- Location-based services
- Real-time notifications
- Multi-language communities

---

## 🏗️ Tech Stack

### Backend

```
Node.js v20+ | Express | TypeScript | MongoDB | JWT | Cloudinary | Nodemailer
```

### Frontend (Flutter)

```
Flutter 3.12+ | Dart | Riverpod | Dio | Hive | go_router | easy_localization
```

### DevOps

```
Docker | Git | ESLint | Prettier | Jest | Flutter Analyzer
```

---

## 🚀 Quick Start

### Prerequisites

- Node.js v20+
- Flutter v3.12+
- MongoDB (Atlas or local)
- npm/yarn

### Installation

```bash
# 1. Install all dependencies
cd backend && npm run install:deps && cd ..

# 2. Setup environment variables
cp backend/.env.example backend/.env
# Edit .env with your configuration

# 3. Setup Flutter
cd growth_world_app && flutter pub get && cd ..

# 4. Start development
# Terminal 1: Backend
cd backend && npm run dev

# Terminal 2: Flutter App
cd growth_world_app && flutter run
```

**👉 [See Full Setup Guide →](SETUP.md)**

---

## 📁 Project Structure

```
mudmar/
├── backend/              # 🔧 Node.js/Express API Server
│   ├── src/             # Source code
│   ├── shared/          # Shared types & utilities
│   ├── scripts/         # Build & setup scripts
│   └── public/          # Static files
├── growth_world_app/    # 📱 Flutter Mobile App
│   ├── lib/            # Dart code
│   ├── android/        # Android native
│   ├── ios/            # iOS native
│   ├── web/            # Web build
│   └── windows/        # Windows build
└── SETUP.md            # Detailed setup guide
```

---

## 🛠️ Development

### Backend Commands

```bash
cd backend

npm run dev              # Start development server
npm run build            # Build for production
npm test                 # Run tests
npm run seed:categories  # Seed database
```

### Flutter Commands

```bash
cd growth_world_app

flutter run             # Run on default device
flutter run -d chrome   # Run on web
flutter build apk       # Build Android APK
flutter build ios       # Build iOS app
```

**Complete command reference**: [See SETUP.md](SETUP.md#-available-scripts)

---

## 📚 Documentation

| Document                                                 | Purpose                              |
| -------------------------------------------------------- | ------------------------------------ |
| [SETUP.md](SETUP.md)                                     | Complete setup & configuration guide |
| [backend/README.md](backend/README.md)                   | Backend API documentation            |
| [growth_world_app/README.md](growth_world_app/README.md) | Flutter app documentation            |
| [.gitignore](.gitignore)                                 | Git ignore patterns                  |

---

## 🔐 Security

- **JWT Authentication** for API security
- **Password Hashing** with bcrypt
- **CORS** configuration for cross-origin requests
- **Helmet** for HTTP headers security
- **Environment Variables** for sensitive data
- **Input Sanitization** with express-mongo-sanitize

---

## 📊 Project Status

| Component     | Status     | Version    |
| ------------- | ---------- | ---------- |
| Backend       | ✅ Active  | v0.0.0     |
| Flutter App   | ✅ Active  | v0.1.0     |
| Database      | ✅ Active  | MongoDB    |
| Documentation | ✅ Updated | 2026-08-17 |

---

## 🤝 Contributing

1. Follow the coding standards
2. Create feature branches
3. Write tests for new features
4. Submit pull requests for review

See [Contributing Guidelines](SETUP.md#-contributing)

---

## 📞 Support & Troubleshooting

Having issues? Check:

1. [Troubleshooting Guide](SETUP.md#-troubleshooting)
2. GitHub Issues
3. Development team documentation

---

## 📄 License

Proprietary - All rights reserved © 2026

---

## 🎯 Next Steps

👉 **Ready to get started?** [Read the Complete Setup Guide](SETUP.md)

**Happy Coding! 🚀**
