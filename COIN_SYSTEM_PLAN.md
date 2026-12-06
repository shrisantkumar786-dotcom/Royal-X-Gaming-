# Royal X Gaming — Virtual Coin System ka Plan

Aapki choices: **earning = dono tarike** (match khelna + daily/referral), **store = saare categories**, **wallet = haan**.
Neeche poora plan hai — numbers shuruaati hain, aap badal sakte hain.

---

## 1. Coin kya hai

- Coin ek **virtual reward** hai jo Royal X Gaming ke andar hi chalta hai.
- **1 coin = ₹0.05** (internal value). Matlab 100 coin = ₹5.
- Coin **paisa nahi** hai — na bank me nikala ja sakta hai, na kisi ko transfer ho sakta hai.
- Coin sirf **khelne aur jeetne** se milta hai (shuru me paise se coin kharidne ka option nahi).

---

## 2. Coin kamane ke tarike (earning)

| # | Kaam | Coin | Limit |
|---|---|---|---|
| 1 | Match join karna (participation) | 20 coin | din me 10 match tak |
| 2 | Match jeetna (1st) | 200 coin | har jeet |
| 3 | 2nd / 3rd position | 100 / 50 coin | har match |
| 4 | Daily login | 10 coin | din me 1 baar |
| 5 | 7 din lagatar login (streak) | 100 coin bonus | hafte me 1 baar |
| 6 | Profile poora karna (naam, photo, UPI) | 50 coin | ek baar |
| 7 | Dost ko refer karna | 250 coin | jab dost pehla paid match khele |
| 8 | Match ka result share karna | 25 coin | din me 1 baar |
| 9 | Feedback form bharna | 50 coin | mahine me 1 baar |

**Daily cap:** ek din me khelne se maximum **500 coin** — isse fake match farming rukti hai.
**Monthly cap:** **5,000 coin** per user.

---

## 3. Wallet (user ka khata)

Wallet page par yeh dikhega:

- **Coin balance** (bada number, upar)
- **Aaj kamaye** / **is mahine kamaye**
- **Transaction history** — har entry me: date, kaam (match jeeta / daily login / store purchase), plus ya minus, balance baad me
- **Coin expiry** — 12 mahine tak koi activity na ho to coin expire
- **Level badge** — 1,000 coin = Bronze, 5,000 = Silver, 15,000 = Gold, 40,000 = Diamond

**Zaroori niyam:** coin ka balance **sirf server** badal sakta hai. App/site se balance kabhi change nahi hoga — warna koi bhi coin hack kar lega.

---

## 4. Store (coin se kya milega)

| Category | Item ka example | Coin |
|---|---|---|
| **Entry pass** | ₹20 match ka free entry | 500 |
| | ₹50 match ka free entry | 1,200 |
| **Profile** | Avatar frame, badge, theme | 300 – 1,500 |
| **Coupons** | ₹50 off next entry | 1,000 |
| | ₹100 off (min ₹200 entry) | 1,800 |
| **Tournament ticket** | Weekly Crown ka seat | 2,500 |
| **Boosters** | Double coin 1 din | 800 |
| **Merch** | T-shirt, sticker pack | 8,000+ |

Store ke rules:
- Purchase ke baad item turant wallet/inventory me
- Coupon ek baar chalta hai, expiry 30 din
- Merch ke liye address lena hoga (delivery 7-10 din)
- Koi item **cash me convert nahi** hota

---

## 5. Coin ka flow (ek match ka example)

1. Player ₹20 entry deta hai → **+20 coin** (participation)
2. Match jeeta → **+200 coin**
3. Wallet me total **220 coin** jud gaye
4. 3 match aur jeeta → 500+ coin
5. Store se **₹20 entry pass (500 coin)** liya → balance minus
6. Agla match free entry se khela — paisa nahi laga

---

## 6. Technical plan (kaise banega)

**Database (4 tables):**

- `users` — id, naam, email/phone, upi_id, level
- `coin_transactions` — id, user_id, type (earn/spend), reason, coins, match_id, created_at
- `store_items` — id, name, category, price_coins, stock, active
- `orders` — id, user_id, item_id, coins_spent, status (pending/delivered), address

**Server ke rules:**

- Har coin entry ek **ledger row** — balance kabhi seedha update nahi, sirf sum se nikalta hai
- Ek match ke liye ek hi baar coin (duplicate block)
- Referral par self-referral aur same-device block
- Daily/monthly cap server par check
- Sab kuch HTTPS + login token ke saath

**Screens (app/site me):**

1. Wallet — balance + history
2. Earn — "aaj ke kaam" list (login, match, refer) with progress
3. Store — items grid, coin price, "Buy" button
4. Item detail — kya milega, expiry, rules
5. Order history

---

## 7. Launch ke 3 phase

**Phase 1 (abhi) — dikhne wala hissa**
Wallet page, coin balance, earn rules ki list, store ki design. Data phone me demo ke liye.

**Phase 2 — asli backend**
Login (email/OTP), server par ledger, match result se coin credit, daily cap.

**Phase 3 — store aur redemption**
Coupon codes, entry pass, merch orders, admin panel (aap coin dekh/badal sakein).

---

## 8. Dhyan rakhne wali baatein (zaroori)

1. **Play Store policy:** agar coins **paise se beche** jayein, to Google Play Billing lazmi hai aur coins ko cash me badalna allowed nahi. Isliye shuru me coins **sirf kamane** wale rakhein.
2. **Real-money gaming:** entry fee + cash prize wala hissa alag rules me aata hai. Coin system usse alag rakhein — coin sirf loyalty/reward ho.
3. **Tax/accounting:** coin ki value ko prize ke roop me dene par uska hisaab rakhein; CA se ek baar poochh lijiye.
4. **Fraud:** ek device par kai account, fake referral, aur bot matches — teeno par cap aur manual review.
5. **Terms update:** Terms page me coin ka niyam likhna zaroori hai (expiry, non-transferable, non-withdrawable).

---

## 9. Aapko kya decide karna hai

- Coin ki value ₹0.05 theek hai ya ₹0.10?
- Daily cap 500 coin theek hai?
- Store me pehla item kaun sa (entry pass sabse popular hota hai)
- Coin se **cash nikalne** ki suvidha chahiye ya nahi (mera sujhav: nahi)
