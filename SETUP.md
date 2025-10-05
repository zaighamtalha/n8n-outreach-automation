# Setup Guide - LinkedIn Outreach Automation

Complete step-by-step guide to deploy the LinkedIn outreach automation system.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Database Setup](#database-setup)
3. [Get API Keys](#get-api-keys)
4. [Configure n8n](#configure-n8n)
5. [Import Workflow](#import-workflow)
6. [Configure Credentials](#configure-credentials)
7. [Set Up Telegram Webhook](#set-up-telegram-webhook)
8. [Test the System](#test-the-system)
9. [Go Live](#go-live)

---

## Prerequisites

Before starting, ensure you have:

- [ ] n8n instance (cloud or self-hosted with public URL)
- [ ] Supabase account (free tier works)
- [ ] Google account (for Gemini API)
- [ ] Telegram account
- [ ] Gmail account
- [ ] 20-30 minutes of setup time

---

## Database Setup

### Step 1: Create Supabase Project

1. Go to [supabase.com](https://supabase.com)
2. Click "Start your project"
3. Create a new organization (if needed)
4. Create a new project:
   - Name: `linkedin-outreach`
   - Database password: Generate strong password
   - Region: Choose closest to you
   - Wait 2-3 minutes for provisioning

### Step 2: Run Database Schema

1. In your Supabase project, go to **SQL Editor**
2. Click "New Query"
3. Copy and paste the contents of `schema.sql`
4. Click **Run** or press `Ctrl+Enter`
5. Verify table created: Go to **Table Editor** → `prospects`

### Step 3: Get Supabase Credentials

1. Go to **Settings** → **API**
2. Copy these values:
   ```
   Project URL: https://xxxxx.supabase.co
   anon/public key: eyJhbGc...
   ```
3. Save these for later

---

## Get API Keys

### 1. Google Gemini API

1. Visit [aistudio.google.com](https://aistudio.google.com)
2. Sign in with Google account
3. Click **"Get API Key"**
4. Click **"Create API Key in new project"** (or use existing)
5. Copy the API key (starts with `AIza...`)
6. Save for later

**Note:** Free tier includes 15 requests/minute, 1500/day

### 2. Telegram Bot Token

1. Open Telegram
2. Search for [@BotFather](https://t.me/botfather)
3. Send `/newbot`
4. Choose bot name (e.g., "LinkedIn Outreach Bot")
5. Choose username (e.g., `your_outreach_bot`)
6. Copy the bot token (looks like: `110201543:AAHdqTcvCH1vGWJxfSeofSAs0K5PALDsaw`)
7. Save for later

### 3. Get Your Telegram Chat ID

1. Search for [@userinfobot](https://t.me/userinfobot) on Telegram
2. Send any message
3. Copy your chat ID (e.g., `7015428018`)
4. Save for later

### 4. Gmail OAuth2 (for Email Sending)

**Option A: Use n8n's Google OAuth2**

1. In n8n, go to **Credentials** → **Add Credential**
2. Search for "Gmail OAuth2"
3. Follow the prompts to authenticate
4. Done!

**Option B: Create Your Own OAuth2 App**

1. Go to [Google Cloud Console](https://console.cloud.google.com)
2. Create new project or select existing
3. Enable Gmail API:
   - Go to **APIs & Services** → **Library**
   - Search "Gmail API"
   - Click **Enable**
4. Create OAuth2 credentials:
   - Go to **Credentials** → **Create Credentials** → **OAuth client ID**
   - Application type: **Web application**
   - Authorized redirect URIs: `https://your-n8n.com/rest/oauth2-credential/callback`
   - Copy Client ID and Client Secret
5. Configure OAuth consent screen if needed

---

## Configure n8n

### Self-Hosted n8n

**Docker:**
```bash
docker run -d --name n8n \
  -p 5678:5678 \
  -v ~/.n8n:/home/node/.n8n \
  n8nio/n8n
```

**Docker Compose:**
```yaml
version: '3'
services:
  n8n:
    image: n8nio/n8n
    ports:
      - "5678:5678"
    environment:
      - N8N_BASIC_AUTH_ACTIVE=true
      - N8N_BASIC_AUTH_USER=admin
      - N8N_BASIC_AUTH_PASSWORD=your-password
      - WEBHOOK_URL=https://your-domain.com/
    volumes:
      - ~/.n8n:/home/node/.n8n
```

**npm:**
```bash
npm install n8n -g
n8n start
```

### n8n Cloud

1. Go to [n8n.cloud](https://n8n.cloud)
2. Create account
3. Create new instance
4. Wait for provisioning

---

## Import Workflow

### Method 1: Import JSON File

1. Download `workflow.json` from this repository
2. In n8n, go to **Workflows**
3. Click **Import from File**
4. Select `workflow.json`
5. Click **Import**

### Method 2: Import from URL

1. In n8n, click **Add Workflow** → **Import from URL**
2. Paste: `https://raw.githubusercontent.com/YOUR_USERNAME/YOUR_REPO/main/workflow.json`
3. Click **Import**

---

## Configure Credentials

### 1. Supabase Credential

1. In n8n, go to **Credentials** → **Add Credential**
2. Search "Supabase"
3. Fill in:
   - **Host:** `https://xxxxx.supabase.co` (your Project URL)
   - **Service Role Secret:** Use your `anon` key from earlier
4. Click **Save**
5. **Important:** Note the credential ID for replacement

### 2. Google Gemini (PaLM) API Credential

1. Go to **Credentials** → **Add Credential**
2. Search "Google PaLM API" or "Google Gemini"
3. Fill in:
   - **API Key:** Your Gemini API key (AIza...)
4. Click **Save**

### 3. Telegram API Credential

1. Go to **Credentials** → **Add Credential**
2. Search "Telegram"
3. Fill in:
   - **Access Token:** Your bot token from BotFather
4. Click **Save**

### 4. Gmail OAuth2 Credential

1. Go to **Credentials** → **Add Credential**
2. Search "Gmail OAuth2"
3. Click **Connect my account**
4. Follow Google authentication flow
5. Grant permissions
6. Click **Save**

---

## Set Up Telegram Webhook

### Step 1: Get Your n8n Webhook URL

1. Open the imported workflow in n8n
2. Find the **"Webhook - Telegram"** node
3. Click on it
4. Copy the **Production URL** (looks like: `https://your-n8n.com/webhook/telegram-bot`)

### Step 2: Set Telegram Webhook

**Option A: Using Browser**

Open this URL in your browser (replace placeholders):
```
https://api.telegram.org/bot<YOUR_BOT_TOKEN>/setWebhook?url=<YOUR_WEBHOOK_URL>
```

Example:
```
https://api.telegram.org/bot110201543:AAHdqTcvCH1vGWJxfSeofSAs0K5PALDsaw/setWebhook?url=https://your-n8n.com/webhook/telegram-bot
```

**Option B: Using curl**

```bash
curl -X POST "https://api.telegram.org/bot<YOUR_BOT_TOKEN>/setWebhook" \
  -H "Content-Type: application/json" \
  -d '{"url": "<YOUR_WEBHOOK_URL>"}'
```

**Expected Response:**
```json
{
  "ok": true,
  "result": true,
  "description": "Webhook was set"
}
```

### Step 3: Verify Webhook

```bash
curl "https://api.telegram.org/bot<YOUR_BOT_TOKEN>/getWebhookInfo"
```

Should return your webhook URL.

---

## Replace Credential Placeholders

In the imported workflow, replace ALL credential placeholders:

### Find and Replace:

1. Open workflow in n8n
2. For each node with credentials:
   - Click on the node
   - Select your newly created credential from dropdown
   - Save

**OR** manually edit workflow JSON:

```json
// Find these placeholders:
"{{SUPABASE_CREDENTIAL_ID}}"     → Your Supabase credential ID
"{{GEMINI_CREDENTIAL_ID}}"       → Your Gemini credential ID
"{{TELEGRAM_CREDENTIAL_ID}}"     → Your Telegram credential ID
"{{GMAIL_CREDENTIAL_ID}}"        → Your Gmail credential ID
"{{TELEGRAM_CHAT_ID}}"           → Your personal chat ID
```

### How to Find Credential IDs:

1. Go to **Credentials** in n8n
2. Click on a credential
3. Check URL: `https://your-n8n.com/credentials/Kb837fXg4bhm5asQ` ← This is the ID

---

## Test the System

### Test 1: Add a Test Prospect

1. Go to Supabase → **Table Editor** → `prospects`
2. Click **Insert** → **Insert row**
3. Fill in:
   ```
   name: John Doe
   title: Senior Recruiter
   company: TechCorp
   email: john.doe@example.com (optional)
   linkedin_url: https://linkedin.com/in/johndoe
   profile_summary: Experienced tech recruiter
   status: new
   ```
4. Click **Save**

### Test 2: Manually Trigger Workflow

1. In n8n, open the workflow
2. Find **"Every 15 Minutes"** node
3. Click **Execute Node** (play button)
4. Check execution:
   - Should process the prospect
   - Generate AI message
   - Send to Telegram

### Test 3: Telegram Approval

1. Check your Telegram
2. You should receive a message with:
   - Prospect details
   - Generated message
   - Buttons: [Open LinkedIn] [✅ Sent] [❌ Skip]
3. Click **✅ Sent** or **❌ Skip**
4. Verify confirmation message received

### Test 4: Check Database

1. Go to Supabase → `prospects` table
2. Refresh
3. Verify:
   - `ai_message` field is populated
   - `status` changed to `sent` or `rejected`
   - Timestamps are filled

---

## Go Live

### 1. Activate Workflow

1. In n8n, open the workflow
2. Click **Active** toggle (top right)
3. Workflow now runs every 15 minutes

### 2. Add Real Prospects

**Manual Entry:**
- Use Supabase table editor
- Insert prospects with `status: new`

**Bulk Import (CSV):**
1. Prepare CSV:
   ```csv
   name,title,company,email,linkedin_url,profile_summary,status
   Sarah Johnson,Tech Recruiter,StartupHub,sarah@startup.com,https://linkedin.com/in/sarahj,Expert in AI hiring,new
   ```
2. In Supabase → Table Editor → `prospects`
3. Click **Import data from CSV**
4. Upload and map columns

**Programmatic:**
```javascript
// Using Supabase JS client
const { data, error } = await supabase
  .from('prospects')
  .insert([
    {
      name: 'Jane Smith',
      title: 'HR Director',
      company: 'BigCo',
      email: 'jane@bigco.com',
      linkedin_url: 'https://linkedin.com/in/janesmith',
      profile_summary: 'Leads talent acquisition',
      status: 'new'
    }
  ])
```

### 3. Monitor Performance

**Daily Checks:**
- Supabase: Count prospects by status
- n8n: Check execution logs for errors
- Telegram: Respond to approval requests
- Gmail: Verify sending quota

**Weekly Review:**
- Response rates by prospect type
- AI message quality
- Adjust prompts if needed

---

## Maintenance

### Daily Tasks
- [ ] Respond to Telegram approval requests (10-15 min)
- [ ] Check for failed executions in n8n
- [ ] Add new prospects to database

### Weekly Tasks
- [ ] Review response rates
- [ ] Optimize AI prompts based on results
- [ ] Archive old prospects (status: sent, rejected)
- [ ] Check API quota usage

### Monthly Tasks
- [ ] Analyze conversion metrics
- [ ] A/B test message variations
- [ ] Update prospect targeting criteria
- [ ] Clean database (remove old records)

---

## Troubleshooting

### Workflow Not Running

**Check:**
- [ ] Workflow is activated (toggle ON)
- [ ] Schedule trigger is enabled
- [ ] No credential errors in execution log

**Fix:**
1. Deactivate and reactivate workflow
2. Check n8n logs for errors
3. Verify all credentials are valid

### No Telegram Messages

**Check:**
- [ ] Bot token is correct
- [ ] Webhook is set (run getWebhookInfo)
- [ ] Chat ID is correct
- [ ] n8n has public webhook URL

**Fix:**
1. Re-set Telegram webhook
2. Test bot by sending `/start`
3. Verify webhook URL is accessible

### AI Generation Fails

**Check:**
- [ ] Gemini API key is valid
- [ ] Not exceeding quota (15 req/min)
- [ ] Prompt node has prospect data

**Fix:**
1. Test Gemini API directly
2. Check for API quota errors
3. Verify prospect has required fields

### Emails Not Sending

**Check:**
- [ ] Gmail OAuth2 is authenticated
- [ ] Not exceeding daily limit (500)
- [ ] Email address is valid

**Fix:**
1. Re-authenticate Gmail
2. Check sent folder for confirmations
3. Verify email field in database

---

## Security Checklist

- [ ] Never commit API keys to Git
- [ ] Use environment variables for secrets
- [ ] Restrict Supabase RLS policies
- [ ] Enable n8n basic auth
- [ ] Use HTTPS for webhooks
- [ ] Regularly rotate API keys
- [ ] Monitor for unusual activity

---

## Next Steps

1. **Optimize prompts** - Test different message styles
2. **Track metrics** - Build dashboard for response rates
3. **Scale gradually** - Start with 20-30 prospects/day
4. **Iterate** - Improve based on real responses
5. **Automate more** - Add response detection, follow-ups

---

## Support

- **Issues:** [GitHub Issues](https://github.com/YOUR_USERNAME/YOUR_REPO/issues)
- **Documentation:** [Main README](README.md)
- **Community:** [Discussions](https://github.com/YOUR_USERNAME/YOUR_REPO/discussions)

---

**Setup Complete! 🚀**

Your LinkedIn outreach automation is now ready. Start with a small batch of prospects and scale as you optimize.

*Last Updated: October 2025*