# Student App – Full course fee on assignment

Update for the **student app**. It **supersedes §1 change #1** of [04_STUDENT_APP_UPDATES.md](04_STUDENT_APP_UPDATES.md)
("a course no longer charges the full price"). Everything else in 03 and 04 still applies.
Base URL: `https://<domain>/api/v1/student`.

## 1. What changed in the backend

When the office assigns a course to a student, the student is now **charged the full course fee**
(`course.fee_amount`) straight away. It is stored as the enrollment's `agreed_fee`.

| Situation | `fee.agreed` the student sees |
|---|---|
| Course assigned, office typed no amount | The course's full `fee_amount` |
| Course assigned, office typed a different amount (discount) | That amount |
| Office switches the student to another course | The new course's full fee (unless the office typed an amount) |
| Course has **no** `fee_amount` set | `null` (still `not_set`) |

Nothing is created in Payments. The balance is still `agreed − approved payments`, computed by the server.

## 2. What the student app must change

The API shape did **not** change (same endpoints, same `fee` object). Only the data differs, so the app needs
**very little**:

1. **Stop treating `not_set` as the normal state.** A newly assigned course now arrives with
   `status: "unpaid"`, `agreed` = course price, `balance` = course price, `outstanding` = course price.
   Keep the `not_set` card ("Fee not set yet", no Pay button) only as a fallback for courses with no price.
2. **Fees screen / Home banner**: a new course now shows its balance immediately. No code change if you already
   hide the banner only when `balance` is `null` or `0.00`.
3. **Submit a payment**: the amount field is prefilled with `fee.outstanding` (now the full fee for a new course).
   The student can still pay any smaller amount (a partial payment); `422 amount_exceeds_balance` still applies.
4. **Pricing may differ from the course catalog.** Always show `fee.agreed` on the Fees screen, **not**
   `course.fee_amount` from `GET /courses`, because the office can discount a student. On the course detail
   screen the catalog price is fine as the "list price".
5. **Currency** is the course's `fee_currency` (copied to `fee.currency`). Payments must use the same currency.
6. **Refresh after assignment**: the app learns about a new course only by fetching. Re-fetch `GET /fees`
   and `GET /enrollments` on app start, on pull-to-refresh and when a push notification arrives.

## 3. Example

Course "Bachelor of Theology" priced 10 000 INR, assigned today, no payments yet:

```json
{
  "enrollment_uuid": "…",
  "course": { "uuid": "…", "title": "Bachelor of Theology" },
  "status": "active",
  "fee": {
    "currency": "INR",
    "agreed": "10000.00",
    "paid": "0.00",
    "pending": "0.00",
    "balance": "10000.00",
    "outstanding": "10000.00",
    "status": "unpaid"
  },
  "payments": []
}
```

After the student pays 4 000 and the office approves it: `paid 4000.00`, `balance 6000.00`, `status partial`.

## 4. Partial payments: what the app shows

The student does not have to pay the full fee at once. Any amount from 0.01 up to `fee.outstanding` is accepted.
The server computes everything; the app only displays it (never calculate on the phone).

**Fees card (one per course), from `GET /fees` → `fee`:**

| Show | Field | Example |
|---|---|---|
| Total fee | `agreed` | 10,000 INR |
| Paid (approved) | `paid` | 4,000 INR |
| **Balance to pay** (big number) | `balance` | **6,000 INR** |
| Waiting for approval | `pending` (show only if > 0) | 2,000 INR pending |
| Progress bar | `paid / agreed` | 40% |
| Status chip | `status` | `unpaid` → "Not paid", `partial` → "Partly paid", `paid` → "Fully paid" |

**Rules**
1. After a partial payment is **approved** by the office, `paid` goes up and `balance` goes down. Show the new balance.
2. While it is **pending**, `balance` does not change yet. Show "2,000 pending approval" under the balance, and
   lower the amount the student may submit again (`outstanding = balance − pending`).
3. A **rejected** payment never counts. Show its `rejection_reason` in red; the student can submit it again.
4. When `balance` is `0.00` (`status = paid`): show "Fully paid", hide the **Submit a payment** button and the Home banner.
5. In the payment list, tag rows with `is_partial: true` as **Partial**.
6. On the Submit screen: prefill the amount with `outstanding`, let the student edit it, and show live
   "Balance after this payment: `outstanding − amount`". Amount above `outstanding` → `422 amount_exceeds_balance`
   (show under the field).
7. Home banner: "Balance to pay: `balance`" while `balance > 0`.

**Worked example (fee 10,000)**

| Step | paid | pending | balance | outstanding | status |
|---|---|---|---|---|---|
| Course assigned | 0 | 0 | 10,000 | 10,000 | unpaid |
| Student submits 4,000 | 0 | 4,000 | 10,000 | 6,000 | unpaid |
| Office approves it | 4,000 | 0 | 6,000 | 6,000 | partial |
| Student submits 6,000, approved | 10,000 | 0 | 0 | 0 | paid |

## 5. Existing students

Courses assigned **while the "no fee" rule was live** still have an empty `agreed_fee` (`status: not_set`).
They are **not** changed automatically. To charge them the full fee, either open the enrollment in the admin
and type the fee, or run once on the server:

```sql
UPDATE enrollments e
JOIN courses c ON c.id = e.course_id
SET e.agreed_fee = c.fee_amount
WHERE e.agreed_fee IS NULL AND c.fee_amount IS NOT NULL;
```

Review this before running: it charges every such student the full course price.

## 6. Notes for the office (admin side)

* Assign course (and "Add student" with a course): leave **Student fee blank = full course fee**. Fill it only for a
  discounted amount.
* Set the price on the course itself (**Courses → Fee**). A course with no fee leaves students with no balance.
* Changing a course's price later does **not** change students already assigned; their fee was fixed at assignment.
* No migration is needed for this change.
