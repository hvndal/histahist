# Histaclock: App Store plan

Researched 2026-12-23. Marks: **[V]** checked against the source linked, **[J]** my judgment, **[U]** unverified.
No search-volume or keyword-difficulty data was available, so none is quoted.

## 1. Recommendation

| Field | Value (US English) | Limit |
|---|---|---|
| Name | `Histaclock: Histamine Diary` | 30 characters |
| Subtitle | `Leftovers clock & symptom log` | 30 characters |
| Keywords | `intolerance,mcas,food,journal,tracker,fridge,meal,prep,flare,trigger,batch,cooking,freezer,low` | 100 bytes |
| Primary / secondary category | Health & Fitness / Food & Drink | |

Why [J]:
- "Histamine" is in the name, next to the brand. "Diary" says what the user does with it and claims no measurement.
- The subtitle names what the other histamine apps found here do not lead with: a leftovers clock.
- Avoid "histamine clock", "histamine level", "histamine meter/scanner/detector". Each suggests the app measures histamine, which it must never claim.

Name check [V, partial]: no app named "Histaclock" appeared in iTunes Search API results for US, GB, DE, ES, FR, JP, MX, IT, NL, SE, BR, KR (some storefronts were re-run after rate limiting), or in a web search. Keep the brand.
**[U]** Not done: trademark search (USPTO, EUIPO, UKIPO, J-PlatPat), domain check, and reserving the name in App Store Connect, which is the only real test of availability.
Note: "Hista-" is crowded (HistApp, Histamino, Histamin.io, Hista AI, Histeva). None is the same name.

Alternates if the name is taken: `Histaclock - Histamine Log`; `Histaclock: Histamine Journal` (29).

## 2. Existing apps and what users expect

Histamine-specific (from App Store listings and the iTunes Search API; developer claims, not tested):

