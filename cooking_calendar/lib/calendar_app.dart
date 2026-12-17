import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CookingCalendarApp extends StatelessWidget {
  const CookingCalendarApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Cooking Calendar',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF286354)),
      scaffoldBackgroundColor: const Color(0xFFF5F6F1),
    ),
    home: const CalendarPage(),
  );
}

enum _CalendarView { week, month }

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  final DateTime _today = _dateOnly(DateTime.now());
  late DateTime _selectedDate = _today;
  final List<Recipe> _recipes = [..._defaultRecipes];
  final Map<String, List<PlannedMeal>> _plannedMeals = {};
  final Map<String, List<DateTime>> _cookedDates = {};
  final Set<String> _completedMeals = {};
  final Set<String> _customTags = {};
  _CalendarView _calendarView = _CalendarView.week;
  String? _courseFilter;
  String? _tagFilter;
  bool _sortByPriceDescending = false;
  bool _loading = true;

  static const _defaultRecipes = <Recipe>[
    Recipe(
      id: 'shrimp-cocktail',
      name: 'Shrimp cocktail',
      category: 'Appetizer',
      description: 'Chilled shrimp with a bright, tangy cocktail sauce.',
      icon: Icons.restaurant_menu,
      color: Color(0xFFE87967),
      servings: 4,
      prepMinutes: 15,
      cookMinutes: 5,
      restMinutes: 30,
      costPerServing: 4.50,
      ease: 2,
      ingredients: [
        '1 lb large shrimp, peeled and deveined',
        '1/2 cup ketchup',
        '2 tbsp prepared horseradish',
        '1 tbsp fresh lemon juice',
        '1 tsp Worcestershire sauce',
        'A few drops hot sauce',
        '1/4 tsp black pepper',
        'Lemon wedges, for serving',
      ],
      steps: [
        'Bring a pot of salted water to a boil. Add the shrimp and cook for 2 to 3 minutes, just until pink and opaque.',
        'Drain the shrimp and chill them in ice water until cold, then drain and pat dry.',
        'Make the dipping sauce by stirring together the ketchup, horseradish, lemon juice, Worcestershire sauce, hot sauce and black pepper.',
        'Chill the sauce for at least 30 minutes so the flavors blend.',
        'Serve the chilled shrimp around a bowl of cocktail sauce with lemon wedges.',
      ],
      tags: ['Seafood', 'Make-ahead'],
    ),
    Recipe(
      id: 'jello',
      name: 'Jello',
      category: 'Dessert',
      description: 'A chilled, wobbly classic.',
      icon: Icons.cake_outlined,
      color: Color(0xFFD66E68),
      servings: 4,
      prepMinutes: 10,
      cookMinutes: 0,
      restMinutes: 240,
      costPerServing: 0.35,
      ease: 1,
      ingredients: [
        '1 box flavored gelatin mix',
        '1 cup boiling water',
        '1 cup cold water',
      ],
      steps: [
        'Dissolve gelatin mix in boiling water.',
        'Stir in cold water and pour into a serving dish.',
        'Refrigerate until set, about 4 hours.',
      ],
      tags: ['No-bake', 'Make-ahead'],
    ),
    Recipe(
      id: 'spaghetti',
      name: 'Spaghetti & meatballs',
      category: 'Entree',
      description: 'Beef browned from raw, then simmered in sauce.',
      icon: Icons.restaurant,
      color: Color(0xFFD49A37),
      servings: 4,
      prepMinutes: 15,
      cookMinutes: 30,
      restMinutes: 0,
      costPerServing: 3.60,
      ease: 3,
      ingredients: [
        '1 lb ground beef',
        '12 oz spaghetti',
        '24 oz tomato pasta sauce',
        '1 small onion, finely chopped',
        '1/4 cup grated Parmesan',
      ],
      steps: [
        'Bring salted water to a boil and cook spaghetti according to its package.',
        'Shape the ground beef into small meatballs. Cook in a skillet over medium heat, turning until browned and 160°F (71°C) throughout.',
        'Add pasta sauce to the skillet and simmer for 10 minutes, until hot.',
        'Serve over drained spaghetti with Parmesan.',
      ],
      tags: ['Comfort food', 'Family-friendly'],
    ),
    Recipe(
      id: 'caesar',
      name: 'Caesar salad',
      category: 'Salad',
      description: 'Crisp romaine, Parmesan and crunchy croutons.',
      icon: Icons.eco_outlined,
      color: Color(0xFF658B55),
      servings: 2,
      prepMinutes: 15,
      cookMinutes: 0,
      restMinutes: 0,
      costPerServing: 2.80,
      ease: 1,
      ingredients: [
        '1 large romaine heart',
        '1/2 cup croutons',
        '1/4 cup shaved Parmesan',
        '3 tbsp Caesar dressing',
        'Lemon wedge, to serve',
      ],
      steps: [
        'Wash, dry and chop the romaine.',
        'Toss with Caesar dressing, croutons and Parmesan.',
        'Finish with lemon and serve right away.',
      ],
      tags: ['Quick', 'Side dish'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadSavedState();
  }

  Future<void> _loadSavedState() async {
    late final SharedPreferences preferences;
    try {
      preferences = await SharedPreferences.getInstance();
    } on PlatformException catch (error) {
      _showMessage('Could not load saved recipes: ${error.message}');
      if (mounted) setState(() => _loading = false);
      return;
    } on MissingPluginException {
      _showMessage('Local recipe storage is not available on this platform.');
      if (mounted) setState(() => _loading = false);
      return;
    }
    final saved = preferences.getString('cookingCalendarData');
    if (saved != null) {
      try {
        final data = jsonDecode(saved);
        if (data is! Map<String, dynamic>) {
          throw const FormatException('Saved calendar data is not an object.');
        }
        final savedRecipes = (data['recipes'] as List<dynamic>)
            .map((item) => Recipe.fromJson(item as Map<String, dynamic>))
            .toList();
        final savedPlans = <String, List<PlannedMeal>>{};
        final rawPlans = data['plans'] as Map<String, dynamic>;
        for (final entry in rawPlans.entries) {
          savedPlans[entry.key] = (entry.value as List<dynamic>)
              .map((item) => PlannedMeal.fromJson(item as Map<String, dynamic>))
              .toList();
        }
        final savedCookedDates = <String, List<DateTime>>{};
        final rawCookedDates = data['cookedDates'] as Map<String, dynamic>;
        for (final entry in rawCookedDates.entries) {
          savedCookedDates[entry.key] = (entry.value as List<dynamic>)
              .map((item) => DateTime.parse(item as String))
              .toList();
        }
        final savedTags = (data['tags'] as List<dynamic>).cast<String>();
        final savedCompletedMeals = (data['completedMeals'] as List<dynamic>)
            .cast<String>();
        setState(() {
          for (final savedRecipe in savedRecipes) {
            final index = _recipes.indexWhere(
              (recipe) => recipe.id == savedRecipe.id,
            );
            if (index == -1) {
              _recipes.add(savedRecipe);
            } else {
              _recipes[index] = savedRecipe;
            }
          }
          _plannedMeals.addAll(savedPlans);
          _cookedDates.addAll(savedCookedDates);
          _customTags.addAll(savedTags);
          _completedMeals.addAll(savedCompletedMeals);
        });
      } on FormatException catch (error) {
        _showMessage('Could not read saved recipes: ${error.message}');
      } on TypeError {
        _showMessage('Saved recipe data is incomplete or invalid.');
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveState() async {
    final data = {
      'recipes': _recipes
          .where((recipe) => recipe.isUserModified)
          .map((recipe) => recipe.toJson())
          .toList(),
      'plans': _plannedMeals.map(
        (date, meals) =>
            MapEntry(date, meals.map((meal) => meal.toJson()).toList()),
      ),
      'cookedDates': _cookedDates.map(
        (recipeId, dates) => MapEntry(recipeId, dates.map(_dateKey).toList()),
      ),
      'completedMeals': _completedMeals.toList(),
      'tags': _customTags.toList(),
    };
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(
        'cookingCalendarData',
        jsonEncode(data),
      );
      if (!saved) {
        _showMessage('The recipe changes could not be saved.');
      }
    } on PlatformException catch (error) {
      _showMessage('Could not save your recipes: ${error.message}');
    } on MissingPluginException {
      _showMessage('Local recipe storage is not available on this platform.');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<DateTime> get _weekDays => List.generate(
    7,
    (index) => _startOfWeek(_selectedDate).add(Duration(days: index)),
  );

  List<DateTime> get _monthDays {
    final firstOfMonth = DateTime(_selectedDate.year, _selectedDate.month);
    final firstVisibleDay = firstOfMonth.subtract(
      Duration(days: firstOfMonth.weekday - DateTime.monday),
    );
    return List.generate(
      42,
      (index) => firstVisibleDay.add(Duration(days: index)),
    );
  }

  String get _selectedKey => _dateKey(_selectedDate);

  List<PlannedMeal> get _selectedMeals =>
      _plannedMeals[_selectedKey] ?? const <PlannedMeal>[];

  Set<String> get _availableTags => {
    ..._customTags,
    for (final recipe in _recipes) ...recipe.tags,
  };

  List<Recipe> get _filteredRecipes {
    final filtered = _recipes.where((recipe) {
      final matchesCourse =
          _courseFilter == null || recipe.category == _courseFilter;
      final matchesTag = _tagFilter == null || recipe.tags.contains(_tagFilter);
      return matchesCourse && matchesTag;
    }).toList();
    filtered.sort(
      (a, b) => _sortByPriceDescending
          ? b.costPerServing.compareTo(a.costPerServing)
          : a.costPerServing.compareTo(b.costPerServing),
    );
    return filtered;
  }

  PopupMenuItem<String> _filterMenuItem(
    String value,
    String label,
    bool selected,
  ) => PopupMenuItem(
    value: value,
    child: Row(
      children: [
        SizedBox(
          width: 24,
          child: selected ? const Icon(Icons.check, size: 18) : null,
        ),
        Text(label),
      ],
    ),
  );

  void _selectLibraryOption(String option) {
    setState(() {
      if (option.startsWith('course:')) {
        final course = option.substring('course:'.length);
        _courseFilter = course == 'All courses' ? null : course;
      } else if (option == 'price:ascending') {
        _sortByPriceDescending = false;
      } else if (option == 'price:descending') {
        _sortByPriceDescending = true;
      } else if (option == 'tag:clear') {
        _tagFilter = null;
      } else if (option.startsWith('tag:')) {
        _tagFilter = utf8.decode(base64Decode(option.substring('tag:'.length)));
      }
    });
  }

  Future<void> _chooseRecipe() async {
    final recipe = await showModalBottomSheet<Recipe>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Choose a recipe',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              for (final item in _recipes)
                RecipeTile(
                  key: ValueKey('picker-${item.id}'),
                  recipe: item,
                  novelty: _novelty(item.id),
                  onTap: () => Navigator.pop(context, item),
                ),
            ],
          ),
        ),
      ),
    );
    if (recipe != null && mounted) {
      setState(() {
        _plannedMeals
            .putIfAbsent(_selectedKey, () => [])
            .add(
              PlannedMeal(
                id: '${DateTime.now().microsecondsSinceEpoch}-${recipe.id}',
                recipeId: recipe.id,
              ),
            );
      });
      await _saveState();
    }
  }

  Future<void> _addRecipeToSelectedDay(Recipe recipe) async {
    setState(() {
      _plannedMeals
          .putIfAbsent(_selectedKey, () => [])
          .add(
            PlannedMeal(
              id: '${DateTime.now().microsecondsSinceEpoch}-${recipe.id}',
              recipeId: recipe.id,
            ),
          );
    });
    await _saveState();
    if (mounted) {
      _showMessage('${recipe.name} added to this day.');
    }
  }

  String _novelty(String recipeId) {
    final dates = _cookedDates[recipeId] ?? const <DateTime>[];
    if (dates.isEmpty) return 'Not cooked yet';
    final recent = dates
        .where((date) => _today.difference(date).inDays < 30)
        .length;
    if (recent >= 3) return 'Often lately';
    final last = dates.reduce((a, b) => a.isAfter(b) ? a : b);
    final days = _today.difference(last).inDays;
    if (days <= 0) return 'Cooked today';
    if (days == 1) return 'Cooked yesterday';
    if (days < 7) return 'Cooked $days days ago';
    if (days < 30) return 'Cooked recently';
    return 'Ready for a repeat';
  }

  Future<void> _showDetails(Recipe recipe) async {
    final shouldEdit = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.88,
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          child: RecipeDetails(recipe: recipe, novelty: _novelty(recipe.id)),
        ),
      ),
    );
    if (shouldEdit == true && mounted) await _editRecipe(recipe);
  }

  Future<void> _createRecipe() async {
    final result = await showModalBottomSheet<RecipeDraft>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.94,
        child: RecipeEditor(availableTags: _availableTags),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _recipes.add(result.recipe);
      _customTags.addAll(result.newTags);
    });
    await _saveState();
  }

  Future<void> _editRecipe(Recipe recipe) async {
    final result = await showModalBottomSheet<RecipeDraft>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.94,
        child: RecipeEditor(
          availableTags: _availableTags,
          initialRecipe: recipe,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      final index = _recipes.indexWhere((item) => item.id == recipe.id);
      if (index >= 0) _recipes[index] = result.recipe;
      _customTags.addAll(result.newTags);
    });
    await _saveState();
  }

  Future<void> _markCooked(PlannedMeal meal, Recipe recipe) async {
    if (_completedMeals.contains(meal.id)) return;
    setState(() {
      _completedMeals.add(meal.id);
      _cookedDates.putIfAbsent(recipe.id, () => []).add(_selectedDate);
    });
    await _saveState();
  }

  Future<void> _removeMeal(PlannedMeal meal) async {
    setState(() {
      _plannedMeals[_selectedKey]?.removeWhere((item) => item.id == meal.id);
      if (_plannedMeals[_selectedKey]?.isEmpty ?? false) {
        _plannedMeals.remove(_selectedKey);
      }
      _completedMeals.remove(meal.id);
    });
    await _saveState();
  }

  void _changeMonth(int offset) => setState(() {
    final targetMonth = DateTime(
      _selectedDate.year,
      _selectedDate.month + offset,
    );
    final lastDay = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
    final selectedDay = _selectedDate.day > lastDay
        ? lastDay
        : _selectedDate.day;
    _selectedDate = DateTime(targetMonth.year, targetMonth.month, selectedDay);
  });

  void _changePeriod(int offset) {
    if (_calendarView == _CalendarView.month) {
      _changeMonth(offset);
    } else {
      setState(() {
        _selectedDate = _selectedDate.add(Duration(days: offset * 7));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableTags = _availableTags.toList()..sort();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: _loading
                ? const Center(child: Text('Loading recipes...'))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                    children: [
                      Text(
                        'Meals that fit.',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: const Color(0xFF286354),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Cooking Calendar',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF20352F),
                            ),
                      ),
                      const SizedBox(height: 25),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              MaterialLocalizations.of(context)
                                  .formatMonthYear(_selectedDate),
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          PopupMenuButton<_CalendarView>(
                            key: const ValueKey('calendar-view-menu'),
                            tooltip:
                                'Calendar view: ${_calendarView == _CalendarView.week ? 'Week' : 'Month'}',
                            initialValue: _calendarView,
                            onSelected: (view) =>
                                setState(() => _calendarView = view),
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: _CalendarView.week,
                                child: Text('Week view'),
                              ),
                              PopupMenuItem(
                                value: _CalendarView.month,
                                child: Text('Month view'),
                              ),
                            ],
                            icon: Icon(
                              _calendarView == _CalendarView.week
                                  ? Icons.view_week_outlined
                                  : Icons.calendar_month_outlined,
                            ),
                          ),
                          IconButton(
                            tooltip:
                                'Previous ${_calendarView == _CalendarView.week ? 'week' : 'month'}',
                            onPressed: () => _changePeriod(-1),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          IconButton(
                            tooltip:
                                'Next ${_calendarView == _CalendarView.week ? 'week' : 'month'}',
                            onPressed: () => _changePeriod(1),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                      if (_calendarView == _CalendarView.month) ...[
                        Row(
                          children: [
                            for (var weekday = 0; weekday < 7; weekday++)
                              Expanded(
                                child: Center(
                                  child: Text(
                                    MaterialLocalizations.of(context)
                                        .narrowWeekdays[(weekday + 1) % 7],
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: const Color(0xFF66736D),
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        GridView.builder(
                          key: const ValueKey('month-calendar'),
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _monthDays.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 7,
                                mainAxisExtent: 40,
                              ),
                          itemBuilder: (context, index) =>
                              _monthDayButton(_monthDays[index]),
                        ),
                      ] else
                        Row(
                          children: [
                            for (final day in _weekDays)
                              Expanded(child: _weekDayButton(day)),
                          ],
                        ),
                      const SizedBox(height: 28),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  MaterialLocalizations.of(context)
                                      .formatFullDate(_selectedDate),
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _selectedMeals.isEmpty
                                      ? 'No meals planned'
                                      : '${_selectedMeals.length} ${_selectedMeals.length == 1 ? 'meal' : 'meals'} planned',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: const Color(0xFF66736D),
                                      ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: _chooseRecipe,
                            icon: const Icon(Icons.add),
                            label: const Text('Add meal'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_selectedMeals.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            'Add any recipes to this day.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: const Color(0xFF66736D)),
                          ),
                        )
                      else
                        for (final meal in _selectedMeals)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _PlannedMeal(
                              recipe: _recipes.firstWhere(
                                (recipe) => recipe.id == meal.recipeId,
                              ),
                              novelty: _novelty(meal.recipeId),
                              completed: _completedMeals.contains(meal.id),
                              onOpen: () => _showDetails(
                                _recipes.firstWhere(
                                  (recipe) => recipe.id == meal.recipeId,
                                ),
                              ),
                              onRemove: () => _removeMeal(meal),
                              onMarkCooked: () => _markCooked(
                                meal,
                                _recipes.firstWhere(
                                  (recipe) => recipe.id == meal.recipeId,
                                ),
                              ),
                            ),
                          ),
                      const SizedBox(height: 30),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text(
                              'Recipe library',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          TextButton.icon(
                            key: const ValueKey('new-recipe'),
                            onPressed: _createRecipe,
                            icon: const Icon(Icons.add),
                            label: const Text('New recipe'),
                          ),
                        ],
                      ),
                      Text(
                        '${_filteredRecipes.length} of ${_recipes.length} recipes',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: const Color(0xFF66736D)),
                      ),
                      const SizedBox(height: 10),
                      PopupMenuButton<String>(
                        key: const ValueKey('library-filter-menu'),
                        tooltip: 'Filter and sort recipes',
                        onSelected: _selectLibraryOption,
                        itemBuilder: (context) => [
                          const PopupMenuItem<String>(
                            enabled: false,
                            height: 34,
                            child: Text('Course'),
                          ),
                          for (final course in [
                            'All courses',
                            'Salad',
                            'Appetizer',
                            'Entree',
                            'Dessert',
                          ])
                            _filterMenuItem(
                              'course:$course',
                              course,
                              (_courseFilter ?? 'All courses') == course,
                            ),
                          const PopupMenuItem<String>(
                            enabled: false,
                            height: 34,
                            child: Text('Estimated cost order'),
                          ),
                          _filterMenuItem(
                            'price:ascending',
                            'Least to most',
                            !_sortByPriceDescending,
                          ),
                          _filterMenuItem(
                            'price:descending',
                            'Most to least',
                            _sortByPriceDescending,
                          ),
                          if (availableTags.isNotEmpty) ...[
                            const PopupMenuItem<String>(
                              enabled: false,
                              height: 34,
                              child: Text('Tag'),
                            ),
                            _filterMenuItem(
                              'tag:clear',
                              'All tags',
                              _tagFilter == null,
                            ),
                            for (final tag in availableTags)
                              _filterMenuItem(
                                'tag:${base64Encode(utf8.encode(tag))}',
                                tag,
                                _tagFilter == tag,
                              ),
                          ],
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: const Color(0xFFE1E7E1)),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.tune, size: 18),
                              SizedBox(width: 8),
                              Text('Filter & sort'),
                              SizedBox(width: 4),
                              Icon(Icons.arrow_drop_down),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_filteredRecipes.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Text('No recipes match these filters.'),
                        )
                      else
                        for (final item in _filteredRecipes)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 9),
                            child: RecipeTile(
                              recipe: item,
                              novelty: _novelty(item.id),
                              onTap: () => _showDetails(item),
                              onEdit: () => _editRecipe(item),
                              onAddToDay: () => _addRecipeToSelectedDay(item),
                            ),
                          ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _monthDayButton(DateTime date) {
    final selected = _dateKey(date) == _selectedKey;
    final inMonth = date.month == _selectedDate.month;
    final isToday = _dateKey(date) == _dateKey(_today);
    final hasMeal = _plannedMeals.containsKey(_dateKey(date));
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Tooltip(
        message: MaterialLocalizations.of(context).formatFullDate(date),
        child: InkWell(
          key: ValueKey('calendar-day-${_dateKey(date)}'),
          borderRadius: BorderRadius.circular(9),
          onTap: () => setState(() => _selectedDate = date),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF286354) : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              border: isToday && !selected
                  ? Border.all(color: const Color(0xFF286354))
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${date.day}',
                  style: TextStyle(
                    color: selected
                        ? Colors.white
                        : inMonth
                        ? const Color(0xFF20352F)
                        : const Color(0xFFA8B0AA),
                    fontWeight: selected || isToday
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: hasMeal
                        ? (selected
                              ? const Color(0xFFF2C66D)
                              : const Color(0xFF286354))
                        : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _weekDayButton(DateTime date) {
    final selected = _dateKey(date) == _selectedKey;
    final hasMeal = _plannedMeals.containsKey(_dateKey(date));
    final weekday = MaterialLocalizations.of(context)
        .narrowWeekdays[date.weekday % 7];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Tooltip(
        message: MaterialLocalizations.of(context).formatFullDate(date),
        child: InkWell(
          key: ValueKey('week-calendar-day-${_dateKey(date)}'),
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(() => _selectedDate = date),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF286354) : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Text(
                  weekday,
                  style: TextStyle(
                    color: selected ? Colors.white70 : const Color(0xFF66736D),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${date.day}',
                  style: TextStyle(
                    color: selected ? Colors.white : const Color(0xFF20352F),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: hasMeal
                        ? (selected
                              ? const Color(0xFFF2C66D)
                              : const Color(0xFF286354))
                        : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlannedMeal extends StatelessWidget {
  const _PlannedMeal({
    required this.recipe,
    required this.novelty,
    required this.completed,
    required this.onOpen,
    required this.onRemove,
    required this.onMarkCooked,
  });

  final Recipe recipe;
  final String novelty;
  final bool completed;
  final VoidCallback onOpen;
  final VoidCallback onRemove;
  final VoidCallback onMarkCooked;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFFE1E7E1)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onOpen,
          child: Row(
            children: [
              _RecipeIcon(recipe: recipe),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.name,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      recipe.description,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Remove planned meal',
                onPressed: onRemove,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            _Metric(
              icon: Icons.people_outline,
              label: 'Serves ${recipe.servings}',
            ),
            const SizedBox(width: 16),
            _Metric(
              icon: Icons.payments_outlined,
              label: 'Est. cost ${_priceLevel(recipe.costPerServing)}',
            ),
          ],
        ),
        const SizedBox(height: 10),
        TimeGauge(recipe: recipe, compact: true),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                '$novelty · ${recipe.easeLabel}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            if (completed)
              FilledButton.tonalIcon(
                onPressed: null,
                icon: const Icon(Icons.check),
                label: const Text('Cooked'),
              )
            else
              OutlinedButton.icon(
                onPressed: onMarkCooked,
                icon: const Icon(Icons.check),
                label: const Text('Mark as cooked'),
              ),
          ],
        ),
      ],
    ),
  );
}

class RecipeTile extends StatelessWidget {
  const RecipeTile({
    required this.recipe,
    required this.novelty,
    required this.onTap,
    this.onEdit,
    this.onAddToDay,
    super.key,
  });

  final Recipe recipe;
  final String novelty;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onAddToDay;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(9),
    child: InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            _RecipeIcon(recipe: recipe),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.name,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${recipe.category} · Serves ${recipe.servings} · Est. cost ${_priceLevel(recipe.costPerServing)}',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: const Color(0xFF66736D)),
                  ),
                  const SizedBox(height: 7),
                  TimeGauge(recipe: recipe, compact: true),
                  const SizedBox(height: 4),
                  if (recipe.tags.isNotEmpty)
                    Text(
                      recipe.tags.join(' · '),
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: const Color(0xFF66736D)),
                    ),
                  if (recipe.tags.isNotEmpty) const SizedBox(height: 4),
                  Text(
                    novelty,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: const Color(0xFF286354)),
                  ),
                  if (onAddToDay != null) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        key: ValueKey('add-to-day-${recipe.id}'),
                        onPressed: onAddToDay,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add to day'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (onEdit != null)
              IconButton(
                key: ValueKey('edit-recipe-${recipe.id}'),
                tooltip: 'Edit recipe: ${recipe.name}',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
            const Icon(Icons.chevron_right, color: Color(0xFF66736D)),
          ],
        ),
      ),
    ),
  );
}

