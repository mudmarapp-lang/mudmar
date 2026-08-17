# Backend API - Node.js Express Server

## 📖 Overview

The Mudmar backend is a modern REST API built with:

- **Framework**: Express.js
- **Language**: TypeScript
- **Database**: MongoDB with Mongoose
- **Authentication**: JWT tokens
- **Real-time**: Socket.io support
- **File Storage**: Cloudinary
- **Email**: Nodemailer

## 📋 Quick Links

- [Main README](../README.md)
- [Complete Setup Guide](../SETUP.md)
- API Documentation: See Postman Collections
- Database Schema: `src/database/models/`

## 🚀 Getting Started

### Installation

```bash
# Install all dependencies (backend + shared)
npm run install:deps

# Or install separately
npm install --prefix ./shared
npm install
```

### Configuration

Create `.env` file with:

```env
NODE_ENV=development
PORT=3000
MONGODB_URI=mongodb+srv://user:password@cluster.mongodb.net/mudmar
JWT_SECRET=your_secret_key_here
CLOUDINARY_CLOUD_NAME=your_cloud_name
CLOUDINARY_API_KEY=your_api_key
CLOUDINARY_API_SECRET=your_api_secret
```

### Start Development

```bash
npm run dev
# Server running on http://localhost:3000
```

## 📁 Project Structure

```
src/
├── app.ts                 # Express app setup
├── index.ts              # Entry point
├── config/               # Configuration
│   ├── database.ts       # MongoDB connection
│   ├── env.ts           # Environment variables
│   └── constants.ts     # App constants
├── database/            # Database related
│   ├── models/          # Mongoose models
│   ├── migrations/      # Database migrations
│   └── seeds/          # Seed data
├── middleware/          # Express middleware
│   ├── auth.ts         # JWT authentication
│   ├── errorHandler.ts # Error handling
│   └── validation.ts   # Input validation
├── modules/            # Feature modules
│   ├── auth/          # Authentication
│   ├── users/         # User management
│   ├── listings/      # Listings/Products
│   ├── categories/    # Categories
│   └── ...
├── routes/            # API routes
├── types/             # TypeScript definitions
├── lib/               # Shared utilities
└── __tests__/         # Test files
```

## 🛠️ Available Scripts

```bash
# Development
npm run dev              # Start with hot reload (tsx watch)
npm run dev:debug        # Start with debugger

# Build & Production
npm run build            # Compile TypeScript
npm run build:watch      # Build on file changes
npm start                # Run compiled code

# Testing
npm test                 # Run Jest tests
npm test:watch           # Watch mode
npm test:coverage        # Coverage report

# Database
npm run seed:categories  # Seed categories
npm run seed:dev         # Seed development data
npm run repair:listing-images    # Fix image metadata
npm run migrate:local-to-atlas    # Migrate to MongoDB Atlas

# Code Quality
npm run lint             # Run ESLint
npm run format           # Format with Prettier
```

## 🔐 Authentication

### JWT Flow

1. **Register**: `POST /api/auth/register`

   ```json
   {
     "email": "user@example.com",
     "password": "secure_password",
     "name": "User Name"
   }
   ```

2. **Login**: `POST /api/auth/login`

   ```json
   {
     "email": "user@example.com",
     "password": "secure_password"
   }
   ```

3. **Use Token**: Add to request headers
   ```
   Authorization: Bearer <jwt_token>
   ```

### Middleware

- `authenticateToken` - Verify JWT
- `authorize(roles)` - Check user roles
- `validateInput` - Validate request body

## 📊 Database Models

Key collections:

- **Users** - User accounts and profiles
- **Listings** - Product/service listings
- **Categories** - Listing categories
- **Transactions** - Order history
- **Reviews** - User reviews
- **Images** - Media storage metadata

## 🗄️ MongoDB

### Connection

