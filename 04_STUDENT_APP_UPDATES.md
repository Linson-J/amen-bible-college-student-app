# Student App – Fees & Payments update

Changes for the **student app** after the fee/payment rework. They extend [03_STUDENT_APP.md](03_STUDENT_APP.md)
(§4.5 Fees, §4.6 Submit a payment) and close its gap §9 item 2 (balance / paid / total).
Base URL: `https://<domain>/api/v1/student`. All calls need the student token.

## 1. What changed

| # | Change | Effect for the app |
|---|---|---|
| 1 | **A course no longer charges the full course price.** When the office adds a student to a course, `agreed_fee` stays **empty** until the office and the student agree an amount. | A course can have **no fee yet** (`fee.status = "not_set"`). Do not show a balance or a "Pay" prompt for it; show "Fee will be confirmed by the office". |
| 2 | **Only an admin changes any status** (payment approved / rejected, course active / withdrawn). | The app never sends a status. A new payment is always **Pending**. |
| 3 | **Payment form depends on the method** (§3). | Cash → notes. Online → UPI **or** Bank, each with its own fields. |
| 4 | **Partial payments are detected automatically** and the **balance is computed by the server** (§2). | Show `fee.balance`, `fee.paid`, `fee.pending`. Never calculate it on the phone. |
| 5 | **Payment history per course** (§2.2) with method details and status. | Fees screen lists every payment with its chip. |

Rules that did **not** change: students cannot enrol themselves, they see only *Pending / Approved / Rejected*,
a rejected payment can be re-submitted as a new one, and a submitted payment cannot be edited.

## 2. Fee position and history

### 2.1 The `fee` object

Returned inside `GET /enrollments`, `GET /fees` and every payment (`data.fee`).

```json
{
  "currency": "INR",
  "agreed": "10000.00",
  "paid": "4000.00",
  "pending": "2000.00",
  "balance": "6000.00",
  "outstanding": "4000.00",
  "status": "partial"
}
```

| Field | Meaning |
|---|---|
| `agreed` | Fee agreed by the office. `null` = not agreed yet. |
| `paid` | **Approved** payments only. |
| `pending` | Payments waiting for the office (shown as *Pending*). |
| `balance` | `agreed − paid`. **This is the "Balance to pay" number.** `null` when `agreed` is `null`. |
| `outstanding` | `agreed − paid − pending`: the most the student can still submit right now. Prefill the amount field with this. |
| `status` | `not_set` · `unpaid` · `partial` · `paid` · `no_fee` |

Pending money does **not** lower the balance until an admin approves it.

### 2.2 `GET /fees` – one call for the Fees screen

```json
{ "data": [ {
  "enrollment_uuid": "…",
  "course": { "uuid": "…", "title": "Bachelor of Theology" },
  "status": "active",
  "fee": { "…": "see 2.1" },
  "payments": [ { "…": "payment, see §4, newest first" } ]
} ] }
```

Layout: balance card (`balance`, progress bar `paid / agreed`, "Paid X · Total Y"), then **Your payments** (history).
A *Partial* tag is shown on rows where `is_partial` is `true`. Rejected rows show `rejection_reason` in red.
`GET /payments?enrollment_uuid=<uuid>` gives the same history, paginated, for one course.

### 2.3 Automatic partial detection

* The student may pay **any amount up to `fee.outstanding`**. The server marks the payment `is_partial: true` when it is smaller than the agreed fee.
* A bigger amount is refused: `422 amount_exceeds_balance` (`errors.amount[0]` has the allowed maximum). Show the message under the amount field.
* The currency must be the course's `fee.currency`, otherwise `422 validation_error` on `currency`.
* After a successful submit, refresh `GET /fees`: the new row is **Pending** and `pending`/`outstanding` have moved.

## 3. Submit a payment: form by method

`POST /payments` (multipart if proofs are attached, as before; keep the `Idempotency-Key` header).
Common fields: `route`, `pastor_name` (when route = `pastor`), `enrollment_uuid`, `amount`, `currency`, `method`, `paid_on`, `reference` (optional).

