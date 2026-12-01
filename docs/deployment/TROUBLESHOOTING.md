# رفع مشکل استقرار

هر بخش: پیام یا نشانه، علت، و کاری که باید بکنید. اگر راه‌حل را پیدا نکردید،
متن کامل خطا را نگه دارید؛ همان پیام مسیر حل را نشان می‌دهد.

---

## ۱. خطاهای ساخت و استقرار

### `Node.js was not found on PATH`

Node نصب نیست یا ترمینال بعد از نصب باز نشده است.

1. Node.js 20 LTS را از <https://nodejs.org> نصب کنید.
2. **همهٔ پنجره‌های ترمینال را ببندید** و دوباره باز کنید.
3. بررسی کنید: `node -v` و `npm -v`

### `npm was not found on PATH`

npm همراه Node نصب می‌شود. Node را دوباره نصب کنید و ترمینال را باز کنید.

### `frontend\package-lock.json is missing`

فایل قفل نباید حذف شود. با `git restore frontend/package-lock.json` برگردانید
و دوباره اجرا کنید.

### `npm ci failed`

معمولاً یعنی نسخهٔ Node قدیمی است یا اتصال اینترنت قطع شده.

1. `node -v` باید ۲۰ یا بالاتر باشد.
2. `cd frontend` و بعد `npm ci` را دستی اجرا کنید تا متن کامل خطا را ببینید.
3. اگر خطای مجوز (permission) دیدید، ترمینال را به‌عنوان Administrator باز کنید.

### `The frontend build failed`

متن خطای TypeScript یا Vite بالای پیام آمده است. همان را بخوانید.

- خطای نوع → فایل و شمارهٔ خط ذکر شده است.
- `Cannot find module` → `npm ci` را در `frontend` اجرا کنید.

**هیچ فایلی روی XAMPP تغییر نکرده است.** نسخهٔ قبلی سایت همچنان کار می‌کند.

### `index.html does not reference /club-management/ assets`

build با base path اشتباه ساخته شده است.

1. مطمئن شوید `frontend\vite.config.ts` دست‌نخورده است.
2. `frontend\dist` را پاک کنید و دوباره `deploy-xampp.bat` را اجرا کنید.

### `XAMPP htdocs was not found`

XAMPP نصب نیست یا مسیر آن متفاوت است. اگر مثلاً روی `D:\xampp` نصب است، در
`scripts\deployment.config.ps1` مقدار `XamppHtdocsPath` را عوض کنید.

### `BackupRoot must be outside the deployed folder`

مسیر پشتیبان را داخل پوشهٔ سایت گذاشته‌اید. آن را مثلاً به
`C:\xampp\backups\club-management` برگردانید.

### `Refusing to deploy into the htdocs root itself`

`AppFolderName` خالی یا اشتباه است. باید یک نام ساده مثل `club-management` باشد،
نه مسیر.

### `A commit message is required`

در حالت `-Yes` (بدون پرسش) باید `-Message` بدهید:

```powershell
.\scripts\publish-github.bat -Yes -Message "fix(ui): correct dashboard layout"
```

---

## ۲. مشکلات سایت بعد از استقرار

### صفحهٔ سفید یا نسخهٔ قدیمی

1. `Ctrl+F5` بزنید (کش مرورگر).
2. مطمئن شوید آخرین اجرای `deploy-xampp.bat` با موفقیت تمام شده است.
3. بررسی کنید فایل `C:\xampp\htdocs\club-management\index.html` جدید باشد.

### ۴۰۴ روی `http://localhost/club-management/`

1. آیا فایل `C:\xampp\htdocs\club-management\.htaccess` وجود دارد؟ اگر نه،
   `deploy-xampp.bat` را دوباره اجرا کنید.
2. آیا در `C:\xampp\apache\conf\httpd.conf` این خط هست؟
   `Include conf/extra/httpd-club-management.conf`
3. آیا ماژول‌های `rewrite_module`، `proxy_module` و `proxy_http_module` فعال‌اند؟
4. Apache را از XAMPP Control Panel ری‌استارت کنید.

### ۴۰۴ روی مسیرهای داخلی مثل `/club-management/dashboard`

فایل `.htaccess` نیست یا `AllowOverride FileInfo` در تنظیم Apache فعال نیست.
هر دو در `deploy\apache\` آماده‌اند؛ راهنمای نصب در
[`docs/XAMPP-LOCALHOST-SETUP.md`](../XAMPP-LOCALHOST-SETUP.md).

### فایل‌های CSS/JS بارگذاری نمی‌شوند (۴۰۴ روی `/club-management/assets/...`)

build با base path اشتباه ساخته شده یا `assets` قدیمی مانده است. دوباره
`deploy-xampp.bat` را اجرا کنید (اسکریپت پوشهٔ `assets` را جایگزین می‌کند).

### `Forbidden` یا `403` از Apache روی سایت

تنظیم پیش‌فرض `Require local` فقط از همین کامپیوتر اجازه می‌دهد. اگر از دستگاه
دیگری در شبکه تست می‌کنید، این طبیعی است؛ برای دسترسی شبکه باید تنظیم Apache را
آگاهانه تغییر دهید.

### پورت ۸۰ اشغال است و Apache بالا نمی‌آید

اغلب IIS یا Skype پورت ۸۰ را گرفته است.

```powershell
netstat -ano | findstr :80
```

سرویس مزاحم را متوقف کنید، یا پورت Apache را در XAMPP عوض کنید (در آن صورت آدرس
هم تغییر می‌کند و باید در مستندات به‌روزرسانی شود).

---

## ۳. مشکلات API

### `502` یا `503` روی `/api/...`

بک‌اند بالا نیست.

```powershell
cd C:\Projects\gym2
.\scripts\start-backend.ps1
```

### `401` روی `/api/v1/auth/me`

اگر وارد نشده‌اید، این پاسخ **درست** است و نشان می‌دهد پروکسی Apache کار می‌کند.

### `404` روی `/health`

پروکسی Apache فقط `/api` را عبور می‌دهد. برای بررسی سلامت بک‌اند از خود
بک‌اند استفاده کنید: <http://127.0.0.1:8000/health>

### ورود انجام می‌شود ولی صفحه می‌پرد یا خارج می‌شود

1. مطمئن شوید سایت را از `http://localhost/club-management/` باز کرده‌اید، نه از
   `127.0.0.1` یا پورت دیگر (کوکی باید same-origin باشد).