class _RecipeIcon extends StatelessWidget {
  const _RecipeIcon({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: recipe.color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(9),
    ),
    child: recipe.imageData == null
        ? Icon(recipe.icon, color: recipe.color)
        : ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.memory(
              base64Decode(recipe.imageData!),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  Icon(recipe.icon, color: recipe.color),
            ),
          ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: const Color(0xFF66736D)),
      const SizedBox(width: 5),
      Text(label, style: Theme.of(context).textTheme.labelMedium),
    ],
  );
}

class TimeGauge extends StatelessWidget {
  const TimeGauge({required this.recipe, this.compact = false, super.key});
  final Recipe recipe;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    const timeScaleMinutes = 240;
    final serveBreakdown = _timeBreakdown(recipe, includeRest: true);
    final activeBreakdown = _timeBreakdown(recipe, includeRest: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  compact ? 'Est. time to serve' : 'Estimated time to serve',
                ),
              ),
              Text(
                _formatDuration(recipe.totalMinutes),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: (recipe.totalMinutes / timeScaleMinutes).clamp(0.0, 1.0),
            minHeight: compact ? 4 : 7,
            backgroundColor: const Color(0xFFE5EAE5),
            color: recipe.color,
          ),
        ),
        if (!compact && serveBreakdown.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              serveBreakdown,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: const Color(0xFF66736D)),
            ),
          ),
        if (compact)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              'Est. active time ${_formatDuration(recipe.activeMinutes)}'
              '${activeBreakdown.isEmpty ? '' : ' · $activeBreakdown'}',
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: const Color(0xFF66736D)),
            ),
          ),
        if (!compact) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(child: Text('Estimated active time')),
              Text(
                _formatDuration(recipe.activeMinutes),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (activeBreakdown.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              activeBreakdown,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: const Color(0xFF66736D)),
            ),
          ],
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: (recipe.activeMinutes / timeScaleMinutes).clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: const Color(0xFFE5EAE5),
              color: recipe.color,
            ),
          ),
        ],
      ],
    );
  }
}

