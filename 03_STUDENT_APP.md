# Amen Bible College – Student Mobile App

Phone app for enrolled students. It talks only to the **Student API** of the Laravel backend in this repo
(`/api/v1/student/*`, spec: [01_BACKEND_AND_WEB_ADMIN.md](01_BACKEND_AND_WEB_ADMIN.md)).
The staff app is in [02_ADMIN_APP.md](02_ADMIN_APP.md) and shares the same look.

- **Design source:** the "Student app" row of the canvas *Amen Bible College – Student & Admin apps*
  (https://claude.ai/artifact/2UZGmF9otG76ZCjQNKMy6V). Seven student screens, each 390 × 844.
- **Who signs in:** `student` accounts only. Admin accounts are rejected by the API.
- **Main job of the app:** see my courses, see what I owe, **record a payment with a screenshot** and watch it go from *Pending* to *Approved* or *Rejected*.

### Business rules the app must respect (from the spec)

1. **Students cannot sign up.** An admin creates the account. The only way to ask for an account or a course is to tap **Email** or **WhatsApp**, which opens the mail app or WhatsApp with the college office. There is **no in-app registration or enrolment form**.
2. Students can see **published courses** and **which courses they are in**. Nothing else about courses (no class schedule).
3. Only an admin can assign a course. The student can never enrol themselves.
4. A student sees only three payment words: **Pending**, **Approved**, **Rejected** (+ the reason). The internal step "received by pastor" is **never** shown. The API already hides it; the app must not invent it.
5. A submitted payment cannot be edited. A **rejected** payment can be **re-submitted** as a new one.

---

## 1. Tech stack (recommended, swappable)

| Concern | Choice | Notes |
|---|---|---|
| Framework | **Flutter 3** (Dart) | Same as the admin app so widgets and the API client are shared (`packages/amen_ui`, `packages/amen_api`). Any framework works. |
| State | Riverpod | |
| HTTP | Dio + interceptors | |
| Token storage | `flutter_secure_storage` | Never SharedPreferences |
| Image pick / compress | `image_picker`, `flutter_image_compress` | Resize to ≤ 2000 px, JPEG 85, keep ≤ 5 MB |
| Push | `firebase_messaging` | Student pushes: payment approved / rejected |
| Links | `url_launcher` | `mailto:` and `https://wa.me/…` |
| Audio (optional) | `just_audio` | Only if the "latest message" feature is built (§10) |
| Localisation | `flutter_localizations` + ARB | **English and Tamil** (the design greets in Tamil) |
| Fonts | Figtree, Spectral, Noto Sans Tamil | Google Fonts |

```
lib/
├── core/            # api_client.dart, auth_store.dart, errors.dart, money.dart, l10n/
├── features/
│   ├── auth/        # sign_in, change_password
│   ├── home/
│   ├── courses/     # list, detail
│   ├── fees/        # fees, submit_payment, payment_detail
│   ├── notifications/
│   └── profile/
├── widgets/         # reuse from the admin app: buttons, fields, chips, tab bar + ribbon
└── main.dart
```

---

## 2. Design system (taken from the canvas)

The student app uses the **same system as the admin app**; the only difference is the primary colour (blue instead of navy).

### Colours

| Token | Hex | Used for |
|---|---|---|
| `blue` | `#1F3A93` | Primary buttons, sign-in hero, course-detail hero, active tab, links, progress fill |
| `navy` | `#14224A` | Dark text accents only (the admin app's primary) |
| `ink` | `#0F1B3D` | Body text, headings |
| `gold` | `#E9C46A` | "Student portal" tagline, ring around logo/avatar |
| `gold-dark` | `#C9971C` | Greeting "வணக்கம்", focus ring |
| `bg` | `#F6F7FB` | Screen background |
| `surface` | `#FFFFFF` | Lists, cards, inputs, tab bar |
| `line` | `#E1E5EF` | Dividers, card borders |
| `input-border` | `#C9CFDD` | Field border, "not started" module circle |
| `muted` | `#5B6478` | Secondary text, inactive icons |
| `placeholder` | `#7A8296` | Input placeholder |
| `segment-track` | `#E8EBF3` | Behind "All programs / My courses" |
| `progress-track` | `#E3E7F3` | Behind progress bars |
| `green` / `green-soft` | `#1E7A4C` / `#E3F3EA` | Approved chip, done module, paid progress |
| `red` / `red-soft` | `#B42318` / `#FBE4E1` | Rejected chip + reason, ribbon, date number |
| `pending-bg` / `pending-fg` | `#FDF1D6` / `#7A4F00` | Pending chip |
| `due-banner` | bg `#FDF1D6`, text `#5C3B00` | "Fees due" banner on home |
| `upload-box` | fill `#EEF1F8`, dashed 1.5 px `#9AA6C4` | "Add payment screenshot" |
| `hero-sub` | `#D5DCF2` | Subtitle text on the blue hero |

### Type

| Role | Font | Size / weight |
|---|---|---|
| Screen title (H1) | **Spectral** | 26 / 600 (course hero 30 / 600, sign-in 30 / 600) |
| Bible verse | Spectral *italic* | 22 / 500, colour `blue`, line-height 1.35 |
| Course name in list | Spectral | 19 / 600 |
| Card title ("Pauline Epistles") | Spectral | 21 / 600 |
| Big money (balance) | Spectral | 40 / 700 |
| Body, labels, buttons | **Figtree** | 15 / 400; labels 13 / 600; buttons 16 / 600 |
| Secondary text | Figtree | 13–14, `muted` |
| Tamil text | Noto Sans Tamil | 15 / 600 |

### Shape and spacing

Side padding **22**. Card radius **18** (fee banner **14**, payment-info card **14**, upload box **14**). Buttons radius **12**, height **52**. Inputs height **48**, radius **10**.
Chip 24 high, radius 999. Touch target ≥ **44**. Focus ring 3 px `gold-dark`. Icons 1.8 px stroke line style (never emoji).

### Signature element: the red ribbon

A 14 × 20 red bookmark ribbon marks "where you are": it hangs from the active bottom tab, from the top-right of the "Continue" card on Home, and from the top-left of the **My course** row in the Courses list (the course you are enrolled in). Active tab: `blue`, weight 700.

### Components

`PrimaryButton` (blue) · `TextField` (label above) · `PasswordField` (eye button) · `StatusChip` (Pending / Approved / Rejected) · `SegmentedTabs` · `ListRow` (+chevron) ·
`ProgressBar` (6 px, rounded) · `KeyValueRow` · `FeeCard` (balance + progress + button) · `DueBanner` · `UploadBox` · `CopyRow` (label, value, copy icon) · `ModuleRow` (done / current / upcoming) · `BottomTabBar` (+ribbon) · `Avatar` (initials, gold ring).

---

## 3. Navigation map

```
Sign in ──► (first sign-in: Change password) ──► Home
              ├─ Home ──► Fees · Course detail · (bell) Notifications
              ├─ Courses ──► Course detail
              ├─ Fees ──► Submit a payment ──► back to Fees (new Pending row)
              │         └─► Payment detail (rejected → Submit again)
              └─ Profile ──► Personal details · Language · Contact the office · Change password · Sign out
```

Bottom tabs on main screens: **Home · Courses · Fees · Profile**. Pushed screens (course detail, submit payment) hide the tab bar and show a back chevron.
Cold start: valid token → Home, otherwise Sign in. Student tokens last **30 days**.

---

## 4. Screens, and the API calls behind each

Base URL: `https://<domain>/api/v1/student`. Headers and error handling are in §5.

### 4.1 Student sign in — `Main` (first screen)

**Layout:** blue hero with the college logo in a 156 px white circle ringed in gold, "Amen Bible College", "Student portal" (gold). Sheet with a rounded top (28) overlapping the hero:
Tamil greeting **வணக்கம்**, "Welcome back", **Email or phone number**, **Password** (eye button), **Forgot password?**, blue **Sign in**, footer "New to Amen? **Request admission**".

| Action | Call | Notes |
|---|---|---|
| Sign in | `POST /auth/login` `{ login, password, device_name }` | `login` is the email **or** the phone number saved by the office (international format, e.g. `+41791234567`; strip spaces before sending). Response `{ token, expires_at, must_change_password, user }` |
| Right after sign in | store token; if `must_change_password` is **true** go to Change password; else `GET /me`, register FCM token (§8), open Home | **New accounts start with the date of birth as the password (DDMMYYYY), so every first sign-in goes to Change password.** All other endpoints answer `403 password_change_required` until it is changed. |
| Forgot password? | Dialog: "Ask the college office to reset it." with **WhatsApp** and **Email** buttons | The backend has no self-service reset. The office resets to the date of birth, and the student changes it again. |
| **Request admission** | Opens a bottom sheet: **WhatsApp** · **Email** · Cancel (data from `GET /contact`) | **Not a form.** Per the business rules, admission is requested by contacting the office. The WhatsApp link uses `whatsapp` + `whatsapp_message`; the email link uses `email`. `/contact` currently needs a token (§9, item 8), so before sign-in use the contact details cached from an earlier session, or the built-in fallback in app config. |

Errors: `401` → "These details don't match our records." (never say which part). `403 account_inactive` → "Your account is switched off. Please contact the office." `429` → "Too many tries. Wait a minute." Keep the typed login after a failure; clear the password; disable the button while sending.

### 4.2 Student home — `student-home`

**Layout (top → bottom):**
1. Header: logo, "Vanakkam," (13 muted) + first name (18 / 700), bell button with a red dot when there are unread notifications.
2. **Verse** of the day (Spectral italic blue) + reference line ("John 8:32, King James Version").
3. **Continue card** (white, ribbon top-right): "Continue where you stopped", lesson name, "Bachelor of Theology, module 4", progress bar + "Lesson 3 of 8", button **Resume lesson**.
4. **Fee banner** (cream): "**€150 due** by 5 December" + "Pay fees" → Fees.
5. **Coming up**: date block (red day number, month) + title + place; below it a **latest message** row with a round play button.
6. Tab bar, **Home** active.

| Block | v1 source | Notes |
|---|---|---|
| Name | `GET /me` → `name` (first word) | |
| Verse | **Local list** shipped in the app (rotate by day of year) | No endpoint. Store text + reference + translation in a JSON asset. |
| **Continue card** | **Not available** | The backend has no lessons, modules progress or resume point (§9, item 1). v1 replaces it with a card for the **current enrolment**: course title, "Started 10 Jan 2027 · ends 10 Jul 2027" from `GET /enrollments`, and the button **View course**. Hide the card if there is no enrolment and show "Ask the office to enrol you" with the contact sheet. |
| Fee banner | `GET /enrollments` + fee summary (§9, item 2) | Show "€150 to pay" using `fee.balance`. The **due date** in the design has no backend field (§9, item 3): omit "by 5 December" until it exists. Hide the banner when the balance is 0. |
| Coming up | `GET /announcements` → `title`, `body`, `published_at` | Show the 2 newest. Tap opens the full text. (The date block shows `published_at`; the design's "Paris, with students across Europe" goes in the body.) |
| Latest message (audio) | **Not available** | No audio endpoint (§9, item 4). Hide in v1. |
| Bell | `GET /notifications` | Red dot when any item has `read: false` |

Pull to refresh. Empty states in the same typography ("Nothing new yet.").

### 4.3 Courses — `student-courses`

**Layout:** title **Courses**, subtitle "Accredited by Alpha Omega International College" (static text from app config), segmented tabs **All programs · My courses**.
Rows: course name (Spectral 19), sub-line, and a status line: **Enrolled** (blue, bold) for my course or **View program** (blue). My course gets the red ribbon at top-left.

| Tab | Call | Fields used |
|---|---|---|
| All programs | `GET /courses` | `uuid, title, short_description, duration_label, fee_amount, fee_currency, is_enrolled` |
| My courses | `GET /enrollments` | `course.title`, `course.duration_label`, `start_date`, `expected_end_date`, `status` |

- Sub-line: design says "3 years, taught by Rev. Dr. Vasanthakumar". The lecturer is **not** in the backend (§9, item 5), so v1 shows `"{duration_label}"` and, for My courses, `"10 Jan 2027 → 10 Jul 2027"`.
- "Enrolled, 62% done": progress does not exist (§9, item 1). v1 shows **"Enrolled"** (or "Completed" / "Withdrawn" from `status`).
- Only **published** courses are returned. Order: enrolled first, then by `sort_order`.
- Tap a row → Course detail.

### 4.4 Course detail — `student-course-detail`

**Layout:** blue hero (back chevron, course title Spectral 30 white, description in `hero-sub`), 3-cell info strip **Length · Fee · Progress**, **Modules** list, lecturer row, and a bottom action bar.

**Data:** `GET /courses/{uuid}` → `title, description, duration_label, fee_amount, fee_currency, eligibility, is_enrolled, modules[{title, description}]`.

| UI | v1 behaviour |
|---|---|
| Length | `duration_label` |
| Fee | `"{fee_currency} {fee_amount}"` (the design adds "a year": not in the backend, so omit) |
| Progress | **Replace with "Status"**: *Enrolled / Not enrolled* (`is_enrolled`) |
| Modules | A numbered list of `modules[]` titles. The design's *Done / current / upcoming* states need per-student progress (§9, item 1): in v1 all circles are the plain outlined style. |
| Lecturer row | Hide (§9, item 5) |
| Eligibility | Show `eligibility` under Modules when present |
| Bottom bar | **Enrolled:** no button (design's "Resume module 4" needs lessons). **Not enrolled:** **Ask the office to enrol me** → contact sheet (WhatsApp / Email, with the course title prefilled in the message). |

### 4.5 Fees — `student-fees`

**Layout:** title **Fees**, subtitle "Bachelor of Theology, 2026–27". A white card: "Balance to pay", **€150** (Spectral 40), green progress bar (paid share), "Paid €300 · Total €450", blue **Submit a payment**. Then **Your payments**: rows with amount (16 / 700), "18 Nov 2026, ID TXN48213", and a chip; a **Rejected** row shows the reason in red under it.

**Data**

| UI | Source |
|---|---|
| Course + year | `GET /enrollments` (course title, `start_date`) |
| Balance / Paid / Total | **Gap** (§9, item 2): the student API does not return the agreed fee or the approved total. Needs `fee: { agreed, paid, balance, currency }` per enrolment. |
| Payment list | `GET /payments?page=1&per_page=20` → `data[]` |

Row fields: `amount` + `currency`, `paid_on`, `reference` (the "ID"), `status` (`pending / approved / rejected`), `status_label`, `rejection_reason`, `pastor_name`, `route`.

- Chips: `pending` → *Pending* (cream), `approved` → *Approved* (green), `rejected` → *Rejected* (red) with the `rejection_reason` text underneath. **Never** show the words "received by pastor" or "submitted".
- A rejected row shows a **Submit again** link → opens Submit a payment prefilled from that payment with `resubmission_of_uuid` set.
- Row tap → **Payment detail** (small addition, §10): `GET /payments/{uuid}`, the screenshots (`proofs[]` → `GET /payments/{uuid}/proofs/{proof_uuid}` returns `{ url, expires_in:300 }`), route, method, note.
- Empty: "No payments yet. When you pay, record it here."
- The **balance shown to the student counts only payments the student recorded** and the office approved. Rows the office creates itself for bookkeeping are never listed in this app.

### 4.6 Submit a payment — `student-upload-payment`

**Layout:** back chevron + title; intro "Pay by bank transfer, then send us the screenshot. The office checks it within 2 working days."; **payment-info card** (Pay to · IBAN with copy icon · Reference = your student ID with copy icon); two fields **Amount (€)** and **Date paid**; field **Payment ID**; dashed **Add payment screenshot** box ("JPG or PNG, up to 5 MB"); blue **Submit for approval**.

The design shows one flow (bank transfer). The backend supports **three ways to pay**, so the form adds a small selector at the top (a required addition):

| Route (`route`) | Label in the app | Extra field |
|---|---|---|
| `account` | **Account** (the design's bank transfer) | – |
| `country_admin` | **Country level admin** | – |
| `pastor` | **Direct to pastor** | **Pastor's name** (`pastor_name`, required, max 150) |

**Form → `POST /payments` (multipart/form-data)**

| Field (design label) | API field | Rules / behaviour |
|---|---|---|
| Route (new) | `route` | one of the three above; default `account` |
| Pastor's name (new) | `pastor_name` | shown and required only for `pastor` |
| Course (new, only if > 1 active enrolment) | `enrollment_uuid` | must be one of **my** active enrolments from `GET /enrollments`; preselect if there is only one |
| Amount | `amount` | decimal > 0, ≤ 100000, max 2 decimals. Prefill with the balance. |
| Currency (new) | `currency` | `CHF`, `EUR` or `INR` (the allowed list); default = the enrolment currency; the design's "(€)" label follows this |
| Method (new) | `method` | `bank_transfer` (default for Account), `cash`, `twint`, `upi`, `other` |
| Date paid | `paid_on` | date picker; not in the future, not older than 365 days. Send `YYYY-MM-DD`. |
| Payment ID | `reference` | max 100; letters, digits, `- _ /` and space only (validate on the client) |
| Note (new, optional) | `note` | max 500 |
| Screenshot | `proofs[]` | up to **3** files; `jpg, jpeg, png, webp, pdf`; ≤ **5 MB** each. **Required unless the method is cash.** |
| (resubmit) | `resubmission_of_uuid` | only when coming from a Rejected row |

**Headers:** add `Idempotency-Key: <uuid v4>` generated when the form opens, **reused on retries**, so a double tap or a network retry creates one payment. Limit: **10 payments per hour** (`429` → "You've sent many payments. Try again later.").

**Payment-info card:** the design shows the college's account (Pay to, IBAN) and the student's ID as the transfer reference.
- Student ID comes from `GET /me` → `student_code`. Copy buttons use the system clipboard and show "Copied".
- **Pay to / IBAN: gap** (§9, item 6). The backend no longer stores how-to-pay details. Show this card only when the API supplies `payment_account` (name, IBAN, reference hint); until then hide it and show the sentence "Ask the office for the account details" with the contact sheet.

**Success:** `201` → return to Fees, the new row appears as **Pending**, toast "Sent for approval". The `Idempotency-Key` replay answer is `200` with the same payment: treat it as success too.

**Errors:** `422` field errors go under the matching field (e.g. `proofs`, `amount`, `paid_on`, `pastor_name`). If the upload is large, show a progress bar and allow cancel. Keep the typed values (not the picked images) if the request fails.

### 4.7 Student profile — `student-profile`

**Layout:** avatar with initials (88 px, blue, gold ring), name (Spectral 26), "Student ID ABC-2026-041", course line ("Bachelor of Theology, year 2"). Menu rows: **Personal details · Certificates · Language · Contact the office on WhatsApp · Change password · Sign out**.

| Row | v1 behaviour |
|---|---|
| Header | `GET /me` → `name`, `student_code`; course from `GET /enrollments` (active). "year 2" is not available: show the course title only. |
| Personal details | Read-only screen: name, email, phone, address from `GET /me`. Students **cannot edit** these (no endpoint); show "To change these, contact the office." |
| Certificates | **Hide in v1** (no backend, §9, item 7) |
| Language | English / தமிழ். Stored on the device; changes all app text and the greeting. |
| Contact the office on WhatsApp | `GET /contact` → opens `https://wa.me/<whatsapp>?text=<whatsapp_message>`. Also show **Email** and the **office hours**. |
| Change password | `PUT /auth/password` `{ current_password, password, password_confirmation }`. Rules: ≥ 8 characters, upper + lower case, a number. Other devices are signed out. |
| Sign out | `POST /auth/logout`, `DELETE /devices/{fcm_token}`, wipe secure storage, go to Sign in. Work offline too: wipe locally even if the call fails. |

### 4.8 Notifications (bell) — not drawn, needed

A simple list opened from the bell on Home: title, body, relative time, an unread dot.
`GET /notifications?page=1` → `data[{ id, title, body, payment_uuid, read, created_at }]`; opening the screen calls `POST /notifications/read-all`. Tapping a row that has a `payment_uuid` opens that payment's detail.
Only two kinds ever arrive: **"Payment approved"** and **"Payment rejected: <reason>"**.

---

## 5. API client rules

**Headers on every request**

```
Accept: application/json
Authorization: Bearer <token>          # not on /auth/login or /contact
X-App: student
X-App-Version: 1.0.0
Content-Type: application/json         # multipart for POST /payments
Idempotency-Key: <uuid>                # POST /payments only
```

**Shapes:** lists `{ data:[…], meta:{ current_page, per_page, total, last_page } }`; single `{ data:{…} }`; money is a **string** (`"150.00"`) with a separate `currency`; dates ISO-8601.
Errors: `{ message, code, errors? }`.

| HTTP | `code` | App behaviour |
|---|---|---|
| 401 | `unauthenticated` | Clear the session, go to Sign in, toast "Please sign in again." |
| 403 | `password_change_required` | Go to Change password (blocks all else) |
| 403 | `account_inactive` | Sign out with "Your account is switched off." |
| 404 | `not_found` | "This item isn't available." (also what you get for someone else's payment) |
| 409 | `duplicate_request` | Treat as already sent; refresh Fees |
| 422 | `validation_error` | Field messages under inputs |
| 429 | `too_many_requests` | Friendly wait message; respect `Retry-After` |
| 5xx / offline | `server_error` | "Couldn't reach the college. Try again." Keep cached screens |

Timeouts: connect 10 s, receive 30 s, **upload 120 s**. Retry only GETs, once. Format money with the locale but always the API's `currency`.

### Endpoint summary (all exist today)

| Screen | Call |
|---|---|
| Sign in / out | `POST /auth/login`, `POST /auth/logout` |
| Change password | `PUT /auth/password` |
| Profile | `GET /me` |
| Courses | `GET /courses`, `GET /courses/{uuid}` |
| My courses | `GET /enrollments` |
| Contact the office | `GET /contact` |
| Payments | `GET /payments`, `GET /payments/{uuid}`, `POST /payments`, `GET /payments/{uuid}/proofs/{proof_uuid}` |
| Announcements | `GET /announcements` |
| Notifications | `GET /notifications`, `POST /notifications/read-all` |
| Push | `POST /devices`, `DELETE /devices/{token}` |

There is deliberately **no** endpoint to sign up, enrol, edit a payment's status or edit a submitted payment, so the app has none of those screens.

---

## 6. State, caching and offline

- Cache `/me`, `/courses`, `/enrollments`, `/contact` and the first page of `/payments` on disk (non-sensitive) so the app opens instantly; refresh in the background and show "Updated 2 min ago" when stale.
- **Never** cache payment screenshots or signed URLs to disk (memory only; the URL lives 5 minutes).
- Submitting a payment needs the network. Offline: keep the form, disable **Submit**, show "You're offline."
- Keep an unsent form draft (without the images) in secure storage for 24 hours.
- Loading uses skeleton rows; errors are inline with **Try again**.

---

## 7. Security rules

- Token only in Keychain / Keystore. Never log tokens, passwords or signed URLs.
- Fees, Submit a payment and Payment detail: `FLAG_SECURE` (Android) / hidden app-switcher preview (iOS).
- Strip EXIF from photos before upload (the server also re-encodes images). Compress, but never upload more than 3 files.
- Allow only `jpg/jpeg/png/webp/pdf`, check the size on the client before sending.
- Optional biometric unlock after 5 minutes in the background.
- No secrets in the app (only Firebase public config). HTTPS only; never disable certificate checks.
- The new-account password (date of birth) is guessable: the forced first-time password change is **not skippable**.

---

## 8. Push notifications

- After sign-in: `POST /devices` `{ "fcm_token": "...", "platform": "android|ios" }`. On sign-out: `DELETE /devices/{token}`. Refresh the token when FCM rotates it.
- The only pushes: **"Payment approved"** and **"Payment rejected"**. They are sent when the office approves or rejects, **never** for the internal "received by pastor" step. Do not build UI that implies otherwise.
- Tapping a push opens that payment (`payment_uuid` in the data). Deep link: `amenstudent://payments/{uuid}`.
- Ask for notification permission after the first successful sign-in and password change, not on the sign-in screen, with a sentence explaining why.

---

## 9. Backend gaps found while reading the design

The design shows more than the current student API provides. v1 degrades gracefully (right-hand column); the backend work is optional but improves the app.

| # | Design shows | Backend today | v1 in the app | Proposed backend change |
|---|---|---|---|---|
| 1 | Lesson progress, "Lesson 3 of 8", % done, module states, **Resume lesson** | No lessons, progress or resume point; modules are titles only | Hide progress and Resume; show enrolment dates and status | Out of scope of the business rules ("nothing else"). If wanted: a lesson/progress model and `GET /enrollments` → `progress` |
| 2 | Balance €150, Paid €300, Total €450 | `GET /enrollments` hides the agreed fee; no totals | Hide the balance card or show only the course fee from `/courses` | Add `fee: { agreed, paid, balance, currency }` to each enrolment (paid = approved payments the student recorded) |
| 3 | "€150 due **by 5 December**" | No due dates or instalment plan | Omit "by …" | Optional `due_date` per enrolment, or fixed instalments |
| 4 | Latest audio message with play button | No audio | Hide | Optional `messages` resource (title, speaker, audio URL) |
| 5 | Lecturer name per course ("taught by Rev. Dr. …") | No lecturer field | Hide | Add `lecturer_name` (+ title) to courses |
| 6 | Pay-to name and IBAN on Submit a payment | How-to-pay settings were removed on purpose | Hide the card; show "Ask the office for the account details" | **Decision needed.** Restore a minimal `payment_account` (name, IBAN, reference hint) in Settings and return it in `GET /contact` |
| 7 | **Certificates** row | No certificates | Hide | Later feature |
| 8 | Pre-sign-in "Request admission" link | `/contact` needs a token | Use cached contact data / built-in fallback | Make `GET /contact` public (read-only, no personal data) |
| 9 | "year 2" next to the course | No year-of-study | Show course title only | Optional computed `year` from `start_date` |
| 10 | Bible verse | None | Local JSON | None needed |
| 11 | "Coming up" events with place and date | Announcements have title, body, `published_at` | Use announcements; place goes in the text | Optional `event_date` and `location` on announcements |

---

## 10. Small additions the design does not draw (recommended in v1)

1. **Route selector, method, currency, pastor name, note, course picker** on Submit a payment (§4.6): the business rules require them.
2. **Payment detail** screen with screenshots, rejection reason and **Submit again**.
3. **Notifications list** behind the bell.
4. **Contact sheet** (WhatsApp / Email / office hours) used by Forgot password, Request admission, "Ask the office to enrol me" and Profile.
5. **Forced Change-password screen** for first sign-in.
6. **Language switch** English / Tamil.

---

## 11. Build order

1. Project, theme tokens, fonts (Figtree / Spectral / Noto Sans Tamil), shared widgets, `ApiClient`, secure storage, error mapping, English + Tamil strings.
2. Sign in, session restore, **forced change password**, sign out.
3. Tab shell with the red ribbon.
4. **Fees list + Submit a payment** (core value; includes image picking, compression and idempotent upload) → Payment detail → resubmit.
5. Courses list + detail + contact sheet.
6. Home (name, verse, current course, fee banner, announcements).
7. Profile, personal details, language, change password.
8. Notifications list + FCM registration + deep links.
9. Hardening: `FLAG_SECURE`, offline states, accessibility, release config.

---

## 12. Test checklist

**Auth** · wrong password → generic message · admin account cannot sign in · inactive account blocked · a new account (password = date of birth) is forced to Change password and cannot reach any other screen first · token expiry (30 days) returns to Sign in · sign out clears storage and the FCM token.

**Payments** · cash needs no screenshot, every other method needs 1–3 files · >5 MB or wrong type is blocked before upload · amount ≤ 0, future date, bad reference characters are rejected with field messages · `pastor_name` required only on *Direct to pastor* · a double tap or retry creates **one** payment (same `Idempotency-Key`) · 11th payment in an hour shows the rate-limit message · a payment the office has marked "received by pastor" **still shows Pending** · approve / reject show the right chip and the rejection reason · another student's payment URL returns 404.

**Courses** · only published courses listed · **My courses** equals `GET /enrollments` · a student cannot enrol (no such button; "Ask the office" opens WhatsApp / mail only).

**Contact** · WhatsApp opens with the prefilled message · missing WhatsApp/email hides that button.

**Quality** · text contrast ≥ 4.5:1 · every icon-only button has a label ("Notifications", "Show password", "Copy IBAN", "Back") · touch targets ≥ 44 · works at 360 px width and 130 % font size · Tamil text does not clip · screenshots blocked in the app switcher.

---

## 13. Environment

```
API_BASE_URL=https://admin.example.org/api/v1
APP_NAME=Amen Bible College
ACCREDITATION_TEXT=Accredited by Alpha Omega International College
FALLBACK_WHATSAPP=+41…            # used before /contact has ever loaded
FALLBACK_EMAIL=office@…
FIREBASE_*=                        # google-services.json / GoogleService-Info.plist
```

Local development against this repo: `php artisan serve`, then `http://10.0.2.2:8000/api/v1` from the Android emulator or `http://127.0.0.1:8000/api/v1` on the iOS simulator.
Create a test student on the web admin (`/admin/students/create`): the first password is the date of birth as `DDMMYYYY` (e.g. `09012000`).
