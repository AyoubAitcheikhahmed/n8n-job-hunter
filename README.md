# n8n Job Hunter

Finds new job postings every morning (via the free [Jooble](https://jooble.org/api/about) and [Careerjet](https://www.careerjet.com/partners/) APIs, which pull from many job boards), has Claude score each one against your CV and write a cover letter in your own style, logs the good matches in a Google Sheet, and emails the application (with your CV attached) once you approve it.

```
Your titles × locations → Jooble + Careerjet → skip excluded / already seen
  → Claude: score + cover letter → Google Sheet (Jobs tab + Letters tab)
Jobs row Status = "approved" → Gmail (letter + cv.pdf) → Status = "sent"
```

Everything personal lives in `.env` and `files/`. The workflows themselves are the same for everyone.

## Setup

You need Docker, at least one free job-source key ([Jooble](https://jooble.org/api/about) and/or [Careerjet](https://www.careerjet.com/partners/)), an [Anthropic API key](https://console.anthropic.com/settings/keys) and a Google account.

### 1. Clone and configure

```bash
git clone <this repo> && cd n8n-job-hunter
cp .env.example .env
```

Fill in `.env`, including the job titles and locations you want to search. Then put your files in `files/` (they never get committed):

| File | Needed? | Used for |
|---|---|---|
| `files/cv.pdf` | yes | Scoring, letters, and attached to every application |
| `files/profile.json` | optional | Extra detail about your experience (any text or JSON) |
| `files/letter-example.txt` | optional | A cover letter you wrote; Claude copies its tone, length and structure |

### 2. Google Sheet

Create an empty Google Sheet and copy its URL from the browser address bar (including `#gid=...`) into `GOOGLE_SHEET_URL`. The setup workflow in step 4 adds the headers, the Letters tab and all formatting.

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
3. Open **Jobs 0 – Set up the Google Sheet** and click **Execute workflow** once.
4. Open **Jobs 1** and click **Execute workflow** to test it. Check that rows show up in the sheet.
5. Jobs 1 and Jobs 2 switch on automatically at every start (Jobs 1 daily at 8:00, Jobs 2 every 15 minutes).

## The sheet

- **Jobs tab:** one row per match. Score is colour-coded, Status is a dropdown, the header has filter buttons, and **Open job** / **Open letter** are links.
- **Letters tab:** the full cover letter for each job. Edit it there before you approve; Jobs 2 sends whatever is in this tab.

Status values: `new` → `approved` (Jobs 2 sends it) → `sent`, or `applied` if you applied through the website. Use `interview`, `rejected` or `skip` to keep track; rejected and skipped rows turn grey.

## Daily use

- New matches show up with Status `new`. Sort or filter by Score.
- Read the letter (click **Open letter**), edit it if needed, then set Status to `approved`. Jobs 2 sends it within 15 minutes.
- Many postings have no email address. For those, fill in **Contact Email** yourself, or apply through the link and set Status to `applied`.
- Rows with Status `ai-error` failed during scoring. The Reason column says why.

## Changing things

| Want to… | Do this |
|---|---|
| Change titles, locations, exclusions, threshold or name | Edit `.env`, then run `docker compose up -d` |
| Use a new CV, profile or example letter | Replace the file in `files/` |
| Set up another person | Use a separate clone with its own `.env`, `files/` and `HOST_PORT` |
| Update the workflows | Run `git pull`, then `docker compose restart` |

Workflows are re-imported from `workflows/` on every start, so any change made in the n8n UI is lost on the next restart. To change a workflow, edit it in the UI, export it over the JSON file and commit.

## Costs

- **Jooble:** free, 500 requests per key in total. Each title × location pair uses one request per day, so 2 titles × 3 locations lasts about 80 days.
- **Careerjet:** free with a publisher account.
- **Claude:** one call per new job (roughly 1–2 cents each). Your CV, profile and example letter are cached between calls.

## Indeed (optional, via Claude)

Indeed has no free API, but Claude's Indeed connector does. If you use the Claude desktop app with the Indeed connector enabled:

1. Set `IMPORT_SECRET` in `.env` to any random string and run `docker compose up -d`.
2. In Claude, create a daily scheduled task (e.g. 7:30) with the contents of [`indeed-task.md`](indeed-task.md) as its prompt, run from this folder.

Each run searches Indeed for your titles × locations, fetches the full job descriptions, and posts them to **Jobs 3 – Import jobs**, which scores them, writes letters and fills the sheet like Jobs 1. Indeed postings often include a recruiter email, so Jobs 2 can send those applications directly. The task only runs while the Claude app is open; a missed run happens on the next launch.
