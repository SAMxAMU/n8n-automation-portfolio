# n8n Automation Portfolio

Workflow automation projects built with [n8n](https://n8n.io), combining AI integration with a governance, risk and compliance (GRC) mindset: input validation, de-duplication, audit trails and human review of AI output.

Built by **Muhammad Zeshan Sarwar**, BS Cyber Security student. [LinkedIn](https://www.linkedin.com/in/muhammad-zeshann/)

| # | Project | What it does | Stack |
|---|---------|--------------|-------|
| 1 | [Multi-Channel Lead Triage & Onboarding Assistant](01-lead-triage-onboarding) | Collects leads from a web form, Gmail and WhatsApp, scores and filters them, alerts on hot leads and replies automatically | n8n, OpenAI API, Gmail, WhatsApp API, Slack, Google Sheets, JavaScript |
| 2 | [Policy Acknowledgement Capture](02-policy-acknowledgement) | Records policy acknowledgements from unique email links and keeps audit-ready evidence | n8n, Webhooks, Google Sheets, Gmail |
| 3 | [AI Risk Register](03-ai-risk-register) | Turns a form describing an AI system into a draft risk register mapped to OWASP LLM Top 10 / NIST AI RMF, with alerts and weekly review reminders | n8n, OpenAI API, Google Sheets, Email |
| 4 | [Policy Q&A Agent (RAG)](04-policy-rag-agent) | Self-hosted AI agent that answers questions only from a policy document, cites sections, refuses when unsure and logs every answer for audit | n8n, Postgres + pgvector, Ollama, Docker |
| 5 | [Community Automation Suite](05-community-automation-suite) | Four workflows for running a community: member onboarding with a WhatsApp welcome, 24-hour event reminders, automatic PDF attendance certificates by email, and a global error alert. [Demo video](https://youtu.be/22Xoi9mzcjY) | n8n, Webhooks, Google Sheets, WhatsApp Business Cloud API, Gmail, APITemplate.io |

## How to use these workflows

1. In n8n, choose **Workflows → Import from File** and select the `.json` from a project's `workflow` folder.
2. Create your own credentials (Google Sheets, Gmail, Slack, OpenAI and so on) and attach them to the nodes. No credentials or API keys are included in this repository.
3. Replace placeholders such as `YOUR_GOOGLE_SHEET_ID`, `YOUR_SPREADSHEET_ID` and `REPLACE_WITH_SLACK_CHANNEL_ID`.
4. Follow the setup steps in each project's README, including the Google Sheet tabs and column headers.

## Design principles used across the projects

- **Validate before acting.** Inputs are checked, normalized and filtered before anything is sent or stored.
- **Safe to run twice.** Repeat submissions and repeat clicks are handled without duplicate side effects.
- **Evidence by default.** Actions leave a timestamped record that can be reviewed later.
- **Humans stay in the loop.** AI output is logged as a draft for review rather than treated as final.
- **Fail loudly.** Retries on flaky calls and an error workflow that alerts someone when a run fails.
