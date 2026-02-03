# Nexus App - 4-Week Sprint Plan
**From Zero to Working Prototype**

This guide breaks down your first month of development into actionable daily tasks.

---

## Week 1: Foundation & Authentication

### Day 1-2: Project Setup
**Goal**: Get development environment running

#### Day 1 Tasks:
- [ ] Install all prerequisites (Node.js, PostgreSQL, Redis)
- [ ] Clone/create project repository
- [ ] Set up database (run schema.sql)
- [ ] Install backend dependencies
- [ ] Configure .env file
- [ ] Start backend server and verify health endpoint
- [ ] **Deliverable**: Backend running on localhost:3000

#### Day 2 Tasks:
- [ ] Install mobile app dependencies
- [ ] Configure Expo
- [ ] Create basic app structure
- [ ] Test on iOS/Android simulator
- [ ] Set up version control (Git)
- [ ] **Deliverable**: Mobile app showing "Hello World"

**Code to Write**:
```typescript
// mobile/src/config/api.ts
export const API_CONFIG = {
  BASE_URL: __DEV__ 
    ? 'http://localhost:3000/api/v1'
    : 'https://api.nexusapp.com/api/v1',
};
```

---

### Day 3-4: User Authentication Backend
**Goal**: Implement JWT authentication and phone verification

#### Day 3 Tasks:
- [ ] Create user model and repository
- [ ] Implement JWT token generation
- [ ] Create auth service
- [ ] Build registration endpoint
- [ ] Build login endpoint
- [ ] **Deliverable**: Working auth endpoints

**Key Files to Create**:
```typescript
// backend/src/services/auth.service.ts
export class AuthService {
  async createUser(data) { ... }
  async generateTokens(userId) { ... }
  async verifyToken(token) { ... }
}

// backend/src/controllers/auth.controller.ts
export class AuthController {
  async register(req, res) { ... }
  async login(req, res) { ... }
}
```

#### Day 4 Tasks:
- [ ] Integrate Twilio SDK
- [ ] Create SMS verification service
- [ ] Implement verification code storage (Redis)
- [ ] Add phone verification endpoint
- [ ] Test with Postman
- [ ] **Deliverable**: SMS verification working

**Test Your Work**:
```bash
# Test registration
curl -X POST http://localhost:3000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "phoneNumber": "+1234567890",
    "fullName": "John Doe",
    "email": "john@example.com"
  }'

# Expected: 201 Created + "Verification code sent"
```

---

### Day 5-7: Mobile Authentication UI
**Goal**: Beautiful, fast onboarding flow

#### Day 5 Tasks:
- [ ] Create onboarding screen with animations
- [ ] Design phone input screen
- [ ] Add country code picker
- [ ] Implement phone validation
- [ ] **Deliverable**: Polished phone input

**Code Example**:
```typescript
// mobile/src/screens/auth/PhoneVerificationScreen.tsx
export default function PhoneVerificationScreen() {
  const [phone, setPhone] = useState('');
  const [countryCode, setCountryCode] = useState('+1');
  
  const handleContinue = async () => {
    await sendVerificationCode(countryCode + phone);
    navigation.navigate('VerifyCode');
  };
  
  return (
    <View>
      <CountryPicker />
      <PhoneInput />
      <Button onPress={handleContinue}>Continue</Button>
    </View>
  );
}
```

#### Day 6 Tasks:
- [ ] Create code verification screen
- [ ] Add 6-digit code input
- [ ] Implement auto-verification
- [ ] Add resend code functionality
- [ ] Handle errors gracefully
- [ ] **Deliverable**: Full verification flow

#### Day 7 Tasks:
- [ ] Create registration completion screen
- [ ] Add profile picture upload (optional)
- [ ] Implement biometric setup prompt
- [ ] Store JWT tokens securely (expo-secure-store)
- [ ] Test end-to-end auth flow
- [ ] **Deliverable**: Complete auth flow working

**End of Week 1 Checklist**:
- ✅ Backend server running
- ✅ Database schema applied
- ✅ User registration working
- ✅ Phone verification working
- ✅ Mobile app can authenticate users
- ✅ Tokens stored securely

---

## Week 2: Groups & Basic Expenses

### Day 8-9: Group Management Backend
**Goal**: Create and manage groups

#### Day 8 Tasks:
- [ ] Create groups table queries
- [ ] Implement group service (CRUD)
- [ ] Create group controller
- [ ] Add group routes
- [ ] Implement member management
- [ ] **Deliverable**: Group API endpoints

**API Endpoints to Build**:
```
POST   /api/v1/groups              # Create group
GET    /api/v1/groups              # List user's groups
GET    /api/v1/groups/:id          # Get group details
PUT    /api/v1/groups/:id          # Update group
DELETE /api/v1/groups/:id          # Delete group
POST   /api/v1/groups/:id/members  # Add member
DELETE /api/v1/groups/:id/members/:userId  # Remove member
```

#### Day 9 Tasks:
- [ ] Add group invitations (generate invite link)
- [ ] Implement group permissions (admin vs member)
- [ ] Add group avatar upload
- [ ] Test all endpoints with Postman
- [ ] **Deliverable**: Complete group management API

