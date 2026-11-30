# راه‌اندازی محلی با XAMPP و Localhost

این سند گام‌به‌گام توضیح می‌دهد چگونه «سامانه مدیریت باشگاه» را روی ویندوز ۱۱ با
XAMPP اجرا کنید، تا برنامه از این آدرس در دسترس باشد:

```
http://localhost/club-management/
```

---

## ۰. معماری در یک نگاه

دو برنامهٔ مستقل روی کامپیوتر شما اجرا می‌شوند. **Apache پایتون را اجرا نمی‌کند**؛
Apache فقط فایل‌های ساخته‌شدهٔ Vue را به مرورگر می‌دهد و درخواست‌های `/api` را به
FastAPI پاس می‌دهد.

```
مرورگر
  │
  ├── http://localhost/club-management/  ──►  Apache  ──►  C:\xampp\htdocs\club-management\
  │                                                          (index.html + assets + .htaccess)
  │
  └── http://localhost/api/v1/...        ──►  Apache (mod_proxy)
                                                 │
                                                 ▼
                                        FastAPI / Uvicorn
                                        http://127.0.0.1:8000
                                                 │
                                                 ▼
                                        SQLite: backend\club_management.db
```

| مؤلفه | آدرس | مسئول اجرا |
| --- | --- | --- |
| فرانت‌اند (Vue ساخته‌شده) | `http://localhost/club-management/` | Apache از داخل XAMPP |
| API | `http://localhost/api/v1/...` | Apache آن را به FastAPI پروکسی می‌کند |
| بک‌اند (FastAPI) | `http://127.0.0.1:8000` | `scripts/start-backend.ps1` |
| مستندات API | `http://127.0.0.1:8000/docs` | همان فرآیند بک‌اند |
| پایگاه داده | `backend\club_management.db` (SQLite) | خود FastAPI |

نکته‌های مهم:

- درگاه ۸۰۰۰ فقط روی خود کامپیوتر (`127.0.0.1`) باز است و از شبکه قابل دسترسی نیست.
- MySQL/MariaDB در XAMPP **استفاده نمی‌شود**. پایگاه دادهٔ محلی SQLite است و
  پیکربندی تولید روی PostgreSQL باقی می‌ماند (ADR-0002).
- هر دو فرآیند باید هم‌زمان روشن باشند. اگر بک‌اند خاموش باشد، صفحه باز می‌شود
  ولی درخواست‌های API خطای ۵۰۳ می‌دهند.

---

## ۱. نصب XAMPP

1. XAMPP را از <https://www.apachefriends.org> دانلود و نصب کنید. مسیر پیشنهادی:
   `C:\xampp` (همین مسیر در همهٔ دستورهای این سند فرض شده است).
2. **XAMPP Control Panel** را باز کنید.
3. فقط روی **Apache** دکمهٔ `Start` را بزنید. نیازی به MySQL نیست.
4. در مرورگر `http://localhost` را باز کنید؛ باید داشبورد XAMPP نمایش داده شود.

اگر Apache روشن نشد، به بخش «۹. رفع اشکال پورت ۸۰» بروید.

---

## ۲. فعال‌کردن ماژول‌های Apache

فایل `C:\xampp\apache\conf\httpd.conf` را با Notepad (Run as administrator) باز کنید
و مطمئن شوید این سه خط بدون `#` هستند (فقط همین سه ماژول لازم است):

```apache
LoadModule rewrite_module modules/mod_rewrite.so
LoadModule proxy_module modules/mod_proxy.so
LoadModule proxy_http_module modules/mod_proxy_http.so
```

اگر خطی با `#` شروع شده باشد، `#` ابتدای آن را بردارید. فایل را ذخیره کنید.

| ماژول | چرا لازم است |
| --- | --- |
| `mod_rewrite` | تا با رفرش روی مسیرهای داخلی Vue (مثل `/club-management/dashboard`) خطای ۴۰۴ نیاید. |
| `mod_proxy` و `mod_proxy_http` | تا `/api` به FastAPI روی درگاه ۸۰۰۰ منتقل شود. |

