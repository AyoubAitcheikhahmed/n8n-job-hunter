# n8n Job Hunter

Finds new job postings every morning (via the free [Jooble](https://jooble.org/api/about) and [Careerjet](https://www.careerjet.com/partners/) APIs, which pull from many job boards), has Claude score each one against your CV and draft a cover letter, logs the good matches in a Google Sheet, and emails the application (with your CV attached) once you approve it.

```
Jooble + Careerjet → new jobs only → Claude: score + cover letter → Google Sheet
Sheet row Status = "approved" → Gmail (letter + cv.pdf) → Status = "sent"
```

Everything personal lives in two places: `.env` and `files/cv.pdf`. The workflows themselves are the same for everyone.

## Setup

You need Docker, at least one free job-source key ([Jooble](https://jooble.org/api/about) and/or [Careerjet](https://www.careerjet.com/partners/)), an [Anthropic API key](https://console.anthropic.com/settings/keys) and a Google account.

### 1. Clone and configure

```bash
git clone <this repo> && cd n8n-job-hunter
cp .env.example .env
```

Fill in `.env`, and put your CV at `files/cv.pdf`. Optionally add `files/profile.json` (or any text) with more detail about your experience; Claude uses it for scoring and letters.

### 2. Google Sheet

Create a Google Sheet with this header row in the first tab:

| Job ID | Found | Title | Company | Location | URL | Score | Reason | Contact Email | Cover Letter | Status | Sent At |
|---|---|---|---|---|---|---|---|---|---|---|---|

Copy its URL from the browser address bar (including `#gid=...`, which picks the tab) into `GOOGLE_SHEET_URL`.

### 3. Google OAuth client (one time, ~5 min)

1. Go to [Google Cloud Console](https://console.cloud.google.com) and create a project.
2. Enable the **Google Sheets API** and **Gmail API**.
3. Set up the **OAuth consent screen**: choose External, then add yourself as a test user.
4. Under **Credentials**, choose Create OAuth client → **Web application**, and add this redirect URI:
   `http://localhost:5678/rest/oauth2-credential/callback` (use your `HOST_PORT` if you changed it)
5. Copy the client ID and secret into `.env`.

### 4. Start

```bash
docker compose up -d
```

Then:

1. Open http://localhost:5678 and create your n8n login.
2. Open **Credentials**. For **Google Sheets** and for **Gmail**, click **Sign in with Google**.
3. Open **Jobs 1** and click **Execute workflow** to test it. Check that rows show up in the sheet.
4. Both workflows switch on automatically at every start (Jobs 1 daily at 8:00, Jobs 2 every 15 minutes).

## Daily use

- New matches show up in the sheet with Status `new`.
- Read the cover letter and edit it in the sheet if you want. Set Status to `approved` and Jobs 2 sends it within 15 minutes.
- Many postings have no email address. For those, fill in **Contact Email** yourself, or apply through the URL and set Status to `applied`.
- Rows with Status `ai-error` failed during scoring. The Reason column says why.

## Changing things

| Want to… | Do this |
|---|---|
| Change the search, score threshold or name | Edit `.env`, then run `docker compose up -d` |
| Use a new CV | Replace `files/cv.pdf` (it's used for both scoring and the attachment) |
| Set up another person | Use a separate clone with its own `.env`, CV and `HOST_PORT` |
| Update the workflows | Run `git pull`, then `docker compose restart` |

Workflows are re-imported from `workflows/` on every start, so any change made in the n8n UI is lost on the next restart. To change a workflow, edit it in the UI, export it over the JSON file and commit.

## Costs

- **Jooble:** free, 500 requests per key in total (one per daily run, so well over a year).
- **Careerjet:** free with a publisher account.
- **Claude:** one call per new job. The CV is cached between calls.
