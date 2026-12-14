import Foundation
import CoreLocation
import SwiftData
import XCTest
@testable import WhatToEat

@MainActor
final class NutritionFeatureTests: XCTestCase {
    func testFoodSeedIsIdempotentAndContainsExpandedCatalog() throws {
        let container = try makeContainer()
        let context = container.mainContext

        try FoodSeedData.seedIfNeeded(in: context)
        let firstCount = try context.fetch(FetchDescriptor<Food>()).count
        try FoodSeedData.seedIfNeeded(in: context)
        let secondCount = try context.fetch(FetchDescriptor<Food>()).count

        XCTAssertEqual(firstCount, secondCount)
        XCTAssertEqual(firstCount, FoodSeedData.expectedCatalogSize)
        XCTAssertEqual(secondCount, FoodSeedData.expectedCatalogSize)
        let categoryCounts = Dictionary(grouping: try context.fetch(FetchDescriptor<Food>()), by: \.category)
            .mapValues(\.count)
        XCTAssertEqual(categoryCounts[.vietnameseRice], 30)
        XCTAssertEqual(categoryCounts[.vietnameseNoodleSoup], 30)
        XCTAssertEqual(categoryCounts[.vietnameseNoodleDry], 25)
        XCTAssertEqual(categoryCounts[.vietnameseStreetFood], 26)
        XCTAssertEqual(categoryCounts[.vietnameseVegetarian], 20)
        XCTAssertEqual(categoryCounts[.international], 29)
        XCTAssertEqual(categoryCounts[.fastFood], 15)
        XCTAssertEqual(categoryCounts[.drinksDesserts], 20)
    }

    func testEverySeededFoodHasValidNutritionAndUniqueNames() throws {
        let container = try makeContainer()
        try FoodSeedData.seedIfNeeded(in: container.mainContext)
        let foods = try container.mainContext.fetch(FetchDescriptor<Food>())
        let normalizedNames = foods.map {
            $0.name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        }

        XCTAssertEqual(Set(normalizedNames).count, foods.count)
        for food in foods {
            XCTAssertFalse(food.name.isEmpty)
            XCTAssertFalse(food.descriptionText?.isEmpty ?? true)
            XCTAssertFalse(food.tags.isEmpty)
            XCTAssertGreaterThan(food.calories, 0)
            XCTAssertTrue([food.estimatedProtein, food.estimatedFat, food.estimatedCarbs].allSatisfy { $0.isFinite && $0 >= 0 })
            let macroCalories = (4 * food.estimatedProtein) + (9 * food.estimatedFat) + (4 * food.estimatedCarbs)
            XCTAssertLessThanOrEqual(abs(macroCalories - food.calories), 6, food.name)
        }
    }

    func testExpandedSeedUpsertsAnExistingFoodByItsOriginalStableKey() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let oldID = UUID()
        context.insert(Food(
            id: oldID,
            seedKey: "bun-bo-hue",
            name: "Old Bun Bo Hue row",
            category: .other,
            calories: 580,
            proteinLevel: .high,
            fatLevel: .medium,
            tags: ["Soup"],
            estimatedProtein: 32,
            estimatedFat: 20,
            estimatedCarbs: 66
        ))
        try context.save()

        try FoodSeedData.seedIfNeeded(in: context)
        let foods = try context.fetch(FetchDescriptor<Food>())
        let updatedFood = try XCTUnwrap(foods.first { $0.seedKey == "bun-bo-hue" })

