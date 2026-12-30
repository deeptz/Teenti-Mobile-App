# Business details: what the app needs to edit them

Today the app only shows the business details that `GET /me` returns, and sends
the owner to teenti.com to change them. This is what the server needs so the
owner can change them in the app. It builds on
[verification-api.md](verification-api.md), so do that one first.

Only the owner may do any of this. The server must check it, not just the app.

## 1. `GET /me` and `POST /auth/login`

Add `"business_edit": true` to `data`, for the owner only, once everything below
works. Until then the app keeps the link to the website.

## 2. `PATCH /business`: no code needed

Send only the fields that change. An empty string removes the value.

```json
{
  "address": "Kariakoo, Dar es Salaam",
  "phone": "255712345678",
  "email": "shop@example.com",
  "receipt_footer": "Asante, karibu tena"
}
```

Reply: `{"data": { ...the business, as in GET /me }}`.

Refuse `name`, `tin`, `vrn`, `vat_registered` and `prices_include_vat` here with
`422 verification_required`: they need a code.

## 3. Name, TIN, VRN and VAT: with a code

The same two calls as in verification-api.md, with `change` set to `business`.
The code goes to the owner's current email.

`POST /me/verification`

```json
{
  "change": "business",
  "current_password": "...",
  "value": { "tin": "123-456-789", "vrn": "40-012345-A", "vat_registered": true }
}
```

`POST /me/verification/{id}/confirm`

```json
{ "code": "123456" }
```

Check `value` in the first call, so the owner sees a mistake before the code is
sent. Save exactly those values in the second call.

## Rules for the server

- `vat_registered: true` needs a TIN and a VRN, sent now or saved before.
- **Every business needs a TIN.** Ask for it at sign-up, in the app and on the
  website: `POST /auth/sign-up` takes `tin`, or answers `422 tin_required`.
  Turn this on only once an app version that sends `tin` is in use, or sign-up
  in older versions stops working.
- A saved TIN can be changed but not removed: an empty `tin` is refused with
  `422 tin_required`.
- Businesses that have no TIN yet keep working and can still sell. The app
  reminds their owner on the Profile page, and their receipts show `TIN: -`.
- The VAT rate is set by the server, not by the app.
- A change only counts for new sales. Receipts already made keep the name, TIN,
  VRN, VAT rate and VAT status they were made with, also when printed again.
- Keep a log: who changed what, when, the old value and the new one.
- Send the owner an email after a change to the name, TIN, VRN or VAT.

## Errors

Besides those in verification-api.md:

| Status | `code` | When |
|---|---|---|
| 403 | `forbidden` | not the owner |
| 422 | `invalid_value` | a TIN, VRN, phone or email is not valid |
| 422 | `tin_required` | sign-up without a TIN, or removing a saved one |
| 422 | `vat_details_missing` | VAT turned on without a TIN or VRN |
| 422 | `verification_required` | a protected field sent to `PATCH /business` |
