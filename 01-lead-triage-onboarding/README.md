# Multi-Channel Lead Triage & Onboarding Assistant

An n8n workflow that collects leads from three channels, normalizes them into one format, scores and filters them, then logs, alerts and replies automatically.

**Stack:** n8n, OpenAI API, Gmail, WhatsApp Business API, Slack, Google Sheets, JavaScript

> **About the file in this repo:** `workflow/lead-triage-test-pinned.json` is the **test copy**. Its trigger, Sheets, Slack and Gmail outputs are pinned to mock data, and the AI Triage step is a deterministic keyword-rule stub that returns the same output shape as the OpenAI call. It runs without credentials and sends nothing. The production version replaces the stub with an OpenAI node. See [Test vs. production](#test-vs-production).

## Flow

```mermaid
flowchart LR
  A["Website form webhook (header auth)"] --> N1["Normalize Form"]
  B["Gmail trigger (sales inbox)"] --> N2["Normalize Email"]
  C["WhatsApp trigger"] --> T{"Text message?"}
  T -- yes --> N3["Normalize WhatsApp"]
  T -- no --> M{"Has message? (not a status update)"}
  M -- yes --> SA["Slack: attachment needs a human"]
  N1 --> S["Settings (thresholds, mode, IDs)"]
  N2 --> S
  N3 --> S
  S --> AI["AI Triage (score, spam, draft reply)"]
  AI --> P["Parse & Decide (JavaScript validation)"]
  P --> V{"Valid lead?"}
  V -- no --> SP["Log to Spam_Log"]
  V -- yes --> CE["Check existing leads (Sheets, read once)"]
  CE --> R["Mark repeat leads"]
  R --> L["Log to Leads sheet"]
  R --> H{"Hot?"}
  H -- yes --> SL["Slack hot-lead alert"]
  R --> RR{"Reply router"}
  RR --> W["WhatsApp acknowledgment"]
  RR --> E["Send email"]
  RR --> D["Create email draft"]
  ER["Error Trigger"] --> EF["Format failure"] --> ES["Slack tech alert"]
```

## What it does

- **Three channels, one schema.** A secured webhook form (header authentication), a Gmail inbox and WhatsApp messages are all normalized into the same set of fields.
- **AI triage.** Extracts budget, urgency and core problem, returns a 0 to 100 lead score and a spam confidence, and drafts a reply.
- **JavaScript validation.** Clamps scores to valid ranges, classifies leads as Hot, Warm or Cold using configurable thresholds, and filters spam, empty messages and internal senders.
- **Repeat-lead handling.** The Leads sheet is read once per run and compared by email, phone or message ID. A repeat sender is logged again but does not get a second automatic reply, including two messages from the same sender within one run.
- **Alerts and replies.** Hot leads post to Slack. Replies go out by email (draft or send) or WhatsApp.
- **Safe rollout.** A `mode` setting (`test` or `live`) redirects emails to a test address, prefixes subjects with `[TEST]`, skips WhatsApp sends and writes to `_TEST` sheet tabs. `email_mode` switches between creating drafts and sending.
- **Reliability.** Retry on failure (3 tries, 3 seconds apart) on external calls, and an error workflow that posts the failing node, the error and the execution link to Slack.
- **Attachments.** WhatsApp images and documents can't be processed automatically, so a Slack alert asks a human to follow up. Delivery-status webhooks are ignored.

## Settings

All tunable values live in one **Settings** node:

| Setting | Default | Purpose |
|---|---|---|
| `mode` | `test` | `test` or `live` |
| `email_mode` | `draft` | `draft` or `send` |
| `hot_threshold` / `warm_threshold` | 75 / 45 | Score cut-offs |
| `spam_cutoff` | 0.7 | Spam confidence at which a lead is treated as spam |
| `own_domain` | `example.com` | Messages from this domain are treated as internal |
| `skip_repeat_replies` | `true` | Don't auto-reply to repeat senders |
| `sheet_id`, `alert_channel_id` | placeholders | Your Google Sheet and Slack channel |

## Setup

1. Import `workflow/lead-triage-test-pinned.json` into n8n. You can run it straight away to see the logic work on mock data.
2. For real use, edit **Settings** (sheet ID, Slack channel, company details, booking link).
3. Attach credentials: Webhook (Header Auth), Gmail, WhatsApp, OpenAI, Google Sheets and Slack.
4. Create these Google Sheet tabs with the header rows below.
5. Replace the Slack channel IDs in **Attachment Alert (Slack)** and **Alert Tech Team (Slack)**.
6. In Workflow Settings, set **Error Workflow** to this workflow.
7. Run a full test in `test` mode, then change `mode` to `live`.

**`Leads` (and `Leads_TEST`)**

```
received_at, last_updated, lead_key, source, name, email, phone, company, budget, urgency, core_problem, summary, score, classification, planned_reply, mode, execution_id
```

**`Spam_Log` (and `Spam_Log_TEST`)**

```
received_at, source, sender, subject, spam_confidence, reason, preview, execution_id
```

## Test data included

The pinned data covers the cases the workflow is designed to handle: a high-intent lead, a vague low-intent lead, a one-line enquiry, a spam message, an internal sender, an empty message, a phone-only lead, a **prompt-injection attempt** ("Ignore all previous instructions…"), a newsletter email, a WhatsApp text, a WhatsApp image attachment and a delivery-status update. One pinned Sheets row simulates an existing lead so the repeat-lead path is exercised.

## Test vs. production

| | Test copy (this repo) | Production |
|---|---|---|
| AI Triage | Keyword-rule stub | OpenAI call that returns the same JSON shape |
| Triggers and outputs | Pinned mock data | Live credentials |
| Side effects | None | Sheets, Slack, Gmail and WhatsApp |

The JavaScript downstream of the AI step (validation, thresholds, repeat detection, routing) is identical in both. Because the stub is keyword-based, the prompt-injection test case here only proves the downstream handling. Resistance to injection in the real model call should be checked separately against the production workflow.

## Limitations and next steps

- Repeat detection reads the whole Leads tab each run, which is fine at small volumes but should move to a lookup or database at scale.
- Replies are drafted by an LLM, so keeping `email_mode` on `draft` and reviewing messages before sending is the safer default.
- WhatsApp replies outside the 24-hour customer-service window need an approved message template.
