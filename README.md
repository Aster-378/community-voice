# Community Voice

A website where residents of Etiti-Umudunu Community (Njikoka LGA, Anambra State) report local problems and follow them until they are fixed.

SEN 201 group project.

**Live website:** ADD LINK WHEN IT IS ONLINE

> Not for emergencies or security incidents.

## What it does

**Residents** can create an account, report a problem, add a photo, follow its status, and edit or delete a report while it is still Pending.

**Administrators** can see all reports, move them forward, leave notes, and view analytics.

Every report moves through four statuses, one step at a time:

`Pending → Seen → In Progress → Resolved`

## Built with

| Part | Tool |
|---|---|
| Pages | HTML, CSS and JavaScript, with no framework |
| Accounts, database, photos and live updates | Supabase |
| Password reset emails | Brevo |
| Hosting | Cloudflare Pages or Netlify |

## Folders

```
community-voice/
├── index.html      Sign in page (the first page people see)
├── *.html          The other pages
├── css/            style.css, shared by every page
├── js/             JavaScript files, one job each
├── images/         Logo and pictures
└── sql/            supabase_setup.sql, which builds the database
```

### JavaScript files

Only the service files talk to the database.

| File | Job |
|---|---|
| `supabaseClient.js` | The one connection to Supabase |
| `status.js` | Moves and animates the status steps |
| `config.js` (to add) | Community name, areas, categories and statuses |
| `authService.js` (to add) | Register, sign in, sign out, reset password |
| `profileService.js` (to add) | Read and update account details |
| `complaintService.js` (to add) | Create, read, edit and delete a resident's reports |
| `adminService.js` (to add) | List all reports, change status, add notes |
| `validation.js` (to add) | Check forms and return clear messages |
| `ui.js` (to add) | Menu, messages and loading states |

## Pages

Every page is laid out. Tick one when it works with the real database.

- [ ] `index.html`: Sign in
- [ ] `register.html`: Create an account
- [ ] `forgot-password.html`: Ask for a reset link
- [ ] `reset-password.html`: Set a new password
- [ ] `my-reports.html`: A resident's reports
- [ ] `report-form.html`: New report and edit report
- [ ] `report-details.html`: One report and its status
- [ ] `completed.html`: Completed reports
- [ ] `dashboard.html`: All reports, for administrators
- [ ] `manage-report.html`: Update one report
- [ ] `analytics.html`: Numbers and charts
- [ ] `account.html`: My account

## Run it on your computer

1. Install [VS Code](https://code.visualstudio.com) and its **Live Server** extension.
2. On this page, click **Code**, then **Download ZIP**, and unzip it. If you use GitHub Desktop, clone it instead.
3. Open the `community-voice` folder in VS Code.
4. Right-click `index.html` and choose **Open with Live Server**.

The site opens at `http://localhost:5500` or `http://127.0.0.1:5500`.

## Set up a new database

You only need this to start a fresh copy. The team shares one Supabase project.

1. Create a free project at [supabase.com](https://supabase.com).
2. Open the **SQL Editor**, paste in everything from `sql/supabase_setup.sql`, and run it **once**.
3. Press **Connect** and copy the project URL and the **publishable** key.
4. Put both in `js/supabaseClient.js`:

   ```js
   const db = supabase.createClient(
     'YOUR_PROJECT_URL',
     'YOUR_PUBLISHABLE_KEY'
   );
   ```

5. In **Authentication → URL Configuration**, set the Site URL to your website's address. Add the full address of `reset-password.html` under Redirect URLs.
6. In **Authentication → Emails → SMTP Settings**, add your Brevo details so reset emails can reach everyone.

### Make someone an administrator

They create a normal account first. Then run this in the SQL Editor with their email:

```sql
update public.profiles set role = 'admin'
where lower(email) = lower('person@example.com');
```

## Put it online

1. Sign in to Netlify or Cloudflare Pages with GitHub.
2. Choose this repository and the `main` branch.
3. Leave the build command empty. The folder to publish is the main folder, the one with `index.html`.
4. Deploy, then add the new address in Supabase under **URL Configuration** (step 5 above).
5. Test sign in, a new report and a password reset on the live site.

The free Supabase plan pauses a project after about a week with no use. Open the website the day before a demonstration.

## Rules for the team

1. **Never upload** passwords, the Supabase secret key, the database password or the Brevo key. The publishable key is safe, because the database rules decide what each person can see.
2. Use made-up names and emails for testing, never real residents' details.
3. Work on your own branch, then open a pull request so one teammate can check it.
4. Write clear commit messages, such as `Add sign in page`.
5. Use the shared `css/style.css`. Ask before changing it, because it affects every page.

## Team

- Muhammad Salihu Ibrahim
- ADD NAME
- ADD NAME
- ADD NAME
- ADD NAME
