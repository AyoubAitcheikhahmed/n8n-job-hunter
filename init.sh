#!/bin/sh
# Runs on every container start: seeds Google credentials once, re-imports workflows, starts n8n.
set -e

# Credentials only once, so restarts don't wipe the Google sign-in tokens.
if [ ! -f /home/node/.n8n/.jobhunter-seeded ]; then
  node -e '
    const { GOOGLE_CLIENT_ID: clientId, GOOGLE_CLIENT_SECRET: clientSecret } = process.env;
    const cred = (id, name, type) => ({ id, name, type, data: { clientId, clientSecret } });
    require("fs").writeFileSync("/tmp/creds.json", JSON.stringify([
      cred("jhGoogleSheets1", "Google Sheets", "googleSheetsOAuth2Api"),
      cred("jhGmail00000001", "Gmail", "gmailOAuth2"),
    ]));'
  n8n import:credentials --input=/tmp/creds.json
  rm /tmp/creds.json
  touch /home/node/.n8n/.jobhunter-seeded
fi

# Indeed MCP credential (separate marker so existing installs get it too). You click Connect in n8n to sign in.
if [ ! -f /home/node/.n8n/.jobhunter-indeed-seeded ]; then
  echo '[{"id":"jhIndeedMcp0001","name":"Indeed","type":"mcpOAuth2Api","data":{"useDynamicClientRegistration":true,"serverUrl":"https://mcp.indeed.com/claude/mcp"}}]' > /tmp/indeed.json
  n8n import:credentials --input=/tmp/indeed.json
  rm /tmp/indeed.json
  touch /home/node/.n8n/.jobhunter-indeed-seeded
fi

# ponytail: workflows are overwritten on every start so a git pull updates them; personal settings live in the sheet and .env, not in the UI.
n8n import:workflow --separate --input=/workflows
# Import leaves workflows inactive; switch them back on so schedules survive restarts.
n8n publish:workflow --id=jobhunterFind01
n8n publish:workflow --id=jobhunterSend01
n8n publish:workflow --id=jobhunterImport1

exec n8n start
