import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class BudgetStorage {
  static const String _salaryKey = 'monthly_salary';
  static const String _budgetKey = 'monthly_budget';
  static const String _categoryKey = 'category_limits';
  static const String _salaryDayKey = 'salary_day';
  static const String _cycleStartKey = 'current_cycle_start';
  static const String _cyclesKey = 'salary_cycles';

  // Expense storage key.
  static const String _expensesKey = 'budgetflow_expenses';

  // Calculate the salary date for a particular month.
  static DateTime salaryDate(int year, int month, int day) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > lastDay ? lastDay : day);
  }

  // Find the current salary cycle's starting date.
  static DateTime getCurrentCycleStart(int salaryDay, [DateTime? date]) {
    final today = date ?? DateTime.now();

    final thisMonthSalary = salaryDate(today.year, today.month, salaryDay);

    if (!today.isBefore(thisMonthSalary)) {
      return thisMonthSalary;
    }

    final previousMonth = DateTime(today.year, today.month - 1, 1);

    return salaryDate(previousMonth.year, previousMonth.month, salaryDay);
  }

  // Find the next salary date.
  static DateTime getNextCycleStart(DateTime currentStart, int salaryDay) {
    final nextMonth = DateTime(currentStart.year, currentStart.month + 1, 1);

    return salaryDate(nextMonth.year, nextMonth.month, salaryDay);
  }

  static DateTime getCycleEnd(DateTime currentStart, int salaryDay) {
    return getNextCycleStart(
      currentStart,
      salaryDay,
    ).subtract(const Duration(days: 1));
  }

  // Save the first budget setup.
  static Future<void> saveBudget({
    required double salary,
    required double budget,
    required int salaryDay,
    required Map<String, double> categories,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final cycleStart = getCurrentCycleStart(salaryDay);
    final cycleEnd = getCycleEnd(cycleStart, salaryDay);

    await prefs.setDouble(_salaryKey, salary);
    await prefs.setDouble(_budgetKey, budget);
    await prefs.setInt(_salaryDayKey, salaryDay);
    await prefs.setString(_categoryKey, jsonEncode(categories));
    await prefs.setString(_cycleStartKey, cycleStart.toIso8601String());

    final cycles = <Map<String, dynamic>>[
      {
        'startDate': cycleStart.toIso8601String(),
        'endDate': cycleEnd.toIso8601String(),
        'salary': salary,
        'budget': budget,
        'categories': categories,
      },
    ];

    await prefs.setString(_cyclesKey, jsonEncode(cycles));
  }

  static Future<double> getSalary() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_salaryKey) ?? 0;
  }

  static Future<double> getBudget() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_budgetKey) ?? 0;
  }

  static Future<int> getSalaryDay() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_salaryDayKey) ?? 1;
  }

  static Future<Map<String, double>> getCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_categoryKey);

    if (data == null) return {};

    final decoded = jsonDecode(data) as Map<String, dynamic>;

    return decoded.map(
      (key, value) => MapEntry(key, (value as num).toDouble()),
    );
  }

  static Future<DateTime?> getSavedCycleStart() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_cycleStartKey);

    if (value == null) return null;

    return DateTime.parse(value);
  }

  // Check whether a new salary cycle has started.
  static Future<bool> isNewSalaryCycleDue() async {
    final salaryDay = await getSalaryDay();
    final savedStart = await getSavedCycleStart();

    if (savedStart == null) return false;

    final currentStart = getCurrentCycleStart(salaryDay);

    return !_sameDate(savedStart, currentStart);
  }

  // Save updated salary and budget for a new cycle.
  // Previous cycles remain in history.
  static Future<void> startNewSalaryCycle({
    required double salary,
    required double budget,
    required Map<String, double> categories,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final salaryDay = await getSalaryDay();
    final cycleStart = getCurrentCycleStart(salaryDay);
    final cycleEnd = getCycleEnd(cycleStart, salaryDay);

    final existing = prefs.getString(_cyclesKey);
    final cycles = existing == null
        ? <Map<String, dynamic>>[]
        : (jsonDecode(existing) as List)
              .map((item) => Map<String, dynamic>.from(item))
              .toList();

    // Avoid creating duplicate records for the same cycle.
    cycles.removeWhere(
      (item) => _sameDate(DateTime.parse(item['startDate']), cycleStart),
    );

    cycles.add({
      'startDate': cycleStart.toIso8601String(),
      'endDate': cycleEnd.toIso8601String(),
      'salary': salary,
      'budget': budget,
      'categories': categories,
    });

    await prefs.setString(_cyclesKey, jsonEncode(cycles));
    await prefs.setDouble(_salaryKey, salary);
    await prefs.setDouble(_budgetKey, budget);
    await prefs.setString(_categoryKey, jsonEncode(categories));
    await prefs.setString(_cycleStartKey, cycleStart.toIso8601String());
  }

  static Future<List<Map<String, dynamic>>> getCycleHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_cyclesKey);

    if (data == null) return [];

    return (jsonDecode(data) as List)
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static bool _sameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static Future<bool> isSetupComplete() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.containsKey(_salaryKey) &&
        prefs.containsKey(_budgetKey) &&
        prefs.containsKey(_salaryDayKey);
  }

  // ==========================================
  // EXPENSE MANAGEMENT
  // ==========================================

  // Add a new expense.
  static Future<void> addExpense({
    required String title,
    required double amount,
    required String category,
    required DateTime date,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final expenses = await getExpenses();
    final cycleStart = await getSavedCycleStart();

    expenses.add({
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'title': title,
      'amount': amount,
      'category': category,
      'date': date.toIso8601String(),
      'cycleStart': (cycleStart ?? getCurrentCycleStart(await getSalaryDay()))
          .toIso8601String(),
    });

    await prefs.setString(_expensesKey, jsonEncode(expenses));
  }

  // Retrieve expenses.
  static Future<List<Map<String, dynamic>>> getExpenses({
    DateTime? cycleStart,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_expensesKey);

    if (data == null) return [];

    final expenses = (jsonDecode(data) as List)
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    if (cycleStart != null) {
      expenses.removeWhere((expense) {
        final savedCycle = expense['cycleStart'];

        if (savedCycle == null) return true;

        return !_sameDate(DateTime.parse(savedCycle), cycleStart);
      });
    }

    expenses.sort((a, b) {
      return DateTime.parse(b['date']).compareTo(DateTime.parse(a['date']));
    });

    return expenses;
  }

  // Update an existing expense.
  static Future<void> updateExpense({
    required String id,
    required String title,
    required double amount,
    required String category,
    required DateTime date,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final expenses = await getExpenses();

    final index = expenses.indexWhere((expense) => expense['id'] == id);

    if (index == -1) return;

    expenses[index]['title'] = title;
    expenses[index]['amount'] = amount;
    expenses[index]['category'] = category;
    expenses[index]['date'] = date.toIso8601String();

    await prefs.setString(_expensesKey, jsonEncode(expenses));
  }

  // Delete an expense.
  static Future<void> deleteExpense(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final expenses = await getExpenses();

    expenses.removeWhere((expense) => expense['id'] == id);

    await prefs.setString(_expensesKey, jsonEncode(expenses));
  }
}
