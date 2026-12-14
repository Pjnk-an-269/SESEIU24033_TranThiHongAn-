# WhatToEat — Presentation Script and Lecturer Q&A

## Presentation setup

- **Deck:** 10 slides, 16:9 widescreen
- **Target speaking time:** 10:00, including the live demonstration
- **Presenter details:** Replace the bracketed team, lecturer, and university fields on the cover before presenting.
- **Visual disclosure:** The project folder had no saved app screenshots, and the running Simulator had no visible window. Slide 4 is labeled as a schematic based on implemented SwiftUI views. The cover uses an editable bowl mark because a local food photo was not available and network downloads were blocked.
- **Evidence boundary:** The source tree verifies the listed code paths. The test report shows 14 passing tests on iPhone 17 Simulator with iOS 26.5. The presentation does not claim a live Google Places or Gemini request was tested.

## Speaker script

The slide notes in the deck include the same script. Durations total **10:00**.

### Slide 1 — WhatToEat | 0:40

**Objective:** Introduce the project and its central promise.

**Script:** Good morning. Our final project is WhatToEat, an iOS app for food discovery and nutrition tracking. It helps a user answer a familiar question, then connects that choice with nearby places and a daily food log. The idea is simple: enjoy the dishes you love while keeping your overall eating pattern in view. I’ll show the user problem first, then the product flow and the code behind it.

**Example:** A user can still choose fried chicken; the app uses that meal as context for a later suggestion.

**Transition:** That use case starts with a moment most of us recognize.

### Slide 2 — The 6 PM choice | 0:55

**Objective:** Make the user problem concrete without adding unsupported market claims.

**Script:** Imagine it’s six in the evening. You know you’re hungry, but you have not settled on a dish. The choice is rarely only about taste. You may also want something nearby, within budget, and compatible with what you have already eaten. WhatToEat treats those as connected parts of one decision. The project does not assume that people need to avoid favorite foods. It gives them useful context before they choose.

**Example:** After a filling lunch, someone might want to see a lighter soup option alongside familiar comfort food.

**Transition:** The product links those questions in one simple flow.

### Slide 3 — One meal choice becomes a useful loop | 0:55

**Objective:** Explain the end-to-end product value and the explicit meal-confirmation point.

**Script:** Here is the full loop. A user sets food preferences and restaurant filters, then asks for a dish idea. The recommendation includes estimated nutrition and a short reason. The user can search for nearby places and inspect them on a map. Crucially, opening a recommendation or restaurant does not create a food log. The user confirms a meal only after deciding to eat it. That confirmed log then changes the context for a later recommendation.

**Example:** Exploring a burger restaurant leaves the diary untouched; tapping Confirm This Meal records the dish once.

**Transition:** The next slide shows how those steps appear in the app’s implemented views.

### Slide 4 — A simple path from filters to food log | 1:00

**Objective:** Walk through the real feature sequence and disclose that the visuals are schematic.

**Script:** The project has three important screens in this part of the journey. On Explore, the user sees nutrition progress and can set budget, food type, distance and Open Now before using Surprise Me. The recommendation screen shows an estimated calorie and macro summary, a reason, and an explicit confirmation control. The restaurant map keeps search results separate from eating confirmation. These editable mockups follow the current SwiftUI views; the workspace did not contain a saved app screenshot or a visible running Simulator window, so I have not presented them as captures.

**Example:** Phở Gà is shown with the dataset’s estimated 430 kcal and 27 grams of protein, not a measured restaurant serving.

**Transition:** Behind that interface, the recommendation uses a scoring process rather than an unrestricted random draw.

### Slide 5 — SmartRandom scores before it picks | 1:20

**Objective:** Explain conditional recommendation logic and why it avoids being restrictive.

**Script:** SmartRandom begins by preserving the user’s selected dish category or food type, then applies a food price filter where a dish has one. It aggregates today’s logs and measures progress against the user’s estimated target. Under sixty percent, the engine allows more variety. Between sixty and one hundred percent, it gives more weight to moderate calories, lower fat, vegetables and protein. Above the target, those lighter characteristics gain weight, but no category is forbidden. A logged meal with at least twenty grams of fat also increases the score for light, vegetable, low-fat and lean-protein tags. After scoring, the engine avoids the last six recommendations when it has alternatives, then chooses randomly among candidates within twelve score points of the highest. If needed, it relaxes the budget constraint first.

