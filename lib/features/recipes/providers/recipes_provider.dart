import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../features/pantry/providers/pantry_provider.dart';
import '../data/recipe_service.dart';
import '../models/recipe.dart';

final recipeServiceProvider = Provider<RecipeService>((ref) {
  return RecipeService();
});

class RecipesNotifier extends AsyncNotifier<List<Recipe>> {
  @override
  Future<List<Recipe>> build() async => [];

  Future<void> generate() async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;

    state = const AsyncLoading();

    final items = ref.read(pantryItemsProvider(user.uid)).valueOrNull ?? [];

    state = await AsyncValue.guard(
      () => ref.read(recipeServiceProvider).suggestRecipes(items),
    );
  }
}

final recipesProvider =
    AsyncNotifierProvider<RecipesNotifier, List<Recipe>>(RecipesNotifier.new);