هیچ ماژول دیگری لازم نیست.

---

## ۳. افزودن قطعهٔ پیکربندی Apache

قطعهٔ آماده در مخزن قرار دارد: `deploy/apache/httpd-club-management.conf`.

1. آن را در این مسیر کپی کنید (نام فایل باید همین باشد):

   ```
   C:\xampp\apache\conf\extra\httpd-club-management.conf
   ```

2. در انتهای `C:\xampp\apache\conf\httpd.conf` این خط را اضافه کنید:

   ```apache
   Include conf/extra/httpd-club-management.conf
   ```

3. صحت پیکربندی را بررسی کنید. در `cmd` اجرا کنید:

   ```bat
   C:\xampp\apache\bin\httpd.exe -t
   ```

   خروجی باید `Syntax OK` باشد.

4. در XAMPP Control Panel روی Apache دکمهٔ `Stop` و سپس `Start` را بزنید.

### این فایل چه می‌کند؟

| بخش | کار |
| --- | --- |
| `Alias /club-management "C:/xampp/htdocs/club-management"` | آدرس `http://localhost/club-management/` را به پوشهٔ ساخته‌شده وصل می‌کند. |
| `<Directory ...>` با `AllowOverride FileInfo` | اجازه می‌دهد `.htaccess` (رفرش مسیرهای Vue) اجرا شود. |
| `Require local` | سایت فقط از خود این کامپیوتر باز شود. |
| `ProxyPass /api http://127.0.0.1:8000/api` | درخواست‌های API را به FastAPI می‌فرستد. |
| `ProxyPreserveHost On` | سرآیند Host حفظ می‌شود؛ آدرس‌ها و کوکی‌ها درست کار می‌کنند. |

مسیرهای API **تغییر نمی‌کنند**: `http://localhost/api/v1/auth/me` دقیقاً همان
`/api/v1/auth/me` در بک‌اند است.

### بازگرداندن تغییرات (Rollback)

1. خط `Include conf/extra/httpd-club-management.conf` را از `httpd.conf` حذف کنید.
2. (اختیاری) فایل `conf\extra\httpd-club-management.conf` را پاک کنید.
3. سه خط `LoadModule` را دوباره با `#` کامنت کنید.
4. Apache را Restart کنید.
5. پوشهٔ `C:\xampp\htdocs\club-management\` را می‌توانید حذف کنید؛ هیچ داده‌ای از
   پایگاه داده در آن نیست.

---

## ۴. پیکربندی مسیر فرانت‌اند (Document Root)

فرانت‌اند در پوشهٔ `C:\xampp\htdocs\club-management\` قرار می‌گیرد و Apache آن را با
`Alias` بالا سرو می‌کند. دو نکته:

- خروجی build با مسیر پایهٔ `/club-management/` ساخته می‌شود (در `vite.config.ts`)،
  بنابراین فایل‌ها از `/club-management/assets/...` بارگذاری می‌شوند.
- فایل `.htaccess` کنار `index.html` قرار می‌گیرد تا Vue Router در حالت history کار
  کند. اسکریپت deploy این فایل را خودکار کپی می‌کند.

---

## ۵. پروکسی معکوس API

با `ProxyPass` بالا:

- `http://localhost/api/v1/auth/login` ← `http://127.0.0.1:8000/api/v1/auth/login`
- چون فرانت‌اند و API روی **یک origin** (`http://localhost`) هستند، نیازی به CORS
  نیست و کوکی `httpOnly` توکن refresh درست کار می‌کند (`SameSite=lax`, `Secure=false`).
- اگر بک‌اند خاموش باشد، Apache خطای **503** برمی‌گرداند؛ این یعنی پروکسی سالم است و
  فقط Uvicorn اجرا نشده است.

---

## ۶. ساخت و استقرار فرانت‌اند

