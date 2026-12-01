# راهنمای استقرار (XAMPP + GitHub)

این راهنما برای کسی نوشته شده که تازه با این پروژه کار می‌کند. با سه فایل
`.bat` می‌توانید کل کارها را انجام دهید؛ لازم نیست هیچ دستوری را حفظ کنید.

> **خلاصه در یک نگاه**
>
> | کاری که می‌خواهید | فایلی که اجرا می‌کنید |
> | --- | --- |
> | نسخهٔ جدید را روی XAMPP بگذارم | `scripts\deploy-xampp.bat` |
> | تغییرات را به GitHub بفرستم | `scripts\publish-github.bat` |
> | همه‌چیز با هم (اعتبارسنجی، استقرار، انتشار) | `scripts\deploy-all.bat` |
> | نسخهٔ قبلی را برگردانم | `scripts\deploy-xampp.bat -Rollback` |

---

## ۱. فایل‌ها و نقش آن‌ها

| فایل | نقش |
| --- | --- |
| `scripts\deployment.config.ps1` | **تنها فایلی که برای تغییر تنظیمات باز می‌کنید.** مسیرها، شاخهٔ GitHub و دستورها اینجا هستند. |
| `scripts\deploy-xampp.bat` | ساخت فرانت‌اند و کپی امن آن در `C:\xampp\htdocs\club-management` |
| `scripts\publish-github.bat` | اعتبارسنجی، نمایش تغییرات، گرفتن تأیید، commit و push |
| `scripts\deploy-all.bat` | اجرای هر سه مرحلهٔ بالا پشت سر هم، با تأیید جداگانه برای هر مرحله |
| `scripts\build-and-deploy-xampp.ps1` | منطق اصلی استقرار (پشتیبان‌گیری، بازگردانی، بررسی مسیرها) |
| `scripts\publish-github.ps1` | منطق اصلی انتشار در GitHub |
| `scripts\deploy-all.ps1` | منطق اصلی گردش‌کار کامل |
| `scripts\lib\deployment-common.ps1` | توابع مشترک (پیام‌ها، بررسی مسیر، اجرای دستور) |
| `deploy\apache\httpd-club-management.conf` | تنظیم Apache برای سرو سایت و پروکسی `/api` |
| `deploy\apache\.htaccess` | برگرداندن مسیرهای Vue Router به `index.html` |

فایل‌های `.bat` فقط یک پوستهٔ ساده هستند: PowerShell را با تنظیم
`ExecutionPolicy Bypass` صدا می‌زنند تا نیازی به تغییر تنظیمات امنیتی ویندوز
نداشته باشید. منطق واقعی در فایل‌های `.ps1` است.

---

## ۲. پیش‌نیازها (یک‌بار)

1. **Node.js 20 LTS** از <https://nodejs.org> نصب و ترمینال را ببندید و باز کنید.
2. **Python 3.11+** نصب باشد.
3. **XAMPP** در `C:\xampp` نصب باشد.
4. **Git** نصب باشد و یک‌بار هویت آن را تنظیم کنید:

```powershell
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

5. محیط پایتون پروژه (یک‌بار):

```powershell
cd C:\Projects\gym2\backend
py -3.11 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -e ".[dev]"
copy .env.example .env
notepad .env
```

در فایل `.env` مقدار `SECRET_KEY` را به یک رشتهٔ تصادفی و طولانی تغییر دهید.
این فایل هرگز نباید در Git برود (در `.gitignore` هست).

6. پوشهٔ فرانت‌اند (یک‌بار):

```powershell
cd C:\Projects\gym2\frontend
npm ci
```

> اگر این مرحله را انجام ندهید، اسکریپت استقرار خودش `npm ci` را اجرا می‌کند؛
> اما اجرای دستی یک‌بار، سرعت کارهای بعدی را بیشتر می‌کند.

---

## ۳. تنظیمات: `scripts\deployment.config.ps1`

این فایل را با Notepad باز کنید. مقادیر پیش‌فرض برای این پروژه درست هستند.

| کلید | معنی | پیش‌فرض |
| --- | --- | --- |
| `ProjectRoot` | پوشهٔ پروژه. خالی یعنی «پوشهٔ بالای `scripts\» | `C:\Projects\gym2` |
| `XamppHtdocsPath` | ریشهٔ وب‌سرور XAMPP | `C:\xampp\htdocs` |
| `AppFolderName` | نام پوشه و در نتیجه بخشی از آدرس سایت | `club-management` |
| `BackendHost` / `BackendPort` | آدرس بک‌اند برای پروکسی | `127.0.0.1` / `8000` |
| `GitHubRemote` / `GitHubBranch` | مقصد انتشار | `origin` / `main` |
| `InstallCommand` | نصب وابستگی‌ها | `npm ci --no-audit --no-fund` |
| `TypecheckCommand` | بررسی نوع‌ها | `npm run typecheck` |
| `TestCommand` | تست‌های فرانت‌اند | `npm run test` |
| `BuildCommand` | ساخت نسخهٔ تولید | `npm run build` |
| `BackendTestCommand` | آرگومان‌های تست بک‌اند | `-m pytest -q` |
| `SkipBackendTests` | رد کردن تست‌های بک‌اند | `$false` |
| `BackupRoot` | محل نگهداری نسخه‌های پشتیبان | `C:\xampp\backups\club-management` |
| `KeepBackups` | تعداد پشتیبان‌هایی که نگه داشته می‌شود | `5` |