---

### Day 10-11: Groups Mobile UI
**Goal**: Beautiful group management screens

#### Day 10 Tasks:
- [ ] Create groups list screen
- [ ] Add group card component with animations
- [ ] Implement pull-to-refresh
- [ ] Create "Add Group" button with animation
- [ ] **Deliverable**: Groups list screen

**UI Components to Build**:
```typescript
// mobile/src/components/GroupCard.tsx
export function GroupCard({ group }) {
  return (
    <Surface style={styles.card}>
      <Avatar source={{ uri: group.avatarUrl }} />
      <View>
        <Text variant="titleMedium">{group.name}</Text>
        <Text variant="bodySmall">{group.memberCount} members</Text>
      </View>
      <Badge>{group.pendingExpenses}</Badge>
    </Surface>
  );
}
```

#### Day 11 Tasks:
- [ ] Create "Create Group" modal
- [ ] Add group name and avatar picker
- [ ] Implement contact list integration
- [ ] Add member invitation UI
- [ ] Test group creation flow
- [ ] **Deliverable**: Can create and view groups

---

### Day 12-14: Basic Expenses
**Goal**: Manual expense creation and splitting

#### Day 12 Tasks:
- [ ] Create expenses table queries
- [ ] Implement expense service
- [ ] Build expense controller
- [ ] Add expense routes
- [ ] **Deliverable**: Expense API

**Key Functions**:
```typescript
// backend/src/services/expense.service.ts
export class ExpenseService {
  async createExpense(data) {
    // Create expense
    // Calculate splits
    // Create expense_shares records
    // Return expense with shares
  }
  
  async splitEqually(expenseId, memberIds) {
    // Divide amount equally
    // Create shares
  }
}
```

#### Day 13 Tasks:
- [ ] Create "Add Expense" screen
- [ ] Add amount input with currency formatting
- [ ] Implement category selector
- [ ] Add description field
- [ ] **Deliverable**: Expense input form

#### Day 14 Tasks:
- [ ] Create split options screen
- [ ] Implement "Split Equally" default
- [ ] Add "Custom Split" option
- [ ] Show expense preview
- [ ] Test expense creation
- [ ] **Deliverable**: Working expense creation

**End of Week 2 Checklist**:
- ✅ Users can create groups
- ✅ Users can invite members
- ✅ Users can add expenses
- ✅ Expenses split equally among members
- ✅ Users can view group balances

---

## Week 3: Receipt Scanning & AI

### Day 15-16: Google Cloud Vision Integration
**Goal**: Extract text from receipt images

#### Day 15 Tasks:
- [ ] Set up Google Cloud project
- [ ] Enable Vision API
- [ ] Create service account
- [ ] Install Vision SDK
- [ ] Test OCR locally
- [ ] **Deliverable**: Working OCR

**Test Code**:
```typescript
// backend/src/services/vision.service.ts
import vision from '@google-cloud/vision';

const client = new vision.ImageAnnotatorClient();

export async function extractText(imageBuffer: Buffer) {
  const [result] = await client.textDetection(imageBuffer);
  return result.textAnnotations[0].description;
}
```

#### Day 16 Tasks:
- [ ] Create file upload endpoint
- [ ] Add image validation
- [ ] Store receipts in S3/Cloud Storage
- [ ] Process receipt with OCR
- [ ] Return extracted text
- [ ] **Deliverable**: Receipt upload API

---

### Day 17-18: OpenAI Receipt Parsing
**Goal**: Convert OCR text to structured data

#### Day 17 Tasks:
- [ ] Set up OpenAI account and API key
- [ ] Create prompt for receipt parsing
- [ ] Implement AI service
- [ ] Test with sample receipts
- [ ] **Deliverable**: Receipt parser

**Prompt Engineering**:
```typescript
const prompt = `
Parse this receipt and return JSON:
{
  "merchantName": "...",
  "date": "YYYY-MM-DD",
  "total": 0.00,
  "items": [
    {"name": "...", "price": 0.00, "category": "..."}
  ]
}

Receipt text:
${ocrText}
`;
```

#### Day 18 Tasks:
- [ ] Add smart item categorization
- [ ] Implement item assignment logic
- [ ] Test with various receipt types
- [ ] Handle edge cases
- [ ] **Deliverable**: Accurate receipt parsing

---

### Day 19-21: Receipt Scanning Mobile UI
**Goal**: Smooth camera experience with AI

#### Day 19 Tasks:
- [ ] Set up expo-camera
- [ ] Create camera screen
- [ ] Add viewfinder overlay
- [ ] Implement photo capture
- [ ] **Deliverable**: Camera interface

#### Day 20 Tasks:
- [ ] Add image preview screen
- [ ] Implement "Processing" animation
- [ ] Call receipt parsing API
- [ ] Show parsing results
- [ ] **Deliverable**: Receipt scanning flow

#### Day 21 Tasks:
- [ ] Add item assignment UI
- [ ] Allow editing parsed items
- [ ] Implement "Confirm" action
- [ ] Create expense from receipt
- [ ] Test end-to-end
- [ ] **Deliverable**: Complete Ghost Splitter feature

