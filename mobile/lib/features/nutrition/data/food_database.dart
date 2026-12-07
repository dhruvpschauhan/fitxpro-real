class FoodItem {
  final int id;
  final String name;
  final double cal;
  final double protein;
  final double carbs;
  final double fat;

  const FoodItem({
    required this.id,
    required this.name,
    required this.cal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  bool get isDirectServing => FoodDatabase.directItems.contains(name);

  double scaleNutrient(double perUnitOr100g, double qty) {
    return isDirectServing ? perUnitOr100g * qty : (perUnitOr100g * qty) / 100.0;
  }

  double caloriesFor(double qty) => scaleNutrient(cal, qty);
  double proteinFor(double qty) => scaleNutrient(protein, qty);
  double carbsFor(double qty) => scaleNutrient(carbs, qty);
  double fatFor(double qty) => scaleNutrient(fat, qty);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'cal': cal,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
      };

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      cal: (json['cal'] as num?)?.toDouble() ?? 0,
      protein: (json['protein'] as num?)?.toDouble() ?? 0,
      carbs: (json['carbs'] as num?)?.toDouble() ?? 0,
      fat: (json['fat'] as num?)?.toDouble() ?? 0,
    );
  }
}

class FoodDatabase {
  FoodDatabase._();

  static const List<String> meals = ['BREAKFAST', 'LUNCH', 'DINNER', 'SNACKS'];

  static const Set<String> directItems = {
    'Whole Egg (1 large)',
    'Whey Protein (1 scoop)',
    'Banana (medium)',
    'Dal Makhani (1 bowl)',
    'Greek Yogurt (200g)',
    'Roti / Chapati (1 medium)',
    'Toor Dal Cooked (1 bowl)',
    'Paratha Plain (1 medium)',
    'Idli (2 pieces)',
    'Sambar (1 bowl)',
    'Samosa (1 medium)',
    'Moong Dal Chilla (1 medium)',
    'Chole / Chickpea Curry (1 bowl)',
    'Aloo Gobbi (1 bowl)',
    'Palak Paneer (1 bowl)',
    'Chicken Tikka (6 pieces)',
    'Egg Bhurji (2 eggs)',
    'Fish Curry Rohu (1 bowl)',
    'Mutton Curry (1 bowl)',
    'Masala Chai with Milk & Sugar (1 cup)',
    'Filter Coffee with Sugar (1 cup)',
    'Buttermilk / Masala Chaas (1 glass)',
    'Ghee (1 tbsp)',
    'White Bread - Grocery Style (2 slices)',
    'Brown Bread - Grocery Style (2 slices)',
    'Atta Whole Wheat Bread (2 slices)',
    'Marie Gold Biscuits (3 biscuits)',
    'Parle-G Biscuits (4 biscuits)',
    'Good Day Butter Biscuits (2 biscuits)',
    'Low Fat Milk / Toned Milk (1 glass/250ml)',
    'Double Toned Milk / Skimmed (1 glass/250ml)',
    'Amul Butter (1 tbsp/14g)',
    'Bhindi Masala / Sabzi (1 bowl)',
    'Shahi Paneer (1 bowl)',
    'Jeera Aloo (1 bowl)',
    'Mix Veg Sabzi (1 bowl)',
    'Baingan Bharta (1 bowl)',
    'Rajma / Kidney Curry (1 bowl)',
    'Rajma / Kidney Bean Curry (1 bowl)',
    'Lauki / Ghiya Sabzi (1 bowl)',
  };