در PowerShell، از ریشهٔ مخزن:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-and-deploy-xampp.ps1
```

اگر اجرای اسکریپت‌ها در سیستم شما ممنوع است، یک‌بار در همان پنجرهٔ PowerShell:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

اسکریپت به‌ترتیب این کارها را انجام می‌دهد:

1. وجود `node` و `npm` را بررسی می‌کند و نسخه‌ها را نشان می‌دهد.
2. فقط اگر `node_modules` نبود یا قدیمی‌تر از `package-lock.json` بود،
   `npm ci` اجرا می‌کند (همیشه بر اساس lockfile؛ نسخه‌ها تغییر نمی‌کنند).
3. `npm run build` را با `VITE_BASE_PATH=/club-management/` اجرا می‌کند
   (شامل `vue-tsc --noEmit`).
4. خروجی را بررسی می‌کند: وجود `index.html`، پوشهٔ `assets` و درست‌بودن مسیر پایه.
5. وجود `C:\xampp\htdocs` را بررسی می‌کند.
6. فقط `assets` و `index.html` قبلی را در مقصد پاک می‌کند و build جدید را کپی
   می‌کند؛ سپس `.htaccess` را می‌گذارد. هیچ فایل دیگری و هیچ پایگاه داده‌ای حذف
   نمی‌شود.
7. در صورت خطا، با پیام روشن متوقف می‌شود و **هیچ چیز deploy نمی‌شود**.

گزینه‌های اختیاری:

```powershell
# نصب خودکار قطعهٔ پیکربندی Apache در conf\extra
.\scripts\build-and-deploy-xampp.ps1 -InstallApacheConfig

# اجرا با وابستگی‌های نصب‌شده (بدون npm ci)
.\scripts\build-and-deploy-xampp.ps1 -SkipInstall

# مسیر متفاوت XAMPP
.\scripts\build-and-deploy-xampp.ps1 -HtdocsPath "D:\xampp\htdocs"
```

هر بار که کد فرانت‌اند تغییر کرد، همین اسکریپت را دوباره اجرا کنید و صفحه را با
`Ctrl + F5` بازخوانی کنید.

---

## ۷. اجرای بک‌اند

### بار اول: ساخت محیط مجازی و نصب وابستگی‌ها

```powershell
cd backend
py -3.11 -m venv .venv
.\.venv\Scripts\python.exe -m pip install --upgrade pip
.\.venv\Scripts\python.exe -m pip install -e ".[dev]"
Copy-Item .env.example .env
```

سپس در `backend\.env` مقدار `SECRET_KEY` را عوض کنید:

```powershell
python -c "import secrets; print(secrets.token_urlsafe(64))"
```

> فایل `.env` هرگز commit نمی‌شود. `.gitignore` آن را کنار می‌گذارد.

ساخت جدول‌ها و کاربر مدیر باشگاه (فقط یک‌بار):

```powershell
.\.venv\Scripts\python.exe -m alembic upgrade head
.\.venv\Scripts\python.exe scripts\create_owner.py --email owner@example.com --phone 09121234567 --name "مدیر باشگاه"
```

### اجرای روزمره

```powershell
cd <مسیر-مخزن>
powershell -ExecutionPolicy Bypass -File .\scripts\start-backend.ps1
```

این اسکریپت:

- وجود پایتون و `.venv` را بررسی می‌کند،
- قابل‌import بودن `fastapi`، `uvicorn`، `sqlalchemy` و `alembic` را بررسی می‌کند،
- اگر درگاه ۸۰۰۰ مشغول باشد، **نسخهٔ دوم را اجرا نمی‌کند** و صاحب فعلی درگاه را
  نشان می‌دهد،
- `alembic upgrade head` را اجرا می‌کند (فقط افزودنی؛ داده‌ای حذف نمی‌شود)،
- Uvicorn را روی `127.0.0.1:8000` بالا می‌آورد.

برای توسعهٔ بک‌اند با ری‌استارت خودکار:

```powershell
.\scripts\start-backend.ps1 -Reload
```

بررسی سلامت:

```powershell
Invoke-WebRequest http://127.0.0.1:8000/health
```

باید `{"status":"ok",...}` برگردد. پنجرهٔ بک‌اند را باز نگه دارید.

---

## ۸. باز کردن برنامه

1. Apache روشن باشد (XAMPP Control Panel).
2. بک‌اند روشن باشد (`start-backend.ps1`).
3. مرورگر: **<http://localhost/club-management/>**

موارد قابل بررسی:

| بررسی | نتیجهٔ درست |
| --- | --- |
| باز شدن صفحهٔ ورود | فرم فارسی و راست‌به‌چپ دیده می‌شود |
| بارگذاری استایل و فونت | صفحه بدون استایل خام نمایش داده نمی‌شود |
| ثبت‌نام (`/club-management/register`) | حساب ورزشکار ساخته می‌شود |
| ورود | به داشبورد منتقل می‌شوید |
| رفرش روی `/club-management/dashboard` | خطای ۴۰۴ نمی‌دهد؛ همان صفحه می‌ماند |
| بستن و باز کردن مرورگر | نشست با کوکی refresh بازیابی می‌شود |
| خروج | به صفحهٔ ورود برمی‌گردید |

---

## ۹. رفع اشکال پورت ۸۰

اگر Apache روشن نمی‌شود، معمولاً درگاه ۸۰ اشغال است (IIS، Skype، VMware، …).

```powershell
netstat -ano | findstr :80
tasklist /FI "PID eq <شمارهٔ PID>"
```

راه‌حل‌ها:

- سرویس اشغال‌کننده را متوقف کنید (`World Wide Web Publishing Service` مربوط به IIS
  است).
- یا در XAMPP Control Panel دکمهٔ `Netstat` را بزنید تا برنامهٔ اشغال‌کننده را ببینید.
- یا پورت Apache را عوض کنید: در `C:\xampp\apache\conf\httpd.conf` مقدار
  `Listen 80` را به `Listen 8080` تغییر دهید و از
  `http://localhost:8080/club-management/` استفاده کنید (در این حالت `RewriteBase`
  و `Alias` بدون درگاه کار می‌کنند، زیرا مسیر نسبی است).

