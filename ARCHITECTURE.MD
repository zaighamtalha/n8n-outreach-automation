# Architecture Documentation

## System Overview

The LinkedIn Outreach Automation is a semi-automated system that combines AI message generation with human oversight to create personalized outreach at scale.

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         USER LAYER                               │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐      │
│  │   Supabase   │    │   Telegram   │    │   LinkedIn   │      │
│  │  (Add Data)  │    │  (Approve)   │    │ (Send Msg)   │      │
│  └──────────────┘    └──────────────┘    └──────────────┘      │
└─────────────────────────────────────────────────────────────────┘
                                 ↕
┌─────────────────────────────────────────────────────────────────┐
│                      ORCHESTRATION LAYER (n8n)                   │
│  ┌────────────┐  ┌────────────┐  ┌────────────┐  ┌───────────┐ │
│  │  Schedule  │→ │   Route    │→ │  Generate  │→ │  Validate │ │
│  │  Trigger   │  │ Prospects  │  │  AI Msg    │  │  Quality  │ │
│  └────────────┘  └────────────┘  └────────────┘  └───────────┘ │
│                                                                   │
│  ┌────────────┐  ┌────────────┐  ┌────────────┐  ┌───────────┐ │
│  │   Email    │→ │   Update   │→ │  Telegram  │→ │  Process  │ │
│  │  (if has)  │  │  Database  │  │  Approval  │  │  Response │ │
│  └────────────┘  └────────────┘  └────────────┘  └───────────┘ │
└─────────────────────────────────────────────────────────────────┘
                                 ↕
┌─────────────────────────────────────────────────────────────────┐
│                       SERVICE LAYER                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐          │
│  │   Gemini AI  │  │   Supabase   │  │  Gmail API   │          │
│  │  (Generate)  │  │  (Database)  │  │   (Send)     │          │
│  └──────────────┘  └──────────────┘  └──────────────┘          │
└─────────────────────────────────────────────────────────────────┘
```

## Data Flow Diagram

### Main Processing Flow

```
START: New Prospect Added
         │
         ▼
┌────────────────────┐
│ Schedule Trigger   │  Every 15 minutes
│ (Runs workflow)    │
└─────────┬──────────┘
          │
          ▼
┌────────────────────┐
│ Get Active         │  status IN ('new', 'approved', 'queued')
│ Prospects          │
└─────────┬──────────┘
          │
          ▼
┌────────────────────┐
│ Switch by Status   │
└──┬─────┬──────┬────┘
   │     │      │
   │     │      └──────────────┐
   │     │                     │
   ▼     ▼                     ▼
 NEW  APPROVED              QUEUED
   │     │                     │
   ▼     ▼                     ▼
[AI Gen] [Queue]          [Notify]
```

### AI Generation Path (NEW → AI_GENERATED)

```
┌────────────────┐
│ Limit 5        │  Batch control
│ Prospects      │
└───────┬────────┘
        │
        ▼
┌────────────────┐
│ Build Gemini   │  Create personalized prompt
│ Prompt         │  with prospect context
└───────┬────────┘
        │
        ▼
┌────────────────┐
│ Call Gemini    │  POST /generateContent
│ API            │  temperature: 0.7
└───────┬────────┘
        │
        ▼
┌────────────────┐
│ Parse &        │  ✓ Word count (80-140)
│ Validate       │  ✓ Has name
└───────┬────────┘  ✓ Has company
        │           ✓ Has CTA
        ▼
┌────────────────┐
│ Filter Quality │  Only pass if all checks ✓
│ Pass           │
└───────┬────────┘
        │
        ▼
    Has Email?
    │       │
   Yes      No
    │       │
    ▼       ▼
 [Email]  [LinkedIn Only]
```

### Email Path (Parallel to LinkedIn)

```
┌────────────────┐
│ Generate Email │  Different prompt
│ Prompt         │  (80-100 words, formal)
└───────┬────────┘
        │
        ▼
┌────────────────┐
│ Generate Email │  Gemini API
│ with Gemini    │
└───────┬────────┘
        │
        ▼
