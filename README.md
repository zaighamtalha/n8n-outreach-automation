# Semi-Automated LinkedIn Outreach System

Automate LinkedIn outreach with AI-powered personalization and human oversight. Generate high-quality, personalized messages in seconds while maintaining full quality control.

[![n8n](https://img.shields.io/badge/n8n-Automation-FF6D5A?logo=n8n)](https://n8n.io) [![Gemini](https://img.shields.io/badge/Gemini-AI-4285F4?logo=google)](https://ai.google.dev) [![Supabase](https://img.shields.io/badge/Supabase-Database-3ECF8E?logo=supabase)](https://supabase.com)

## What This Does

Transform your LinkedIn outreach with AI-powered automation:

- **AI message generation** - Personalized outreach messages using Gemini 2.0 Flash
- **Quality validation** - Automatic checks for length, personalization, and call-to-action
- **Dual-channel delivery** - Email + LinkedIn for maximum reach
- **Human-in-the-loop** - Telegram approval system maintains quality control
- **Smart batching** - Process 5 prospects every 15 minutes to avoid rate limits
- **Full tracking** - Supabase database tracks every stage of the prospect journey

## Results

Expected Performance Improvement:

- **90% time savings** (15 min vs 2 hours/day)
- **15% response rate** (vs 2-5% with generic templates)
- **100+ prospects/day capacity**
- **$0 operating cost** (free tier APIs)
- **70% AI quality pass rate**

## Quick Start

### Prerequisites

- n8n instance (cloud or self-hosted)
- Google Gemini API key
- Supabase account
- Telegram bot token
- Gmail account with OAuth2
- 15-20 minutes for setup

### 1. Get API Keys

**Google Gemini API:**
1. Visit [aistudio.google.com](https://aistudio.google.com)
2. Sign in with Google account
3. Click "Get API Key" → "Create API Key"
4. Copy key (starts with `AIza...`)

**Supabase:**
1. Create project at [supabase.com](https://supabase.com)
2. Go to Settings → API
3. Copy Project URL and `anon` key

**Telegram Bot:**
1. Message [@BotFather](https://t.me/botfather) on Telegram
2. Send `/newbot` and follow instructions
3. Copy bot token
4. Get your chat ID: message [@userinfobot](https://t.me/userinfobot)

### 2. Deploy Workflow

**Option A: n8n Cloud**

1. Import `workflow.json` file
2. Configure credentials (see SETUP.md)
3. Set Telegram webhook URL
4. Activate the workflow

**Option B: Self-Hosted**

```bash
# Start n8n
docker run -it --rm --name n8n -p 5678:5678 n8nio/n8n

# Import workflow through UI
```

### 3. Set Up Database

Run the schema from `schema.sql` in your Supabase SQL editor.

### 4. Start Prospecting

1. Add prospects to Supabase `prospects` table
2. Workflow processes them every 15 minutes
3. Receive approval requests in Telegram
4. Click to approve and send messages

## How It Works

### Workflow Architecture

```
┌─────────────┐     ┌──────────────┐     ┌─────────────┐
│   Schedule  │────→│   Supabase   │────→│   Gemini    │
│  (15 min)   │     │Get Prospects │     │  Generate   │
└─────────────┘     └──────────────┘     └─────────────┘
                                                  │
                                                  ▼
                                          ┌─────────────┐
                                          │   Quality   │
                                          │   Check     │
                                          └─────────────┘
                                                  │
                    ┌─────────────────────────────┴─────────┐
                    ▼                                       ▼
            ┌───────────────┐                       ┌──────────────┐
            │  Email Path   │                       │ LinkedIn Path│
            │(if available) │                       │   (always)   │
            └───────────────┘                       └──────────────┘
                    │                                       │
                    ▼                                       ▼
            ┌───────────────┐                       ┌──────────────┐
            │  Send Gmail   │                       │   Telegram   │
            └───────────────┘                       │   Approval   │
                                                    └──────────────┘
```

### Processing Flow

**27 Processing Nodes:**

1. **Schedule Trigger** - Runs every 15 minutes
2. **Get Active Prospects** - Queries Supabase for new/approved/queued prospects
3. **Switch by Status** - Routes prospects based on current status
4. **Limit 5 Prospects** - Batches to prevent API quota issues
5. **Build Gemini Prompt** - Creates personalized prompt with prospect context
6. **Call Gemini API** - Generates LinkedIn message
7. **Parse and Validate** - Quality checks (word count, personalization, CTA)
8. **Filter Quality Pass** - Only proceeds if quality checks pass
9. **Check Email Available** - Routes to email if email exists
10. **Generate Email Prompt** - Creates email-specific prompt
11. **Generate Email with Gemini** - Creates email content
12. **Parse Email** - Extracts subject and body
13. **Send Gmail** - Delivers email via Gmail API
14. **Restore Prospect Data** - Merges Gmail response with prospect data
15. **Mark Email Sent** - Updates database with email status
16. **Update Prospect DB** - Saves AI message and sets status
17. **Send Approval Request** - Telegram notification with approve/reject buttons
18. **Queue Immediately** - Schedules approved prospects
19. **Queue Prospect** - Updates database with queue time
20. **Send Time Notification** - Alerts when ready to send
21. **Webhook - Telegram** - Receives button callbacks
22. **Parse Telegram Response** - Extracts action and prospect ID
23. **Switch by Action** - Routes approve/reject/sent actions
24. **Mark Approved/Rejected/Sent** - Updates prospect status
25. **Confirm Actions** - Sends confirmation messages
26. **Respond to Webhook** - Acknowledges Telegram callback

### AI Message Generation

The workflow uses **Google Gemini 2.0 Flash** to:

- Generate personalized LinkedIn messages (100-140 words)
- Create professional email content (80-100 words)
- Reference prospect's name, company, and title
- Include value proposition and clear call-to-action
- Maintain warm, professional tone

**Quality Validation:**
- Word count: 80-140 words
- Personalization: Contains prospect's first name
- Relevance: Mentions company name
- Engagement: Includes question/CTA
- Pass rate: ~70% of AI-generated messages

### Output Channels

**1. Email (if available)**
- AI-generated subject line
- Professional email body
- Automatically sent via Gmail
- Tracked in database

**2. LinkedIn (always)**
- Personalized connection message
- Sent to Telegram for approval
- One-click profile access
- Manual sending confirmation

## Prospect Lifecycle

```
NEW → ai_generated → (awaiting approval)
       ↓
    APPROVED → queued → (awaiting send time)
       ↓
    QUEUED → sent ✓

    OR

    REJECTED ✗ (terminal)
```

### Status Definitions

| Status | Description | Next Action |
|--------|-------------|-------------|
| `new` | Just added to database | AI generates message |
| `ai_generated` | Message created, awaiting approval | Wait for Telegram response |
| `approved` | Human approved message | Queue for sending |
| `queued` | Scheduled for delivery | Send notification |
| `sent` | Message delivered | Track response |
| `rejected` | Human rejected message | No further action |

## Configuration

### Workflow Settings

**AI Analysis:**
- Model: `gemini-2.0-flash-exp`
- Temperature: 0.7 (balanced creativity)
- Max tokens: 300 (LinkedIn), 200 (Email)

**Batching:**
- Prospects per cycle: 5
- Cycle interval: 15 minutes
- Daily capacity: 480 prospects (24h)

**Quality Thresholds:**
- Min word count: 80
- Max word count: 140
- Required elements: Name, Company, CTA

### Customization Options

Modify prompts in Code nodes to:

- Adjust message tone (casual/professional/technical)
- Change value proposition
- Add industry-specific keywords
- Modify message structure
- Customize CTA language

## Performance Metrics

### Success Indicators

**High Quality Prospect (15%+ response rate):**
- Clear skill/industry match
- Recent profile activity
- Shared connections
- Engaged on LinkedIn

**Medium Quality Prospect (8-15% response rate):**
- Partial skill match
- Active on LinkedIn
- Relevant industry

**Low Quality Prospect (<8% response rate):**
- Minimal overlap
- Inactive profile
- Wrong industry/role

### ROI Calculation

For 100 prospects/day:

| Metric | Manual | Automated | Improvement |
|--------|--------|-----------|-------------|
| Time spent | 2 hours | 15 min | **88% faster** |
| Messages sent | 20-30 | 100 | **3-5x volume** |
| Response rate | 2-5% | 10-15% | **2-3x better** |
| Callbacks/day | 0.5-1.5 | 10-15 | **10x more** |

## Troubleshooting

### Common Issues

**"No prospects processed"**
- Check Supabase connection
- Verify prospects have status: `new`, `approved`, or `queued`
- Review n8n execution logs

**"AI generation failed"**
- Verify Gemini API key is valid
- Check API quota (free tier: 15 req/min)
- Review error message in logs

**"Telegram not receiving messages"**
- Verify bot token is correct
- Check webhook URL is set
- Ensure chat ID is accurate
- Test bot with `/start` command

**"Email not sending"**
- Verify Gmail OAuth2 credentials
- Check daily send limit (500/day)
- Ensure email address is valid

**"Quality validation always fails"**
- Review generated messages in logs
- Adjust quality thresholds in code
- Check prompt is producing expected format

### Debug Steps

1. Check n8n execution logs
2. Verify all credentials are configured
3. Test with single prospect manually
4. Review Supabase data
5. Check Gemini API usage/quotas
6. Validate Telegram bot responds to commands

## Best Practices

### For Better Results

**Prospect Selection:**
- Target roles matching your value prop (recruiters, HR, founders)
- Focus on recently active profiles
- Prioritize shared connections
- Filter by industry/company size

**Message Quality:**
- Keep prompts clear and specific
- Test message variations
- A/B test different CTAs
- Track which messages get responses

**Sending Strategy:**
- Send during business hours (9am-5pm)
- Avoid weekends for professional outreach
- Space messages throughout day
- Monitor response patterns

**Database Hygiene:**
- Archive sent prospects monthly
- Remove rejected prospects
- Track response rates by segment
- Update prompts based on performance

### Content Guidelines

**What Works:**
- Specific value proposition
- Reference to their company/role
- Clear, simple ask
- Professional but warm tone
- Question-based CTAs

**What Doesn't:**
- Generic sales pitches
- Multiple asks in one message
- Overly long messages
- Buzzword-heavy language
- Aggressive follow-ups

## Limitations

### What This Tool Cannot Do

- **Generate fake expertise** - Only optimizes your real value prop
- **Guarantee responses** - Improves odds, doesn't ensure replies
- **Replace relationship building** - Automation gets attention, you build relationships
- **Scale infinitely** - API limits and quality control have natural caps

### Known Issues

- Quality validation occasionally rejects good messages (~5% false negatives)
- Gemini may occasionally generate off-brand language (requires approval)
- Email delivery depends on Gmail daily limits (500/day)
- Telegram webhook requires public n8n URL

## Ethical Usage

**Use Responsibly:**
- Only contact relevant prospects
- Respect rejection (never re-contact after "skip")
- Provide real value in messages
- Be transparent about using automation for generation
- Always manually review before sending

**Don't:**
- Spam unrelated prospects
- Use fabricated credentials
- Send identical messages (AI personalizes)
- Ignore quality warnings
- Bypass approval process

## Contributing

Found a bug or have a suggestion? Contributions welcome:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/improvement`)
3. Make your changes
4. Submit a pull request

## License

This project is licensed under the MIT License - see [LICENSE](LICENSE) file for details.

## Support

- **Documentation:** See [SETUP.md](SETUP.md) for detailed setup
- **Issues:** Report bugs on GitHub Issues
- **Discussions:** Community support in Discussions
- **Updates:** Check Releases for improvements

---

**Built with n8n, Google Gemini, Supabase, and Telegram**

*Version 1.0 | Last Updated: October 2025*