لاگ Apache: `C:\xampp\apache\logs\error.log` و `access.log`.

---

## ۱۰. رفع اشکال صفحهٔ سفید و خطاهای API

**صفحهٔ سفید یا بدون استایل:**

1. `F12` → تب **Console** و **Network** را ببینید.
2. اگر فایل‌های `/club-management/assets/...` خطای ۴۰۴ دارند، یعنی build قدیمی است
   یا deploy انجام نشده؛ اسکریپت `build-and-deploy-xampp.ps1` را اجرا کنید.
3. اگر همهٔ asset ها ۲۰۰ هستند ولی صفحه خالی است، تب Console را برای خطای JavaScript
   بررسی کنید.
4. `Ctrl + F5` بزنید (کش).
5. فونت Vazirmatn از Google Fonts بارگذاری می‌شود؛ در حالت آفلاین فونت جانشین
   استفاده می‌شود و برنامه باید کار کند.

**خطاهای API:**

| نشانه | علت احتمالی | راه‌حل |
| --- | --- | --- |
| `503` روی `/api/...` | بک‌اند خاموش است | `start-backend.ps1` را اجرا کنید |
| `404` روی `/api/...` | خط `Include` در `httpd.conf` نیست یا Apache restart نشده | بخش ۳ را تکرار کنید و `httpd.exe -t` بزنید |
| `502` | پروکسی به بک‌اند وصل نمی‌شود | بک‌اند باید روی `127.0.0.1:8000` باشد |
| `422` هنگام ثبت‌نام/ورود | دادهٔ ورودی نامعتبر | پیام فارسی فرم را ببینید |
| `401` بعد از رفرش صفحه | کوکی refresh ارسال نشده | کوکی‌های `localhost` را پاک کنید و دوباره وارد شوید؛ `Secure` باید `false` باشد (چون HTTP است) |
| `CORS` در Console | درخواست به origin دیگری می‌رود | `VITE_API_BASE_URL` باید خالی باشد (same-origin) |

بررسی مستقیم بک‌اند، بدون Apache:

```powershell
Invoke-WebRequest http://127.0.0.1:8000/health
Invoke-WebRequest http://localhost/api/v1/auth/me   # انتظار: 401 (پروکسی سالم است)
```