┌────────────────┐
│ Parse Email    │  Extract subject + body
└───────┬────────┘
        │
        ▼
┌────────────────┐
│ Send Gmail     │  Gmail API
└───────┬────────┘
        │
        ▼
┌────────────────┐
│ Restore        │  Merge Gmail response
│ Prospect Data  │  with prospect data
└───────┬────────┘
        │
        ▼
┌────────────────┐
│ Mark Email     │  Update: email_sent_at,
│ Sent           │  email_status = 'sent'
└────────────────┘
```

### Approval Flow (AI_GENERATED → APPROVED/REJECTED)

```
┌────────────────┐
│ Update         │  Save ai_message
│ Prospect DB    │  status = 'ai_generated'
└───────┬────────┘
        │
        ▼
┌────────────────┐
│ Send Approval  │  Telegram message with:
│ Request        │  - Prospect details
└───────┬────────┘  - Generated message
        │           - Buttons: ✅ Sent / ❌ Skip
        │
        ▼
┌────────────────┐
│ User Clicks    │  Callback to webhook
│ Button         │
└───────┬────────┘
        │
        ▼
┌────────────────┐
│ Webhook        │  POST /telegram-bot
│ Receives       │
└───────┬────────┘
        │
        ▼
┌────────────────┐
│ Parse Telegram │  Extract action & ID
│ Response       │  data: "sent:uuid"
└───────┬────────┘
        │
        ▼
┌────────────────┐
│ Switch by      │
│ Action         │
└──┬──────┬───┬──┘
   │      │   │
approve reject sent
   │      │   │
   ▼      ▼   ▼
[APPROVE][REJECT][SENT]
   │      │   │
   ▼      ▼   ▼
Update  Update Update
  DB     DB    DB
```

## Component Breakdown

### 1. Schedule Trigger
- **Type:** Time-based trigger
- **Interval:** 15 minutes
- **Purpose:** Initiates workflow execution
- **Output:** Triggers next node

### 2. Get Active Prospects (Supabase Node)
- **Operation:** SELECT with filters
- **Query:**
  ```sql
  SELECT * FROM prospects 
  WHERE status IN ('new', 'approved', 'queued')
  ```
- **Output:** Array of prospect objects

### 3. Switch by Status (Switch Node)
- **Logic:** Route based on `status` field
- **Outputs:**
  - `new_prospects` → AI Generation path
  - `approved_prospects` → Queue path
  - `queued_prospects` → Notification path

### 4. AI Generation Pipeline

**4.1 Limit 5 Prospects (Code Node)**
```javascript
const items = $input.all();
return items.slice(0, 5);  // Batch size = 5
```

**4.2 Build Gemini Prompt (Code Node)**
```javascript
const prompt = `You are an expert outreach specialist...
RECRUITER: ${name}, ${title} at ${company}
Write a personalized LinkedIn message (100-140 words)...`;
```

**4.3 Call Gemini API (HTTP Request)**
- **Method:** POST
- **URL:** `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash-exp:generateContent`
- **Body:**
  ```json
  {
    "contents": [{"parts": [{"text": "..."}]}],
    "generationConfig": {
      "temperature": 0.7,
      "maxOutputTokens": 300
    }
  }
  ```

**4.4 Parse and Validate (Code Node)**
```javascript
const qualityPass = 
  wordCount >= 80 && wordCount <= 140 &&
  hasName && hasCompany && hasCTA;