class RecipeDetails extends StatefulWidget {
  const RecipeDetails({required this.recipe, required this.novelty, super.key});
  final Recipe recipe;
  final String novelty;

  @override
  State<RecipeDetails> createState() => _RecipeDetailsState();
}

class _RecipeDetailsState extends State<RecipeDetails> {
  bool _ingredientsExpanded = true;
  bool _methodExpanded = true;

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final novelty = widget.novelty;
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
      children: [
        Row(
          children: [
            _RecipeIcon(recipe: recipe),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.category.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: const Color(0xFF286354),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    recipe.name,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            _DetailMetric(label: 'Serves', value: '${recipe.servings} people'),
            _DetailMetric(
              label: 'Estimated cost',
              value: _priceLevel(recipe.costPerServing),
            ),
            _DetailMetric(label: 'Difficulty', value: recipe.easeLabel),
            _DetailMetric(label: 'Novelty', value: novelty),
          ],
        ),
        const SizedBox(height: 20),
        TimeGauge(recipe: recipe),
        if (recipe.restMinutes > 0) ...[
          const SizedBox(height: 8),
          Text(
            'Plus ${_formatDuration(recipe.restMinutes)} chilling time',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 24),
        _CollapsibleSectionHeader(
          label: 'Ingredients · ${recipe.servings} servings',
          sectionName: 'ingredients',
          isExpanded: _ingredientsExpanded,
          onPressed: () =>
              setState(() => _ingredientsExpanded = !_ingredientsExpanded),
        ),
        if (_ingredientsExpanded) ...[
          const SizedBox(height: 8),
          for (final ingredient in recipe.ingredients)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 7),
                    child: Icon(
                      Icons.circle,
                      size: 6,
                      color: Color(0xFF286354),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(ingredient)),
                ],
              ),
            ),
        ],
        const SizedBox(height: 22),
        _CollapsibleSectionHeader(
          label: 'Method',
          sectionName: 'method',
          isExpanded: _methodExpanded,
          onPressed: () => setState(() => _methodExpanded = !_methodExpanded),
        ),
        if (_methodExpanded) ...[
          const SizedBox(height: 8),
          for (var index = 0; index < recipe.steps.length; index++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: const Color(0xFFE9EFE9),
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF286354),
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(child: Text(recipe.steps[index])),
                ],
              ),
            ),
        ],
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit recipe'),
        ),
      ],
    );
  }
}