---

## ۱۱. توقف امن سرویس‌ها

1. بک‌اند: در پنجرهٔ خودش `Ctrl + C`، یا در پنجرهٔ دیگر:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\stop-backend.ps1
   ```

   این اسکریپت فقط فرآیند پایتون صاحب درگاه ۸۰۰۰ را متوقف می‌کند و به سرویس‌های
   دیگر دست نمی‌زند.

2. Apache: در XAMPP Control Panel دکمهٔ `Stop`.
3. MySQL لازم نیست و می‌تواند خاموش بماند.
4. پایگاه داده یک فایل است (`backend\club_management.db`). هیچ سرویسی برای خاموش
   کردن آن لازم نیست و پاک کردنش تمام داده‌ها را از بین می‌برد — این کار را نکنید.

---

## ۱۲. چرخهٔ کاری GitHub

مخزن متصل: `https://github.com/SAliSefati/gym2.git` (شاخهٔ کاری
`freebuff/c2dfd892c8409f35f22cfc75` روی شاخهٔ `main`).

**A. Freebuff تغییرات را می‌نویسد و به GitHub push می‌کند.**

**B. روی ویندوز تغییرات را می‌گیرید:**

```powershell
cd <مسیر-مخزن>
git status                 # تغییرات محلی خودتان را ببینید
git pull --ff-only
```

**C. ساخت و استقرار + اجرای بک‌اند:**

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-and-deploy-xampp.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\start-backend.ps1
```

**D. تست:** <http://localhost/club-management/>

**E. اگر خودتان محلی تغییر دادید:**

```powershell
git add -A
git commit -m "feat(...): توضیح کوتاه"
git push
```

**F. Freebuff دوباره تغییرات را می‌گیرد.**

قواعد:

- هرگز `git push --force` نزنید و تاریخچهٔ منتشرشده را بازنویسی نکنید.
- هرگز `.env`، رمز، کلید، فایل پایگاه داده (`*.db`) یا `dist/` را commit نکنید؛
  `.gitignore` این موارد را پوشش می‌دهد.
- `git reset --hard` یا `git checkout -- .` روی تغییرات محلی نزنید.
- remote ها را بدون بررسی تغییر ندهید (`git remote -v`).

---

## ۱۳. توسعهٔ روزمره با hot reload

برای کار سریع روی فرانت‌اند می‌توانید از سرور توسعهٔ Vite استفاده کنید:

```powershell
cd frontend
npm run dev      # http://localhost:3000
```

Vite درخواست‌های `/api` را به `http://127.0.0.1:8000` پروکسی می‌کند، پس بک‌اند
باید روشن باشد. مسیر پایه در حالت توسعه `/` است، بنابراین آدرس‌ها `http://localhost:3000/login`
هستند.

**Apache همیشه نقطهٔ ورود نهایی است.** پیش از تحویل یا تست نهایی، اسکریپت
build-and-deploy را اجرا کنید و برنامه را از `http://localhost/club-management/`
ببینید.

---

## چک‌لیست نهایی

- [ ] XAMPP نصب و Apache روشن است.
- [ ] `mod_rewrite`، `mod_proxy`، `mod_proxy_http` فعال هستند.
- [ ] `httpd-club-management.conf` در `conf\extra` است و `Include` اضافه شده است.
- [ ] `httpd.exe -t` خروجی `Syntax OK` می‌دهد.
- [ ] `C:\xampp\htdocs\club-management\index.html` وجود دارد.
- [ ] `.htaccess` کنار `index.html` هست.
- [ ] بک‌اند روی `127.0.0.1:8000` اجرا می‌شود و `/health` پاسخ می‌دهد.
- [ ] `http://localhost/club-management/` صفحهٔ ورود فارسی را نشان می‌دهد.
- [ ] رفرش روی مسیر داخلی خطای ۴۰۴ نمی‌دهد.
- [ ] `/api/v1/auth/me` از طریق Apache پاسخ می‌دهد (بدون توکن: 401).