**Example:** The seeded estimate for Cơm Tấm Sườn is 650 kcal and 28 grams of fat. Phở Gà is 430 kcal and 10 grams of fat, so it can score well as a lighter candidate. Random selection means it is an example, not a guaranteed result. The 60 percent and 100 percent bands are configurable product rules, not clinical guidance. Distance and Open Now apply during restaurant search.

**Transition:** The screens and decision logic sit in separate MVVM layers.

### Slide 6 — MVVM keeps interface work separate | 1:05

**Objective:** Explain the implemented MVVM boundaries and why they help maintainability.

**Script:** The application uses SwiftUI for the screens and observable ViewModels to hold view-facing state. The Home and map ViewModels coordinate user actions and requests. The nutrition ViewModel calls the recommendation and nutrition services, while the Places service owns the REST request and decoding. SwiftData provides local persistence for profile, food, daily logs and saved places. The profile includes height, weight, age, sex, activity and goal. NutritionCalculator estimates BMR with Mifflin–St Jeor, multiplies by an activity factor, then applies a separate configurable goal adjustment. The target remains an estimate, not medical advice. MapKit and CoreLocation provide the interactive map and location input. Gemini is an optional explanation service with a local fallback.

**Example:** A restaurant search starts from a FoodSearchRequest, passes through ExploreMapViewModel into GooglePlacesService, then returns PlaceDTO values for the map and list.

**Transition:** The next slide looks at what those local records contain and where restaurant data comes from.

### Slide 7 — Local records and API results have clear boundaries | 1:00

**Objective:** Explain the 195-item catalog, persistence fields, TDEE estimate, and Places data flow without inventing SwiftData relationships.

**Script:** The catalog contains 195 unique seed records across eight categories. Each dish stores a stable seed key, name, category, description, tags, estimated calories, estimated protein, fat and carbohydrates, plus optional price and image fields. Seeding upserts by the stable key to prevent duplicates. The calories and macros are estimates, not laboratory measurements. UserProfile stores age, height, weight, sex, activity level and goal. The app estimates BMR with Mifflin–St Jeor, applies the activity multiplier, then applies a separate goal offset to derive the calorie target. DailyLog stores the confirmed meal’s nutrition snapshot with a user identifier and an optional food identifier; these are UUID references rather than declared SwiftData object relationships. SavedPlace remains its own saved-restaurant model. Restaurant discovery uses Places Text Search. The response becomes PlaceDTO values, measured from the search center and sorted before the map and list display them.

**Example:** A Bún Bò Huế recommendation becomes a restaurant-serving-the-dish query, but text search cannot prove every result has it on the menu.

**Transition:** I’ll use the next slide to demonstrate the user journey in sequence.

### Slide 8 — Live application demonstration | 1:30

**Objective:** Demonstrate the user journey, especially the difference between exploring and logging a meal.

**Script:** I’ll demonstrate the flow in five short steps. First, I’ll set a food preference and keep the restaurant radius visible. Next, I’ll use Surprise Me and open the recommendation. I’ll point out that the calories and macros are estimates. Then I’ll search for nearby places and open a result. Finally, I’ll return to the recommendation and tap Confirm This Meal only if I am actually logging that meal. I’ll switch to My Nutrition and show the daily totals updating. If a real Places key or network is unavailable in the demo environment, the app can show bundled sample places; those are visibly sample results.

**Demonstration cue:** Keep the meal unconfirmed while browsing the restaurant. Confirm once, then show that a repeated tap is disabled and the log appears once.

**Transition:** The build includes safeguards, and it also makes its limits clear.

### Slide 9 — Engineering safeguards and current limits | 0:55

**Objective:** Discuss safeguards and limits supported by the source and test evidence.

**Script:** A nutrition app has to communicate uncertainty clearly. The project labels meal values as estimates and avoids presenting them as medical advice. It also keeps exploration separate from logging and uses a recommendation identifier to prevent repeated confirmation from inserting duplicate meals. For restaurant discovery, the app requests specific Places fields, measures distance and sorts results, but a text query is only a nearby match, not menu verification. With no key or network, the app falls back to sample data. Gemini is optional and has a local explanation fallback. The test report shows fourteen passing simulator tests for the project suite. That is evidence for the tested code paths, not proof of a live Google service call or a clinical nutrition result.