class _CollapsibleSectionHeader extends StatelessWidget {
  const _CollapsibleSectionHeader({
    required this.label,
    required this.sectionName,
    required this.isExpanded,
    required this.onPressed,
  });

  final String label;
  final String sectionName;
  final bool isExpanded;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      IconButton(
        key: ValueKey('toggle-$sectionName'),
        tooltip: '${isExpanded ? 'Minimize' : 'Expand'} $sectionName',
        onPressed: onPressed,
        icon: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
      ),
    ],
  );
}

class _DetailMetric extends StatelessWidget {
  const _DetailMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: const Color(0xFF66736D)),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.icon,
    required this.color,
    required this.servings,
    required this.prepMinutes,
    required this.cookMinutes,
    required this.restMinutes,
    required this.costPerServing,
    required this.ease,
    required this.ingredients,
    required this.steps,
    this.tags = const [],
    this.imageData,
    this.isUserModified = false,
  });

  final String id;
  final String name;
  final String category;
  final String description;
  final IconData icon;
  final Color color;
  final int servings;
  final int prepMinutes;
  final int cookMinutes;
  final int restMinutes;
  final double costPerServing;
  final int ease;
  final List<String> ingredients;
  final List<String> steps;
  final List<String> tags;
  final String? imageData;
  final bool isUserModified;

  int get activeMinutes => prepMinutes + cookMinutes;

  int get totalMinutes => activeMinutes + restMinutes;

  String get easeLabel => switch (ease) {
    1 => 'Very easy',
    2 => 'Easy',
    3 => 'Moderate',
    4 => 'Involved',
    _ => 'Project',
  };

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'description': description,
    'servings': servings,
    'prepMinutes': prepMinutes,
    'cookMinutes': cookMinutes,
    'restMinutes': restMinutes,
    'costPerServing': costPerServing,
    'ease': ease,
    'ingredients': ingredients,
    'steps': steps,
    'tags': tags,
    'imageData': imageData,
  };

  factory Recipe.fromJson(Map<String, dynamic> json) {
    final category = json['category'] as String;
    return Recipe(
      id: json['id'] as String,
      name: json['name'] as String,
      category: category,
      description: json['description'] as String,
      icon: _iconForCourse(category),
      color: _colorForCourse(category),
      servings: json['servings'] as int,
      prepMinutes: json['prepMinutes'] as int,
      cookMinutes: json['cookMinutes'] as int,
      restMinutes: json['restMinutes'] as int,
      costPerServing: (json['costPerServing'] as num).toDouble(),
      ease: json['ease'] as int,
      ingredients: (json['ingredients'] as List<dynamic>).cast<String>(),
      steps: (json['steps'] as List<dynamic>).cast<String>(),
      tags: (json['tags'] as List<dynamic>).cast<String>(),
      imageData: json['imageData'] as String?,
      isUserModified: true,
    );
  }
}

