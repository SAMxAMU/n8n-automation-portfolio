# AI Risk Register Automation

Two n8n workflows that help a team keep a risk register for the AI systems it uses. Someone describes an AI system in a form, an LLM drafts the most relevant risks, and everything is logged as **Pending Review** for a person to validate. A second workflow reminds owners every week about risks that need attention.

**Stack:** n8n, OpenAI API (`gpt-4o-mini`), Google Sheets, Email (SMTP), JavaScript

## 1. Intake and risk generation

`workflow/1-intake-and-risk-generation.json`

```mermaid
flowchart LR
  F["Intake form"] --> L["AI Risk Analyst (LLM chain)"]
  M["OpenAI chat model"] -.-> L
  O["Structured output parser (JSON schema)"] -.-> L
  L --> B["Build Risk Rows (validation and scoring)"]
  B --> S["Append to Risk Register (Sheets)"]
  S --> R["Restore risk rows"]
  R --> H{"Score 12 or higher?"}
  H -- yes --> A["Build alert email"] --> E["Email security team, cc system owner"]
```

**Form fields:** AI system name, owner email, purpose, model or vendor, data sensitivity, user audience, tool access (yes or no), existing controls.

**How it works**

- The LLM is asked for the 5 to 8 most relevant risks **for that specific system**, each mapped to the OWASP Top 10 for LLM Applications, NIST AI RMF and/or MITRE ATLAS, with a likelihood and impact from 1 to 5 and a recommended mitigation.
- The output is forced into a JSON schema (category is limited to a fixed list such as Prompt Injection, Data Leakage, Excessive Agency and Supply Chain).
- **The model does not calculate scores.** JavaScript clamps likelihood and impact to 1 to 5, computes `score = likelihood × impact` and assigns the rating: **Critical** (20 or more), **High** (12 to 19), **Medium** (6 to 11), **Low** (below 6). This keeps scoring consistent and auditable.
- The system prompt tells the model to treat the form content as data and ignore any instructions inside it (a prompt-injection safeguard).
- Cells that start with `=`, `+`, `-` or `@` are prefixed with `'` so LLM or form text can't become a spreadsheet formula.
- If the model returns no risks, the workflow fails with a clear error instead of logging nothing.
- Every row starts as `Pending Review` with a **review date 90 days out**. If anything scores 12 or higher, the security team gets one email listing those risks, with the system owner on cc.

## 2. Weekly review reminders

`workflow/2-weekly-review-reminders.json`

```mermaid
flowchart LR
  T["Schedule: every Monday 9am"] --> G["Get Risk Register rows"] --> C["Find overdue risks by owner"] --> E["Email each owner"]
```

Each Monday the workflow reads the register, skips rows that are `Closed`, and picks risks where the **review date has been reached** or the status has been **Pending Review for more than 7 days**. Risks are grouped by system owner and sorted by score, so each owner gets one email listing what needs attention.

## Setup

1. Create a Google Sheet with a tab named **Risk Register** and this header row:

   ```
   Risk ID, Date Logged, AI System, System Owner, Risk Title, Description, Category, Framework Reference, Likelihood, Impact, Score, Rating, Existing Controls, Recommended Mitigation, Status, Review Date
   ```

2. Import both workflows into n8n.
3. Replace `YOUR_SPREADSHEET_ID` in the Google Sheets nodes, and `PASTE_YOUR_GOOGLE_SHEET_URL_HERE` in the **Build Alert Email** code node.
4. Attach credentials: OpenAI, Google Sheets and SMTP (for the Send Email nodes).
5. Change the placeholder addresses (`ai-risk-bot@example.com`, `security-team@example.com`) to real ones.
6. Open the form URL from the **Intake Form** node and submit a test system.

## Limitations and next steps

- The risks are **AI-drafted suggestions**, not assessments. They stay `Pending Review` until a person validates the scores and mitigations.
- The LLM sees only the form answers, so quality depends on how well the system is described.
- The risk ID is based on a timestamp, so two submissions in the same second could collide. A sequence number would be more robust.
- The weekly reminder compares dates in UTC.
