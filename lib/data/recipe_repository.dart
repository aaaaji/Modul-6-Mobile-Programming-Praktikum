import '../models/recipe.dart';
import '../services/api_service.dart';

class RecipeRepository {
  const RecipeRepository(this.api);
  final ApiService api;
  Future<List<Recipe>> loadRecipes() => api.recipes();
}