**End of Week 3 Checklist**:
- ✅ Users can scan receipts
- ✅ AI extracts items and prices
- ✅ Items automatically categorized
- ✅ Expenses created from receipts
- ✅ Smooth, polished UI

---

## Week 4: Payments & Polish

### Day 22-23: Stripe Integration
**Goal**: Real money movement

#### Day 22 Tasks:
- [ ] Set up Stripe account
- [ ] Install Stripe SDK (backend + mobile)
- [ ] Create payment intent endpoint
- [ ] Implement card tokenization
- [ ] **Deliverable**: Basic payment flow

**Backend Payment Flow**:
```typescript
// backend/src/services/payment.service.ts
import Stripe from 'stripe';

export class PaymentService {
  async createPayment(fromUserId, toUserId, amount) {
    // Create Stripe payment intent
    // Record transaction
    // Update balances
    // Send notifications
  }
}
```

#### Day 23 Tasks:
- [ ] Add payment method management
- [ ] Implement payment screen (mobile)
- [ ] Add payment confirmation
- [ ] Handle payment errors
- [ ] **Deliverable**: Working payments

---

### Day 24-25: Plaid Bank Linking
**Goal**: Connect user bank accounts

#### Day 24 Tasks:
- [ ] Set up Plaid account
- [ ] Install Plaid SDK
- [ ] Create link token endpoint
- [ ] Implement bank linking flow
- [ ] Store access tokens securely
- [ ] **Deliverable**: Bank linking backend

#### Day 25 Tasks:
- [ ] Add Plaid UI (mobile)
- [ ] Implement bank selection
- [ ] Show linked accounts
- [ ] Add "Auto-Settle" toggle
- [ ] **Deliverable**: Complete bank linking

---

### Day 26-28: Polish & Testing
**Goal**: Production-ready MVP

#### Day 26 Tasks:
- [ ] Add loading states everywhere
- [ ] Implement error boundaries
- [ ] Add offline support basics
- [ ] Improve animations
- [ ] **Deliverable**: Polished UI

#### Day 27 Tasks:
- [ ] Write unit tests (critical paths)
- [ ] Test on multiple devices
- [ ] Fix bugs discovered
- [ ] Optimize performance
- [ ] **Deliverable**: Tested app

#### Day 28 Tasks:
- [ ] Create demo video
- [ ] Write user documentation
- [ ] Set up crash reporting (Sentry)
- [ ] Prepare for beta launch
- [ ] **Deliverable**: Launch-ready app

**End of Week 4 Checklist**:
- ✅ Users can make payments
- ✅ Bank accounts can be linked
- ✅ Auto-settle feature works
- ✅ App is polished and tested
- ✅ Ready for beta users

---

## Success Metrics for MVP

After 4 weeks, you should have:

✅ **100% core features** working:
   - User authentication
   - Group management
   - Expense creation
   - Receipt scanning with AI
   - Payment processing

✅ **User experience**:
   - <30 second onboarding
   - Smooth animations
   - Haptic feedback
   - Offline support (basic)

✅ **Technical**:
   - 95%+ uptime
   - <500ms API response time
   - Secure (HTTPS, encrypted tokens)
   - Error tracking enabled

---

## Daily Stand-up Questions

Ask yourself every morning:
1. What did I ship yesterday?
2. What will I ship today?
3. What's blocking me?

---

## When You Get Stuck

### Technical Issues:
1. Check the error logs
2. Search Stack Overflow
3. Read the official docs
4. Ask AI (ChatGPT/Claude)
5. Post in Discord/Reddit

### Design Questions:
1. Look at competitor apps (Venmo, Splitwise, Cash App)
2. Check Dribbble for inspiration
3. Ask potential users
4. A/B test if possible

### Motivation:
1. Remember why you started
2. Look at your progress
3. Take a break
4. Talk to your co-founder/friend
5. Celebrate small wins

---

## Resources for Each Week

### Week 1:
- [JWT Best Practices](https://jwt.io/introduction)
- [React Native Auth Flow](https://reactnavigation.org/docs/auth-flow)
- [Twilio Verify Quickstart](https://www.twilio.com/docs/verify/quickstarts)

### Week 2:
- [RESTful API Design](https://restfulapi.net/)
- [React Native Navigation](https://reactnavigation.org/)
- [Expo Contacts API](https://docs.expo.dev/versions/latest/sdk/contacts/)

### Week 3:
- [Google Cloud Vision API](https://cloud.google.com/vision/docs)
- [OpenAI API Reference](https://platform.openai.com/docs/api-reference)
- [Expo Camera](https://docs.expo.dev/versions/latest/sdk/camera/)

### Week 4:
- [Stripe Payment Intents](https://stripe.com/docs/payments/payment-intents)
- [Plaid Quickstart](https://plaid.com/docs/quickstart/)
- [React Native Testing](https://reactnative.dev/docs/testing-overview)

---

**Remember**: Done is better than perfect. Ship early, iterate fast, and listen to users!

**Good luck! 🚀**
