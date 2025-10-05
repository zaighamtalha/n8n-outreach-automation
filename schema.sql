-- LinkedIn Outreach Automation - Database Schema
-- Supabase PostgreSQL

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Main prospects table
CREATE TABLE prospects (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  
  -- Prospect Information
  name TEXT NOT NULL,
  title TEXT,
  company TEXT,
  email TEXT,
  linkedin_url TEXT,
  profile_summary TEXT,
  outreach_channel TEXT DEFAULT 'linkedin',
  
  -- AI Generated Content
  ai_message TEXT,
  generated_at TIMESTAMP WITH TIME ZONE,
  word_count INTEGER,
  quality_passed BOOLEAN,
  
  -- Email Tracking
  email_subject TEXT,
  email_body TEXT,
  email_sent_at TIMESTAMP WITH TIME ZONE,
  email_status TEXT,
  gmail_message_id TEXT,
  gmail_thread_id TEXT,
  
  -- Workflow Status
  status TEXT DEFAULT 'new' CHECK (status IN ('new', 'ai_generated', 'approved', 'queued', 'sent', 'rejected')),
  
  -- Timestamps
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  approved_at TIMESTAMP WITH TIME ZONE,
  rejected_at TIMESTAMP WITH TIME ZONE,
  scheduled_send_time TIMESTAMP WITH TIME ZONE,
  actual_send_time TIMESTAMP WITH TIME ZONE,
  
  -- Response Tracking
  responded BOOLEAN DEFAULT FALSE,
  response_date TIMESTAMP WITH TIME ZONE,
  response_type TEXT CHECK (response_type IN ('positive', 'neutral', 'negative', 'no_response')),
  notes TEXT
);

-- Indexes for performance
CREATE INDEX idx_prospects_status ON prospects(status);
CREATE INDEX idx_prospects_created_at ON prospects(created_at DESC);
CREATE INDEX idx_prospects_email_sent_at ON prospects(email_sent_at DESC);
CREATE INDEX idx_prospects_company ON prospects(company);
CREATE INDEX idx_prospects_scheduled_send ON prospects(scheduled_send_time);
CREATE INDEX idx_prospects_linkedin_url ON prospects(linkedin_url);

-- Update timestamp trigger
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$ LANGUAGE plpgsql;

CREATE TRIGGER update_prospects_updated_at
  BEFORE UPDATE ON prospects
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- Optional: Activity log table for detailed tracking
CREATE TABLE prospect_activity_log (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  prospect_id UUID REFERENCES prospects(id) ON DELETE CASCADE,
  activity_type TEXT NOT NULL,
  details JSONB,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_activity_prospect_id ON prospect_activity_log(prospect_id);
CREATE INDEX idx_activity_created_at ON prospect_activity_log(created_at DESC);

-- Optional: Analytics view
CREATE OR REPLACE VIEW prospect_analytics AS
SELECT 
  status,
  COUNT(*) as count,
  COUNT(*) FILTER (WHERE email IS NOT NULL) as has_email_count,
  COUNT(*) FILTER (WHERE email_sent_at IS NOT NULL) as email_sent_count,
  COUNT(*) FILTER (WHERE quality_passed = true) as quality_passed_count,
  COUNT(*) FILTER (WHERE responded = true) as responded_count,
  ROUND(AVG(word_count), 0) as avg_word_count
FROM prospects
GROUP BY status;

-- Sample data for testing (optional)
-- Uncomment to insert test prospects

/*
INSERT INTO prospects (name, title, company, email, linkedin_url, profile_summary, status) VALUES
  ('Sarah Johnson', 'Senior Technical Recruiter', 'TechRecruit Pro', 'sarah.j@techrecruit.example.com', 'https://linkedin.com/in/sarahjohnson-recruiter', '10+ years placing software engineers in Fortune 500 companies', 'new'),
  ('Michael Chen', 'Head of Talent Acquisition', 'StartupHub', NULL, 'https://linkedin.com/in/michael-chen-talent', 'Specializes in AI/ML talent for early-stage startups', 'new'),
  ('Emily Rodriguez', 'HR Director', 'GlobalTech Inc', 'emily.r@globaltech.example.com', 'https://linkedin.com/in/emilyrodriguez', 'Leading talent strategy for 500+ engineering team', 'new');
*/

-- Row Level Security (RLS) - Optional but recommended
-- Uncomment if you want to restrict access

/*
ALTER TABLE prospects ENABLE ROW LEVEL SECURITY;

-- Policy: Allow service role full access
CREATE POLICY "Service role has full access" ON prospects
  FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);

-- Policy: Authenticated users can read all
CREATE POLICY "Authenticated users can read" ON prospects
  FOR SELECT
  TO authenticated
  USING (true);

-- Policy: Only service role can insert/update/delete
CREATE POLICY "Only service role can modify" ON prospects
  FOR ALL
  TO authenticated
  USING (false)
  WITH CHECK (false);
*/

-- Useful queries for monitoring

-- Get prospect counts by status
-- SELECT status, COUNT(*) FROM prospects GROUP BY status ORDER BY COUNT(*) DESC;

-- Get prospects ready to process
-- SELECT * FROM prospects WHERE status IN ('new', 'approved', 'queued') ORDER BY created_at;

-- Get daily activity summary
-- SELECT DATE(created_at) as date, status, COUNT(*) FROM prospects GROUP BY DATE(created_at), status ORDER BY date DESC;

-- Get response rate
-- SELECT 
--   COUNT(*) FILTER (WHERE status = 'sent') as sent_count,
--   COUNT(*) FILTER (WHERE responded = true) as responded_count,
--   ROUND(100.0 * COUNT(*) FILTER (WHERE responded = true) / NULLIF(COUNT(*) FILTER (WHERE status = 'sent'), 0), 2) as response_rate_pct
-- FROM prospects;

COMMENT ON TABLE prospects IS 'Stores LinkedIn outreach prospects and tracks their journey through the automation workflow';
COMMENT ON COLUMN prospects.status IS 'Workflow status: new -> ai_generated -> approved/rejected -> queued -> sent';
COMMENT ON COLUMN prospects.quality_passed IS 'Whether AI-generated message passed quality validation';
COMMENT ON COLUMN prospects.outreach_channel IS 'Primary channel: linkedin or email';