**هیچ رمز، توکن یا کلیدی در این فایل ننویسید.** این فایل در Git ذخیره می‌شود.

---

## ۴. استقرار روی XAMPP: `deploy-xampp.bat`

روش ساده: در File Explorer به پوشهٔ `C:\Projects\gym2\scripts` بروید و روی
`deploy-xampp.bat` دوبار کلیک کنید.

روش ترمینالی:

```powershell
cd C:\Projects\gym2
.\scripts\deploy-xampp.bat
```

این اسکریپت به ترتیب:

1. وجود پروژه و `frontend\package.json` را بررسی می‌کند،
2. نصب بودن Node.js و npm را بررسی می‌کند،
3. فقط در صورت نیاز وابستگی‌ها را از `package-lock.json` نصب می‌کند،
4. `npm run build` را با base path `/club-management/` اجرا می‌کند،
5. خروجی build را بررسی می‌کند (وجود `index.html`، پوشهٔ `assets` و درست بودن
   مسیر دارایی‌ها)،
6. نسخهٔ فعلیِ روی XAMPP را در `BackupRoot` پشتیبان می‌گیرد،
7. از شما تأیید می‌گیرد،
8. فقط `index.html`، پوشهٔ `assets` و `.htaccess` را جای‌گذاری می‌کند،
9. فایل‌های مستقرشده را بررسی می‌کند و پشتیبان‌های قدیمی اضافی را پاک می‌کند.

اگر build شکست بخورد، **هیچ فایلی روی XAMPP تغییر نمی‌کند** و نسخهٔ قبلی سر جایش
می‌ماند. اگر کپی کردن فایل‌ها وسط کار شکست بخورد، اسکریپت خودش پشتیبان را
برمی‌گرداند.

**چه چیزهایی دست‌نخورده می‌مانند:** پوشهٔ `backend`، فایل `.env`، دیتابیس
SQLite، و هر فایل دیگری که شما داخل `C:\xampp\htdocs\club-management` گذاشته
باشید. اسکریپت فقط سه مورد تولیدشده را جایگزین می‌کند.

سپس مرورگر را باز کنید:

```
http://localhost/club-management/
```

اگر صفحهٔ قدیمی را دیدید، `Ctrl+F5` بزنید (کش مرورگر).

### گزینه‌های اختیاری

```powershell
# بدون پرسیدن سؤال (برای اجرای خودکار)
.\scripts\deploy-xampp.bat -Yes

# نصب خودکار فایل تنظیمات Apache در C:\xampp\apache\conf\extra
.\scripts\deploy-xampp.bat -InstallApacheConfig

# ساختن با وابستگی‌های موجود، بدون npm ci
.\scripts\deploy-xampp.bat -SkipInstall
```

---

## ۵. بازگردانی نسخهٔ قبلی

اگر نسخهٔ جدید مشکل داشت:

```powershell
.\scripts\deploy-xampp.bat -Rollback
```

