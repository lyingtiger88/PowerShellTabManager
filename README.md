# PowerShell Tab Manager (PTM)

**A small, practical tool for saving and restoring PowerShell working headers and session setups.**

## Why this project exists

This project started with a familiar frustration: useful PowerShell headers, variables, paths, and helper commands were repeatedly being lost when a terminal session closed unexpectedly. At first, the goal was simply to keep those snippets organized and make them easy to load again.

Then came the repeated power outages.

Losing work because of an unexpected shutdown turned that small annoyance into the final reason to build PowerShell Tab Manager. PTM is intended to keep those working setups safe, easy to restore, and available when they are needed. The recurring power cuts were, ultimately, the excuse that pushed this little tool into existence.

## What PTM aims to do

- Save named PowerShell headers/profiles.
- Browse, create, edit, and delete saved headers.
- Restore a selected header in PowerShell.
- Automatically save changes immediately when practical.
- Run a 10-minute backup check and save any unsaved changes.
- Keep the data in a simple local JSON file.

> **Status:** The first Tkinter implementation is now in the repository. It is an initial build and still needs to be run and tested on Windows.

---

## چرا این پروژه ساخته می‌شود؟

ماجرا از یک دردسر ساده شروع شد: سربرگ‌ها، متغیرها، مسیرها و دستورهای کاربردی PowerShell را آماده می‌کردیم، اما با بسته‌شدن ناگهانی ترمینال یا از بین رفتن نشست کاری، دوباره باید همه‌چیز را از نو می‌ساختیم. اول قرار بود فقط یک ابزار کوچک برای ذخیره و بازیابی این دستورات داشته باشیم.

اما بعد، قطعی‌های مکرر برق هم به ماجرا اضافه شدند.

از دست رفتن تنظیمات و دستورهای آماده به‌خاطر خاموشی ناگهانی، این دردسر کوچک را به دلیل نهایی ساخت PowerShell Tab Manager تبدیل کرد. در نهایت، قطعی مکرر برق بهانه‌ای شد تا این ابزار کوچک را بسازیم؛ ابزاری برای اینکه سربرگ‌ها و محیط‌های کاری PowerShell مرتب، قابل بازیابی و امن‌تر نگهداری شوند.

## هدف‌های نسخه اول

- ذخیره سربرگ‌های PowerShell با نام دلخواه
- مشاهده، ایجاد، ویرایش و حذف سربرگ‌ها
- بارگذاری سربرگ انتخاب‌شده در PowerShell
- ذخیره خودکار تغییرات تا حد امکان، بلافاصله پس از ویرایش
- بررسی و ذخیره خودکار هر ۱۰ دقیقه برای اطمینان بیشتر
- نگهداری اطلاعات در یک فایل JSON ساده و محلی

> **وضعیت پروژه:** پیاده‌سازی اولیه با Tkinter در مخزن قرار گرفته است. برنامه هنوز باید روی ویندوز اجرا و آزمایش شود.

## Design principle

Keep it small. PTM is meant to solve one annoying problem without becoming another large software project.


## Run the application

Requirements:
- Windows
- Python 3.10 or newer
- PowerShell (Windows PowerShell or PowerShell 7)

No third-party Python packages are required. Tkinter is included with most standard Windows Python installations.

Run:

```powershell
python main.py
```

The application stores its data locally in:

```
%APPDATA%\PowerShellTabManager\profiles.json
```

A backup copy is maintained as `profiles.json.bak`. PowerShell session scripts are written to the same application's local data folder, not into the repository.