        XCTAssertEqual(foods.count, FoodSeedData.expectedCatalogSize)
        XCTAssertEqual(updatedFood.id, oldID)
        XCTAssertEqual(updatedFood.name, "Bún Bò Huế")
        XCTAssertEqual(updatedFood.category, .vietnameseNoodleSoup)
        XCTAssertFalse(updatedFood.descriptionText?.isEmpty ?? true)
    }

    func testFoodSearchFindsBunBoHueAndAppliesCategoryAndVegetarianFilters() throws {
        let container = try makeContainer()
        try FoodSeedData.seedIfNeeded(in: container.mainContext)
        let foods = try container.mainContext.fetch(FetchDescriptor<Food>())
        let viewModel = FoodLibraryViewModel()

        viewModel.searchText = "Bun Bo Hue"
        XCTAssertTrue(viewModel.filteredFoods(from: foods).contains { $0.name == "Bún Bò Huế" })

        viewModel.searchText = ""
        viewModel.selectedCategory = .vietnameseVegetarian
        viewModel.selectedTag = "Vegetarian"
        viewModel.vegetarianOnly = true
        viewModel.maximumCalories = 700
        let vegetarianFoods = viewModel.filteredFoods(from: foods)
        XCTAssertFalse(vegetarianFoods.isEmpty)
        XCTAssertTrue(vegetarianFoods.allSatisfy { $0.category == .vietnameseVegetarian && $0.tags.contains("Vegetarian") && $0.calories <= 700 })
    }

    func testSmartRandomRecommendsFromExpandedSoupCatalog() throws {
        let container = try makeContainer()
        let context = container.mainContext
        try FoodSeedData.seedIfNeeded(in: context)
        let profile = makeProfile(in: context)
        let foods = try context.fetch(FetchDescriptor<Food>())

        let recommendation = SmartFoodRecommendationEngine().smartRandom(
            filter: FoodFilter(budget: .moderate, foodType: .soupAndBroth, radiusKm: 3, openNow: false),
            profile: profile,
            todayLogs: [],
            foods: foods
        )

        XCTAssertNotNil(recommendation)
        XCTAssertEqual(recommendation?.food.category, .vietnameseNoodleSoup)
    }

    func testDishSearchQueryUsesRecommendedFoodNameAndLocalIntent() {
        let request = FoodSearchRequest(
            filter: FoodFilter(budget: .moderate, foodType: .all, radiusKm: 4, openNow: true),
            dish: "Bún Bò Huế"
        )
        XCTAssertEqual(request.textQuery, "restaurants serving Bún Bò Huế near me")
    }

    func testGoogleMapsURLsPreferOfficialURIAndEncodePlaceAndDirectionsFallbacks() throws {
        let place = PlaceDTO(
            id: "ChIJ_test_place_123",
            name: "Cơm Tấm & Tea House",
            address: "Ho Chi Minh City",
            latitude: 10.8701,
            longitude: 106.8032,
            rating: 4.7,
            ratingCount: 250,
            priceLevel: "PRICE_LEVEL_INEXPENSIVE",
            isOpenNow: true,
            distanceKm: 1.2,
            googleMapsURI: "https://maps.google.com/?cid=12345"
        )

        XCTAssertEqual(GoogleMapsURLBuilder.locationURL(for: place)?.absoluteString, place.googleMapsURI)

        let searchURL = try XCTUnwrap(GoogleMapsURLBuilder.searchURL(for: place))
        let searchItems = try XCTUnwrap(URLComponents(url: searchURL, resolvingAgainstBaseURL: false)?.queryItems)
        XCTAssertEqual(searchItems.first(where: { $0.name == "query" })?.value, place.name)
        XCTAssertEqual(searchItems.first(where: { $0.name == "query_place_id" })?.value, place.placeID)

        let directionsURL = try XCTUnwrap(GoogleMapsURLBuilder.directionsURL(for: place))
        let directionsItems = try XCTUnwrap(URLComponents(url: directionsURL, resolvingAgainstBaseURL: false)?.queryItems)
        XCTAssertEqual(directionsItems.first(where: { $0.name == "destination" })?.value, "10.8701,106.8032")
        XCTAssertEqual(directionsItems.first(where: { $0.name == "destination_place_id" })?.value, place.placeID)

        let sample = PlaceDTO(
            id: "mock-sample-place",
            name: "Sample Restaurant",
            address: "Sample address",
            latitude: 10.87,
            longitude: 106.803,
            rating: nil,
            ratingCount: nil,
            priceLevel: nil,
            isOpenNow: nil,
            distanceKm: 0
        )
        XCTAssertNil(GoogleMapsURLBuilder.locationURL(for: sample))
        XCTAssertNil(GoogleMapsURLBuilder.directionsURL(for: sample))
    }

    func testGooglePlacesTextSearchRequestCarriesLocationFiltersFieldMaskAndNextPage() async throws {
        var capturedRequests: [URLRequest] = []
        var capturedBodies: [[String: Any]] = []
        MockPlacesURLProtocol.handler = { request in
            capturedRequests.append(request)
            let body = try requestBodyData(request)
            let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
            capturedBodies.append(json)
            let result: [String: Any]
            if json["pageToken"] == nil {
                result = ["places": [[
                    "id": "ChIJ_bun_bo_hue",
                    "displayName": ["text": "Bun Bo Hue Example"],
                    "formattedAddress": "District 1, Ho Chi Minh City",
                    "location": ["latitude": 10.871, "longitude": 106.801],
                    "rating": 4.6,
                    "userRatingCount": 120,
                    "priceLevel": "PRICE_LEVEL_INEXPENSIVE",
                    "googleMapsUri": "https://maps.google.com/?cid=100"
                ]], "nextPageToken": "next-page"]
            } else {
                result = ["places": [[
                    "id": "ChIJ_bun_bo_hue_2",
                    "displayName": ["text": "Second Bun Bo Hue Example"],
                    "location": ["latitude": 10.872, "longitude": 106.802]
                ]]]
            }
            let data = try JSONSerialization.data(withJSONObject: result)
            let url = try XCTUnwrap(request.url)
            return (try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)), data)
        }
        defer { MockPlacesURLProtocol.handler = nil }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockPlacesURLProtocol.self]
        let service = GooglePlacesService(session: URLSession(configuration: config), apiKey: "unit-test-key")
        let request = FoodSearchRequest(
            filter: FoodFilter(budget: .moderate, foodType: .soupAndBroth, radiusKm: 5, openNow: true),
            dish: "Bun Bo Hue"
        )
        let center = CLLocationCoordinate2D(latitude: 10.87, longitude: 106.8)

        let firstPage = try await service.searchPlaces(request: request, center: center)
        XCTAssertEqual(firstPage.places.map(\.id), ["ChIJ_bun_bo_hue"])
        XCTAssertEqual(firstPage.nextPageToken, "next-page")
        XCTAssertEqual(firstPage.kind, .textSearch)

        let secondPage = try await service.searchPlaces(request: request, center: center, pageToken: firstPage.nextPageToken)
        XCTAssertEqual(secondPage.places.map(\.id), ["ChIJ_bun_bo_hue_2"])
        XCTAssertNil(secondPage.nextPageToken)

        XCTAssertEqual(capturedRequests.count, 2)
        let textSearchURL = try XCTUnwrap(GooglePlacesService.textSearchURL)
        XCTAssertEqual(capturedRequests[0].url?.absoluteString, textSearchURL.absoluteString)
        XCTAssertEqual(capturedRequests[0].value(forHTTPHeaderField: "X-Goog-Api-Key"), "unit-test-key")
        XCTAssertTrue(capturedRequests[0].value(forHTTPHeaderField: "X-Goog-FieldMask")?.contains("places.googleMapsUri") == true)
        XCTAssertTrue(capturedRequests[0].value(forHTTPHeaderField: "X-Goog-FieldMask")?.contains("nextPageToken") == true)
        let json = capturedBodies[0]
        XCTAssertEqual(json["textQuery"] as? String, "Bun Bo Hue restaurants near me")
        XCTAssertEqual(json["regionCode"] as? String, "VN")
        XCTAssertEqual(json["pageSize"] as? Int, 20)
        XCTAssertEqual(json["openNow"] as? Bool, true)
        XCTAssertEqual(json["priceLevels"] as? [String], ["PRICE_LEVEL_INEXPENSIVE", "PRICE_LEVEL_MODERATE"])
        let bias = json["locationBias"] as? [String: Any]
        let circle = bias?["circle"] as? [String: Any]
        XCTAssertEqual(circle?["radius"] as? Double, 5_000)
    }

    func testNearbySearchUsesRestaurantTypeAndDoesNotRequestUnsupportedPagination() async throws {
        var capturedBody: [String: Any]?
        MockPlacesURLProtocol.handler = { request in
            let requestBody = try requestBodyData(request)
            capturedBody = try JSONSerialization.jsonObject(with: requestBody) as? [String: Any]
            let data = try JSONSerialization.data(withJSONObject: ["places": [[
                "id": "ChIJ_nearby_restaurant",
                "displayName": ["text": "Nearby Restaurant"],
                "location": ["latitude": 10.871, "longitude": 106.801]
            ]]])
            let url = try XCTUnwrap(request.url)
            return (try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)), data)
        }
        defer { MockPlacesURLProtocol.handler = nil }
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockPlacesURLProtocol.self]
        let service = GooglePlacesService(session: URLSession(configuration: config), apiKey: "unit-test-key")
        let request = FoodSearchRequest(filter: FoodFilter(radiusKm: 3), dish: nil)
        let result = try await service.searchPlaces(request: request, center: CLLocationCoordinate2D(latitude: 10.87, longitude: 106.8))

        XCTAssertEqual(result.kind, .nearbyRestaurants)
        XCTAssertEqual(result.places.count, 1)
        XCTAssertNil(result.nextPageToken)
        let captured = try XCTUnwrap(MockPlacesURLProtocol.lastRequest)
        let nearbySearchURL = try XCTUnwrap(GooglePlacesService.nearbySearchURL)
        XCTAssertEqual(captured.url?.absoluteString, nearbySearchURL.absoluteString)
        XCTAssertFalse(captured.value(forHTTPHeaderField: "X-Goog-FieldMask")?.contains("nextPageToken") == true)
        let json = try XCTUnwrap(capturedBody)
        XCTAssertEqual(json["includedTypes"] as? [String], ["restaurant"])
        XCTAssertEqual(json["maxResultCount"] as? Int, 20)
        XCTAssertEqual(json["regionCode"] as? String, "VN")
        XCTAssertNotNil((json["locationRestriction"] as? [String: Any])?["circle"])
    }

    func testPlacesPermissionErrorSurfacesSanitizedErrorInsteadOfSamples() async throws {
        MockPlacesURLProtocol.handler = { request in
            let data = Data(#"{"error":{"code":403,"message":"Access denied for unit-test-key","status":"PERMISSION_DENIED"}}"#.utf8)
            let url = try XCTUnwrap(request.url)
            return (try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)), data)
        }
        defer { MockPlacesURLProtocol.handler = nil }
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockPlacesURLProtocol.self]
        let service = GooglePlacesService(session: URLSession(configuration: config), apiKey: "unit-test-key")
        let request = FoodSearchRequest(filter: FoodFilter(), dish: "Bun Bo Hue")
        do {
            _ = try await service.searchPlaces(request: request, center: CLLocationCoordinate2D(latitude: 10.87, longitude: 106.8))
            XCTFail("A Google Places permission error must be surfaced.")
        } catch let error as GooglePlacesServiceError {
            guard case let .httpStatus(code, message) = error else { return XCTFail("Unexpected error: \(error)") }
            XCTAssertEqual(code, 403)
            XCTAssertTrue(message.contains("Access denied"))
            XCTAssertFalse(message.contains("unit-test-key"))
        }
    }

    func testMissingPlacesKeyReturnsConfigurationErrorInsteadOfSampleResults() async throws {
        let service = GooglePlacesService(apiKey: "")
        let request = FoodSearchRequest(filter: FoodFilter(), dish: "Bun Bo Hue")
        do {
            _ = try await service.searchPlaces(request: request, center: CLLocationCoordinate2D(latitude: 10.87, longitude: 106.8))
            XCTFail("A missing API key must not silently return sample places.")
        } catch let error as GooglePlacesServiceError {
            XCTAssertEqual(error, .apiConfigurationRequired)
        }
    }

    func testTDEEUsesMifflinStJeorAndGoalAdjustment() {
        let maintenance = NutritionCalculator.dailyTarget(
            height: 165,
            weight: 65,
            age: 30,
            sex: .female,
            activityLevel: .sedentary,
            goal: .maintainWeight
        )
        let freely = NutritionCalculator.dailyTarget(
            height: 165,
            weight: 65,
            age: 30,
            sex: .female,
            activityLevel: .sedentary,
            goal: .eatFreely
        )
        let loseWeight = NutritionCalculator.dailyTarget(
            height: 165,
            weight: 65,
            age: 30,
            sex: .female,
            activityLevel: .sedentary,
            goal: .loseWeight
        )
        let buildMuscle = NutritionCalculator.dailyTarget(
            height: 165,
            weight: 65,
            age: 30,
            sex: .female,
            activityLevel: .sedentary,
            goal: .buildMuscle
        )

        XCTAssertEqual(maintenance, 1_650)
        XCTAssertEqual(freely, maintenance)
        XCTAssertEqual(loseWeight, 1_150)
        XCTAssertEqual(buildMuscle, 1_950)
    }

    func testDailySummaryFiltersByProfileAndCalendarDayAndRecalculatesAfterEditAndDelete() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let profile = makeProfile(in: context)
        let now = Date.now
        let otherUserID = UUID()
        let lunch = DailyLog(
            userID: profile.id,
            foodName: "Com Tam Suon",
            calories: 650,
            protein: 35,
            fat: 28,
            carbohydrates: 65,
            mealTime: .lunch,
            date: now
        )
        context.insert(lunch)
        context.insert(DailyLog(userID: profile.id, foodName: "Yesterday", calories: 900, mealTime: .dinner, date: now.addingTimeInterval(-86_400)))
        context.insert(DailyLog(userID: otherUserID, foodName: "Other user", calories: 500, mealTime: .snack, date: now))
        try context.save()

        var summary = NutritionCalculator.summary(logs: try context.fetch(FetchDescriptor<DailyLog>()), profile: profile, for: now)
        XCTAssertEqual(summary.calories, 650)
        XCTAssertEqual(summary.protein, 35)
        XCTAssertEqual(summary.fat, 28)
        XCTAssertEqual(summary.carbohydrates, 65)
        XCTAssertEqual(summary.remainingCalories, profile.dailyCalorieTarget - 650)
        XCTAssertEqual(summary.mealCount, 1)
        XCTAssertTrue(summary.hasHighFatMeal)

        lunch.calories = 700
        lunch.fat = 12
        try context.save()
        summary = NutritionCalculator.summary(logs: try context.fetch(FetchDescriptor<DailyLog>()), profile: profile, for: now)
        XCTAssertEqual(summary.calories, 700)
        XCTAssertFalse(summary.hasHighFatMeal)

        context.delete(lunch)
        try context.save()
        summary = NutritionCalculator.summary(logs: try context.fetch(FetchDescriptor<DailyLog>()), profile: profile, for: now)
        XCTAssertEqual(summary.calories, 0)
        XCTAssertEqual(summary.mealCount, 0)
    }

    func testSmartRandomPrioritizesLightVegetableDishAfterHighFatMeal() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let profile = makeProfile(in: context)
        let friedChicken = Food(
            seedKey: "test-fried-chicken",
            name: "Jollibee Fried Chicken",
            category: .fastFood,
            calories: 450,
            proteinLevel: .high,
            fatLevel: .high,
            tags: ["Fast Food", "Fried", "High Energy"],
            estimatedProtein: 28,
            estimatedFat: 27,
            estimatedCarbs: 24,
            priceLevel: "PRICE_LEVEL_INEXPENSIVE"
        )
        let salad = Food(
            seedKey: "test-chicken-salad",
            name: "Chicken Salad",
            category: .international,
            calories: 300,
            proteinLevel: .high,
            fatLevel: .low,
            tags: ["Light", "Vegetables", "Low Fat", "Lean Protein"],
            estimatedProtein: 34,
            estimatedFat: 9,
            estimatedCarbs: 20,
            priceLevel: "PRICE_LEVEL_INEXPENSIVE"
        )
        let highFatLunch = DailyLog(
            userID: profile.id,
            foodName: friedChicken.name,
            calories: friedChicken.calories,
            protein: friedChicken.estimatedProtein,
            fat: friedChicken.estimatedFat,
            carbohydrates: friedChicken.estimatedCarbs,
            mealTime: .lunch
        )
        context.insert(friedChicken)
        context.insert(salad)
        context.insert(highFatLunch)
        try context.save()

        let recommendation = SmartFoodRecommendationEngine().smartRandom(
            filter: FoodFilter(budget: .moderate, foodType: .all, radiusKm: 3, openNow: false),
            profile: profile,
            todayLogs: [highFatLunch],
            foods: [friedChicken, salad]
        )

        XCTAssertEqual(recommendation?.food.id, salad.id)
        XCTAssertTrue(recommendation?.food.tags.contains("Vegetables") == true)
        XCTAssertTrue(recommendation?.reason.localizedCaseInsensitiveContains("higher-fat") == true)
    }

    func testRecommendationIsNotLoggedUntilConfirmedAndRepeatedConfirmationIsIdempotent() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let profile = makeProfile(in: context)
        let food = makeFood(name: "Bun Rieu")
        context.insert(food)
        try context.save()

        let recommendation = FoodRecommendation(
            id: UUID(),
            food: food,
            reason: "A lighter next choice.",
            nutritionSummary: "Estimated 400 kcal",
            createdAt: .now
        )
        let nutritionViewModel = NutritionViewModel(assistant: AINutritionAssistant(apiKey: ""))
        XCTAssertTrue(try context.fetch(FetchDescriptor<DailyLog>()).isEmpty)

        let firstLog = try nutritionViewModel.confirmMeal(recommendation, profile: profile, mealTime: .dinner, in: context)
        let secondLog = try nutritionViewModel.confirmMeal(recommendation, profile: profile, mealTime: .dinner, in: context)
        let allLogs = try context.fetch(FetchDescriptor<DailyLog>())

        XCTAssertEqual(allLogs.count, 1)
        XCTAssertEqual(firstLog.id, secondLog.id)
        XCTAssertEqual(firstLog.confirmationID, recommendation.id)
        XCTAssertEqual(firstLog.foodID, food.id)
        XCTAssertEqual(firstLog.mealTime, .dinner)
    }

    func testProfileSetupCreatesAndEditsSingleProfile() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let setup = UserProfileViewModel()
        setup.heightText = "165"
        setup.weightText = "65"
        setup.ageText = "30"
        setup.sex = .female
        setup.activityLevel = .sedentary
        setup.goal = .eatFreely

        XCTAssertTrue(setup.save(in: context))
        let profile = try XCTUnwrap(context.fetch(FetchDescriptor<UserProfile>()).first)
        XCTAssertTrue(profile.hasValidMeasurements)
        XCTAssertEqual(profile.dailyCalorieTarget, 1_650)

        let editor = UserProfileViewModel(profile: profile)
        editor.goal = .loseWeight
        XCTAssertTrue(editor.save(in: context, updating: profile))
        XCTAssertEqual(try context.fetch(FetchDescriptor<UserProfile>()).count, 1)
        XCTAssertEqual(profile.dailyCalorieTarget, 1_150)
    }

    func testGeminiUnavailableUsesFriendlyLocalExplanation() async {
        let assistant = AINutritionAssistant(apiKey: "")
        let result = await assistant.explain(AINutritionContext(
            foodName: "Bun Rieu",
            calories: 400,
            protein: 22,
            fat: 9,
            carbohydrates: 48,
            nutritionTags: ["Light", "Vegetables"],
            dailyTarget: 2_000,
            caloriesConsumed: 650,
            remainingCalories: 1_350,
            goal: .eatFreely,
            previousMeals: [PreviousMealSummary(name: "Jollibee Fried Chicken", calories: 450, fat: 27)]
        ))

        XCTAssertTrue(result.usedFallback)
        XCTAssertTrue(result.text.contains("Jollibee Fried Chicken"))
        XCTAssertTrue(result.text.contains("Bun Rieu"))
    }

    func testExistingSavedPlaceSurvivesAdditiveSwiftDataSchemaMigration() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appendingPathComponent("WhatToEat.store")
        let place = PlaceDTO(
            id: "existing-place",
            name: "Existing Favorite",
            address: "Thu Duc City",
            latitude: 10.87,
            longitude: 106.803,
            rating: 4.5,
            ratingCount: 12,
            priceLevel: "PRICE_LEVEL_INEXPENSIVE",
            isOpenNow: true,
            distanceKm: 0
        )

        do {
            let oldSchema = Schema([SavedPlace.self])
            let oldConfiguration = ModelConfiguration("default", schema: oldSchema, url: storeURL, cloudKitDatabase: .none)
            let oldContainer = try ModelContainer(for: oldSchema, configurations: [oldConfiguration])
            oldContainer.mainContext.insert(SavedPlace(place: place, notes: "Keep this note"))
            try oldContainer.mainContext.save()
        }

        let newSchema = Schema([SavedPlace.self, Food.self, DailyLog.self, UserProfile.self])
        let newConfiguration = ModelConfiguration("default", schema: newSchema, url: storeURL, cloudKitDatabase: .none)
        let newContainer = try ModelContainer(for: newSchema, configurations: [newConfiguration])
        let savedPlaces = try newContainer.mainContext.fetch(FetchDescriptor<SavedPlace>())
        let newFoodStore = try newContainer.mainContext.fetch(FetchDescriptor<Food>())

        XCTAssertEqual(savedPlaces.count, 1)
        XCTAssertEqual(savedPlaces.first?.name, "Existing Favorite")
        XCTAssertEqual(savedPlaces.first?.notes, "Keep this note")
        XCTAssertTrue(newFoodStore.isEmpty)
    }

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: SavedPlace.self,
            Food.self,
            DailyLog.self,
            UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private func makeProfile(in context: ModelContext) -> UserProfile {
        let profile = UserProfile(
            height: 165,
            weight: 65,
            age: 30,
            sex: .female,
            activityLevel: .sedentary,
            goal: .maintainWeight,
            dailyCalorieTarget: 2_000
        )
        context.insert(profile)
        return profile
    }

    private func makeFood(name: String) -> Food {
        Food(
            seedKey: "test-\(name.lowercased().replacingOccurrences(of: " ", with: "-"))",
            name: name,
            category: .vietnameseNoodleSoup,
            calories: 400,
            proteinLevel: .medium,
            fatLevel: .low,
            tags: ["Light", "Soup", "Vegetables"],
            estimatedProtein: 22,
            estimatedFat: 9,
            estimatedCarbs: 48,
            priceLevel: "PRICE_LEVEL_INEXPENSIVE"
        )
    }
}

private final class MockPlacesURLProtocol: URLProtocol {
    static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?
    static var lastRequest: URLRequest?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        do {
            Self.lastRequest = request
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() { }
}

private func requestBodyData(_ request: URLRequest) throws -> Data {
    if let body = request.httpBody { return body }
    guard let stream = request.httpBodyStream else { throw URLError(.cannotDecodeContentData) }
    stream.open()
    defer { stream.close() }
    var data = Data()
    var buffer = [UInt8](repeating: 0, count: 1_024)
    while stream.hasBytesAvailable {
        let count = stream.read(&buffer, maxLength: buffer.count)
        if count < 0 { throw stream.streamError ?? URLError(.cannotDecodeContentData) }
        if count == 0 { break }
        data.append(buffer, count: count)
    }
    return data
}
