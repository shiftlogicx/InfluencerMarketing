# Meta WhatsApp Cloud API Setup Guide (`send-whatsapp`)

The `send-whatsapp` Edge Function is deployed to Supabase project `zmbutpslrmbrqncuiowr` and supports all 4 events (`otp`, `direct_inquiry`, `welcome`, `profile_view`).

## 1. Required Supabase Edge Function Secrets

Add these in **Supabase Dashboard → Project (`zmbutpslrmbrqncuiowr`) → Edge Functions → Secrets**:

### Required (Meta WhatsApp Cloud API)
- `WHATSAPP_ACCESS_TOKEN` — Permanent System User access token from Meta Business Manager (with `whatsapp_business_messaging`).
- `WHATSAPP_PHONE_NUMBER_ID` — The Phone Number ID from Meta Developer Portal → WhatsApp → API Setup.

### Recommended Template Secrets (for cold / outside-24h messages)
- `WHATSAPP_TEMPLATE_LANG` = `en_US` (or `en` depending on your Meta template language)
- `WHATSAPP_OTP_TEMPLATE` = `influencer_otp_code` *(Required for OTPs outside 24h window)*
- `WHATSAPP_OTP_AUTH_BUTTON` = `true` *(Matches the `AUTHENTICATION` copy-code button template created on WABA `2272179010061577`)*
- `WHATSAPP_INQUIRY_TEMPLATE` = `influencer_direct_inquiry`
- `WHATSAPP_WELCOME_TEMPLATE` = `influencer_welcome`
- `WHATSAPP_VIEW_TEMPLATE` = `influencer_profile_view`
- `WHATSAPP_FORCE_TEMPLATE` = `false` *(Set `true` in production to skip the initial 24h free-text attempt)*
- `APP_PORTAL_URL` = `https://creatorpulse-app.web.app` *(Optional; web portal URL linked inside inquiry & alert messages)*

*(Optional Twilio fallback instead of Meta: `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_WHATSAPP_FROM`.)*

---

## 2. Exact Meta Message Templates to Submit in WhatsApp Manager

Create these 4 templates in **Meta Business Suite → WhatsApp Manager → Message Templates**:

### A. `influencer_otp_code` (Category: **Authentication**)
- Submitted on WABA `2272179010061577` with `COPY_CODE` OTP button (`WHATSAPP_OTP_AUTH_BUTTON=true`). Meta supplies the standard Authentication body + 10-minute expiry footer + Copy Code button automatically.

### B. `influencer_direct_inquiry` (Category: **Utility**)
> Hello! You have received a new collaboration inquiry on influencer.io from {{1}} regarding a {{2}} campaign with reference {{3}}. Please review the brand contact information here: {{4}}. Open your creator dashboard to respond directly.
- Sample `{{1}}`: `Acme Studios` (or `A verified Tech brand` for Free tier)
- Sample `{{2}}`: `Paid Reel`
- Sample `{{3}}`: `PULSE-412`
- Sample `{{4}}`: `+91 98220 11440` (or `Upgrade to Gold/Burgundy on influencer.io to reveal`)

### C. `influencer_welcome` (Category: **Utility**)
> Welcome to influencer.io, {{1}}! Your {{2}} is now active and ready to connect directly.
- Sample `{{1}}`: `Rohan`
- Sample `{{2}}`: `Creator (GOLD tier)`

### D. `influencer_profile_view` (Category: **Utility**)
> Hello! A brand representative from {{1}} located in {{2}} recently viewed your creator profile on influencer.io. Contact details: {{3}}. Log in to your creator dashboard to view full campaign details.
- Sample `{{1}}`: `Acme Studios`
- Sample `{{2}}`: `Baner, Pune`
- Sample `{{3}}`: `+91 98220 11440`
