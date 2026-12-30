# Verification codes: what the app expects from the server

The app can change the signed-in person's password, email and phone number, each
confirmed with a code. All of this stays hidden until the server turns it on
(step 1). Until then the app keeps using `POST /me/password`.

Base URL, `Authorization`, `{"data": ...}` replies and
`{"error": {"code", "message"}}` errors are the same as in the rest of the API.

## 1. `GET /me` and `POST /auth/login`

Add two fields:

```json
{ "data": { "user": { "phone": "255712345678" }, "verification": ["email"] } }
```

- `user.phone`: null when there is none.
- `verification`: how codes can be sent. The app shows the new screens only when
  the list contains `"email"`. Leave it out until everything below works.

## 2. `POST /me/verification`

Checks the current password and sends a code. It changes nothing yet.

```json
{ "change": "email", "current_password": "...", "value": "new@example.com" }
```

| `change` | `value` | The code goes to |
|---|---|---|
| `password` | not sent | the current email |
| `email` | the new email | the **new** email |
| `phone` | the new number, e.g. `255712345678` | the current email (by SMS later) |

Reply:

```json
{ "data": { "id": "ver_...", "sent_to": "n***@example.com", "resend_in": 60 } }
```

"Send a new code" in the app calls this again. The newest code replaces the
older ones.

## 3. `POST /me/verification/{id}/confirm`

```json
{ "code": "123456", "new_password": "only when change is password" }
```

Makes the change and replies with 2xx. The app then calls `GET /me`.

## Rules for the server

- Codes: 6 random digits, stored hashed, valid for 10 minutes, usable once, at
  most 5 wrong tries. At most one new code every 60 seconds, with a daily limit.
- The `id` only works for the person who asked for it.
- Limit wrong current passwords too.
- Repeating a confirm that already succeeded (same `id` and code, within the 10
  minutes) replies 2xx again: the phone may have lost the first reply.
- After a password change, sign out the person's other devices but keep this one.
- After an email change, send a notice to the old address.
- `POST /me/password` changes the password without a code. Once every phone has
  the new app, switch it off, or the code can be skipped.

## Errors

Never answer `401 unauthenticated` for a wrong password or code: the app signs
the person out on that. `message` is shown to the person as it is.

| Status | `code` | When |
|---|---|---|
| 422 | `wrong_password` | the current password is wrong |
| 422 | `invalid_value` | the email or phone number is not valid |
| 409 | `email_in_use` | another account has this email |
| 422 | `invalid_code` | wrong code |
| 410 | `code_expired` | too old, or replaced by a newer one |
| 429 | `too_many_attempts` | too many tries or codes |
