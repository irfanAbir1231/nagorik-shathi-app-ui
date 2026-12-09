# Play Console content (draft)

Copy into Play Console after checking every statement against the live app.

## Graphics

| Item | File | Status |
|---|---|---|
| App icon, 512×512 | `icon-512.png` | Ready |
| Feature graphic, 1024×500 | `feature-graphic-1024x500.png` | Ready |
| Phone screenshots (1200x2400) | `screenshots/1-home.png` to `screenshots/5-sign-in.png` | Taken from a profile build of version 1.0.3 with the local demo account (sample data); retake after data or design changes |

## Store listing: Bangla (bn-BD)

**App name** (30 characters max): নাগরিক সাথী

**Short description** (80 max): কোন সহায়তা পেতে পারেন, কী কাগজ লাগবে — বাংলায় সহজে জানুন।

**Full description:**

নাগরিক সাথী আপনাকে সেই সহায়তা কর্মসূচিগুলো খুঁজে দেয় যেগুলো আপনি পেতে পারেন।

• ভাতা, শিক্ষা, স্বাস্থ্য, কৃষি, প্রশিক্ষণসহ নানা কর্মসূচি দেখুন
• আপনি যোগ্য হতে পারেন কি না, তার একটি ধারণা পান
• কোন কাগজপত্র লাগবে এবং কোথায় যাবেন, জানুন
• সহায়ককে লিখে বা বলে প্রশ্ন করুন
• কর্মসূচি সংরক্ষণ করুন এবং আবেদনের ধাপগুলো মনে রাখুন
• বাংলা ও ইংরেজি, বড় লেখার সুবিধাসহ

গুরুত্বপূর্ণ: নাগরিক সাথী সরকারি অ্যাপ নয় এবং কোনো সরকারি সংস্থার প্রতিনিধিত্ব করে না। প্রতিটি কর্মসূচির পাতায় সংশ্লিষ্ট অফিস বা সরকারি ওয়েবসাইটের তথ্য দেওয়া থাকে; আবেদনের আগে সেখান থেকে যাচাই করুন। যোগ্যতার ফলাফল একটি নির্দেশনা, চূড়ান্ত সিদ্ধান্ত নয়। সহায়ক আপনার প্রশ্ন বুঝতে কৃত্রিম বুদ্ধিমত্তা ব্যবহার করে এবং ভুল করতে পারে।

তথ্যের উৎস:
https://dss.gov.bd
https://dwa.gov.bd
https://dghs.gov.bd
https://dyd.gov.bd
https://nlaso.gov.bd
https://pmeat.gov.bd
https://wewb.gov.bd
https://pkb.gov.bd
https://upension.gov.bd
https://socialprotection.gov.bd

## Store listing: English (en-US)

**App name:** Nagorik Shathi

**Short description:** Find support programmes you may qualify for, and the papers you need.

**Full description:**

Nagorik Shathi helps you find support programmes you may qualify for.

• Browse allowances, education, health, farming, training and more
• See whether you may be eligible
• Learn which documents to bring and where to go
• Ask the assistant by typing or speaking
• Save programmes and keep track of application steps
• Bangla and English, with larger text sizes

Important: Nagorik Shathi is not a government app and does not represent any government body. Each programme page shows the office or official website concerned; confirm there before you apply. Eligibility results are a guide, not a decision. The assistant uses AI to understand your questions and can make mistakes.

Sources:
https://dss.gov.bd
https://dwa.gov.bd
https://dghs.gov.bd
https://dyd.gov.bd
https://nlaso.gov.bd
https://pmeat.gov.bd
https://wewb.gov.bd
https://pkb.gov.bd
https://upension.gov.bd
https://socialprotection.gov.bd

## Release notes

Use `release-notes.txt` (Bangla and English).

## Store settings

- Category: choose between **Social** and **Productivity**
- Contact email: irfanhakim@iut-dhaka.edu (also set as `SUPPORT_EMAIL` on the backend)
- Privacy policy URL: `https://nagorik-shathi-app.vercel.app/en/privacy`
- Account deletion URL: `https://nagorik-shathi-app.vercel.app/en/delete-account`

Both pages are live.

## App content declarations

| Form | Suggested answer |
|---|---|
| Ads | No ads |
| Target audience | 18 and over |
| Government app | No (change only if you have written proof of government authorisation) |
| Financial features | None; the app lends and moves no money. Review the form's wording |
| Health | Review the health apps form: the app lists health programmes and stores optional health information |
| Content rating | Reference or utility app; declare AI-generated content where asked |
| AI-generated content | Replies are ready-made templates unless a writing model is set on the server; AI interprets questions and reads answers aloud. Check the form wording. Answers can be reported with the flag button under each one |
| App access | Sign-in required. Give reviewers the reviewer phone number and PIN |

## Data safety

Confirm against the AI and speech providers set on the live server.

- Data is encrypted in transit: **yes**
- Users can request deletion: **yes** (in the app and on the web)
- Data sold, or used for advertising: **no**
- Processing by service providers on your behalf is not "sharing" in Google's definition; check each provider's terms support that.

| Data type | Collected | Required | Purpose |
|---|---|---|---|
| Name | Yes | Yes | Account management, app functionality |
| Email address | Yes (email and Google sign-in; Google Firebase holds email accounts) | Optional | Account management |
| Phone number | Yes (phone accounts) | Optional | Account management |
| User IDs | Yes | Yes | Account management |
| Address (district, upazila) | Yes | Optional | App functionality |
| Other personal info (age, gender, occupation, marital status, education) | Yes | Optional | App functionality |
| Other financial info (income, land) | Yes | Optional | App functionality |
| Health info (health, disability, pregnancy) | Yes | Optional | App functionality |
| Voice or sound recordings | Yes, processed to text | Optional | App functionality |
| Other in-app messages (assistant chat) | Yes | Optional | App functionality |
| Other user-generated content (feedback, reports) | Yes | Optional | App functionality |
| App interactions and search history | Yes | Yes | App functionality, analytics |
