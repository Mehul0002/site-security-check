# Site Security Check

A simple PowerShell tool that checks the basic security settings of **your own website**.
It needs no extra software, no account, and no API key.

---

## What it checks

| Check | What it means |
|-------|---------------|
| HTTPS | Is the site using an encrypted connection? |
| HSTS | Does the browser always use HTTPS for this site? |
| CSP | Is there a Content Security Policy to stop code injection? |
| X-Frame-Options | Can other sites embed your page (clickjacking)? |
| X-Content-Type-Options | Is MIME type sniffing turned off? |
| Referrer-Policy | Is the amount of referrer information controlled? |
| Permissions-Policy | Are browser features like camera and mic limited? |
| Server header | Does the server reveal its software name and version? |
| X-Powered-By header | Does the server reveal the language/framework? |
| SSL certificate | How many days are left before the certificate expires? |

## What it does NOT do

- It does not attack, exploit, or brute-force anything.
- It does not send passwords, logins, or personal data.
- It does not replace a full penetration test.

It only sends normal web requests, the same kind your browser sends.

---

## Requirements

- Windows 10 or Windows 11
- PowerShell 5.1 or newer (already installed on Windows)
- Internet connection

No other software is needed.

---

## Install (step by step)

### Step 1: Download the project

Option A (no Git needed):
1. Open the GitHub page of this project.
2. Click the green **Code** button.
3. Click **Download ZIP**.
4. Right-click the ZIP file and select **Extract All**.

Option B (with Git):
```powershell
git clone https://github.com/YOUR_USERNAME/site-security-check.git
```

### Step 2: Open the folder

Open the `site-security-check` folder. You should see these files:
- `check-site.ps1` (the main script)
- `run.bat` (double-click launcher)
- `README.md` (this file)

---

## How to run

### Method 1: Double-click (easiest)

1. Double-click **`run.bat`**.
2. Type your website address, for example `https://example.com`, and press **Enter**.
3. Read the results on the screen.
4. A report is saved in the `reports` folder.

### Method 2: PowerShell

1. Open PowerShell. (Press the Windows key, type `PowerShell`, and press Enter.)
2. Go to the project folder. Replace the path with your own folder:
   ```powershell
   cd $HOME\Desktop\site-security-check
   ```
3. Run the script:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\check-site.ps1 -Url https://example.com
   ```
4. To also save a report file, add `-SaveReport` at the end:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\check-site.ps1 -Url https://example.com -SaveReport
   ```

---

## Understanding the output

Each line starts with a status tag:

| Tag | Color | Meaning |
|-----|-------|---------|
| `[OK]` | Green | Good. Nothing to do. |
| `[MISS]` | Red | Missing or a serious problem. Fix this first. |
| `[WARN]` | Yellow | Information is exposed or the certificate expires soon. Fix this next. |
| `[INFO]` | Cyan | Just information. |

### Example output

```
========================================================
 Security check for: https://example.com
 Date: 2026-12-10 10:30
========================================================

--- HTTPS ---
[OK  ] Site uses HTTPS

--- Security headers ---
[OK  ] Strict-Transport-Security (HSTS) - forces HTTPS in browsers
[MISS] Content-Security-Policy (CSP) - helps stop XSS and code injection
[OK  ] X-Frame-Options - helps stop clickjacking
[MISS] X-Content-Type-Options - stops MIME type sniffing
[MISS] Referrer-Policy - controls how much URL info is shared
[MISS] Permissions-Policy - limits browser features like camera/mic

--- Information leaks ---
[WARN] Server header is visible: 'nginx/1.18.0' (hide the version if possible)
[OK  ] X-Powered-By header is hidden

--- SSL certificate ---
[OK  ] SSL is valid for 120 more days (expires 2027-04-10)

========================================================
 Summary: 5 OK, 4 missing, 1 warnings
 Fix the [MISS] items first, then the [WARN] items.
========================================================
```

A sample is also in `examples/sample-output.txt`.

---

## How to fix the problems

These headers are usually added in your web server or hosting panel:

- **Nginx:** add `add_header` lines inside your `server` block.
- **Apache:** use `Header set` in your config or `.htaccess`.
- **Netlify / Vercel / Cloudflare:** use the headers settings or a `_headers` / `vercel.json` file.
- **Shared hosting:** check your control panel for a "security headers" option, or ask your host.

After you change the settings, run the check again to confirm.

---

## Troubleshooting

| Problem | Solution |
|---------|----------|
| "running scripts is disabled" | Use Method 1 (`run.bat`) or the `-ExecutionPolicy Bypass` command shown above. |
| "Invalid URL" | Check the spelling. Example: `https://example.com` |
| "Could not fetch headers" | The site may be down, or the address is wrong. Open it in a browser first. |
| "Could not read SSL certificate" | The site may not use HTTPS, or the certificate has a problem. |
| Script closes too fast | Run it with `run.bat` (it waits for you to press a key) or open PowerShell first and run the command there. |

---

## Upload to GitHub (for the project owner)

```powershell
cd site-security-check
git init
git add .
git commit -m "Initial commit: site security check tool"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/site-security-check.git
git push -u origin main
```

Create an empty repository named `site-security-check` on GitHub first.

---

## Legal and ethical use

- Only check websites that you own or have written permission to test.
- Scanning someone else's website without permission can be illegal.
- Keep the reports private, because they describe weaknesses in your site.

---

## License

MIT License. See the `LICENSE` file.