class PlannedMeal {
  const PlannedMeal({required this.id, required this.recipeId});

  final String id;
  final String recipeId;

  Map<String, String> toJson() => {'id': id, 'recipeId': recipeId};

  factory PlannedMeal.fromJson(Map<String, dynamic> json) => PlannedMeal(
    id: json['id'] as String,
    recipeId: json['recipeId'] as String,
  );
}

class RecipeDraft {
  const RecipeDraft({required this.recipe, required this.newTags});

  final Recipe recipe;
  final List<String> newTags;
}

class RecipeEditor extends StatefulWidget {
  const RecipeEditor({
    required this.availableTags,
    this.initialRecipe,
    super.key,
  });

  final Set<String> availableTags;
  final Recipe? initialRecipe;

  @override
  State<RecipeEditor> createState() => _RecipeEditorState();
}

class _RecipeEditorState extends State<RecipeEditor> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _servings = TextEditingController(text: '4');
  final _prep = TextEditingController();
  final _cook = TextEditingController();
  final _rest = TextEditingController(text: '0');
  final _cost = TextEditingController();
  final _ingredients = TextEditingController();
  final _steps = TextEditingController();
  final _tagInput = TextEditingController();
  late final Set<String> _tags = {...widget.availableTags};
  final Set<String> _selectedTags = {};
  Uint8List? _imageBytes;
  String _course = 'Entree';
  int _ease = 2;

  @override
  void initState() {
    super.initState();
    final recipe = widget.initialRecipe;
    if (recipe == null) return;
    _name.text = recipe.name;
    _description.text = recipe.description;
    _servings.text = '${recipe.servings}';
    _prep.text = '${recipe.prepMinutes}';
    _cook.text = '${recipe.cookMinutes}';
    _rest.text = '${recipe.restMinutes}';
    _cost.text = '${recipe.costPerServing}';
    _ingredients.text = recipe.ingredients.join('\n');
    _steps.text = recipe.steps.join('\n');
    _course = recipe.category;
    _ease = recipe.ease;
    _selectedTags.addAll(recipe.tags);
    _tags.addAll(recipe.tags);
    if (recipe.imageData != null) {
      _imageBytes = base64Decode(recipe.imageData!);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _servings.dispose();
    _prep.dispose();
    _cook.dispose();
    _rest.dispose();
    _cost.dispose();
    _ingredients.dispose();
    _steps.dispose();
    _tagInput.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.image,
        compressionQuality: 80,
      );
      if (result.isEmpty || !mounted) return;
      final bytes = await result.single.xFile.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        _showEditorMessage('Choose a photo smaller than 2 MB.');
      } else {
        setState(() => _imageBytes = bytes);
      }
    } on PlatformException catch (error) {
      _showEditorMessage('Could not open the photo picker: ${error.message}');
    } on MissingPluginException {
      _showEditorMessage('Photo picking is not available on this platform.');
    }
  }

  void _showEditorMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _addTag() {
    final tag = _tagInput.text.trim();
    if (tag.isEmpty) return;
    setState(() {
      _tags.add(tag);
      _selectedTags.add(tag);
      _tagInput.clear();
    });
  }

  String? _requiredNumber(String? value, {required int min}) {
    final number = int.tryParse(value ?? '');
    if (number == null || number < min) {
      return 'Enter a number of $min or more.';
    }
    return null;
  }

  void _saveRecipe() {
    if (!_formKey.currentState!.validate()) return;
    final original = widget.initialRecipe;
    final recipe = Recipe(
      id: original?.id ?? 'custom-${DateTime.now().microsecondsSinceEpoch}',
      name: _name.text.trim(),
      category: _course,
      description: _description.text.trim(),
      icon: _iconForCourse(_course),
      color: _colorForCourse(_course),
      servings: int.parse(_servings.text),
      prepMinutes: int.parse(_prep.text),
      cookMinutes: int.parse(_cook.text),
      restMinutes: int.parse(_rest.text),
      costPerServing: double.parse(_cost.text),
      ease: _ease,
      ingredients: _ingredients.text
          .split('\n')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(),
      steps: _steps.text
          .split('\n')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(),
      tags: _selectedTags.toList(),
      imageData: _imageBytes == null ? null : base64Encode(_imageBytes!),
      isUserModified: true,
    );
    Navigator.pop(
      context,
      RecipeDraft(
        recipe: recipe,
        newTags: _selectedTags.difference(widget.availableTags).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Form(
      key: _formKey,
      child: SingleChildScrollView(
        key: const ValueKey('recipe-editor-list'),
        padding: EdgeInsets.fromLTRB(
          22,
          8,
          22,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.initialRecipe == null ? 'New recipe' : 'Edit recipe',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('recipe-name-field'),
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Recipe name',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a name.'
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _course,
              decoration: const InputDecoration(
                labelText: 'Course',
                border: OutlineInputBorder(),
              ),
              items: const ['Salad', 'Appetizer', 'Entree', 'Dessert']
                  .map(
                    (course) =>
                        DropdownMenuItem(value: course, child: Text(course)),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _course = value ?? 'Entree'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('recipe-description-field'),
              controller: _description,
              decoration: const InputDecoration(
                labelText: 'Short description',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const ValueKey('recipe-servings-field'),
                    controller: _servings,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Serves',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => _requiredNumber(value, min: 1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    key: const ValueKey('recipe-price-field'),
                    controller: _cost,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Estimated cost (\$)',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final cost = double.tryParse(value ?? '');
                      if (cost == null || cost < 0) {
                        return 'Enter a valid price.';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final field in [
                  ('Prep min', _prep),
                  ('Cook min', _cook),
                  ('Rest min', _rest),
                ]) ...[
                  if (field != ('Prep min', _prep)) const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      key: ValueKey(
                        'recipe-${field.$1.toLowerCase().replaceAll(' ', '-')}-field',
                      ),
                      controller: field.$2,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: field.$1,
                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) => _requiredNumber(value, min: 0),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _ease,
              decoration: const InputDecoration(
                labelText: 'Difficulty',
                border: OutlineInputBorder(),
              ),
              items: [
                for (var level = 1; level <= 5; level++)
                  DropdownMenuItem(
                    value: level,
                    child: Text(
                      const [
                        'Very easy',
                        'Easy',
                        'Moderate',
                        'Involved',
                        'Project',
                      ][level - 1],
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _ease = value ?? 2),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('recipe-ingredients-field'),
              controller: _ingredients,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Ingredients (one per line)',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Add at least one ingredient.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('recipe-steps-field'),
              controller: _steps,
              minLines: 3,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'Method (one step per line)',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Add at least one method step.'
                  : null,
            ),
            const SizedBox(height: 16),
            Text('Tags', style: Theme.of(context).textTheme.titleSmall),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('recipe-tag-field'),
                    controller: _tagInput,
                    decoration: const InputDecoration(
                      hintText: 'Create a tag (e.g. Spanish)',
                    ),
                    onSubmitted: (_) => _addTag(),
                  ),
                ),
                IconButton(
                  tooltip: 'Add tag',
                  onPressed: _addTag,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final tag in _tags)
                  FilterChip(
                    label: Text(tag),
                    selected: _selectedTags.contains(tag),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _selectedTags.add(tag);
                      } else {
                        _selectedTags.remove(tag);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_imageBytes != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Image.memory(
                  _imageBytes!,
                  height: 160,
                  fit: BoxFit.cover,
                ),
              ),
            OutlinedButton.icon(
              onPressed: _pickPhoto,
              icon: const Icon(Icons.photo_outlined),
              label: Text(_imageBytes == null ? 'Add photo' : 'Change photo'),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _saveRecipe,
              child: Text(
                widget.initialRecipe == null ? 'Save recipe' : 'Save changes',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

String _priceLevel(double cost) {
  if (cost < 1) return '¢';
  if (cost < 2) return '\$';
  if (cost < 4) return '\$\$';
  if (cost < 7) return '\$\$\$';
  if (cost < 12) return '\$\$\$\$';
  return '\$\$\$\$\$';
}

IconData _iconForCourse(String course) => switch (course) {
  'Salad' => Icons.eco_outlined,
  'Appetizer' => Icons.restaurant_menu,
  'Dessert' => Icons.cake_outlined,
  _ => Icons.restaurant,
};

Color _colorForCourse(String course) => switch (course) {
  'Salad' => const Color(0xFF658B55),
  'Appetizer' => const Color(0xFFE87967),
  'Dessert' => const Color(0xFFD66E68),
  _ => const Color(0xFFD49A37),
};

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime _startOfWeek(DateTime date) =>
    _dateOnly(date).subtract(Duration(days: date.weekday - DateTime.monday));

String _dateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String _timeBreakdown(Recipe recipe, {required bool includeRest}) => [
  if (recipe.prepMinutes > 0) 'Prep ${_formatDuration(recipe.prepMinutes)}',
  if (recipe.cookMinutes > 0) 'Cook ${_formatDuration(recipe.cookMinutes)}',
  if (includeRest && recipe.restMinutes > 0)
    'Rest ${_formatDuration(recipe.restMinutes)}',
].join(' · ');

String _formatDuration(int minutes) => minutes >= 60
    ? '${minutes ~/ 60} hr${minutes % 60 == 0 ? '' : ' ${minutes % 60} min'}'
    : '$minutes min';
