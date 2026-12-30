# Permissions: who may see sales, costs and profit

The app builds its screens from the `permissions` list in `GET /me`, never from
the role name. It can only hide what it receives: anyone with a valid token can
call the API without the app. So **the server must leave out what a person may
not see**, and the website should follow the same rules.

## What the server must do

| Permission | Without it |
|---|---|
| `reports.view` | `GET /reports/summary` answers `403 forbidden` |
| `costs.view` | every cost and profit field is left out of every answer, whatever the person's role |

The fields that need `costs.view`:

- `GET /reports/summary`: `cost` and `profit` in `totals`, and `profit` in every
  row of `top_products` and `by_shop`; also in `daily` and `by_payment_method`
  if they are ever added there
- sales, in the list and one by one: `profit`
- products, in the list and one by one: `buying_price`
- stock moves (`recent_stock_moves`): `unit_cost`

Leave the field out, or send `null`. Do not send `0`: the app would show it as a
real amount.

## One shop only

- **Sales Staff always belong to one shop.** Do not let the owner save a Sales
  Staff account without a shop, and give existing ones a shop: without
  `user.shop_id`, the app treats a person as someone who may choose any shop.
- Anyone who belongs to a shop only gets that shop's sales, totals, customers'
  purchases and payments. This is decided from their account on the server. With
  no `shop_id` they get their own shop; with another one, `403 forbidden`.
- This also counts for opening one sale or receipt by its id.
- `sales.view_all` means everyone's sales **in that shop**, not in all shops.

## Please confirm

1. Which of these does each role get today: Owner, Manager, Sales Staff,
   Accountant? This is what it should be:

   | Role | `reports.view` | `costs.view` |
   |---|---|---|
   | Owner | yes | yes |
   | Manager | yes | yes |
   | Accountant | yes | yes |
   | Sales Staff | no | no |

2. Can the owner change this for one person on the website?
3. Are the fields above left out by the server today, or only hidden on the
   website's pages?

4. Is there any Sales Staff account without a shop today?
5. Can Sales Staff open a sale from another shop by its id today?

## How to check

Sign in through the API as each role, call the addresses above, and look at the
answer itself rather than at a page.

## What the app does

It shows the Dashboard only with `reports.view`. It shows costs, buying prices
and profit only with `costs.view`, even if the server sends them: on the
Dashboard, sales, receipts and products. For someone who belongs to a shop it
shows no shop selector, and asks for that shop only.
