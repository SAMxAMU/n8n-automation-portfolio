# Community Automation Suite

Four n8n workflows that run the day-to-day admin of an online community: onboarding new members, reminding people about events, sending attendance certificates, and alerting the admin when anything breaks.

**Stack:** n8n, Webhooks, Google Sheets, WhatsApp Business Cloud API, Gmail, APITemplate.io

**Demo video:** [Watch the demo on YouTube](https://youtu.be/22Xoi9mzcjY)

## The four workflows

| # | Workflow | Trigger | What it does |
|---|----------|---------|--------------|
| 1 | [Member Onboarding](workflow/workflow-1-member-onboarding.json) | Webhook (any form) | Cleans the phone number, validates the submission, saves the member to Google Sheets and sends a WhatsApp welcome message with the group invite link |
| 2 | [Event 24-Hour Reminder](workflow/workflow-2-event-24h-reminder.json) | Schedule, daily at 10:00 | Finds events dated tomorrow, reads the RSVP list and sends each person a WhatsApp reminder, one at a time with a short pause |
| 3 | [Automated Event Certificates](workflow/workflow-3-event-certificates.json) | Webhook with `event_name` and `event_date` | Finds attendees marked `Yes`, generates a personal PDF certificate with APITemplate.io, emails it through Gmail and records that it was sent |
| 4 | [Global Error Handler](workflow/workflow-4-global-error-handler.json) | Error Trigger | Emails the admin the workflow name, failed node, error message and a link to the failed execution |

## Flow

```mermaid
flowchart TD
  subgraph W1["1. Member Onboarding"]
    A1["Webhook"] --> A2["Format phone number"] --> A3{"Name, email and phone valid?"}
    A3 -- yes --> A4["Save to Members (upsert on email)"] --> A5["WhatsApp welcome template"]
    A3 -- no --> A6["Skip"]
  end
  subgraph W2["2. 24-Hour Reminder"]
    B1["Schedule 10:00"] --> B2["Events dated tomorrow"] --> B3{"Event exists?"}
    B3 -- yes --> B4["Event_RSVPs"] --> B5{"Valid phone?"} --> B6["Loop: WhatsApp reminder, wait 2 s"]
  end
  subgraph W3["3. Certificates"]
    C1["Webhook: event_name, event_date"] --> C2["Attended = Yes"] --> C3{"Valid and not yet sent?"}
    C3 -- yes --> C4["Loop: APITemplate PDF"] --> C5["Gmail with attachment"] --> C6["Mark certificate_sent"]
  end
  subgraph W4["4. Error Handler"]
    D1["Error Trigger"] --> D2["Gmail alert to admin"]
  end
  W1 -. on failure .-> W4
  W2 -. on failure .-> W4
  W3 -. on failure .-> W4
```

## What it handles

| Situation | Behavior |
|---|---|
| Phone typed as `0300...`, `+92 300...` or `0092300...` | Normalized to digits with a country code. The default country code is set in the `Format Phone Number` node. |
| Missing name, email or phone, or an unusable number | Workflow 1 stops for that submission. Nothing is saved and nothing is sent. |
| Same member submits twice | The Members row is updated by email instead of duplicated. |
| No event tomorrow, or an attendee without a usable number | Workflow 2 ends quietly or skips that person. |
| Many recipients | A 2 second wait between messages keeps sends spaced out. Sends retry once on failure. |
| Certificate run repeated, or stopped halfway | People already marked `certificate_sent = Yes` are skipped, so nobody gets a second certificate. |
| Any workflow fails | Workflow 4 emails the admin with the failed node, the error and a link to the execution. |

## Setup

1. Create a Google Sheet with three tabs and these headers in row 1:

   **Members:** `full_name, whatsapp_number, email, membership_tier, joined_at`

   **Events:** `event_id, event_name, event_date, event_time, event_location`

   **Event_RSVPs:** `event_name, event_date, full_name, whatsapp_number, email, attended, certificate_sent, certificate_sent_at`

   Set `event_date`, `event_time` and `whatsapp_number` columns to **Plain text**, and write dates as `YYYY-MM-DD`.

2. Import each file from the `workflow` folder with **Import from File**. Set Workflow 4 as the **Error workflow** in the settings of Workflows 1 to 3.
3. Create your own credentials: Google Sheets OAuth2, Gmail OAuth2, a Header Auth for the WhatsApp Cloud API (`Authorization: Bearer <token>`) and a Header Auth for APITemplate.io (`X-API-KEY`). No credentials or keys are included in this repository.
4. Replace the placeholders: `YOUR_SPREADSHEET_ID`, `YOUR_PHONE_NUMBER_ID`, `YOUR_GROUP_INVITE_CODE`, `YOUR_TEMPLATE_ID`, `YOUR COMMUNITY NAME` and `[INSERT YOUR ADMIN EMAIL HERE]`.
5. Create two approved WhatsApp templates, language **English**:

   - `member_welcome`: `Hi {{1}}, welcome to our community! Please be respectful, keep conversations relevant, and no spam or advertising. Join our WhatsApp group here: {{2}} We are glad to have you with us.`
   - `event_reminder_24h`: `Hi {{1}}, this is a friendly reminder that {{2}} is happening tomorrow at {{3}}. Location or link: {{4}}. We look forward to seeing you there!`

6. In APITemplate.io, make a PDF template that uses `{{full_name}}`, `{{event_name}}` and `{{event_date}}`.

## Beginner manuals

The [docs](docs) folder has step-by-step PDF manuals written for someone who has never used n8n: a Start Here guide and one manual per workflow. It also has a small `Send Certificates Button.html` page that starts Workflow 3 from a browser.

## Notes

- Workflow 1 expects plain named fields (`full_name`, `whatsapp_number`, `email`, optional `membership_tier`). Form tools that send answers in their own layout need one extra mapping step before `Format Phone Number`.
- Workflow 2 reads the `Event_RSVPs` tab, so event sign-ups are added there.
- The Workflow 3 webhook is public. Use a hard-to-guess path or add authentication.
