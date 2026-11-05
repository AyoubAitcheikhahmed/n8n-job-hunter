Daily Indeed search for n8n Job Hunter.

1. Read the `.env` file in the n8n-job-hunter folder for HOST_PORT and IMPORT_SECRET (stop if IMPORT_SECRET is empty). Ask the user once for their job titles, locations and exclude words if this prompt does not list them here: TITLES=..., LOCATIONS=..., EXCLUDE=...
2. For every title in TITLES and every location in LOCATIONS, call the Indeed `search_jobs` tool. A location written like "Rotterdam (NL)" means location "Rotterdam" with country code "NL"; a location without brackets uses country code "BE".
3. From all results, drop jobs whose title contains any word in EXCLUDE (case-insensitive), jobs posted more than 21 days ago, and duplicates (same title and company). Keep at most 40.
4. Call `get_job_details` for each remaining job.
5. POST them in one request to `http://localhost:<HOST_PORT>/webhook/import-jobs` with header `x-import-secret: <IMPORT_SECRET>` and header `Content-Type: application/json`, body:
   `{"jobs":[{"title":"...","company":"...","location":"...","url":"<View Job URL>","salary":"<Compensation or empty>","source":"Indeed","description":"<full description text>"}]}`
   Write the JSON to a temporary file and send it with `curl --data-binary @file` so quotes and newlines in descriptions stay intact.
6. Reply with one line: how many jobs were found, kept and sent, and the HTTP status of the POST. Do not do anything else: no emails, no other files, no other tools.
