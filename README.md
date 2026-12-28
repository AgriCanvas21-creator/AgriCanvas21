# AgriCanvas — MDC-242 website

A responsive global agriculture knowledge website for students, farmers and entrepreneurs. It covers agriculture industries, agritech startups, government schemes, business opportunities and idea submissions. **There is no automatic or AI update feature in this version.** Website content is maintained manually.

## Publish free with GitHub Pages

1. Upload all website files and folders to the repository root. `index.html` must be at the root.
2. Open repository **Settings → Pages**.
3. Select **Deploy from a branch**, choose `main` and `/(root)`, then Save.
4. Wait for GitHub Pages to publish the site; the URL appears in Settings → Pages.

## Optional database setup

The site displays sample content without a database. To store submitted business ideas and manage real records:

1. Create a project at https://database.new.
2. In Supabase SQL Editor, run `database/schema.sql`.
3. Copy the project URL and publishable key from Supabase project settings.
4. Add them to `config.js`. Use only the publishable key in browser code. Never add a secret/service-role key to frontend code or share it in chat.
5. Create an admin user in Supabase Authentication and add its UUID to `admin_users`.

Use Supabase Table Editor to manage industry, company and scheme records. Idea submissions are stored for review.

## Important

- No AI updater, scheduled updater, or automatic content refresh is included.
- Verify scheme eligibility, deadlines, company status and statistics against official sources before publishing.
- GitHub Pages is suitable for this static academic project. A future commercial platform may need a different hosting setup.