
import 'package:flutter/material.dart';
import '../services/budget_storage.dart';
import 'analytics_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color background = Color(0xFF080B18);
  static const Color cardColor = Color(0xFF151B30);
  static const Color cyan = Color(0xFF00E5FF);
  static const Color purple = Color(0xFF9B5CFF);

  List<Map<String, dynamic>> expenses = [];
  Map<String, double> categories = {};

  double salary = 0;
  double budget = 0;
  double totalSpent = 0;

  String searchQuery = '';
  String selectedCategory = 'All';

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  double amountOf(Map<String, dynamic> expense) {
    return (expense['amount'] as num).toDouble();
  }

  Future<void> loadData() async {
    final cycleStart = await BudgetStorage.getSavedCycleStart();

    final loadedExpenses = await BudgetStorage.getExpenses(
      cycleStart: cycleStart,
    );

    final loadedCategories = await BudgetStorage.getCategories();
    final loadedSalary = await BudgetStorage.getSalary();
    final loadedBudget = await BudgetStorage.getBudget();

    if (!mounted) return;

    setState(() {
      expenses = loadedExpenses;
      categories = loadedCategories;
      salary = loadedSalary;
      budget = loadedBudget;

      totalSpent = expenses.fold(
        0.0,
        (sum, item) => sum + amountOf(item),
      );

      isLoading = false;

      if (![
        'All',
        ...categories.keys,
        ...expenses.map((e) => e['category'].toString()),
      ].contains(selectedCategory)) {
        selectedCategory = 'All';
      }
    });
  }

  double get remainingBudget => budget - totalSpent;

  double categorySpent(String category) {
    return expenses
        .where((e) => e['category'].toString() == category)
        .fold(0.0, (sum, e) => sum + amountOf(e));
  }

  double percentage(double spent, double limit) {
    if (limit <= 0) return 0;
    return spent / limit * 100;
  }

  Color statusColor(double spent, double limit) {
    if (limit <= 0) return Colors.white54;
    if (spent >= limit) return Colors.redAccent;
    if (spent >= limit * 0.8) return Colors.orangeAccent;
    return Colors.greenAccent;
  }

  String statusText(double spent, double limit) {
    if (limit <= 0) return 'No limit set';
    if (spent > limit) return 'Limit exceeded';
    if (spent == limit) return 'Limit reached';
    if (spent >= limit * 0.8) return 'Approaching limit';
    return 'Within budget';
  }

  Color categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Colors.orangeAccent;
      case 'travel':
        return cyan;
      case 'shopping':
        return purple;
      case 'loans':
        return Colors.redAccent;
      default:
        return Colors.greenAccent;
    }
  }

  String money(double amount) => '₹${amount.toStringAsFixed(2)}';

  String formatDate(String value) {
    final date = DateTime.parse(value);
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  List<Map<String, dynamic>> get filteredExpenses {
    return expenses.where((expense) {
      final title = expense['title'].toString().toLowerCase();
      final category = expense['category'].toString();

      final matchesSearch = title.contains(searchQuery.toLowerCase());
      final matchesCategory =
          selectedCategory == 'All' || category == selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  // Detect when an expense crosses a budget warning threshold.
  List<String> getThresholdMessages({
    required double oldTotal,
    required double newTotal,
    required Map<String, double> oldCategoryTotals,
    required Map<String, double> newCategoryTotals,
  }) {
    final messages = <String>[];

    void checkThresholds({
      required String name,
      required double oldSpent,
      required double newSpent,
      required double limit,
    }) {
      if (limit <= 0) return;

      if (oldSpent < limit * 0.8 && newSpent >= limit * 0.8) {
        messages.add(
          '$name has reached 80% of its limit. '
          'You have spent ${money(newSpent)} out of ${money(limit)}.',
        );
      }

      if (oldSpent < limit && newSpent >= limit) {
        messages.add(
          '$name budget limit has been reached or exceeded. '
          'You have spent ${money(newSpent)} against ${money(limit)}.',
        );
      }
    }

    checkThresholds(
      name: 'Monthly budget',
      oldSpent: oldTotal,
      newSpent: newTotal,
      limit: budget,
    );

    for (final category in categories.keys) {
      checkThresholds(
        name: category,
        oldSpent: oldCategoryTotals[category] ?? 0,
        newSpent: newCategoryTotals[category] ?? 0,
        limit: categories[category] ?? 0,
      );
    }

    return messages;
  }

  Future<void> showThresholdAlerts(List<String> messages) async {
    if (messages.isEmpty || !mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Budget Alert',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: messages.map((message) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  message,
                  style: const TextStyle(color: Colors.white70, height: 1.4),
                ),
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Got it', style: TextStyle(color: cyan)),
            ),
          ],
        );
      },
    );
  }

  // Add or edit an expense.
  Future<void> showExpenseDialog({Map<String, dynamic>? expense}) async {
    final isEditing = expense != null;

    final titleController = TextEditingController(
      text: isEditing ? expense['title'].toString() : '',
    );

    final amountController = TextEditingController(
      text: isEditing ? expense['amount'].toString() : '',
    );

    final categoryList = categories.keys.toList();

    if (categoryList.isEmpty) {
      categoryList.addAll(['Food', 'Travel', 'Shopping', 'Loans', 'Others']);
    }

    String selected = isEditing
        ? expense['category'].toString()
        : categoryList.first;

    if (!categoryList.contains(selected)) {
      categoryList.add(selected);
    }

    DateTime selectedDate = isEditing
        ? DateTime.parse(expense['date'])
        : DateTime.now();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              backgroundColor: cardColor,
              title: Text(
                isEditing ? 'Edit Expense' : 'Add Expense',
                style: const TextStyle(color: Colors.white),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Expense Name',
                        prefixIcon: Icon(Icons.edit, color: cyan),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Amount (₹)',
                        prefixIcon: Icon(Icons.currency_rupee, color: cyan),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selected,
                      dropdownColor: cardColor,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        prefixIcon: Icon(Icons.category, color: cyan),
                      ),
                      items: categoryList.map((category) {
                        return DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          updateDialog(() => selected = value);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Expense Date',
                        style: TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        formatDate(selectedDate.toIso8601String()),
                        style: const TextStyle(color: cyan),
                      ),
                      trailing: const Icon(Icons.calendar_month, color: cyan),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );

                        if (picked != null) {
                          updateDialog(() => selectedDate = picked);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: purple,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final title = titleController.text.trim();
                    final amount = double.tryParse(
                      amountController.text.trim(),
                    );

                    if (title.isEmpty || amount == null || amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Enter a valid name and amount'),
                        ),
                      );
                      return;
                    }

                    // Save previous spending totals.
                    final oldTotal = totalSpent;
                    final oldCategoryTotals = {
                      for (final category in categories.keys)
                        category: categorySpent(category),
                    };

                    if (isEditing) {
                      await BudgetStorage.updateExpense(
                        id: expense['id'].toString(),
                        title: title,
                        amount: amount,
                        category: selected,
                        date: selectedDate,
                      );
                    } else {
                      await BudgetStorage.addExpense(
                        title: title,
                        amount: amount,
                        category: selected,
                        date: selectedDate,
                      );
                    }

                    if (!dialogContext.mounted) return;
                    Navigator.pop(dialogContext);

                    await loadData();

                    final newCategoryTotals = {
                      for (final category in categories.keys)
                        category: categorySpent(category),
                    };

                    final messages = getThresholdMessages(
                      oldTotal: oldTotal,
                      newTotal: totalSpent,
                      oldCategoryTotals: oldCategoryTotals,
                      newCategoryTotals: newCategoryTotals,
                    );

                    await showThresholdAlerts(messages);
                  },
                  child: Text(isEditing ? 'Update' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    amountController.dispose();
  }

  // Delete an expense.
  Future<void> confirmDelete(Map<String, dynamic> expense) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: cardColor,
        title: const Text(
          'Delete Expense?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to delete this expense?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await BudgetStorage.deleteExpense(expense['id'].toString());
      await loadData();
    }
  }

  // Summary cards.
  Widget summaryCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.08), blurRadius: 12),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Persistent monthly budget status card.
  Widget monthlyBudgetCard() {
    final color = statusColor(totalSpent, budget);
    final used = percentage(totalSpent, budget);
    final progress = budget > 0
        ? (totalSpent / budget).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Monthly Budget Status',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              Icon(
                budget > 0 && totalSpent >= budget
                    ? Icons.warning_rounded
                    : budget > 0 && totalSpent >= budget * 0.8
                        ? Icons.error_outline
                        : Icons.verified_outlined,
                color: color,
              ),
            ],
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: progress,
            minHeight: 11,
            borderRadius: BorderRadius.circular(10),
            backgroundColor: Colors.white12,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${used.toStringAsFixed(1)}% used',
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
              ),
              Text(
                'Remaining: ${money(remainingBudget)}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            budget <= 0
                ? 'No monthly budget is configured.'
                : statusText(totalSpent, budget),
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
          if (budget > 0 && totalSpent >= budget)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'You have exceeded your budget by '
                '${money(totalSpent - budget)}.',
                style: const TextStyle(color: Colors.redAccent, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  // Persistent category budget cards.
  Widget categoryBudgetSection() {
    if (categories.isEmpty) {
      return const Text(
        'No category limits configured.',
        style: TextStyle(color: Colors.white54),
      );
    }

    return Column(
      children: categories.entries.map((entry) {
        final category = entry.key;
        final limit = entry.value;
        final spent = categorySpent(category);
        final color = statusColor(spent, limit);

        final progress = limit > 0
            ? (spent / limit).clamp(0.0, 1.0).toDouble()
            : 0.0;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      category,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${money(spent)} / ${money(limit)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                borderRadius: BorderRadius.circular(10),
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
              const SizedBox(height: 9),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    statusText(spent, limit),
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${percentage(spent, limit).toStringAsFixed(1)}%',
                    style: TextStyle(color: color, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // Individual expense card.
  Widget buildExpenseCard(Map<String, dynamic> expense) {
    final category = expense['category'].toString();
    final color = categoryColor(category);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(Icons.receipt_long, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense['title'].toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$category • ${formatDate(expense['date'].toString())}',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '- ${money(amountOf(expense))}',
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: cyan,
                      size: 20,
                    ),
                    onPressed: () => showExpenseDialog(expense: expense),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.redAccent,
                      size: 20,
                    ),
                    onPressed: () => confirmDelete(expense),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filterCategories = <String>{
      ...categories.keys,
      ...expenses.map((e) => e['category'].toString()),
    }.toList()
      ..sort();

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'BudgetFlow',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
        actions: [
          // Open the three-tab Spending Analytics screen.
          IconButton(
            icon: const Icon(Icons.analytics_outlined, color: cyan),
            tooltip: 'Spending Analytics',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AnalyticsScreen(),
                ),
              );
            },
          ),
          IconButton(
            onPressed: loadData,
            icon: const Icon(Icons.refresh, color: cyan),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showExpenseDialog(),
        backgroundColor: purple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: cyan))
          : RefreshIndicator(
              onRefresh: loadData,
              color: cyan,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  const Text(
                    'Welcome back!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Your financial overview',
                    style: TextStyle(color: Colors.white54),
                  ),
                  const SizedBox(height: 22),

                  Row(
                    children: [
                      summaryCard(
                        'Monthly Salary',
                        money(salary),
                        Icons.account_balance_wallet,
                        cyan,
                      ),
                      const SizedBox(width: 12),
                      summaryCard(
                        'Monthly Budget',
                        money(budget),
                        Icons.savings,
                        purple,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      summaryCard(
                        'Total Spent',
                        money(totalSpent),
                        Icons.trending_down,
                        Colors.orangeAccent,
                      ),
                      const SizedBox(width: 12),
                      summaryCard(
                        'Remaining',
                        money(remainingBudget),
                        Icons.account_balance,
                        Colors.greenAccent,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  monthlyBudgetCard(),

                  const SizedBox(height: 26),

                  const Text(
                    'Category Budget Tracking',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),

                  categoryBudgetSection(),

                  const SizedBox(height: 26),

                  const Text(
                    'Transactions',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),

                  TextField(
                    style: const TextStyle(color: Colors.white),
                    onChanged: (value) {
                      setState(() => searchQuery = value);
                    },
                    decoration: InputDecoration(
                      hintText: 'Search expenses...',
                      hintStyle: const TextStyle(color: Colors.white38),
                      prefixIcon: const Icon(Icons.search, color: cyan),
                      filled: true,
                      fillColor: cardColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    dropdownColor: cardColor,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Filter by category',
                      labelStyle: const TextStyle(color: Colors.white60),
                      filled: true,
                      fillColor: cardColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: ['All', ...filterCategories].map((category) {
                      return DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => selectedCategory = value);
                      }
                    },
                  ),

                  const SizedBox(height: 18),

                  if (filteredExpenses.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.receipt_long,
                              color: Colors.white30,
                              size: 48,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'No expenses found',
                              style: TextStyle(color: Colors.white54),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...filteredExpenses.map(buildExpenseCard),

                  const SizedBox(height: 80),
                ],
              ),
            ),
    );
  }
}