**Example:** A high-fat tag can influence ranking while the user remains free to choose any dish.

**Transition:** Those limits point to a clear next step for the project.

### Slide 10 — A flexible food decision companion | 0:40

**Objective:** Close with the project contribution and a practical future direction.

**Script:** WhatToEat connects food preferences, nearby restaurant discovery and nutrition tracking in one iOS experience. Its main contribution is the confirmation-based loop: users can explore freely, log only what they choose to eat, and use that context to inform the next suggestion. The next development step is to validate the nutrition dataset and evaluate whether the recommendation rules are useful to real users. Longer term, the project could add more personal meal planning and richer explanations. WhatToEat does not tell users what they must eat. It helps them make better-informed food choices. Thank you.

**Transition:** I’m ready for questions.

## Lecturer Q&A preparation

Answers below reflect the current source and the recorded test result. Each includes a short answer, a deeper explanation, and a likely follow-up.

### 1. Why did you choose this problem?

**Short answer:** Choosing a meal combines preference, location, budget and nutrition context, so it makes a useful mobile decision-support problem.

**Technical detail:** WhatToEat connects dish recommendations to nearby restaurant search and a daily log. The scope stays in meal discovery and tracking; it does not claim to diagnose or prescribe.

**Possible follow-up:** Why include nutrition at all? — It adds context to the next suggestion without prohibiting a user’s preferred foods.

### 2. What makes WhatToEat different from a traditional food randomizer?

**Short answer:** It uses the user’s current filters and logged intake to rank candidates before making a random choice.

**Technical detail:** The engine aggregates the current user’s logs for the calendar day, scores dishes using intake progress and food attributes, excludes recent recommendations when alternatives exist, then randomly picks from a near-top score band.

**Possible follow-up:** Is the result fully deterministic? — No. The scoring context is rule-based, but the final choice is random among suitable candidates.

### 3. Why did you use MVVM?

**Short answer:** MVVM keeps screen rendering separate from state coordination and reusable business logic.

**Technical detail:** SwiftUI views use observable ViewModels. Recommendation scoring and nutrition calculations live in services; Places networking is isolated in GooglePlacesService. This makes core logic easier to exercise without driving the full UI.

**Possible follow-up:** What would you test independently? — NutritionCalculator, SmartFoodRecommendationEngine, seed validation and URL-building behavior.

### 4. Why SwiftData instead of another database?

**Short answer:** SwiftData fits the iOS 17 target and provides native local persistence for the app’s small on-device data set.

**Technical detail:** Food, UserProfile, DailyLog and SavedPlace are @Model types registered in the app’s ModelContainer. Food seeding upserts by seedKey. DailyLog retains a nutrition snapshot plus UUID references; these are not declared SwiftData object relationships. No CloudKit sync or server account is configured.

**Possible follow-up:** How do existing favorites survive the added models? — SavedPlace remains registered in the container. The app uses SwiftData’s schema handling for additive model changes; the current suite does not prove migration behavior against every released production store.

### 5. How do ViewModels communicate with services?

**Short answer:** A ViewModel owns the view-facing state and calls a service when the user action needs business or network work.

**Technical detail:** HomeFilterViewModel uses SmartFoodRecommendationEngine. ExploreMapViewModel calls GooglePlacesService and updates map/list state. NutritionViewModel calls AINutritionAssistant and writes a confirmed DailyLog through ModelContext. SwiftData @Query updates the views as persisted records change.

**Possible follow-up:** Why not put the API call in the SwiftUI view? — Keeping it in a service avoids coupling the view to request encoding, HTTP behavior and response decoding.

### 6. How does SmartRandom work?

**Short answer:** It filters by dish preference and food price, scores candidates using today’s nutrition summary, then randomly selects from the top-scoring band.

**Technical detail:** It computes calories, macros, remaining calories and whether any logged meal reaches the configurable 20 g fat threshold. It uses intake bands below 60%, from 60% through target, and above target. A high-fat meal increases scores for light, vegetable, low-fat and lean-protein options. It avoids up to six recent recommendation IDs and randomly selects among candidates within 12 points of the highest score.

**Possible follow-up:** Are distance and Open Now part of that score? — No. They apply in the restaurant search stage, not the local food-ranking engine.

### 7. Why use a rule-based engine instead of machine learning?

**Short answer:** The project has a curated catalog and no labeled user-choice data, so transparent rules are easier to inspect and explain.