این دستور **آخرین پشتیبان** را برمی‌گرداند، بدون اینکه چیزی build شود. پشتیبان‌ها
در `C:\xampp\backups\club-management\` با نام تاریخ و ساعت هستند و بیرون از پوشهٔ
سایت قرار دارند، پس از طریق مرورگر قابل دسترسی نیستند.

اگر می‌خواهید نسخهٔ قدیمی‌تر از آخرین پشتیبان را برگردانید، پوشهٔ مورد نظر را
پیدا کنید و محتوای آن را دستی در `C:\xampp\htdocs\club-management` کپی کنید.
هیچ‌وقت کل پوشهٔ سایت را پاک نکنید.

---

## ۶. انتشار در GitHub: `publish-github.bat`

```powershell
.\scripts\publish-github.bat
```

مراحل به ترتیب:

1. بررسی نصب بودن Git و اینکه داخل مخزن هستید،
2. بررسی اینکه روی شاخهٔ تنظیم‌شده (`main`) هستید،
3. بررسی اینکه remote وجود دارد،
4. گرفتن وضعیت GitHub و **توقف** اگر commitهایی روی GitHub باشد که شما ندارید
   (تا هرگز کار دیگران پاک نشود)،
5. بررسی فایل‌های تغییرکرده و **امتناع** از commit کردن `.env`، فایل دیتابیس،
   `dist`، `node_modules`، `.venv` و فایل‌های کلید،
6. اجرای type check، تست‌های فرانت‌اند، build و تست‌های بک‌اند،
7. نمایش فهرست و دیف تغییرات،
8. پرسیدن پیام commit و سپس **تأیید نهایی**،
9. commit و push **بدون force**،
10. بررسی اینکه هش روی GitHub واقعاً همان commit است.

هیچ‌چیز بدون تأیید شما commit یا push نمی‌شود. اگر مرحله‌ای شکست بخورد، اسکریپت
همان‌جا می‌ایستد.

### فقط دیدن تغییرات، بدون commit

```powershell
.\scripts\publish-github.bat -DryRun
```

اعتبارسنجی و دیف را نشان می‌دهد، ولی هیچ commit یا push انجام نمی‌دهد و فایل‌ها
را از حالت stage خارج می‌کند.

### پیام commit دلخواه

```powershell
.\scripts\publish-github.bat -Yes -Message "feat(ui): add coach list"
```

---

## ۷. گردش‌کار کامل: `deploy-all.bat`

```powershell
.\scripts\deploy-all.bat
```

چهار مرحلهٔ جدا، هر کدام با تأیید:

1. **اعتبارسنجی:** type check، تست فرانت‌اند، تست بک‌اند،
2. **استقرار:** build و کپی امن در XAMPP (با پشتیبان‌گیری)،
3. **نمایش تغییرات Git**،
4. **انتشار:** گرفتن تأیید و سپس commit و push.

اگر هر مرحله شکست بخورد، گردش‌کار **فوراً متوقف** می‌شود؛ مرحله‌های بعدی اجرا
نمی‌شوند.

فقط استقرار محلی، بدون GitHub:

```powershell
.\scripts\deploy-all.bat -SkipGitHub
```

---

## ۸. اجرای نسخهٔ توسعه (dev)

این حالت برای کار روزمره و تغییر سریع کد است و به Apache ربطی ندارد.

**بک‌اند** (پنجرهٔ اول):

```powershell
cd C:\Projects\gym2
.\scripts\start-backend.ps1
```

- API: <http://127.0.0.1:8000>
- مستندات: <http://127.0.0.1:8000/docs>
- سلامت: <http://127.0.0.1:8000/health>
- توقف: `.\scripts\stop-backend.ps1` یا `Ctrl+C`

**فرانت‌اند** (پنجرهٔ دوم):

```powershell
cd C:\Projects\gym2\frontend
npm run dev
```

- آدرس: <http://localhost:3000> (درخواست‌های `/api` به بک‌اند پروکسی می‌شوند)

> `start-backend.ps1` قبل از اجرا مهاجرت‌های دیتابیس (`alembic upgrade head`) را
> اجرا می‌کند. این مهاجرت‌ها فقط ستون/جدول اضافه می‌کنند و داده‌ها را پاک
> نمی‌کنند.

---

## ۹. نسخهٔ XAMPP چطور کار می‌کند؟

```
مرورگر
  |  http://localhost/club-management/        (فایل‌های ساخته‌شده)
  |  http://localhost/api/v1/...               (درخواست‌های API)
  v
Apache  (XAMPP)
  |-- Alias /club-management  ->  C:\xampp\htdocs\club-management
  |-- ProxyPass /api          ->  http://127.0.0.1:8000/api
  v
Uvicorn (FastAPI)  ->  SQLite محلی
```

- Apache فقط فایل‌های ثابت را سرو می‌کند؛ **پایتون اجرا نمی‌کند**.
- بک‌اند یک سرویس جداگانه است و باید با `start-backend.ps1` بالا بیاید.
- چون سایت و API هر دو روی `http://localhost` هستند، مشکل CORS و کوکی
  cross-site وجود ندارد و `VITE_API_BASE_URL` خالی می‌ماند.
- مسیرهای API تغییر نکرده‌اند: همچنان `/api/v1/...`.

فایل‌های Apache در `deploy\apache\` هستند و مراحل نصب آن‌ها در
[`docs/XAMPP-LOCALHOST-SETUP.md`](../XAMPP-LOCALHOST-SETUP.md) توضیح داده شده است.

---

## ۱۰. امنیت

- `.env`، `*.db`، `*.pem`، `*.key`، `node_modules` و `dist` در `.gitignore` هستند.
- `publish-github.ps1` دوباره همین موارد را بررسی و رد می‌کند.
- هیچ رمز یا توکنی در اسکریپت‌ها و تنظیمات نوشته نشده است.
- پشتیبان‌ها بیرون از پوشهٔ سایت نگهداری می‌شوند.
- اسکریپت استقرار قبل از هر پاک‌سازی، مسیر مقصد را بررسی می‌کند و از استقرار در
  ریشهٔ `htdocs`، ریشهٔ درایو یا پوشهٔ پروژه امتناع می‌کند.
- push هرگز با `--force` انجام نمی‌شود.

---

## ۱۱. اگر مشکلی پیش آمد

راهنمای کامل خطاها: [`TROUBLESHOOTING.md`](TROUBLESHOOTING.md)

سریع‌ترین کارها:

- صفحهٔ قدیمی می‌بینید → `Ctrl+F5`
- خطای ۴۰۴ روی مسیرهای داخلی → فایل `.htaccess` در پوشهٔ سایت نیست؛ دوباره
  `deploy-xampp.bat` را اجرا کنید
- خطای ۵۰۲/۵۰۴ از API → بک‌اند بالا نیست؛ `start-backend.ps1`
- `git push` رد شد → اول `git pull --ff-only`
