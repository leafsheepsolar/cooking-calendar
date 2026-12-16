import 'package:material_ui/material_ui.dart';

void main() => runApp(const CookingCalendarApp());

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

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  final DateTime _today = _dateOnly(DateTime.now());
  late DateTime _selectedDate = _today;
  final Map<String, String> _plannedMeals = {};
  final Map<String, List<DateTime>> _cookedDates = {};
  final Set<String> _completedDays = {};

  static const _recipes = <Recipe>[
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
    ),
    Recipe(
      id: 'spaghetti',
      name: 'Spaghetti & meatballs',
      category: 'Dinner',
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
    ),
    Recipe(
      id: 'caesar',
      name: 'Caesar salad',
      category: 'Lunch',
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
    ),
  ];

  List<DateTime> get _weekDays => List.generate(
    7,
    (index) => _startOfWeek(_selectedDate).add(Duration(days: index)),
  );

  String get _selectedKey => _dateKey(_selectedDate);

  Recipe? get _selectedRecipe {
    final id = _plannedMeals[_selectedKey];
    for (final recipe in _recipes) {
      if (recipe.id == id) return recipe;
    }
    return null;
  }

  Future<void> _chooseRecipe() async {
    final recipe = await showModalBottomSheet<Recipe>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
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
    );
    if (recipe != null && mounted) {
      setState(() {
        _plannedMeals[_selectedKey] = recipe.id;
        _completedDays.remove(_selectedKey);
      });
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

  void _showDetails(Recipe recipe) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => FractionallySizedBox(
      heightFactor: 0.88,
      child: RecipeDetails(recipe: recipe, novelty: _novelty(recipe.id)),
    ),
  );

  void _markCooked() {
    final recipe = _selectedRecipe;
    if (recipe == null || _completedDays.contains(_selectedKey)) return;
    setState(() {
      _completedDays.add(_selectedKey);
      _cookedDates.putIfAbsent(recipe.id, () => []).add(_selectedDate);
    });
  }

  void _changeWeek(int offset) => setState(() {
    _selectedDate = _selectedDate.add(Duration(days: offset * 7));
  });

  @override
  Widget build(BuildContext context) {
    final recipe = _selectedRecipe;
    final completed = _completedDays.contains(_selectedKey);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'YOUR WEEK, WELL PLANNED',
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
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Browse recipes',
                      onPressed: _chooseRecipe,
                      icon: const Icon(Icons.menu_book_outlined),
                    ),
                  ],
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
                    IconButton(
                      tooltip: 'Previous week',
                      onPressed: () => _changeWeek(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    IconButton(
                      tooltip: 'Next week',
                      onPressed: () => _changeWeek(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                Row(
                  children: [
                    for (final day in _weekDays)
                      Expanded(child: _dayButton(day)),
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
                            recipe == null ? 'No meal planned' : 'Meal planned',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: const Color(0xFF66736D)),
                          ),
                        ],
                      ),
                    ),
                    if (recipe != null)
                      IconButton(
                        tooltip: 'Remove planned meal',
                        onPressed: () => setState(() {
                          _plannedMeals.remove(_selectedKey);
                          _completedDays.remove(_selectedKey);
                        }),
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (recipe == null)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9EFE9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.add_circle_outline,
                          color: Color(0xFF286354),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(child: Text('Give this day a meal.')),
                        FilledButton.tonal(
                          onPressed: _chooseRecipe,
                          child: const Text('Choose a recipe'),
                        ),
                      ],
                    ),
                  )
                else
                  _PlannedMeal(
                    recipe: recipe,
                    novelty: _novelty(recipe.id),
                    completed: completed,
                    onOpen: () => _showDetails(recipe),
                    onMarkCooked: _markCooked,
                  ),
                const SizedBox(height: 30),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        'Recipe box',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      '${_recipes.length} recipes',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: const Color(0xFF66736D)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final item in _recipes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: RecipeTile(
                      recipe: item,
                      novelty: _novelty(item.id),
                      onTap: () => _showDetails(item),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dayButton(DateTime date) {
    final selected = _dateKey(date) == _selectedKey;
    final hasMeal = _plannedMeals.containsKey(_dateKey(date));
    final weekday = MaterialLocalizations.of(context)
        .narrowWeekdays[date.weekday % 7];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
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
    );
  }
}

