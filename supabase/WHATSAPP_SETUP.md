# Meta WhatsApp Cloud API Setup Guide (`send-whatsapp`)

The `send-whatsapp` Edge Function is deployed to Supabase project `zmbutpslrmbrqncuiowr` and supports all 4 events (`otp`, `direct_inquiry`, `welcome`, `profile_view`).

## 1. Required Supabase Edge Function Secrets

Add these in **Supabase Dashboard → Project (`zmbutpslrmbrqncuiowr`) → Edge Functions → Secrets**:

### Required (Meta WhatsApp Cloud API)
- `WHATSAPP_ACCESS_TOKEN` — Permanent System User access token from Meta Business Manager (with `whatsapp_business_messaging`).
- `WHATSAPP_PHONE_NUMBER_ID` — The Phone Number ID from Meta Developer Portal → WhatsApp → API Setup.

### Recommended Template Secrets (for cold / outside-24h messages)
- `WHATSAPP_TEMPLATE_LANG` = `en_US` (or `en` depending on your Meta template language)
- `WHATSAPP_OTP_TEMPLATE` = `influencer_otp` *(Required for OTPs outside 24h window)*
- `WHATSAPP_OTP_AUTH_BUTTON` = `true` *(Set `true` if using Meta's Authentication category template with a copy-code button; omit or `false` for a plain Utility template)*
- `WHATSAPP_INQUIRY_TEMPLATE` = `influencer_direct_inquiry`
- `WHATSAPP_WELCOME_TEMPLATE` = `influencer_welcome`
- `WHATSAPP_VIEW_TEMPLATE` = `influencer_profile_view`
- `WHATSAPP_FORCE_TEMPLATE` = `false` *(Set `true` in production to skip the initial 24h free-text attempt)*

*(Optional Twilio fallback instead of Meta: `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_WHATSAPP_FROM`.)*

---

## 2. Exact Meta Message Templates to Submit in WhatsApp Manager

Create these 4 templates in **Meta Business Suite → WhatsApp Manager → Message Templates**:

### A. `influencer_otp` (Category: **Authentication** or **Utility**)
- **If Authentication (with copy-code button)**, set `WHATSAPP_OTP_AUTH_BUTTON=true`. Meta provides the preset body (`{{1}} is your verification code.`) + Copy Code button automatically.
- **If Utility (custom body)**, keep `WHATSAPP_OTP_AUTH_BUTTON=false`:
  > Your influencer.io signup verification code is {{1}}. Valid for 10 minutes. Never share this code with anyone.
  - Sample `{{1}}`: `482910`

### B. `influencer_direct_inquiry` (Category: **Utility**)
> New collaboration inquiry from {{1}} for {{2}} (Ref #{{3}}). Contact details: {{4}}.
- Sample `{{1}}`: `Acme Studios` (or `A verified Tech brand` for Free tier)
- Sample `{{2}}`: `Paid Reel`
- Sample `{{3}}`: `PULSE-412`
- Sample `{{4}}`: `+91 98220 11440` (or `Upgrade to Gold/Burgundy on influencer.io to reveal`)

### C. `influencer_welcome` (Category: **Utility**)
> Welcome to influencer.io, {{1}}! Your {{2}} is now active and ready to connect directly.
- Sample `{{1}}`: `Rohan`
- Sample `{{2}}`: `Creator (GOLD tier)`

### D. `influencer_profile_view` (Category: **Utility**)
> influencer.io Alert: {{1}} in {{2}} viewed your creator profile. Direct contact: {{3}}.
- Sample `{{1}}`: `Acme Studios`
- Sample `{{2}}`: `Baner, Pune`
- Sample `{{3}}`: `+91 98220 11440`
