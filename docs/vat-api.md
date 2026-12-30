# VAT: always inside the price

The price an owner or manager sets is what the customer pays. VAT is worked out
from that price and shown as a breakdown on the receipt. It is never added on
top.

The app does not work out VAT for a sale: `POST /sales/quote` and `POST /sales`
do. So this is a change on the server.

## The rule

For a VAT-registered business, for each item that is not `vat_exempt`:

```
vat     = line_total * rate / (100 + rate)
without = line_total - vat
```

Example with 18%: a price of 11,800 is 10,000 plus 1,800 VAT. The customer pays
11,800.

- `total` is the sum of the prices times the quantities.
- `vat_total` is the VAT inside it, and `subtotal` is `total - vat_total`.
- Items that are `vat_exempt`, and businesses that are not VAT-registered, have
  no VAT; the customer pays the same price.
- `GET /me` always returns `prices_include_vat: true`, and the website no longer
  offers the other choice.

The app reads `prices_include_vat`. While it is `false`, the app adds VAT to the
total on the till, so that it matches the server's quote.

## Before switching it on

**Businesses that have `prices_include_vat: false` today need care.** A price of
10,000 is charged as 11,800 now. After the change the customer would pay 10,000,
and the business would lose the VAT.

1. List the businesses with `false`.
2. Agree with each owner: raise the prices by the VAT once, so customers pay the
   same as before, or keep the prices.
3. Change their prices and the setting in one go. Not the `vat_exempt` items:
   nothing was added to those.

Sales already made keep their amounts, also when a receipt is printed again.

## Please confirm

1. How many businesses have `prices_include_vat: false` today?
2. How does the server round VAT: for each item, or once for the whole sale?
