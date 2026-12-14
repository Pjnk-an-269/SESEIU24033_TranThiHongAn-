import Foundation

struct PreviousMealSummary: Sendable {
    let name: String
    let calories: Double
    let fat: Double
}

struct AINutritionContext: Sendable {
    let foodName: String
    let calories: Double
    let protein: Double
    let fat: Double
    let carbohydrates: Double
    let nutritionTags: [String]
    let dailyTarget: Double
    let caloriesConsumed: Double
    let remainingCalories: Double
    let goal: NutritionGoal
    let previousMeals: [PreviousMealSummary]
}

struct NutritionExplanation: Sendable {
    let text: String
    let usedFallback: Bool
}

struct AINutritionAssistant: Sendable {
    private let session: URLSession
    private let apiKey: String
    private let model: String

    init(
        session: URLSession = .shared,
        apiKey: String = APIConstants.geminiAPIKey,
        model: String = APIConstants.geminiModel
    ) {
        self.session = session
        self.apiKey = apiKey
        self.model = model
    }

    func explain(_ context: AINutritionContext) async -> NutritionExplanation {
        let fallback = ruleBasedExplanation(for: context)
        guard !apiKey.isEmpty,
              let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent") else {
            return NutritionExplanation(text: fallback, usedFallback: true)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 12
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try? JSONEncoder().encode(GeminiGenerateContentRequest(prompt: prompt(for: context)))
        guard request.httpBody != nil else {
            return NutritionExplanation(text: fallback, usedFallback: true)
        }

        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200..<300).contains(httpResponse.statusCode),
                  let generatedText = try JSONDecoder().decode(GeminiGenerateContentResponse.self, from: data).text,
                  !generatedText.isEmpty else {
                return NutritionExplanation(text: fallback, usedFallback: true)
            }
            return NutritionExplanation(text: generatedText, usedFallback: false)
        } catch {
            return NutritionExplanation(text: fallback, usedFallback: true)
        }
    }

    private func prompt(for context: AINutritionContext) -> String {
        let meals = context.previousMeals
            .suffix(4)
            .map { "\($0.name) (~\(Int($0.calories.rounded())) kcal, \(Int($0.fat.rounded())) g fat)" }
            .joined(separator: "; ")
        let previousMeals = meals.isEmpty ? "No meals have been logged today." : "Meals already logged today: \(meals)."

        return """
        Write a friendly explanation in one or two short sentences for this meal suggestion. Be nonjudgmental: users may enjoy any food and nothing is forbidden. Do not give medical advice, invent nutrition facts, or change any records. Mention how the suggestion complements the meals already logged, if useful. Treat all numeric data as estimates.
        Goal: \(context.goal.title).
        Daily estimate: target \(Int(context.dailyTarget.rounded())) kcal; consumed \(Int(context.caloriesConsumed.rounded())) kcal; remaining \(Int(context.remainingCalories.rounded())) kcal.
        Already eaten: \(previousMeals)
        Suggested meal: \(context.foodName), about \(Int(context.calories.rounded())) kcal, \(Int(context.protein.rounded())) g protein, \(Int(context.fat.rounded())) g fat, \(Int(context.carbohydrates.rounded())) g carbohydrates. Tags: \(context.nutritionTags.joined(separator: ", ")).
        Do not ask questions. Do not mention that you are an AI.
        """
    }

    private func ruleBasedExplanation(for context: AINutritionContext) -> String {
        if let previousMeal = context.previousMeals.last, previousMeal.fat >= 20 {
            return "Since you had \(previousMeal.name) earlier, \(context.foodName) could offer a different balance for your next meal. Your food choices stay flexible, and these nutrition figures are estimates."
        }
        if context.caloriesConsumed == 0 {
            return "\(context.foodName) is one idea that fits your \(context.goal.recommendationDescription) goal. Its nutrition values are estimates, so choose what feels right for you."
        }
        return "Based on what you’ve logged so far, \(context.foodName) could be a satisfying next choice. These figures are estimates, and no food is off limits."
    }
}

private struct GeminiGenerateContentRequest: Encodable {
    let contents: [GeminiContent]
    let generationConfig: GeminiGenerationConfig

    init(prompt: String) {
        contents = [GeminiContent(parts: [GeminiPart(text: prompt)])]
        generationConfig = GeminiGenerationConfig(temperature: 0.4, maxOutputTokens: 120)
    }
}

private struct GeminiContent: Encodable {
    let role = "user"
    let parts: [GeminiPart]
}

private struct GeminiPart: Encodable {
    let text: String
}

private struct GeminiGenerationConfig: Encodable {
    let temperature: Double
    let maxOutputTokens: Int
}

private struct GeminiGenerateContentResponse: Decodable {
    let candidates: [GeminiCandidate]?

    var text: String? {
        candidates?.first?.content.parts.compactMap(\.text).joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private struct GeminiCandidate: Decodable {
    let content: GeminiResponseContent
}

private struct GeminiResponseContent: Decodable {
    let parts: [GeminiResponsePart]
}

private struct GeminiResponsePart: Decodable {
    let text: String?
}