```

### 5. Email Pipeline (Conditional)

**Trigger Condition:** Prospect has valid email

**5.1 Generate Email Prompt**
- Different tone (more formal)
- Shorter (80-100 words)
- Includes subject line

**5.2 Send Gmail**
- Uses Gmail OAuth2
- Tracks message ID
- Records send timestamp

### 6. Telegram Approval System

**6.1 Send Approval Request**
```javascript
{
  text: "📬 New LinkedIn Outreach...",
  inline_keyboard: [
    [{ text: "🔗 Open LinkedIn", url: "..." }],
    [
      { text: "✅ Sent", callback_data: "sent:uuid" },
      { text: "❌ Skip", callback_data: "reject:uuid" }
    ]
  ]
}
```

**6.2 Webhook Processing**
- Path: `/webhook/telegram-bot`
- Receives: Telegram callback query
- Parses: `action:prospect_id`

**6.3 Action Routing**
- `approve` → Mark approved → Queue
- `reject` → Mark rejected → Terminal
- `sent` → Mark sent → Terminal

## Database Schema

### prospects Table

| Field | Type | Description |
|-------|------|-------------|
| id | UUID | Primary key |
| name | TEXT | Prospect name |
| title | TEXT | Job title |
| company | TEXT | Company name |
| email | TEXT | Email (optional) |
| linkedin_url | TEXT | LinkedIn profile |
| status | TEXT | Workflow state |
| ai_message | TEXT | Generated message |
| email_sent_at | TIMESTAMP | Email delivery time |
| actual_send_time | TIMESTAMP | LinkedIn send time |
| responded | BOOLEAN | Response received |

### Status States

```
new → ai_generated → approved → queued → sent
                        ↓
                    rejected (terminal)
```

## API Integrations

### 1. Gemini API
- **Endpoint:** `/v1beta/models/gemini-2.0-flash-exp:generateContent`
- **Rate Limit:** 15 req/min (free tier)
- **Use Cases:**
  - LinkedIn message generation
  - Email generation

### 2. Supabase
- **Operations:** SELECT, UPDATE, INSERT
- **Tables:** `prospects`, `prospect_activity_log`
- **Auth:** Service role key

### 3. Telegram Bot API
- **Endpoints:**
  - `/sendMessage` - Send notifications
  - `/setWebhook` - Configure webhook
- **Webhook:** Receives button callbacks

### 4. Gmail API
- **Operations:** `messages.send`
- **Auth:** OAuth2
- **Quota:** 500 emails/day

## Error Handling

### Retry Strategy
- **Gemini API:** 3 retries with exponential backoff
- **Supabase:** Automatic retry on connection loss
- **Gmail:** Queue failed sends for manual review

### Validation Points
1. **Pre-AI Generation:** Check required fields exist
2. **Post-AI Generation:** Quality validation
3. **Pre-Send:** Verify email format
4. **Post-Send:** Confirm delivery

## Performance Optimization

### Batching Strategy
- Process 5 prospects per 15-min cycle
- Daily capacity: 480 prospects
- Prevents API rate limiting

### Caching
- Credential caching in n8n
- Supabase connection pooling

### Monitoring
- n8n execution logs
- Supabase query analytics
- Telegram delivery confirmations

## Security Considerations

### Credential Management
- Store in n8n encrypted credential store
- Never log API keys
- Rotate quarterly

### Data Privacy
- PII stored only in Supabase
- No prospect data in logs
- GDPR-compliant deletion

### Webhook Security
- Telegram webhook validation
- HTTPS-only endpoints
- IP whitelisting (optional)

## Scaling Considerations

### Current Limits
- 480 prospects/day (5 per 15min)
- 500 emails/day (Gmail limit)
- 1500 Gemini requests/day (free tier)

### Scaling Options
1. **Horizontal:** Multiple n8n instances
2. **Vertical:** Paid Gemini tier (higher quota)
3. **Queue System:** Redis for prospect queue
4. **Load Balancing:** Distribute across time zones

## Deployment Options

### Option 1: n8n Cloud
- Managed hosting
- Automatic updates
- Built-in monitoring

### Option 2: Self-Hosted (Docker)
```yaml
services:
  n8n:
    image: n8nio/n8n
    ports:
      - "5678:5678"
    environment:
      - WEBHOOK_URL=https://n8n.yourdomain.com/
    volumes:
      - ~/.n8n:/home/node/.n8n
```

### Option 3: Kubernetes
- High availability
- Auto-scaling
- Advanced monitoring

## Maintenance

### Daily
- Monitor execution logs
- Respond to approvals
- Check API quotas

### Weekly
- Review response rates
- Optimize prompts
- Archive old prospects

### Monthly
- Rotate API keys
- Update dependencies
- Performance audit

---

*Last Updated: October 2025*