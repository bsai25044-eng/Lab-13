# MedievalKingdom — Complete Setup Guide (Windows PowerShell)

This guide walks you through every step to get the app running on Windows, even if you have never used Python or MySQL before.

---

## What you will end up with

| URL | Page |
|-----|------|
| `http://127.0.0.1:5000/` | Dashboard — summary counts of every table |
| `http://127.0.0.1:5000/people` | People list with name search and class filter |
| `http://127.0.0.1:5000/people/new` | Add a new person to the database |

---

## Step 0 — Open PowerShell in the project folder

1. Open **File Explorer** and navigate to the `Lab-13` folder.
2. Hold **Shift**, right-click in the folder → **"Open PowerShell window here"**.  
   (Or open PowerShell normally and type `cd "C:\full\path\to\Lab-13"` then press Enter.)

All commands below must be run inside this PowerShell window.

---

## Step 1 — Install Python 3 (if not installed)

1. Open your browser and go to <https://www.python.org/downloads/>
2. Click the big yellow **"Download Python 3.x.x"** button.
3. Run the installer.  
   ⚠️ **Important:** On the first screen, tick **"Add Python to PATH"** before clicking Install Now.

Verify Python installed correctly:

```powershell
python --version
```

You should see something like `Python 3.12.3`. If you get `python : The term 'python' is not recognized`:
- Close PowerShell and reopen it (PATH needs to refresh).
- If it still fails, re-run the Python installer and make sure **"Add Python to PATH"** is ticked.

---

## Step 2 — Verify pip (comes with Python)

```powershell
pip --version
```

You should see `pip 24.x.x from ...`. If not:

```powershell
python -m ensurepip --upgrade
```

---

## Step 3 — Install MySQL

### Option A — MySQL Installer (recommended for beginners)

1. Go to <https://dev.mysql.com/downloads/installer/>
2. Download **"MySQL Installer for Windows"** (the smaller web installer is fine).
3. Run the installer. When asked for a setup type, choose **"Developer Default"**.
4. Complete the setup wizard. When it asks you to set a **root password**, write it down — you will need it later.

### Verify MySQL CLI is in PATH

```powershell
mysql --version
```

Expected output: `mysql  Ver 8.x.x ...`

**If you get "mysql is not recognized":**

1. Find where MySQL was installed (usually `C:\Program Files\MySQL\MySQL Server 8.0\bin`).
2. Open **Start → Settings → System → About → Advanced system settings → Environment Variables**.
3. Under **System variables**, find `Path`, click **Edit → New**, and paste the path to the `bin` folder.
4. Click OK everywhere, then close and reopen PowerShell.

---

## Step 4 — Fix PowerShell execution policy (if scripts are blocked)

If you see *"cannot be loaded because running scripts is disabled on this system"*, run:

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

Type `Y` and press Enter when prompted.

---

## Step 5 — Create a virtual environment

```powershell
python -m venv .venv
```

Activate it:

```powershell
.venv\Scripts\Activate.ps1
```

Your prompt should now start with `(.venv)`. This means you are inside the virtual environment.

> **Tip:** You must activate the virtual environment every time you open a new PowerShell window before running the app.

---

## Step 6 — Install project dependencies

```powershell
pip install -r requirements.txt
```

This installs Flask, MySQL connector, and python-dotenv.

---

## Step 7 — Configure database connection

Copy the example `.env` file:

```powershell
Copy-Item .env.example .env
```

Open `.env` in Notepad:

```powershell
notepad .env
```

Change `your_password_here` to the MySQL root password you set during installation:

```
MYSQL_HOST=127.0.0.1
MYSQL_PORT=3306
MYSQL_USER=root
MYSQL_PASSWORD=your_actual_password
MYSQL_DATABASE=MedievalKingdom
```

Save and close Notepad.

---

## Step 8 — Create the database and import the schema

### 8a — Create the database

Connect to MySQL:

```powershell
mysql -u root -p
```

Type your password and press Enter. You are now inside the MySQL prompt (`mysql>`).

```sql
CREATE DATABASE IF NOT EXISTS MedievalKingdom;
EXIT;
```

### 8b — Import the schema (PowerShell-safe command)

> ⚠️ **Do NOT use** `mysql ... < main.sql` in PowerShell — the `<` character is not an input redirect in PowerShell and will cause a parser error.

Instead, use this command (it works in PowerShell):

```powershell
mysql -u root -p MedievalKingdom -e "source main.sql"
```

Or, if `source` gives a path error, use the full absolute path:

```powershell
mysql -u root -p MedievalKingdom -e "source C:/Users/YourName/Lab-13/main.sql"
```

Replace `C:/Users/YourName/Lab-13` with the actual path to your project folder.  
You can find the full path by running `pwd` in PowerShell.

**Common errors and fixes:**

| Error message | Fix |
|---|---|
| `ERROR 1049 (42000): Unknown database 'MedievalKingdom'` | Run Step 8a first to create the database. |
| `ERROR 1044 (42000): Access denied` | Your user does not have permission. Try logging in as root: `mysql -u root -p`. |
| `mysql: command not found` | MySQL `bin` folder is not in PATH — see Step 3. |
| Parser error with `<` | Use the `-e "source ..."` form shown above instead of `<`. |

---

## Step 9 — Run the Flask app

Make sure your virtual environment is activated (you should see `(.venv)` at the start of your prompt). Then:

```powershell
python app.py
```

You should see:

```
 * Running on http://127.0.0.1:5000
 * Debug mode: on
```

Open your browser and go to <http://127.0.0.1:5000>.

---

## Stopping the app

Press `Ctrl + C` in the PowerShell window.

---

## Every time you come back (quick reference)

```powershell
# 1. Open PowerShell in the Lab-13 folder
# 2. Activate the virtual environment
.venv\Scripts\Activate.ps1
# 3. Run the app
python app.py
```

---

## Troubleshooting

### `python` is not recognized
- Python is not installed, or was installed without "Add to PATH".
- Fix: Reinstall Python and tick "Add Python to PATH" on the first screen.

### `.venv\Scripts\Activate.ps1 cannot be loaded`
- PowerShell execution policy is blocking scripts.
- Fix: `Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser`

### `ModuleNotFoundError: No module named 'flask'`
- The virtual environment is not activated, or `pip install` was not run.
- Fix: Activate `.venv` first, then run `pip install -r requirements.txt`.

### `mysql.connector.errors.DatabaseError: 1049 Unknown database`
- The `MedievalKingdom` database does not exist yet.
- Fix: Run Step 8a.

### `mysql.connector.errors.ProgrammingError: Access denied`
- Wrong password in `.env`.
- Fix: Open `.env` and correct `MYSQL_PASSWORD`.

### Flask app shows "Database error" flash message but still loads
- The DB is not imported yet.
- Fix: Complete Step 8b, then refresh the page.