| App | What it offers | Languages listed |
|---|---|---|
| [Food Intolerances (Baliza)](https://apps.apple.com/us/app/food-intolerances/id419098758) | food lists, diary (limited free tier) | EN, DE, ES, NL |
| [InTolerApp](https://apps.apple.com/DE/app/id6446506660) | food lists, product scanner, food journal | 10, incl. DE FR IT ES PL SV; no JA |
| [HITS DB](https://apps.apple.com/app/id1081579953) | food database, favourites, notes, diary | EN, DE |
| [Histamine Tracker](https://apps.apple.com/us/app/histamine-tracker-food-diary/id6758752231) ("MCAS & Intolerance Symptom Log") | photo scan, meal and symptom log, pattern findings, export, period tracking, subscription or lifetime | EN |
| [ALLiCANEAT](https://itunes.apple.com/lookup?id=963223272&country=de) | multi-intolerance food lists | 22, no JA |
| Tolerated, Histeva, Velora, CanIEat, MCAS Tracker (search results only) | diaries and trackers | varies; Tolerated lists JA |

Leftover and fridge apps (LeftoverMate, Fridge Hero, FridgeBuddy and others): inventory, expiry reminders, scanning, recipes. Symptom diaries: quick logging, charts, patterns, doctor export, privacy, Health and Watch support. I did not test any, and did not review Bearable or Cara Care.

**The gap [J]:** none of the listings I saw times a cooked dish (cooling, time left out, fridge vs freezer) and connects that to check-ins. This is not proof that no app does.

**Expected at a premium level [J], against the current README:**

| Expectation | State / advice |
|---|---|
| Short onboarding that says what it does and does not do | build |
| Reminders, quiet hours | listed as not built (check current code) |
| Widget / Lock Screen, quick logging | not built; high value for a clock app |
| History, edit a past entry | editing dish times not built |
| Doctor summary export | present (one-page text) |
| Data backup / transfer, delete all | Transfer exists in Core; make sure delete is easy to find |
| Dynamic Type, VoiceOver, dark mode | dark mode is off (`UIUserInterfaceStyle: Light`) |
| Evidence page with sources for the clock weights | not built; do this before submission (rule 1.4.1) |
| Food rating database, scanner | do not add: lists disagree, needs sourcing and translation, invites health claims |

## 3. Apple limits and review rules

- Name: 2 to 30 characters. Subtitle: up to 30. [V] [App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information)
- Keywords: up to 100 **bytes**, each keyword longer than two characters, no repeat of app or company name, no other apps' names. Promotional text 170, description 4000 characters. [V] [Version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)
- [V] [Review Guidelines](https://developer.apple.com/app-store/review/guidelines/):
  - 1.4.1: medical apps get more scrutiny; accuracy claims about health measurements need disclosed data and method; remind users to check with a doctor.
  - 2.3.1: no marketing of functions the app does not have.
  - 2.3.7: unique name, accurate keywords, no unverifiable claims in the subtitle.
  - 5.1.1(i): privacy policy link in App Store Connect **and inside the app**, even with no data collection.
  - 5.1.3(ii): no personal health information in iCloud. Do not add iCloud sync.
- Regulated medical device declaration: required in the EU/EEA, UK and US for Health & Fitness or Medical category apps. [V] [Apple help](https://developer.apple.com/help/app-store-connect/manage-app-information/declare-regulated-medical-device-status). For Histaclock as described the answer would be "No" [J]; the account holder decides, with legal advice if unsure.

Wording for the description, first lines, and in-app:
> Histaclock estimates how much a dish has aged. It does not measure histamine, and it does not diagnose or treat any condition. Check with a doctor before changing what you eat.

Use: log, note, estimate, pattern, hunch. Avoid: measures, detects, safe, prevents, relieves, treats, diagnoses, clinically proven, "find your triggers".
"mcas" and "intolerance" in keywords describe who searches; do not say the app helps or manages either. ("trigger" is a keyword only; drop it if review objects.)

## 4. Top 10 languages

**Proxy used [V]:** total App Store rating counts, per storefront, of five histamine apps (Baliza, InTolerApp, HITS DB, Histamine Tracker, ALLiCANEAT), from the iTunes lookup API on 2026-12-23:

| DE 5019 | US 1269 | CH 559 | AT 531 | GB 359 | AU 331 | CA 211 |
|---|---|---|---|---|---|---|
| **ES 208** | **NL 206** | **FR 115** | **IT 103** | **DK 77** | **SE 71** | **NO 42** |
| **PL 42** | **CZ 39** | **BR 33** | **MX 28** | **AR 10** | **JP 3** | **KR 1** |

This is weak evidence. It reflects these apps' age, languages and marketing (several are German-made and lack many languages), not search demand. It excludes people who never rate.

| # | Language | Reasoning | Confidence |
|---|---|---|---|
| 1 | English (US, UK) | Required. Large proxy total across US, GB, AU, CA; UK English is also read by most storefronts | high |
| 2 | German | Strongest signal by far (DE, AT, CH) | high |
| 3 | Spanish (Spain, Latin America) | Required. Spain is moderate; Latin America is low in the proxy. Spanish (Mexico) metadata is also read by the US store | medium |
| 4 | Japanese | Required by the owner. **The proxy shows almost no existing demand (JP 3)** and few Japanese histamine apps. Could be an open niche or no market | low |
| 5 | French | FR, plus French speakers in CH, BE, CA | medium |
| 6 | Dutch | NL proxy high for its size | medium |
| 7 | Italian | Moderate, with local competitors | medium |
| 8 | Swedish | Nordic interest; high iPhone use [U] | low |
| 9 | Portuguese (Brazil) | Low proxy; large market, and the US store also reads pt-BR metadata | low |
| 10 | Polish | Low proxy; large language population | low |

Close alternates: Danish (77, above Swedish), Norwegian, Czech. Korean and Chinese: proxy near zero; defer. Revisit after launch with App Store Connect territory data.

## 5. Locales to ship

| Bundle (`.lproj` / String Catalog) | App Store Connect | Note |
|---|---|---|
| `en` | English (U.S.) `en-US` | development language |
| `en-GB` | English (U.K.) `en-GB` | UK spelling |
| `de` | German `de-DE` | |
| `es` | Spanish (Spain) `es-ES` | |
| `es-419` | Spanish (Mexico) `es-MX` | App Store Connect has no `es-419` |
| `ja` | Japanese `ja` | |
| `fr` | French `fr-FR` | |
| `nl` | Dutch `nl-NL` | |
| `it` | Italian `it` | |
| `sv` | Swedish `sv` | |
| `pt-BR` | Portuguese (Brazil) `pt-BR` | |
| `pl` | Polish `pl` | |

Localization names and storefront support are [V] from [Apple's table](https://developer.apple.com/help/app-store-connect/reference/app-information/app-store-localizations) (US reads es-MX and pt-BR among others; Japan reads ja and en-US). The short codes are the ones commonly used by App Store Connect tooling [U]. Ranking effects of cross-localization are third-party claims [U].

## 6. Store text per locale

**Machine-drafted, not reviewed by native speakers [U].** Get a native check, especially Japanese, before submitting. Lengths were checked by script.

| Locale | Name (chars) | Subtitle (chars) | Keywords (bytes) |
|---|---|---|---|
| en-US | Histaclock: Histamine Diary (27) | Leftovers clock & symptom log (29) | `intolerance,mcas,food,journal,tracker,fridge,meal,prep,flare,trigger,batch,cooking,freezer,low` (94) |
| en-GB | Histaclock: Histamine Diary (27) | Leftovers clock & symptom log (29) | `intolerance,mcas,food,journal,tracker,fridge,meal,prep,flare,trigger,batch,cooking,freezer,low,tub` (98) |
| de-DE | Histaclock: Histamin-Tagebuch (29) | Reste-Uhr & Symptom-Protokoll (29) | `histaminintoleranz,unverträglichkeit,mcas,essen,kühlschrank,vorkochen,beschwerden` (83) |
| es-ES | Histaclock: Diario Histamina (28) | Reloj de sobras y síntomas (26) | `intolerancia,mcas,comida,registro,nevera,restos,táper,brote,congelador,cocinar,alimentos` (89) |
| es-MX | Histaclock: Diario Histamina (28) | Reloj de sobras y síntomas (26) | `intolerancia,mcas,comida,registro,refrigerador,recalentado,brote,congelador,cocinar,alimentos` (93) |
| ja | Histaclock ヒスタミン記録 (18) | 作り置きの時間と体調メモ (12) | `不耐症,食事日記,冷蔵庫,冷凍保存,残り物,症状記録,mcas` (73) |
| fr-FR | Histaclock: Journal Histamine (29) | Suivi des restes et symptômes (29) | `intolérance,mcas,repas,frigo,congélateur,aliment,poussée,batch,cooking,cuisine` (81) |
| nl-NL | Histaclock: Histamine Dagboek (29) | Restjesklok en klachtenlog (26) | `intolerantie,mcas,eten,koelkast,vriezer,maaltijd,mealprep,voeding,symptomen,opvlamming,bewaren` (94) |
| it | Histaclock: Diario Istamina (27) | Orologio avanzi e sintomi (25) | `intolleranza,mcas,cibo,pasti,frigo,freezer,alimenti,cucina,meal,prep` (68) |
| sv | Histaclock: Histamindagbok (26) | Klocka för rester & symtom (26) | `histaminintolerans,mcas,mat,kylskåp,frys,matlåda,matrester,besvär,måltid,logg` (81) |
| pt-BR | Histaclock: Diário Histamina (28) | Relógio de sobras e sintomas (28) | `intolerância,mcas,comida,registro,geladeira,freezer,marmita,crise,refeição,alimentação` (91) |
| pl | Histaclock: Histamina (21) | Zegar resztek i dziennik (24) | `nietolerancja,histaminy,mcas,jedzenie,lodówka,zamrażarka,objawy,posiłki` (74) |

## 7. Before submitting

- **Translate the app, not just the listing.** Strings in `Core` (mood, cooling labels, hunch text), toasts, the doctor summary, factor chips, notifications and Siri phrases need localizing. Factor names are saved as English text, so store stable identifiers and translate only for display. A translated listing over an English app will disappoint users and risks rule 2.3.
- Host a privacy policy and link it in the app. Add the disclaimer to onboarding.
- Replace `com.example` bundle ID.
- Screenshots per locale, showing only real screens. First three [J]: the fridge clock; a check-in; a hunch with its counts and "not a diagnosis".
- Run the trademark search and reserve the name.
- Review the iOS age rating medical questions honestly.