  static const List<FoodItem> items = [
    FoodItem(id: 1, name: 'Chicken Breast (100g)', cal: 165, protein: 31, carbs: 0, fat: 3.6),
    FoodItem(id: 2, name: 'Brown Rice (100g)', cal: 216, protein: 5, carbs: 45, fat: 1.8),
    FoodItem(id: 3, name: 'Whole Egg (1 large)', cal: 72, protein: 6, carbs: 0.4, fat: 5),
    FoodItem(id: 4, name: 'Oats (100g)', cal: 389, protein: 17, carbs: 66, fat: 7),
    FoodItem(id: 5, name: 'Banana (medium)', cal: 89, protein: 1.1, carbs: 23, fat: 0.3),
    FoodItem(id: 6, name: 'Paneer (100g)', cal: 265, protein: 18, carbs: 3, fat: 21),
    FoodItem(id: 7, name: 'Dal Makhani (1 bowl)', cal: 280, protein: 12, carbs: 35, fat: 10),
    FoodItem(id: 8, name: 'Whey Protein (1 scoop)', cal: 120, protein: 25, carbs: 3, fat: 2),
    FoodItem(id: 9, name: 'Almonds (30g)', cal: 174, protein: 6, carbs: 6, fat: 15),
    FoodItem(id: 10, name: 'Greek Yogurt (200g)', cal: 130, protein: 22, carbs: 9, fat: 0.4),
    // --- INDIAN STAPLES & BREADS ---
    FoodItem(id: 11, name: 'Roti / Chapati (1 medium)', cal: 85, protein: 3, carbs: 18, fat: 0.5),
    FoodItem(id: 12, name: 'White Rice Cooked (100g)', cal: 130, protein: 2.4, carbs: 28, fat: 0.2),
    FoodItem(id: 13, name: 'Toor Dal Cooked (1 bowl)', cal: 150, protein: 8, carbs: 24, fat: 1),
    FoodItem(id: 14, name: 'Paratha Plain (1 medium)', cal: 258, protein: 5, carbs: 36, fat: 10),
    // --- BREAKFAST & SNACKS ---
    FoodItem(id: 15, name: 'Idli (2 pieces)', cal: 120, protein: 4, carbs: 25, fat: 0.5),
    FoodItem(id: 16, name: 'Sambar (1 bowl)', cal: 95, protein: 3.5, carbs: 14, fat: 2.5),
    FoodItem(id: 17, name: 'Poha (100g)', cal: 180, protein: 3, carbs: 35, fat: 3),
    FoodItem(id: 18, name: 'Upma (100g)', cal: 210, protein: 4.5, carbs: 38, fat: 4.2),
    FoodItem(id: 19, name: 'Samosa (1 medium)', cal: 260, protein: 4, carbs: 32, fat: 13),
    FoodItem(id: 20, name: 'Moong Dal Chilla (1 medium)', cal: 125, protein: 7, carbs: 18, fat: 3),
    // --- VEGETARIAN CURRIES & DAIRY ---
    FoodItem(id: 21, name: 'Chole / Chickpea Curry (1 bowl)', cal: 250, protein: 9, carbs: 34, fat: 8),
    FoodItem(id: 22, name: 'Aloo Gobbi (1 bowl)', cal: 140, protein: 3, carbs: 16, fat: 7),
    FoodItem(id: 23, name: 'Palak Paneer (1 bowl)', cal: 290, protein: 14, carbs: 10, fat: 22),
    FoodItem(id: 24, name: 'Curd / Dahi Whole Milk (100g)', cal: 61, protein: 3.2, carbs: 4.7, fat: 3.3),
    FoodItem(id: 25, name: 'Soya Chunks Cooked (100g)', cal: 105, protein: 18, carbs: 8, fat: 0.5),
    FoodItem(id: 26, name: 'Tofu (100g)', cal: 144, protein: 14, carbs: 2.5, fat: 8.5),
    // --- NON-VEGETARIAN (INDIAN STYLE) ---
    FoodItem(id: 27, name: 'Chicken Tikka (6 pieces)', cal: 270, protein: 34, carbs: 4, fat: 12),
    FoodItem(id: 28, name: 'Egg Bhurji (2 eggs)', cal: 195, protein: 13, carbs: 3, fat: 14),
    FoodItem(id: 29, name: 'Fish Curry Rohu (1 bowl)', cal: 220, protein: 22, carbs: 5, fat: 12),
    FoodItem(id: 30, name: 'Mutton Curry (1 bowl)', cal: 340, protein: 26, carbs: 6, fat: 23),
    // --- BEVERAGES & MISC ---
    FoodItem(id: 31, name: 'Masala Chai with Milk & Sugar (1 cup)', cal: 90, protein: 2, carbs: 14, fat: 3),
    FoodItem(id: 32, name: 'Filter Coffee with Sugar (1 cup)', cal: 110, protein: 3, carbs: 16, fat: 3.5),
    FoodItem(id: 33, name: 'Buttermilk / Masala Chaas (1 glass)', cal: 45, protein: 2, carbs: 4, fat: 1.5),
    FoodItem(id: 34, name: 'Ghee (1 tbsp)', cal: 123, protein: 0, carbs: 0, fat: 14),
    // --- BREADS & BAKERY ---
    FoodItem(id: 35, name: 'White Bread - Grocery Style (2 slices)', cal: 130, protein: 4, carbs: 24, fat: 1.5),
    FoodItem(id: 36, name: 'Brown Bread - Grocery Style (2 slices)', cal: 120, protein: 4.5, carbs: 22, fat: 1.2),
    FoodItem(id: 37, name: 'Atta Whole Wheat Bread (2 slices)', cal: 115, protein: 5, carbs: 21, fat: 1),
    FoodItem(id: 38, name: 'Marie Gold Biscuits (3 biscuits)', cal: 84, protein: 1.5, carbs: 15, fat: 2),
    FoodItem(id: 39, name: 'Parle-G Biscuits (4 biscuits)', cal: 110, protein: 1.6, carbs: 19, fat: 3.2),
    FoodItem(id: 40, name: 'Good Day Butter Biscuits (2 biscuits)', cal: 124, protein: 1.4, carbs: 16, fat: 6.1),
    // --- DAILY DAIRY UPDATES ---
    FoodItem(id: 41, name: 'Low Fat Milk / Toned Milk (1 glass/250ml)', cal: 120, protein: 8, carbs: 12, fat: 3.8),
    FoodItem(id: 42, name: 'Double Toned Milk / Skimmed (1 glass/250ml)', cal: 90, protein: 8.2, carbs: 12.5, fat: 1.2),
    FoodItem(id: 43, name: 'Amul Butter (1 tbsp/14g)', cal: 100, protein: 0.1, carbs: 0, fat: 11),
    // --- SABZIS & CURRIES ---
    FoodItem(id: 44, name: 'Bhindi Masala / Sabzi (1 bowl)', cal: 110, protein: 2.5, carbs: 12, fat: 6),
    FoodItem(id: 45, name: 'Shahi Paneer (1 bowl)', cal: 320, protein: 13, carbs: 11, fat: 25),
    FoodItem(id: 46, name: 'Jeera Aloo (1 bowl)', cal: 160, protein: 2.5, carbs: 22, fat: 7),
    FoodItem(id: 47, name: 'Mix Veg Sabzi (1 bowl)', cal: 135, protein: 3, carbs: 14, fat: 8),
    FoodItem(id: 48, name: 'Baingan Bharta (1 bowl)', cal: 115, protein: 2, carbs: 11, fat: 7.5),
    FoodItem(id: 49, name: 'Rajma / Kidney Bean Curry (1 bowl)', cal: 180, protein: 9, carbs: 26, fat: 4.5),
    FoodItem(id: 50, name: 'Lauki / Ghiya Sabzi (1 bowl)', cal: 75, protein: 1.5, carbs: 8, fat: 4),
  ];
}
