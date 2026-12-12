# Policy Acknowledgement Capture Workflow

An n8n workflow that records an employee's acknowledgement of a policy when they click a unique link in an email, and keeps evidence that can be shown to an auditor.

**Stack:** n8n, Webhooks, Google Sheets, Gmail

This is the capture side of a policy acknowledgement process (`WF2` in my build). Each assignment row in the tracker has a unique `token`, and the link in the assignment email looks like `https://<your-n8n>/webhook/acknowledge?token=<token>`. The part that creates assignments and sends those emails is not included in this repo.

## Flow

```mermaid
flowchart TD
  W["Webhook: /acknowledge?token=..."] --> F["Find assignment by token (Sheets)"]
  F --> T{"Token valid?"}
  T -- no --> I["404: Invalid link page"]
  T -- yes --> A{"Already acknowledged?"}
  A -- yes --> D["200: Already acknowledged page"]
  A -- no --> P["Get policy (Sheets)"]
  P --> V{"Policy version current and active?"}
  V -- no --> O["410: Policy updated page"]
  V -- yes --> M["Mark assignment Acknowledged"]
  M --> S["Save proof: timestamp, IP, user agent"]
  S --> L["Write Audit_Log entry"]
  L --> E["Email receipt to employee"]
  E --> Y["200: Thank-you page"]
```

## What it handles

| Situation | Behavior |
|---|---|
| Missing or unknown token | Returns a 404 "Invalid link" page. Nothing is written. |
| Link clicked again | Returns "Already acknowledged". No duplicate records. |
| Policy has a newer version, or is no longer active | Returns a 410 "Policy updated" page so nobody acknowledges an outdated version. |
| Valid first click | Updates the assignment status and timestamp, saves evidence, writes an audit log entry, emails a receipt and shows a thank-you page. |
| Receipt email fails | The error is ignored (`continueRegularOutput`) so the employee still sees the confirmation page, and the evidence is already saved. |

## Evidence captured

- **Acknowledgements tab:** `ack_id`, `assignment_id`, `acknowledged_at`, `ip_address` (from `x-forwarded-for`), `user_agent` and `method` (`email-link`).
- **Audit_Log tab:** `timestamp`, `event`, `actor` (employee email), `policy_id`, `employee_id`, `details`.
- **Assignments tab:** `status` set to `Acknowledged` and `acknowledged_at` filled in.
- **Receipt email** to the employee with the policy title, version and time.

## Setup

1. Create a Google Sheet with four tabs and these headers:

   **Policies:** `policy_id, title, version, status` (add other columns as you like)

   **Assignments**

   ```
   assignment_id, policy_id, version, employee_id, employee_email, assigned_date, due_date, status, reminder_count, last_reminder_at, acknowledged_at, token
   ```

   **Acknowledgements:** `ack_id, assignment_id, acknowledged_at, ip_address, user_agent, method`

   **Audit_Log:** `timestamp, event, actor, policy_id, employee_id, details`

2. Import `workflow/wf2-acknowledgement-capture.json` into n8n.
3. Set the document in each Google Sheets node (the placeholder is `YOUR_GOOGLE_SHEET_ID`) and attach Google Sheets and Gmail credentials. The sheet tabs are selected by name.
4. Give each assignment a long random `token` and an email link pointing at the webhook URL.
5. Set a policy's `status` to `active` for the current version. Older versions should be marked inactive or have a different `version` value.

## Limitations and next steps

- **The token is the only authentication.** Anyone holding the link can acknowledge on that person's behalf. Tokens should be long and random, and single-purpose. Stronger options are a login step or a confirmation page with a button.
- **Link scanners.** Some email security tools open links automatically, which can trigger an acknowledgement the employee never made. Showing a confirmation page that requires a click (a POST) before recording would prevent this.
- **IP address.** Behind a proxy, `x-forwarded-for` can contain a list of addresses. The workflow stores it as received.
- **Sheets as a database.** This works for small teams. A database with append-only audit records would be stronger evidence for a formal audit.
