# Coin backend - Supabase setup (Phase 2)

Abhi coins aapke phone me (localStorage) save hote hain. Asli system ke liye yeh 5 step:

## 1. Supabase account (free)

- [supabase.com](https://supabase.com) par signup kariye (Gmail se ho jayega)
- **New project** banaiye - naam `royalx`, region `Mumbai` (ap-south-1)
- Database password sambhal kar rakhiye

## 2. Database banaiye

- Supabase dashboard me **SQL Editor** kholiye
- `supabase/schema.sql` ka poora content paste karke **Run** dabaiye
- Tables, views, functions aur store ke items sab ban jayenge

## 3. Login chalu kariye

- **Authentication -> Providers** me **Email** on kariye (OTP based, password ki zarurat nahi)
- **Authentication -> URL Configuration** me apni site ka URL daaliye:
  `https://shrisantkumar786-dotcom.github.io/Royal-X-Gaming-/`

## 4. Keys lijiye

- **Project Settings -> API** me do cheezein milengi:
  - `Project URL`
  - `anon public key`
- Yeh dono **public** hain, site me daal sakte hain (RLS unhe safe rakhta hai)

## 5. Mujhe bhej dijiye

URL aur anon key bhej dijiye, main:
- Wallet aur store ko server se jod dunga
- Login (email OTP) add kar dunga
- Coin credit/debit server par shift kar dunga (abhi phone me hai)

## Kaise kaam karega

- Har coin entry `coin_transactions` me ek row - balance kabhi seedha nahi badalta
- `grant_coins()` function daily 500 coin ki limit khud check karta hai
- `buy_item()` function balance check karke kharidari karta hai
- RLS ki wajah se ek user doosre ka data nahi dekh sakta