```
Payment method
 ├─ Cash ───────────► show NOTES field         (method = "cash")
 └─ Online ─┬─ UPI ──► ask UPI id              (method = "upi")
            └─ Bank ─► ask bank details        (method = "bank_transfer")
```

| Choice | `method` | Extra fields | Required | Proof screenshot |
|---|---|---|---|---|
| **Cash** | `cash` | `note` (≤ 500): who received it and where | `note` | not needed |
| **Online → UPI** | `upi` | `upi_id`, e.g. `asha@okhdfc` (the payer's UPI id) | `upi_id` | **required** (1–3 files) |
| **Online → Bank** | `bank_transfer` | `bank_name`, `account_holder`, `account_last4` (4 digits, optional), `reference` (transaction id, optional) | `bank_name`, `account_holder` | **required** (1–3 files) |

* Never ask for or send a full account number, card number or PIN. Only the last 4 digits.
* Fields of another method are ignored by the server (a UPI payment never stores bank details).
* `twint` and `other` still exist for other countries; show them only if the college enables them.

**Validation errors** come as `422` with `errors.<field>`: `note`, `upi_id`, `bank_name`, `account_holder`, `account_last4`, `proofs`, `amount`, `currency`.

## 4. Payment object (response of `GET /payments`, `GET /fees`, `POST /payments`)

New fields are marked ★.

```json
{
  "uuid": "…", "route": "account", "pastor_name": null,
  "course": { "uuid": "…", "title": "Bachelor of Theology" },
  "amount": "2000.00", "currency": "INR",
  "method": "upi", "reference": null,
  "upi_id": "asha@okhdfc",          // ★
  "bank_name": null,                 // ★
  "account_holder": null,            // ★
  "account_last4": null,             // ★
  "note": null,                      // ★ (the student's own note)
  "fee": { "…": "§2.1" },            // ★ fee position of that course
  "is_partial": true,                // ★
  "paid_on": "2026-12-15",
  "status": "pending", "status_label": "Pending verification",
  "rejection_reason": null,
  "proofs": [ { "uuid": "…", "mime": "image/jpeg" } ],
  "submitted_at": "2026-12-15T10:00:00+00:00", "decided_at": null
}
```

## 5. Screen notes

1. **Fees** (`GET /fees`): one card per course. No `agreed` fee → card says "Fee not set yet" and hides the **Submit a payment** button.
2. **Submit a payment**: 1) amount (prefill `outstanding`, shows "Balance after this payment: …" computed from `outstanding − amount`), 2) method **Cash / Online**, 3) Online → **UPI / Bank**, 4) the fields from §3, 5) screenshot (online only), 6) Send.
3. **Payment detail**: show method, the UPI id or bank name/holder/last 4, the note, the *Partial* tag, the status chip and the reason when rejected.
4. **Home fee banner**: use `fee.balance` of the active course; hide it when `balance` is `null` or `0.00`.

## 6. Error codes added

| HTTP | `code` | When | App behaviour |
|---|---|---|---|
| 422 | `amount_exceeds_balance` | Amount is above `fee.outstanding` | Show message under the amount, keep the form |
| 422 | `validation_error` | Missing note / UPI id / bank details / proof, wrong currency | Show per-field errors |

## 7. Notes for the office (admin side)

* Assigning a course with no **Agreed fee** leaves the fee empty. Set it later from the student's course (edit enrollment) once agreed.
* The automatic "Course fee" row in Payments is no longer created. Older rows created before this change stay in Payments; they are never shown to students.
* After deploying run `php artisan migrate --force` (adds `upi_id`, `bank_name`, `account_holder`, `account_last4` to `payments`).
* Courses assigned **before** this change keep the full fee that was stored as their agreed fee. Where it was not agreed, correct it to the real amount in the enrollment edit page (or via `PATCH /admin/enrollments/{uuid}`).
* The agreed fee is **not displayed anywhere in the admin** (web or API). The optional "Student fee" box on assign / edit course is the only place it is entered, and it only feeds the student's balance in the app.
* The admin dashboard can be filtered by course and lists **pending payments by course** (`GET /admin/dashboard?course_uuid=…` returns `pending_by_course`). `GET /admin/payments` accepts `course_uuid` and `pending=1`.