```javascript
// Connected via mongoose
// Schema defined in src/database/models/

const userSchema = new Schema({
  email: { type: String, required: true, unique: true },
  password: { type: String, required: true },
  name: String,
  role: { type: String, default: "user" },
});
```

### Queries

```bash
# Access MongoDB directly
mongosh "mongodb+srv://user:pass@cluster.mongodb.net/mudmar"

# Common operations
db.users.find()
db.listings.find({ category: "electronics" })
```

## 🚀 Deployment

### Docker

```bash
# Build Docker image
docker build -t mudmar-backend .

# Run container
docker run -p 3000:3000 --env-file .env mudmar-backend
```

### Environment Variables for Production

```env
NODE_ENV=production
PORT=3000
MONGODB_URI=mongodb+srv://...
JWT_SECRET=use_strong_secret
CLOUDINARY_*=production_credentials
```

## 📝 API Endpoints

### Authentication

- `POST /api/auth/register` - Register new user
- `POST /api/auth/login` - Login user
- `POST /api/auth/refresh` - Refresh token
- `POST /api/auth/logout` - Logout user

### Users

- `GET /api/users/:id` - Get user profile
- `PUT /api/users/:id` - Update user
- `DELETE /api/users/:id` - Delete user

### Listings

- `GET /api/listings` - Get all listings
- `GET /api/listings/:id` - Get listing details
- `POST /api/listings` - Create listing
- `PUT /api/listings/:id` - Update listing
- `DELETE /api/listings/:id` - Delete listing

### Categories

- `GET /api/categories` - Get all categories
- `POST /api/categories` - Create category
- `PUT /api/categories/:id` - Update category

### Uploads

- `POST /api/uploads` - Upload image
- `DELETE /api/uploads/:id` - Delete image

_See Postman Collections for complete endpoint list_

## 🔧 Troubleshooting

### Port Already in Use

```bash
# macOS/Linux
lsof -i :3000 | grep LISTEN | awk '{print $2}' | xargs kill -9

# Windows
netstat -ano | findstr :3000
taskkill /PID <PID> /F
```

### Database Connection Error

```bash
# Test connection
mongosh "mongodb+srv://user:password@cluster.mongodb.net/mudmar"

# Check .env MongoDB URI
cat .env | grep MONGODB_URI
```

### Module Not Found

```bash
# Reinstall dependencies
rm -rf node_modules package-lock.json
npm install
npm install --prefix ./shared
```

### TypeScript Compilation Error

```bash
# Clear build cache
rm -rf dist/

# Rebuild
npm run build
```

## 📚 Technologies

- **express**: Web framework
- **mongoose**: MongoDB ORM
- **typescript**: Type safety
- **jest**: Testing
- **multer**: File uploads
- **cloudinary**: Image storage
- **nodemailer**: Email service
- **jsonwebtoken**: Authentication
- **bcrypt**: Password hashing
- **cors**: Cross-origin support
- **helmet**: Security headers
- **morgan**: HTTP logging

## 🧪 Testing

```bash
# Run all tests
npm test

# Run specific test file
npm test -- auth.test.ts

# Watch mode
npm test:watch

# Coverage report
npm test:coverage
```

## 🐛 Debugging

```bash
# Run with debugging
npm run dev:debug

# Set breakpoints in VSCode
# F5 to start debugger (if .vscode/launch.json configured)

# Or use Node debugger
node --inspect-brk dist/index.js
```

## 📈 Performance

### Optimization Tips

- Use database indexes
- Cache frequently accessed data
- Compress responses with gzip
- Limit query results with pagination
- Use CDN for static files (Cloudinary)

### Monitoring

```bash
# Enable morgan logging
# Check logs in console during development

# Memory usage
console.log(process.memoryUsage())
```

## 🤝 Contributing

1. Create feature branch
2. Follow code style (ESLint config)
3. Write tests for new features
4. Format code with Prettier
5. Submit PR with description

## 📞 Support

See [Main README](../README.md) for support information.

---

**Last Updated**: 2026-08-17  
**Version**: 0.0.0
