class Recipe {
  final String name;
  final String description;
  final String prepTime;
  final List<String> ingredients;
  final List<String> steps;
  final List<String> availableIngredients;

  const Recipe({
    required this.name,
    required this.description,
    required this.prepTime,
    required this.ingredients,
    required this.steps,
    required this.availableIngredients,
  });

  factory Recipe.fromJson(Map<String, dynamic> json,
      {List<String> pantryNames = const []}) {
    final ingredients = List<String>.from(json['ingredients'] ?? []);
    final pantryLower = pantryNames.map((n) => n.toLowerCase()).toList();
    final available = ingredients
        .where((i) => pantryLower.any((p) => i.toLowerCase().contains(p)))
        .toList();

    return Recipe(
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      prepTime: json['prepTime'] as String? ?? '',
      ingredients: ingredients,
      steps: List<String>.from(json['steps'] ?? []),
      availableIngredients: available,
    );
  }
}
