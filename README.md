# n8n Job Hunter

One n8n workflow, **Job Hunter**, that every morning searches **LinkedIn, Indeed, Careerjet and Jooble** for your job titles in your locations, has Claude score each job against your CV and write a cover letter in your own style, and puts the good matches in your Google Sheet. When you set a job to `approved`, it emails the letter with your CV attached.

```
Settings tab (titles × locations)
  ├─ Careerjet API
  ├─ Jooble API
  ├─ LinkedIn  (Apify actor)
  └─ Indeed    (Claude Code + Claude's Indeed connector)
→ skip excluded / already seen → Claude: score + letter → Jobs tab + Letters tab
Every 15 min: Status = "approved" → Gmail (letter + cv.pdf) → Status = "sent"
```

Each person runs their own copy. After the one-time setup, everything you change day to day is in the **Settings** tab of your own Google Sheet.

## One-time setup (~20 min)

You need Docker Desktop, a Google account, an [Anthropic API key](https://console.anthropic.com/settings/keys), and for Indeed a Claude account with [Claude Code](https://claude.com/claude-code) installed and the [Indeed connector](https://claude.com/connectors/indeed) added.

### 1. Get the code

```bash
git clone https://github.com/AyoubAitcheikhahmed/n8n-job-hunter.git && cd n8n-job-hunter
cp .env.example .env
```

Fill in `.env` (API keys, Google keys, sheet URL), and put your CV at `files/cv.pdf`.

### 2. Google Sheet

Create an empty Google Sheet and copy its URL from the browser address bar (including `#gid=...`) into `GOOGLE_SHEET_URL`.

### 3. Google OAuth client

1. Go to [Google Cloud Console](https://console.cloud.google.com) and create a project.
2. Enable the **Google Sheets API** and **Gmail API**.
3. Set up the **OAuth consent screen**: choose External, then add yourself as a test user.
4. Under **Credentials**, choose Create OAuth client → **Web application**, and add this redirect URI:
   `http://localhost:5678/rest/oauth2-credential/callback` (use your `HOST_PORT` if you changed it)
5. Copy the client ID and secret into `.env`.

### 4. Claude login for Indeed

Run `claude` once in a terminal and log in with your Claude account, then check `claude mcp list` shows **claude.ai Indeed ✔ Connected**. The container reuses that login from `~/.claude` (tested on Windows; on macOS the login lives in the Keychain, so this part may not work there).

### 5. Start

```bash
docker compose up -d --build
```

1. Open http://localhost:5678 and create your n8n login.
2. Open **Credentials** and click **Sign in with Google** on **Google Sheets** and **Gmail**.
3. Open **Job Hunter** and click **Execute workflow** (the **Run now** trigger). The first run adds the Jobs, Letters and Settings tabs to your sheet.
4. Fill in the **Settings** tab, then run it again. From then on it runs every day at 8:00, and approved applications go out every 15 minutes.

## Settings tab

| Setting | Example | |
|---|---|---|
| Name | Jane Doe | Signs every letter |
| Job titles | Java Developer, Full Stack Developer | Every title is searched in every location |
| Locations | Antwerpen, Brussel, Rotterdam (NL) | Country code in brackets for another country |
| Default country | BE | For locations without brackets |
| Exclude words | .NET, C#, intern | Skip titles containing these |
| Minimum score | 65 | Only jobs scoring at least this are added |
| Results per search | 20 | Per title, location and source |
| Use LinkedIn / Indeed / Careerjet / Jooble | yes | Turn each source on or off |
| About me | (free text or JSON) | Extra detail Claude uses for scoring and letters |
| Example letter | (a letter you wrote) | New letters copy its tone, length and structure |

Change anything there and the next run uses it. Your CV stays in `files/cv.pdf` because it's attached to every email.

## Sources

| Source | What you need | Cost |
|---|---|---|
| **LinkedIn** | [Apify](https://apify.com) account → `APIFY_TOKEN` in `.env`. Uses [`curious_coder/linkedin-jobs-scraper`](https://apify.com/curious_coder/linkedin-jobs-scraper). | ~$1 per 1000 jobs; Apify's free plan includes $5/month |
| **Indeed** | Claude Code logged in with the Indeed connector (step 4). Indeed has no public API and its MCP server only accepts Claude, so the workflow runs Claude Code for this step. | Uses your Claude plan |
| **Careerjet** | Free [publisher account](https://www.careerjet.com/partners/) with a registered website → `CAREERJET_API_KEY` + `CAREERJET_REFERER` | Free |
| **Jooble** | [Request a key](https://jooble.org/api/about) → `JOOBLE_API_KEY` | Free, 500 requests per key in total |

A source with no key (or set to `no` in Settings) is skipped, and if one source fails the others still run. LinkedIn postings include the job poster's name, so letters can greet them personally. Indeed postings often include a recruiter email, so those applications can be sent directly.

## The sheet

- **Jobs:** one row per match. Score is colour-coded, Status is a dropdown, the header has filters, and **Open job** / **Open letter** are links.
- **Letters:** the full letter for each job. Edit it before approving; the workflow sends whatever is there.
- **Settings:** your preferences (above).

Status flow: `new` → `approved` (gets sent) → `sent`, or `applied` if you applied on the website. Use `interview`, `rejected` or `skip` to keep track; rejected and skipped rows turn grey. Many postings have no email address: fill in **Contact Email** yourself, or apply through the link.

## Maintenance

| Want to… | Do this |
|---|---|
| Change titles, locations, sources, letter style | Edit the **Settings** tab |
| Use a new CV | Replace `files/cv.pdf` |
| Change keys | Edit `.env`, then `docker compose up -d` |
| Update to the latest version | `git pull`, then `docker compose up -d --build` |

The workflow is re-imported from `workflows/` on every start, so edits made in the n8n UI are lost on restart. The Execute Command node is enabled (`NODES_EXCLUDE=[]`) only so the Indeed step can run Claude Code; keep n8n on localhost.
