# Nexus App - Complete Setup Guide

## 🚀 Quick Start (15 Minutes to First Run)

This guide will get you from zero to a running app in 15 minutes.

---

## Prerequisites

Before you begin, ensure you have the following installed:

### Required Software
- **Node.js** (v18 or higher): [Download here](https://nodejs.org/)
- **npm** (v9 or higher): Comes with Node.js
- **PostgreSQL** (v14 or higher): [Download here](https://www.postgresql.org/download/)
- **Redis**: [Download here](https://redis.io/download/)
- **Git**: [Download here](https://git-scm.com/)

### For Mobile Development
- **Expo CLI**: `npm install -g expo-cli`
- **iOS Simulator** (Mac only): Install Xcode from Mac App Store
- **Android Studio** (for Android Emulator): [Download here](https://developer.android.com/studio)

### Development Tools (Recommended)
- **Visual Studio Code**: [Download here](https://code.visualstudio.com/)
- **Postman**: For API testing [Download here](https://www.postman.com/)
- **Docker Desktop** (Optional): For containerized databases [Download here](https://www.docker.com/)

---

## Part 1: Database Setup (5 minutes)

### Option A: Local PostgreSQL

1. **Install PostgreSQL** (if not already installed)

2. **Create Database**:
```bash
# Open PostgreSQL command line
psql -U postgres

# Create database
CREATE DATABASE nexus_db;

# Create user (optional, for security)
CREATE USER nexus_user WITH PASSWORD 'your_secure_password';
GRANT ALL PRIVILEGES ON DATABASE nexus_db TO nexus_user;

# Exit psql
\q
```

3. **Run Schema**:
```bash
cd nexus-app/database
psql -U postgres -d nexus_db -f schema.sql
```

### Option B: Docker (Easier)

```bash
# Run PostgreSQL in Docker
docker run --name nexus-postgres \
  -e POSTGRES_DB=nexus_db \
  -e POSTGRES_USER=nexus_user \
  -e POSTGRES_PASSWORD=your_secure_password \
  -p 5432:5432 \
  -d postgres:14

# Wait 10 seconds for container to start
sleep 10

# Run schema
docker exec -i nexus-postgres psql -U nexus_user -d nexus_db < database/schema.sql
```

### Redis Setup

```bash
# Option A: Local Redis
redis-server

# Option B: Docker
docker run --name nexus-redis -p 6379:6379 -d redis:7-alpine
```

---

## Part 2: Backend Setup (5 minutes)

1. **Navigate to backend directory**:
```bash
cd nexus-app/backend
```

2. **Install dependencies**:
```bash
npm install
```

3. **Configure environment variables**:
```bash
# Copy example env file
cp .env.example .env

# Edit .env file with your settings
# Minimum required for MVP:
# - DATABASE_URL
# - REDIS_URL
# - JWT_SECRET (generate with: openssl rand -base64 32)
```

4. **Example .env for local development**:
```env
NODE_ENV=development
PORT=3000
DATABASE_URL=postgresql://nexus_user:your_secure_password@localhost:5432/nexus_db
REDIS_URL=redis://localhost:6379
JWT_SECRET=your-generated-secret-key
JWT_EXPIRES_IN=7d

# For MVP, you can skip these initially:
# TWILIO_ACCOUNT_SID=
# STRIPE_SECRET_KEY=
# PLAID_CLIENT_ID=
# OPENAI_API_KEY=
```

5. **Start the backend**:
```bash
npm run dev
```

You should see:
```
🚀 Nexus API Server running on port 3000
📝 Environment: development
```

6. **Test the API**:
Open browser and go to: `http://localhost:3000/health`

You should see:
```json
{
  "status": "healthy",
  "timestamp": "2026-02-02T...",
  "uptime": 1.234,
  "environment": "development"
}
```

---

## Part 3: Mobile App Setup (5 minutes)

1. **Navigate to mobile directory**:
```bash
cd ../mobile
```

2. **Install dependencies**:
```bash
npm install
```

3. **Configure API URL**:
Create `src/config/api.ts`:
```typescript
export const API_CONFIG = {
  BASE_URL: 'http://localhost:3000/api/v1',
  TIMEOUT: 10000,
};

// For Android Emulator, use:
// BASE_URL: 'http://10.0.2.2:3000/api/v1'

// For physical device on same network, use your computer's IP:
// BASE_URL: 'http://192.168.1.XXX:3000/api/v1'
```

4. **Start Expo**:
```bash
npm start
```

5. **Run on device/emulator**:
- Press `i` for iOS simulator (Mac only)
- Press `a` for Android emulator
- Scan QR code with Expo Go app (iOS/Android) for physical device

---

## Part 4: Third-Party Service Setup (Optional for MVP)

### Twilio (SMS Verification)
1. Sign up at [Twilio](https://www.twilio.com/)
2. Get your Account SID and Auth Token
3. Buy a phone number
4. Add to `.env`:
```env
TWILIO_ACCOUNT_SID=ACxxxxxxxxxx
TWILIO_AUTH_TOKEN=your_auth_token
TWILIO_PHONE_NUMBER=+1234567890
```

### Stripe (Payments)
1. Sign up at [Stripe](https://stripe.com/)
2. Get test API keys from Dashboard
3. Add to `.env`:
```env
STRIPE_SECRET_KEY=sk_test_xxxxxxxxxx
STRIPE_PUBLISHABLE_KEY=pk_test_xxxxxxxxxx
```

### Plaid (Banking)
1. Sign up at [Plaid](https://plaid.com/)
2. Apply for sandbox access
3. Get credentials from Dashboard
4. Add to `.env`:
```env
PLAID_CLIENT_ID=your_client_id
PLAID_SECRET=your_secret
PLAID_ENV=sandbox
```

### OpenAI (AI Features)
1. Sign up at [OpenAI](https://platform.openai.com/)
2. Create API key
3. Add to `.env`:
```env
OPENAI_API_KEY=sk-xxxxxxxxxx
OPENAI_MODEL=gpt-4o-mini
```

### Google Cloud Vision (OCR)
1. Create project at [Google Cloud Console](https://console.cloud.google.com/)
2. Enable Cloud Vision API
3. Create service account and download JSON key
4. Add to `.env`:
```env
GOOGLE_CLOUD_PROJECT_ID=your-project-id
GOOGLE_APPLICATION_CREDENTIALS=./config/google-cloud-key.json
```

---

## Testing Your Setup

### 1. Test Backend API

```bash
# Health check
curl http://localhost:3000/health

# Register a user (without Twilio configured, this will fail, but tests the endpoint)
curl -X POST http://localhost:3000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "phoneNumber": "+1234567890",
    "fullName": "Test User",
    "email": "test@example.com"
  }'
```

### 2. Test Database Connection

```bash
# Connect to database
psql -U nexus_user -d nexus_db

# List tables
\dt

# Exit
\q
```

### 3. Test Mobile App

1. Open app on device/emulator
2. You should see the onboarding screen
3. Navigation should work smoothly

---

## Common Issues & Solutions

### Issue: "Cannot connect to database"
**Solution**: 
- Check PostgreSQL is running: `pg_isready`
- Verify DATABASE_URL in .env
- Check firewall settings

### Issue: "Module not found"
**Solution**:
```bash
# Delete node_modules and reinstall
rm -rf node_modules package-lock.json
npm install
```

### Issue: "Port already in use"
**Solution**:
```bash
# Find process using port 3000
lsof -i :3000

# Kill the process
kill -9 <PID>

# Or use a different port in .env
PORT=3001
```

### Issue: Expo won't connect to device
**Solution**:
- Ensure device and computer on same WiFi
- Update Expo Go app
- Try using tunnel mode: `expo start --tunnel`

---

## Next Steps

Once everything is running:

1. **Review the code structure**:
   - Backend: `/backend/src`
   - Mobile: `/mobile/src`
   - Database: `/database/schema.sql`

2. **Read the API documentation** (create with Swagger/OpenAPI)

3. **Start building features**:
   - Begin with user authentication
   - Then group management
   - Then expense creation
   - Finally, AI features

4. **Set up testing**:
   ```bash
   # Backend tests
   cd backend
   npm test

   # Mobile tests
   cd mobile
   npm test
   ```

5. **Deploy to staging** (when ready):
   - Use Railway, Render, or Heroku for backend
   - Use Expo EAS for mobile app builds

---

## Development Workflow

### Daily Development

```bash
# Terminal 1: Backend
cd nexus-app/backend
npm run dev

# Terminal 2: Mobile
cd nexus-app/mobile
npm start

# Terminal 3: Database monitoring (optional)
watch -n 1 'psql -U nexus_user -d nexus_db -c "SELECT COUNT(*) FROM users;"'
```

### Before Committing

```bash
# Run linter
npm run lint

# Run tests
npm test

# Format code (if you have prettier)
npm run format
```

---

## Resources

- **Documentation**: `/docs` folder (create this)
- **API Endpoints**: http://localhost:3000/api/v1
- **Postman Collection**: Import from `/docs/postman_collection.json`
- **Database Diagram**: See `/database/schema-diagram.png`

---

## Getting Help

- **GitHub Issues**: [Create an issue](#)
- **Discord**: [Join our Discord](#)
- **Email**: support@nexusapp.com

---

## License

MIT License - See LICENSE file for details

---

**You're all set! 🎉 Start building your revolutionary bill-splitting app!**