**Technical detail:** The score reflects configurable business rules, not a trained predictive model. It is a pragmatic baseline that can run locally and can be evaluated before considering a learned ranking system.

**Possible follow-up:** How would you improve it? — Gather consented evaluation feedback, define recommendation-quality measures and tune rules before training any model.

### 8. What happens if too few foods satisfy the filters?

**Short answer:** The engine relaxes the budget constraint first and keeps the food preference when possible.

**Technical detail:** If candidates remain empty, it tries a broader match to the selected food type or category, then falls back to the full catalog. This reduces empty states without making nutritional preferences hard bans.

**Possible follow-up:** Could that ignore a user preference? — Only as a last resort if the catalog has no suitable candidate; the fallback should be treated as a prompt to expand the catalog.

### 9. How do you prevent repetitive recommendations?

**Short answer:** The engine receives a set of recent recommendation IDs and filters them out if other candidates remain.

**Technical detail:** The configured recent count is six. If excluding them empties the candidate set, the engine retains the full candidate list so the user still receives a result.

**Possible follow-up:** Does it remember recommendation history across launches? — The de-duplication applies to the recent recommendation IDs supplied by the current ViewModel; it is not a cross-device recommendation-history system.

### 10. How does Google Places API (New) work in the app?

**Short answer:** GooglePlacesService sends a Text Search POST request with a dish query, location bias, filters and a field mask.

**Technical detail:** The service decodes place ID, name, address, coordinates, rating, rating count, price level, opening-hour fields and Google Maps URI where returned. It computes distance locally from the search center and sorts nearest first. Dish text can improve relevance but does not prove the menu contains that dish.

**Possible follow-up:** Why use a field mask? — It states which response fields the app needs and avoids requesting an unrestricted response.

### 11. What happens if the user denies location permission?

**Short answer:** The app uses its configured fallback coordinate near Thu Duc City.

**Technical detail:** LocationManager requests when-in-use access when authorization is undetermined. On denial, restricted access, location failure or Simulator, it uses 10.8700, 106.8030 and exposes a status message. Live device coordinates are used after a valid location update.

**Possible follow-up:** Does the app still filter by distance? — Yes. It measures results from whichever center is active, including the fallback center.

### 12. What happens when the network or API key is unavailable?

**Short answer:** Place search falls back to bundled sample data, and AI explanations fall back to local rules.

**Technical detail:** GooglePlacesService uses mock_places.json when the Places key is empty or a request fails. AINutritionAssistant uses a 12-second timeout and returns its deterministic rule-based explanation when Gemini is unavailable. Google Maps links are omitted for sample place records because their IDs and coordinates are not verified.

**Possible follow-up:** What configuration enables live Places? — Set GOOGLE_PLACES_API_KEY through the local Secrets.xcconfig/Info.plist configuration and enable the required Google Cloud API and billing settings.

### 13. How accurate are the nutritional values?

**Short answer:** They are serving-level estimates, not verified nutrition labels or medical measurements.

**Technical detail:** The JSON seed records provide calories and estimated grams of protein, fat and carbohydrates. Tests check nonnegative values and consistency between macro-derived energy and stored calories; that consistency check does not establish real-world accuracy.

**Possible follow-up:** What would improve confidence? — Source values from documented nutrition references or verified menu labels, record serving assumptions, and show source and uncertainty in the UI.

### 14. How do you calculate TDEE?

**Short answer:** The app estimates BMR with Mifflin–St Jeor, multiplies by an activity factor, then applies a goal adjustment.

**Technical detail:** The BMR expression is 10 × weight in kg + 6.25 × height in cm − 5 × age, plus 5 for male or −161 for female. Default offsets are −500 kcal for Lose Weight, +300 kcal for Build Muscle and zero for Maintain Weight or Eat Freely. The target is floored at 1,000 kcal and rounded to the nearest 50. Those defaults are configurable estimates, not clinical advice.

**Possible follow-up:** Why does Eat Freely still show a target? — It uses estimated maintenance calories without a weight-loss offset; showing an estimate does not make it a restriction.

### 15. What happens if Gemini is unavailable, and what data leaves the device?

**Short answer:** A deterministic explanation appears; Gemini is optional.

