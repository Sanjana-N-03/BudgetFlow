
import 'package:flutter/material.dart';
import '../services/budget_storage.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final salaryController = TextEditingController();
  final budgetController = TextEditingController();

  int salaryDay = 1;

  final categories = [
    'Food',
    'Shopping',
    'Loans',
    'Travel',
    'Health',
    'Groceries',
    'Others',
  ];

  final Map<String, TextEditingController> limitControllers = {};

  final Color cyan = const Color(0xFF00D9E8);
  final Color violet = const Color(0xFFA78BFA);

  @override
  void initState() {
    super.initState();

    for (final category in categories) {
      limitControllers[category] = TextEditingController();
    }
  }

  double get savings {
    final salary = double.tryParse(salaryController.text) ?? 0;
    final budget = double.tryParse(budgetController.text) ?? 0;
    return salary - budget;
  }

  double get totalCategoryLimit {
    return limitControllers.values.fold(
      0,
      (total, controller) =>
          total + (double.tryParse(controller.text) ?? 0),
    );
  }

  String get ordinal {
    if (salaryDay >= 11 && salaryDay <= 13) return 'th';

    switch (salaryDay % 10) {
      case 1:
        return 'st';
      case 2:
        return 'nd';
      case 3:
        return 'rd';
      default:
        return 'th';
    }
  }

  String formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  InputDecoration decoration(String label) {
    return InputDecoration(
      labelText: label,
      prefixText: '₹ ',
      filled: true,
      fillColor: const Color(0xFF151D30),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: cyan),
      ),
    );
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget amountField(
    String label,
    TextEditingController controller,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
        ),
        onChanged: (_) => setState(() {}),
        decoration: decoration(label),
      ),
    );
  }

  Future<void> saveSetup() async {
    final salary = double.tryParse(salaryController.text);
    final budget = double.tryParse(budgetController.text);

    if (salary == null || budget == null ||
        salary <= 0 || budget <= 0) {
      showMessage('Enter a valid salary and spending budget.');
      return;
    }

    if (budget > salary) {
      showMessage('Spending budget cannot exceed your salary.');
      return;
    }

    final limits = <String, double>{};

    for (final category in categories) {
      final value =
          double.tryParse(limitControllers[category]!.text) ?? 0;

      if (value < 0) {
        showMessage('Category limits cannot be negative.');
        return;
      }

      limits[category] = value;
    }

    if (totalCategoryLimit > budget) {
      showMessage(
        'Total category limits cannot exceed your spending budget.',
      );
      return;
    }

    await BudgetStorage.saveBudget(
      salary: salary,
      budget: budget,
      salaryDay: salaryDay,
      categories: limits,
    );

    if (!mounted) return;

    Navigator.pushReplacementNamed(context, '/home');
  }

  @override
  void dispose() {
    salaryController.dispose();
    budgetController.dispose();

    for (final controller in limitControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cycleStart =
        BudgetStorage.getCurrentCycleStart(salaryDay);
    final cycleEnd =
        BudgetStorage.getCycleEnd(cycleStart, salaryDay);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Set Up BudgetFlow'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Take control of your money.',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: cyan,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Set your salary cycle, monthly income and spending limits.',
                style: TextStyle(color: Colors.white70),
              ),

              const SizedBox(height: 25),

              const Text(
                'SALARY PAYMENT DATE',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF151D30),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: salaryDay,
                    isExpanded: true,
                    dropdownColor: const Color(0xFF151D30),
                    style: const TextStyle(color: Colors.white),
                    items: List.generate(
                      31,
                      (index) {
                        final day = index + 1;

                        String suffix;
                        if (day >= 11 && day <= 13) {
                          suffix = 'th';
                        } else if (day % 10 == 1) {
                          suffix = 'st';
                        } else if (day % 10 == 2) {
                          suffix = 'nd';
                        } else if (day % 10 == 3) {
                          suffix = 'rd';
                        } else {
                          suffix = 'th';
                        }

                        return DropdownMenuItem(
                          value: day,
                          child: Text('$day$suffix of every month'),
                        );
                      },
                    ),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          salaryDay = value;
                        });
                      }
                    },
                  ),
                ),
              ),

              const SizedBox(height: 10),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color(0xFF151D30),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: violet.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOUR SALARY CYCLE',
                      style: TextStyle(
                        color: violet,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${formatDate(cycleStart)} - ${formatDate(cycleEnd)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'If a month does not have your salary date, '
                      'the last day of that month will be used.',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              const Text(
                'MONTHLY INCOME',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              amountField('Monthly Salary', salaryController),

              const Text(
                'MONTHLY SPENDING BUDGET',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              amountField(
                'Amount available for spending',
                budgetController,
              ),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                margin: const EdgeInsets.only(bottom: 25),
                decoration: BoxDecoration(
                  color: const Color(0xFF151D30),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: violet.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PLANNED MONTHLY SAVINGS',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '₹ ${savings.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: violet,
                      ),
                    ),
                    const Text(
                      'Salary minus spending budget',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white54,
                      ),
                    ),
                  ],
                ),
              ),

              const Text(
                'CATEGORY SPENDING LIMITS',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Set how much you plan to spend in each category.',
                style: TextStyle(color: Colors.white54),
              ),
              const SizedBox(height: 16),

              ...categories.map(
                (category) => amountField(
                  '$category Limit',
                  limitControllers[category]!,
                ),
              ),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF151D30),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total category limits',
                      style: TextStyle(color: Colors.white70),
                    ),
                    Text(
                      '₹ ${totalCategoryLimit.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: totalCategoryLimit >
                                (double.tryParse(budgetController.text) ?? 0)
                            ? Colors.redAccent
                            : cyan,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: saveSetup,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cyan,
                    foregroundColor: const Color(0xFF080C19),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'SAVE AND CONTINUE',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
