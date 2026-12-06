# Royal X Gaming — Play Store launch ki taiyari

Yeh file batati hai ki Android app aur Play Store listing ke liye kya-kya chahiye.
Jo cheezein **aapko** karni hain, woh 🔴 se nishaan hain. Jo maine bana di hain, woh ✅ hain.

## 1. App ka code (ho gaya) ✅

- `android/` folder me poora Android project hai (Kotlin + WebView).
- App kholne par aapki site load hoti hai: `https://shrisantkumar786-dotcom.github.io/Royal-X-Gaming-/`
- Back button app ke andar page peeche jaata hai; bahar ke link browser me khulte hain.
- App icon (RX) saari screen densities ke liye bana diya hai.
- `.github/workflows/android.yml` push karne par **AAB file** GitHub par build hoti hai
  (Actions tab → Build Android AAB → artifact `royalx-aab`).

## 2. Signing key (aapko banani hai) 🔴

Play Store har update ko usi key se sign karta hai, isliye key sambhal kar rakhna zaroori hai.

Computer par (Android Studio ke terminal me):

```
keytool -genkey -v -keystore royalx-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias royalx
```

Phir GitHub repo me **Settings → Secrets and variables → Actions** me yeh 4 secrets daalein:

- `KEYSTORE_BASE64` — `base64 -w 0 royalx-release.jks` ka output
- `KEYSTORE_PASSWORD`
- `KEY_ALIAS` (jaise `royalx`)
- `KEY_PASSWORD`

**Key ka backup rakhiye.** Key kho gayi to app dobara update nahi ho payega.

## 3. Play Console account (aapko lena hai) 🔴

- [play.google.com/console](https://play.google.com/console) par account banaiye — **$25 one-time fee**
- Aadhaar/PAN aur address verification lagega
- **Naye personal accounts ke liye rule:** production me release karne se pehle
  **kam se kam 12 testers ke saath 14 din** ka closed test karna padta hai.
  Isliye launch se pehle 12 log taiyar rakhiye.

## 4. Store listing ke liye zaroori cheezein 🔴

| Cheez | Detail |
|---|---|
| App name | Royal X Gaming (30 characters tak) |
| Short description | 80 characters tak |
| Full description | 4000 characters tak |
| App icon | 512 × 512 PNG |
| Feature graphic | 1024 × 500 PNG |
| Screenshots | kam se kam 2 phone screenshots (1080 × 1920) |
| Privacy policy URL | `https://shrisantkumar786-dotcom.github.io/Royal-X-Gaming-/privacy.html` ✅ ready |
| Category | Games / Sports |
| Contact email | aapka business email |

## 5. Play Console ke forms 🔴

- **Data safety** — app kya data leta hai. App khud kuch collect nahi karta, par site ka form
  naam, email aur message leta hai — yeh declare karna hoga.
- **Content rating** — questionnaire bharna hoga. Paise wale tournaments ki wajah se rating
  adult (18+) ho sakti hai.
- **Ads** — "No ads" chuniye.
- **Target audience** — 18+ chuniye.

## 6. Sabse zaroori baat — real-money gaming policy 🔴

Play Store par **entry fee + cash prize** wale games ke liye sakht rules hain:

- Google Play "real-money gaming" apps ko sirf un countries me allow karta hai jahan license hai.
  India me sirf kuch categories (jaise rummy, fantasy sports) allowed hain aur operator ko
  valid license/registration dikhana padta hai.
- Kai states (jaise Telangana, Andhra Pradesh, Karnataka) me paise lagakar khelne par rok hai.
- Agar app me paise ka lena-dena dikhta hai aur license nahi hai, to Google app reject ya
  baad me hata sakta hai.

**Suraj sujhav:** pehle **website** chalu rakhiye. App ko "community + schedule + results"
app ki tarah launch kijiye jisme payment nahi hai — entry fee wala hissa site par rakhiye.
Publish karne se pehle ek vakil se state-wise rules zaroor check karwa lijiye.

## 7. Test kaise karein

1. GitHub → **Actions** → *Build Android AAB* → **Run workflow**
2. Build ke baad artifact `royalx-aab` download kariye
3. Play Console → **Testing → Internal testing** me woh AAB upload kariye
4. Apna email tester ke roop me add karke phone par install kariye
