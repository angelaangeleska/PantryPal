import 'dart:convert';
import 'package:dio/dio.dart';
import '../../../core/config/api_keys.dart';
import '../../../features/pantry/models/pantry_item.dart';
import '../models/recipe.dart';

class RecipeService {
  late final Dio _dio;

  RecipeService() {
    _dio = Dio(BaseOptions(
      baseUrl: 'https://api.groq.com/openai/v1',
      headers: {
        'Authorization': 'Bearer ${ApiKeys.groq}',
        'Content-Type': 'application/json',
      },
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
    ));
  }

  Future<List<Recipe>> suggestRecipes(List<PantryItem> items) async {
    if (items.isEmpty) return [];

    final ingredientList = items.map((i) {
      final qty = i.quantity % 1 == 0
          ? i.quantity.toInt().toString()
          : i.quantity.toString();
      final expiry = i.expiresSoon
          ? ' (истекува наскоро!)'
          : i.isExpired
              ? ' (ИСТЕЧЕНО)'
              : '';
      return '- ${i.name} ($qty ${i.unit})$expiry';
    }).join('\n');

    final itemCount = items.length;
    final recipeCount = itemCount <= 2 ? 1 : itemCount <= 4 ? 2 : 3;

    final prompt = '''
You are a professional cooking assistant. Suggest exactly $recipeCount realistic and delicious recipes based ONLY on the available pantry ingredients below.

Available ingredients (these are product names — understand what they actually are as food):
$ingredientList

STRICT RULES:
1. Translate product brand names into real ingredient names (e.g. "Bimilk bitolsko mleko 0.9%" = млеко, "Nutella 400g" = нутела, "Svezhi jajca" = јајца).
2. Only combine ingredients that actually taste good together. Do NOT force unrelated ingredients into one dish.
3. Each recipe MUST use at least 2 ingredients from the list above. You MAY ONLY assume these basic staples are available without them being listed: сол, шеќер, масло, вода, путер, брашно, оцет, сода бикарбона, прашок за пециво. NOTHING ELSE — no garlic, no onion, no spices, no vegetables, no dairy unless explicitly listed.
4. Do NOT use any ingredient that is not on the list and not in the staples above. If you cannot make $recipeCount sensible recipes with what is available, suggest fewer — only as many as the ingredients truly allow.
5. Suggest real, commonly-made dishes — not random combinations.
6. Prioritize using ingredients marked as expiring soon.
7. Write recipe names and steps in Macedonian language.
8. Use generic ingredient names in Macedonian in the ingredients list (not brand names).

Respond ONLY with valid JSON, no markdown, no extra text:
{
  "recipes": [
    {
      "name": "Назив на рецептот на македонски",
      "description": "Краток апетитен опис (1-2 реченици)",
      "prepTime": "X минути",
      "ingredients": ["состојка 1", "состојка 2"],
      "steps": ["Чекор 1...", "Чекор 2..."]
    }
  ]
}
''';

    final response = await _dio.post(
      '/chat/completions',
      data: {
        'model': 'llama-3.3-70b-versatile',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are a professional chef and cooking assistant. You suggest realistic, delicious recipes that make culinary sense. You understand product brand names and translate them to actual ingredients. Always respond with valid JSON only, no markdown, no extra text.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'response_format': {'type': 'json_object'},
        'temperature': 0.7,
      },
    );

    final content =
        response.data['choices'][0]['message']['content'] as String;
    final json = jsonDecode(content) as Map<String, dynamic>;
    final recipes = json['recipes'] as List<dynamic>;
    final pantryNames = items.map((i) => i.name).toList();

    return recipes
        .map((r) => Recipe.fromJson(
              r as Map<String, dynamic>,
              pantryNames: pantryNames,
            ))
        .toList();
  }
}
