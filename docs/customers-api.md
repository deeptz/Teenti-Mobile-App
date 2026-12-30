# Suggesting customers on the payment screen

When a cashier types a customer's phone number or name, the app suggests
customers who bought before. Choosing one fills in the name, phone and TIN.

The app uses `GET /customers?q=...&limit=4` for this. It works today for people
with `customers.view`. Everyone else sees plain fields without suggestions.

## 1. Let cashiers use it

Sales staff don't have `customers.view`, and should not get the whole customer
list with what each person spent. Please add a small search for anyone with
`sell`:

```
GET /customers/lookup?q=755123
```

```json
{ "data": [
  { "name": "Asha Juma", "phone": "0755123456", "tin": "123456789",
    "purchases": 12, "last_purchase_at": "2026-12-28T10:00:00Z" }
] }
```

- At most 5 results, the latest customer first.
- An empty list when `q` has fewer than 3 characters, so nobody can page through
  all customers.
- No `total_spent`.
- Please limit how often one person can call it.
- Someone who belongs to a shop only finds customers of that shop, the same rule
  as in `permissions-api.md`. The owner has confirmed this. A customer of
  another shop looks new, and the reply must not say that they exist elsewhere.
- The server takes the shop from the person's account, not from the app.

The app does not call this address yet. Tell us when it is there.

## 2. Send the TIN

Please add `tin` to each customer in `GET /customers`, when one was given with an
earlier sale. The app already fills it in when it is there.

## 3. Searching by phone

The app leaves out the start of the number, because people write it in different
ways: `0755 123 456` and `+255 755 123 456` are both sent as `q=755123456`. So
`q` has to match any part of the phone number, also when it is saved with spaces.

## Please confirm

1. Does `q` in `GET /customers` match any part of the phone number?
2. Are customers saved only when the sale has a phone number? The app tells the
   cashier so.
3. When a known phone number comes with another name, which name is kept?
4. Is `GET /customers` already limited to one shop for people who belong to a
   shop? It has to be: the app uses it for the suggestions today, and it can't
   ask for one shop.
5. When a customer of one shop buys at another, is that one customer or two?
   Each shop should then find them, with only its own number of purchases.