**Technical detail:** When configured, the assistant sends meal names and estimated nutrition, the selected goal and daily calorie totals to the Gemini endpoint. It does not send the profile UUID, height, weight, age or sex. The service has a 12-second request timeout and handles HTTP, decoding and network failures with a local explanation. Gemini explains a recommendation; it does not write or change nutrition records.

**Possible follow-up:** Is all meal data non-sensitive? — Meal history can still be personal. A production deployment should clearly disclose the optional external request and obtain the appropriate user consent.

### 16. How do the Google Maps and Apple Maps actions differ?

**Short answer:** Google Maps actions use the official Places URI when available, otherwise a Maps URL with the verified Place ID; Apple Maps remains a separate option.

**Technical detail:** Google Maps search and directions URLs are built with URLComponents. Directions include the restaurant’s coordinates and Place ID. The app opens HTTPS universal links, which can route to the Google Maps app or a browser. Sample place records do not receive Maps links. URL generation is tested; actual app handoff depends on device configuration.

**Possible follow-up:** Does opening Maps need another API key? — No. Google Maps URLs work without a separate Maps API key.

## References

### External technical sources

1. Mifflin MD, St Jeor ST, Hill LA, Scott BJ, Daugherty SA, Koh YO. “A new predictive equation for resting energy expenditure in healthy individuals.” *The American Journal of Clinical Nutrition*. 1990;51(2):241–247. [doi:10.1093/ajcn/51.2.241](https://pubmed.ncbi.nlm.nih.gov/2305711/)
2. Apple Developer Documentation. [SwiftData ModelContainer](https://developer.apple.com/documentation/swiftdata/modelcontainer)
3. Google for Developers. [Places API (New), Text Search](https://developers.google.com/maps/documentation/places/web-service/text-search)
4. Google for Developers. [Choose fields for Places API responses](https://developers.google.com/maps/documentation/places/web-service/choose-fields)
5. Google for Developers. [Google Maps URLs](https://developers.google.com/maps/documentation/urls/get-started)

### Project evidence used in the slides

- `WhatToEat/Resources/foods.json` and `WhatToEat/Core/Services/FoodSeedData.swift` — the 195 seeded dish records and idempotent upsert behavior.
- `WhatToEat/Core/Services/SmartFoodRecommendationEngine.swift` — filtering, scoring, high-fat context, fallback and recent-pick handling.
- `WhatToEat/Core/Services/NutritionCalculator.swift` — daily aggregation and Mifflin–St Jeor target calculation.
- `WhatToEat/Models/Food.swift`, `UserProfile.swift`, `DailyLog.swift`, `SavedPlace.swift` — local persisted model fields.
- `WhatToEat/Core/Services/GooglePlacesService.swift`, `WhatToEat/Models/PlaceDTO.swift`, `WhatToEat/Core/Services/GoogleMapsURLBuilder.swift` — Places request/decoding, coordinate measurement, and Maps URL construction.
- `WhatToEat/Core/Services/AINutritionAssistant.swift` — optional Gemini explanation and local fallback.
- `WhatToEat/App/WhatToEatApp.swift` — registered SwiftData models and the Explore, Saved and My Nutrition tabs.
- `WhatToEatTests/NutritionFeatureTests.swift` — 14 passing tests recorded in the iPhone 17 Simulator run on iOS 26.5. The suite tests catalog, nutrition, recommendation, URL-building and fallback behavior; it does not certify live third-party API availability.

## Short design and content report

The deck uses a 16:9 layout and the requested deep green, cream, soft white and orange palette. It alternates between a large-type user scenario, a numbered workflow, three schematic screen previews, a dark recommendation-algorithm slide, an MVVM diagram, a catalog/data-flow view, a live-demo cue, a safeguards/limitations comparison and a minimal closing statement. Footer placement and slide numbering stay consistent after the cover.

The product story leads with a concrete 6 PM choice, then follows the meal from filters through explicit confirmation to the daily log. The technical section explains the scoring steps, MVVM boundaries, SwiftData records, TDEE estimate and Google Places data path. The final section gives a five-step demo cue and separates verified test evidence from live API behavior and future work.

The editable visuals use native text and shapes. Slide 4 is explicitly identified as a schematic rather than an app screenshot. No user survey, performance statistic, clinical accuracy claim, live API result, testimonial or unverified restaurant record appears in the deck. The cover mark is a simple editable bowl motif, not a supplied application logo. Replace the bracketed presenter details before presenting.
