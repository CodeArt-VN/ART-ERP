---
name: create-dashboard
description: Creates or edits an ART-ERP dashboard for a customer via MCP. Invoke with /create-dashboard.
disable-model-invocation: true
---

# Create / edit dashboard

Use MCP `dashboard_list`, `dashboard_get`, `dashboard_upsert`, `dashboard_delete`, `dashboard_detail_list`, `dashboard_detail_upsert`, `dashboard_detail_delete`.

1. List or get the dashboard before changing it.
2. Upsert the header, then detail widgets.
3. Chart widgets use saved reports. Create or edit a report with `/create-dynamic-report` when a new report is required.
4. Do not publish FE/BE as part of dashboard work.