class _PlannedMeal extends StatelessWidget {
  const _PlannedMeal({
    required this.recipe,
    required this.novelty,
    required this.completed,
    required this.onOpen,
    required this.onMarkCooked,
  });

  final Recipe recipe;
  final String novelty;
  final bool completed;
  final VoidCallback onOpen;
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
              const Icon(Icons.chevron_right, color: Color(0xFF66736D)),
            ],
          ),
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            _Metric(
              icon: Icons.schedule_outlined,
              label: '${recipe.activeMinutes} min',
            ),
            const SizedBox(width: 16),
            _Metric(
              icon: Icons.payments_outlined,
              label: '\$${recipe.costPerServing.toStringAsFixed(2)} / serving',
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
    super.key,
  });

  final Recipe recipe;
  final String novelty;
  final VoidCallback onTap;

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
                    '${recipe.activeMinutes} min · \$${recipe.costPerServing.toStringAsFixed(2)} / serving · ${recipe.easeLabel}',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: const Color(0xFF66736D)),
                  ),
                  const SizedBox(height: 7),
                  TimeGauge(recipe: recipe, compact: true),
                  const SizedBox(height: 4),
                  Text(
                    novelty,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: const Color(0xFF286354)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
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
    child: Icon(recipe.icon, color: recipe.color),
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (!compact)
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Row(
            children: [
              const Expanded(child: Text('Estimated active time')),
              Text(
                '${recipe.activeMinutes} min',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: LinearProgressIndicator(
          value: (recipe.activeMinutes / 90).clamp(0.0, 1.0),
          minHeight: compact ? 4 : 7,
          backgroundColor: const Color(0xFFE5EAE5),
          color: recipe.color,
        ),
      ),
      if (!compact)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'Prep ${recipe.prepMinutes} min · Cook ${recipe.cookMinutes} min',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: const Color(0xFF66736D)),
          ),
        ),
    ],
  );
}

class RecipeDetails extends StatelessWidget {
  const RecipeDetails({required this.recipe, required this.novelty, super.key});
  final Recipe recipe;
  final String novelty;

  @override
  Widget build(BuildContext context) => ListView(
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
      Row(
        children: [
          Expanded(
            child: _DetailMetric(
              label: 'Per serving',
              value: '\$${recipe.costPerServing.toStringAsFixed(2)}',
            ),
          ),
          Expanded(
            child: _DetailMetric(label: 'Difficulty', value: recipe.easeLabel),
          ),
          Expanded(
            child: _DetailMetric(label: 'Novelty', value: novelty),
          ),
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
      Text(
        'Ingredients · ${recipe.servings} servings',
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      for (final ingredient in recipe.ingredients)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 7),
                child: Icon(Icons.circle, size: 6, color: Color(0xFF286354)),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(ingredient)),
            ],
          ),
        ),
      const SizedBox(height: 22),
      Text(
        'Method',
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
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

  int get activeMinutes => prepMinutes + cookMinutes;

  String get easeLabel => switch (ease) {
    1 => 'Very easy',
    2 => 'Easy',
    3 => 'Moderate',
    4 => 'Involved',
    _ => 'Project',
  };
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime _startOfWeek(DateTime date) =>
    _dateOnly(date).subtract(Duration(days: date.weekday - DateTime.monday));

String _dateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String _formatDuration(int minutes) => minutes >= 60
    ? '${minutes ~/ 60} hr${minutes % 60 == 0 ? '' : ' ${minutes % 60} min'}'
    : '$minutes min';
