Daily Indeed search for n8n Job Hunter. The job hunter folder is: C:\path\to\n8n-job-hunter (change this line to your folder).

1. Read the `.env` file in the job hunter folder and take HOST_PORT (default 5678) and IMPORT_SECRET. Stop if IMPORT_SECRET is empty.
2. GET `http://localhost:<HOST_PORT>/webhook/job-settings` with header `x-import-secret: <IMPORT_SECRET>` (use curl). It returns JSON with `useIndeed`, `titles`, `locations`, `defaultCountry`, `exclude`, `maxPerSearch`. If the request fails, n8n is not running: stop and say so. If `useIndeed` is false, stop and say "Indeed is turned off in Settings".
3. `titles`, `locations` and `exclude` are comma-separated. For every title and every location, call the Indeed `search_jobs` tool. A location like "Rotterdam (NL)" means location "Rotterdam" with country code "NL"; a location without brackets uses `defaultCountry`.
4. From all results, drop jobs whose title contains any of the `exclude` words (case-insensitive), jobs posted more than 14 days ago, and duplicates (same title and company). Keep at most 40, newest first.
5. Call `get_job_details` for each remaining job.
6. POST them in one request to `http://localhost:<HOST_PORT>/webhook/import-jobs` with headers `x-import-secret: <IMPORT_SECRET>` and `Content-Type: application/json`, body:
   `{"jobs":[{"title":"...","company":"...","location":"...","url":"<View Job URL>","salary":"<Compensation, or empty if N/A>","source":"Indeed","description":"<full description text>"}]}`
   Write the JSON to a temporary file and send it with `curl --data-binary @file` so quotes and newlines stay intact.
7. Reply with one line: jobs found, kept and sent, and the HTTP status of the POST. Do nothing else: no emails, no other files, no other tools.
