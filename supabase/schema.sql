-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Users table (managed by Supabase Auth, but we'll create a profile table)
CREATE TABLE profiles (
  id UUID REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
  email TEXT UNIQUE,
  full_name TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Workspaces table (one per tenant/user)
CREATE TABLE workspaces (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  owner_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  whatsapp_phone_number_id TEXT,
  whatsapp_access_token TEXT,
  whatsapp_business_account_id TEXT,
  webhook_url TEXT,
  plan_tier TEXT CHECK (plan_tier IN ('free', 'pro', 'enterprise')) DEFAULT 'free',
  lead_limit INTEGER DEFAULT 100,
  message_limit INTEGER DEFAULT 1000,
  leads_count INTEGER DEFAULT 0,
  messages_count INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Lead capture forms
CREATE TABLE lead_forms (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  workspace_id UUID REFERENCES workspaces(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  description TEXT,
  public_url_slug TEXT UNIQUE NOT NULL,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Leads table
CREATE TABLE leads (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  workspace_id UUID REFERENCES workspaces(id) ON DELETE CASCADE,
  form_id UUID REFERENCES lead_forms(id) ON DELETE SET NULL,
  name TEXT NOT NULL,
  phone TEXT NOT NULL,
  email TEXT,
  status TEXT CHECK (status IN ('new', 'contacted', 'attended', 'closed_won', 'closed_lost')) DEFAULT 'new',
  tags TEXT[],
  source TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  contacted_at TIMESTAMP WITH TIME ZONE,
  attended_at TIMESTAMP WITH TIME ZONE,
  closed_at TIMESTAMP WITH TIME ZONE
);

-- Messages table (WhatsApp messages)
CREATE TABLE messages (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  workspace_id UUID REFERENCES workspaces(id) ON DELETE CASCADE,
  lead_id UUID REFERENCES leads(id) ON DELETE CASCADE,
  direction TEXT CHECK (direction IN ('incoming', 'outgoing')) NOT NULL,
  message_type TEXT CHECK (message_type IN ('text', 'template', 'interactive')) DEFAULT 'text',
  content TEXT NOT NULL,
  whatsapp_message_id TEXT,
  status TEXT CHECK (status IN ('sent', 'delivered', 'read', 'failed')) DEFAULT 'sent',
  sent_at TIMESTAMP WITH TIME ZONE,
  delivered_at TIMESTAMP WITH TIME ZONE,
  read_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Automation settings per workspace
CREATE TABLE automation_settings (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  workspace_id UUID REFERENCES workspaces(id) ON DELETE CASCADE UNIQUE,
  auto_reply_enabled BOOLEAN DEFAULT true,
  auto_reply_message TEXT DEFAULT 'Hi {{name}}, you''re successfully registered for our upcoming session!',
  reminder_1d_enabled BOOLEAN DEFAULT false,
  reminder_1d_message TEXT DEFAULT 'Hi {{name}}, just a reminder about our session tomorrow!',
  reminder_3h_enabled BOOLEAN DEFAULT false,
  reminder_3h_message TEXT DEFAULT 'Hi {{name}}, our session starts in 3 hours!',
  reminder_15m_enabled BOOLEAN DEFAULT false,
  reminder_15m_message TEXT DEFAULT 'Hi {{name}}, our session starts in 15 minutes!',
  no_show_followup_enabled BOOLEAN DEFAULT true,
  no_show_followup_message TEXT DEFAULT 'Hi {{name}}, I noticed you couldn''t make it to our session. Would you like to reschedule?',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- RLS Policies for multi-tenancy
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view their own profile" ON profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Users can update their own profile" ON profiles FOR UPDATE USING (auth.uid() = id);

ALTER TABLE workspaces ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Workspace owners can manage their workspaces" ON workspaces FOR ALL USING (owner_id = auth.uid());

ALTER TABLE lead_forms ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Workspace owners can manage their forms" ON lead_forms FOR ALL USING (
  EXISTS (SELECT 1 FROM workspaces w WHERE w.id = lead_forms.workspace_id AND w.owner_id = auth.uid())
);

ALTER TABLE leads ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Workspace owners can manage their leads" ON leads FOR ALL USING (
  EXISTS (SELECT 1 FROM workspaces w WHERE w.id = leads.workspace_id AND w.owner_id = auth.uid())
);

ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Workspace owners can manage their messages" ON messages FOR ALL USING (
  EXISTS (SELECT 1 FROM workspaces w WHERE w.id = messages.workspace_id AND w.owner_id = auth.uid())
);

ALTER TABLE automation_settings ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Workspace owners can manage their automation settings" ON automation_settings FOR ALL USING (
  EXISTS (SELECT 1 FROM workspaces w WHERE w.id = automation_settings.workspace_id AND w.owner_id = auth.uid())
);