2. بک‌اند را ری‌استارت کنید و `Ctrl+F5` بزنید.
3. اگر `Failed to fetch` دیدید، بک‌اند خاموش است.

### بک‌اند خطای `database is locked` می‌دهد

یک نمونهٔ دیگر بک‌اند روی همان دیتابیس کار می‌کند.

```powershell
.\scripts\stop-backend.ps1
```

سپس یک‌بار `start-backend.ps1`.

### مهاجرت دیتابیس شکست خورد

متن خطا را بخوانید. اگر `DATABASE_URL` اشتباه است، آن را در `backend\.env`
اصلاح کنید. **هرگز فایل دیتابیس را پاک نکنید**؛ اگر مطمئن نیستید، از آن یک کپی
بگیرید:

```powershell
copy backend\club_management.db "backend\club_management.backup.db"
```

---

## ۴. مشکلات GitHub

### `You are on branch 'X' but the settings say 'main'`

```powershell
git switch main
```

یا اگر عمداً روی شاخهٔ دیگری هستید، `GitHubBranch` را در تنظیمات عوض کنید.

### `origin/main has N commit(s) that you do not have`

یعنی روی GitHub تغییراتی هست که شما ندارید.

```powershell
git pull --ff-only origin main
```

اگر تعارض داشت، آن را حل کنید و دوباره اجرا کنید. اسکریپت هرگز کار دیگران را
بازنویسی نمی‌کند.

### `The list above must not be committed`

یکی از فایل‌های تغییرکرده حساس است (`.env`، `.db`، کلید و…). آن را حذف کنید یا
به `.gitignore` اضافه کنید. اسکریپت عمداً متوقف شد.

### `The push was rejected`

معمولاً یعنی کسی دیگر زودتر push کرده است:

```powershell
git pull --ff-only origin main
```

و دوباره `publish-github.bat`.

### `Git has no user.name / user.email configured`

```powershell
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

### `Could not reach origin`

اتصال اینترنت یا دسترسی به GitHub را بررسی کنید. اگر از VPN/پروکسی استفاده
می‌کنید، آن را تنظیم کنید.

### تست‌ها شکست خوردند

اسکریپت **هیچ‌چیز را commit نمی‌کند**. متن خطای تست را بخوانید، اصلاح کنید و
دوباره اجرا کنید. برای دیدن تست‌ها به‌صورت جدا:

```powershell
cd frontend && npm run test
cd backend && .\.venv\Scripts\python.exe -m pytest -q
```

---

## ۵. بازگردانی پس از استقرار ناموفق

### نسخهٔ جدید مشکل دارد

```powershell
.\scripts\deploy-xampp.bat -Rollback
```

سپس `Ctrl+F5`.

### پشتیبان‌ها کجا هستند؟

`C:\xampp\backups\club-management\<تاریخ>_<ساعت>\`

هر پوشه شامل `index.html`، `assets\`، `.htaccess` و `backup.json` است. برای
بازگردانی دستی، محتوای پوشهٔ مورد نظر را در
`C:\xampp\htdocs\club-management` کپی کنید.

### `No backup was found`

یا هنوز نسخهٔ دومی مستقر نشده، یا مسیر `BackupRoot` عوض شده است. مسیر را در
تنظیمات بررسی کنید.

### `Deployment failed. The previous version was restored.`

خبر خوب: سایت سالم است. علت اصلی بالاتر در لاگ آمده است (معمولاً دسترسی به فایل
یا آنتی‌ویروس). فایل‌های در حال استفاده را ببندید و دوباره تلاش کنید.

---

## ۶. اگر همه‌چیز به‌هم ریخت

1. **آرام باشید:** دیتابیس و `.env` هیچ‌وقت توسط اسکریپت‌ها تغییر نمی‌کنند.
2. `git status` را ببینید تا بدانید چه چیزی تغییر کرده است.
3. برای برگشتن فایل‌های کد به آخرین commit:

```powershell
git restore .
```

> این دستور تغییرات **ذخیره‌نشده** را پاک می‌کند. قبل از اجرا مطمئن شوید کار
> مهمی در حال انجام نیست.

4. سایت را با `deploy-xampp.bat` دوباره بسازید.
5. اگر Apache بالا نمی‌آید: `C:\xampp\apache\bin\httpd.exe -t` برای بررسی
   صحت تنظیمات.
