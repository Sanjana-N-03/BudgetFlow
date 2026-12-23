
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../services/budget_storage.dart';

const Color bgColor = Color(0xFF080B18);
const Color cardColor = Color(0xFF151B30);
const Color cyanColor = Color(0xFF00E5FF);
const Color purpleColor = Color(0xFF9B5CFF);

const List<Color> chartColors = [
  Color(0xFF00E5FF),
  Color(0xFF9B5CFF),
  Color(0xFFFF4D9D),
  Color(0xFFFFB84D),
  Color(0xFF52E0A0),
  Color(0xFF6485FF),
  Color(0xFFFF6B6B),
  Color(0xFFB8E986),
  Color(0xFFE0A3FF),
  Color(0xFFFFE066),
  Color(0xFF66D9EF),
  Color(0xFFFF9F80),
];

const List<String> monthNames = [
  'January', 'February', 'March', 'April',
  'May', 'June', 'July', 'August',
  'September', 'October', 'November', 'December'
];

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  List<Map<String, dynamic>> expenses = [];

  bool isLoading = true;
  int selectedYear = DateTime.now().year;
  int selectedMonth = DateTime.now().month;

  @override
  void initState() {
    super.initState();
    loadExpenses();
  }

  Future<void> loadExpenses() async {
    final data = await BudgetStorage.getExpenses();

    if (!mounted) return;

    setState(() {
      expenses = data;
      isLoading = false;

      if (expenses.isNotEmpty) {
        final dates = expenses
            .map((e) => DateTime.tryParse(e['date'].toString()))
            .whereType<DateTime>()
            .toList();

        if (dates.isNotEmpty) {
          dates.sort((a, b) => b.compareTo(a));
          selectedYear = dates.first.year;
          selectedMonth = dates.first.month;
        }
      }
    });
  }

  double amountOf(Map<String, dynamic> expense) {
    return (expense['amount'] as num?)?.toDouble() ?? 0;
  }

  DateTime? dateOf(Map<String, dynamic> expense) {
    return DateTime.tryParse(expense['date'].toString());
  }

  String money(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  List<int> get availableYears {
    final years = expenses
        .map(dateOf)
        .whereType<DateTime>()
        .map((date) => date.year)
        .toSet()
        .toList();

    if (!years.contains(DateTime.now().year)) {
      years.add(DateTime.now().year);
    }

    years.sort((a, b) => b.compareTo(a));
    return years;
  }

  Map<int, double> monthlyTotals() {
    final totals = <int, double>{};

    for (int month = 1; month <= 12; month++) {
      totals[month] = 0;
    }

    for (final expense in expenses) {
      final date = dateOf(expense);

      if (date != null && date.year == selectedYear) {
        totals[date.month] =
            (totals[date.month] ?? 0) + amountOf(expense);
      }
    }

    return totals;
  }

  Map<int, double> yearlyTotals() {
    final totals = <int, double>{};

    for (final expense in expenses) {
      final date = dateOf(expense);

      if (date != null) {
        totals[date.year] =
            (totals[date.year] ?? 0) + amountOf(expense);
      }
    }

    return totals;
  }

  Map<String, double> categoryTotals() {
    final totals = <String, double>{};

    for (final expense in expenses) {
      final date = dateOf(expense);

      if (date != null &&
          date.year == selectedYear &&
          date.month == selectedMonth) {
        final category =
            expense['category']?.toString() ?? 'Others';

        totals[category] =
            (totals[category] ?? 0) + amountOf(expense);
      }
    }

    return totals;
  }

  List<Map<String, dynamic>> expensesForMonth(
      int year, int month) {
    return expenses.where((expense) {
      final date = dateOf(expense);
      return date != null &&
          date.year == year &&
          date.month == month;
    }).toList();
  }

  Widget buildYearDropdown() {
    final years = availableYears;

    return DropdownButton<int>(
      value: years.contains(selectedYear)
          ? selectedYear
          : years.first,
      dropdownColor: cardColor,
      style: const TextStyle(color: Colors.white),
      underline: const SizedBox(),
      items: years.map((year) {
        return DropdownMenuItem(
          value: year,
          child: Text(year.toString()),
        );
      }).toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() => selectedYear = value);
        }
      },
    );
  }

  Widget buildMonthDropdown() {
    return DropdownButton<int>(
      value: selectedMonth,
      dropdownColor: cardColor,
      style: const TextStyle(color: Colors.white),
      underline: const SizedBox(),
      items: List.generate(12, (index) {
        return DropdownMenuItem(
          value: index + 1,
          child: Text(monthNames[index]),
        );
      }),
      onChanged: (value) {
        if (value != null) {
          setState(() => selectedMonth = value);
        }
      },
    );
  }

  Widget summaryCard(String title, String value,
      {Color color = cyanColor}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildPieSection(
    Map<String, double> totals, {
    required String title,
    required String subtitle,
    required String selectedLabel,
    required ValueChanged<String> onSelected,
  }) {
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final nonZeroEntries =
        entries.where((entry) => entry.value > 0).toList();

    final total = nonZeroEntries.fold<double>(
      0,
      (sum, entry) => sum + entry.value,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              )),
          const SizedBox(height: 5),
          Text(subtitle,
              style: const TextStyle(color: Colors.white54)),
          const SizedBox(height: 20),

          if (nonZeroEntries.isEmpty)
            const SizedBox(
              height: 180,
              child: Center(
                child: Text(
                  'No spending data available',
                  style: TextStyle(color: Colors.white54),
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 220,
              child: InteractivePieChart(
                entries: nonZeroEntries,
                onTap: (index) {
                  onSelected(nonZeroEntries[index].key);
                },
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Text(
                'Total: ${money(total)}',
                style: const TextStyle(
                  color: cyanColor,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Divider(color: Colors.white12, height: 28),
            ...List.generate(nonZeroEntries.length, (index) {
              final entry = nonZeroEntries[index];
              final percentage =
                  total == 0 ? 0 : entry.value / total * 100;

              return InkWell(
                onTap: () => onSelected(entry.key),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: chartColors[index %
                              chartColors.length],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(entry.key,
                            style: const TextStyle(
                                color: Colors.white)),
                      ),
                      Text(
                        '${percentage.toStringAsFixed(1)}%',
                        style: const TextStyle(
                            color: Colors.white70),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        money(entry.value),
                        style: const TextStyle(
                          color: cyanColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],

          if (selectedLabel.isNotEmpty) ...[
            const Divider(color: Colors.white12, height: 28),
            Text(
              'Selected: $selectedLabel',
              style: const TextStyle(
                color: purpleColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget buildMonthlyTab() {
    final totals = monthlyTotals();
    final selectedTotal = totals[selectedMonth] ?? 0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Select year',
                style: TextStyle(color: Colors.white70)),
            buildYearDropdown(),
          ],
        ),
        const SizedBox(height: 12),
        summaryCard(
          'Total spending in $selectedYear',
          money(totals.values.fold(0, (a, b) => a + b)),
        ),
        const SizedBox(height: 16),
        buildPieSection(
          totals.map((key, value) =>
              MapEntry(monthNames[key - 1], value)),
          title: 'Monthly Spending',
          subtitle: 'Tap a month to see its details',
          selectedLabel: '',
          onSelected: (monthName) {
            setState(() {
              selectedMonth = monthNames.indexOf(monthName) + 1;
            });
          },
        ),
        const SizedBox(height: 16),
        summaryCard(
          '${monthNames[selectedMonth - 1]} $selectedYear',
          money(selectedTotal),
          color: purpleColor,
        ),
        const SizedBox(height: 16),
        buildMonthlyBreakdown(selectedYear, selectedMonth),
      ],
    );
  }

  Widget buildYearlyTab() {
    final totals = yearlyTotals();
    final total = totals.values.fold<double>(0, (a, b) => a + b);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        summaryCard('All-time spending', money(total)),
        const SizedBox(height: 16),
        buildPieSection(
          totals.map((key, value) =>
              MapEntry(key.toString(), value)),
          title: 'Yearly Spending',
          subtitle: 'Tap a year to see its monthly breakdown',
          selectedLabel: '',
          onSelected: (year) {
            setState(() {
              selectedYear = int.parse(year);
            });
          },
        ),
        const SizedBox(height: 16),
        summaryCard(
          'Selected year: $selectedYear',
          money(totals[selectedYear] ?? 0),
          color: purpleColor,
        ),
        const SizedBox(height: 16),
        const Text(
          'Monthly breakdown',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        ...List.generate(12, (index) {
          final month = index + 1;
          final amount = expensesForMonth(
            selectedYear,
            month,
          ).fold<double>(
            0,
            (sum, expense) => sum + amountOf(expense),
          );

          return breakdownRow(
            monthNames[index],
            amount,
            chartColors[index % chartColors.length],
          );
        }),
      ],
    );
  }

  Widget buildCategoriesTab() {
    final totals = categoryTotals();
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final total = entries.fold<double>(
      0,
      (sum, entry) => sum + entry.value,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Category Spending',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            buildMonthDropdown(),
            buildYearDropdown(),
          ],
        ),
        const SizedBox(height: 12),
        summaryCard(
          'Total spending',
          money(total),
        ),
        const SizedBox(height: 20),
        if (entries.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(30),
              child: Text(
                'No expenses for this month.',
                style: TextStyle(color: Colors.white54),
              ),
            ),
          )
        else
          ...List.generate(entries.length, (index) {
            final entry = entries[index];
            final percentage =
                total == 0 ? 0 : entry.value / total;

            return Container(
              margin: const EdgeInsets.only(bottom: 13),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        '#${index + 1}',
                        style: const TextStyle(
                          color: purpleColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          entry.key,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        money(entry.value),
                        style: const TextStyle(
                          color: cyanColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: percentage.clamp(0.0, 1.0).toDouble(),
                      minHeight: 8,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation(
                        chartColors[index % chartColors.length],
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${(percentage * 100).toStringAsFixed(1)}% of spending',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget buildMonthlyBreakdown(int year, int month) {
    final items = expensesForMonth(year, month);

    final categories = <String, double>{};

    for (final expense in items) {
      final category =
          expense['category']?.toString() ?? 'Others';

      categories[category] =
          (categories[category] ?? 0) + amountOf(expense);
    }

    final sorted = categories.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${monthNames[month - 1]} category breakdown',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 12),
          if (sorted.isEmpty)
            const Text(
              'No expenses recorded.',
              style: TextStyle(color: Colors.white54),
            )
          else
            ...sorted.map((entry) => breakdownRow(
                  entry.key,
                  entry.value,
                  purpleColor,
                )),
        ],
      ),
    );
  }

  Widget breakdownRow(String title, double amount, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: const TextStyle(color: Colors.white70)),
          ),
          Text(
            money(amount),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: bgColor,
          title: const Text(
            'Spending Analytics',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            IconButton(
              onPressed: loadExpenses,
              icon: const Icon(Icons.refresh, color: cyanColor),
              tooltip: 'Refresh analytics',
            ),
          ],
          bottom: const TabBar(
            indicatorColor: cyanColor,
            labelColor: cyanColor,
            unselectedLabelColor: Colors.white54,
            tabs: [
              Tab(text: 'Monthly'),
              Tab(text: 'Yearly'),
              Tab(text: 'Categories'),
            ],
          ),
        ),
        body: isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: cyanColor,
                ),
              )
            : expenses.isEmpty
                ? const Center(
                    child: Text(
                      'Add expenses to view your analytics.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  )
                : TabBarView(
                    children: [
                      buildMonthlyTab(),
                      buildYearlyTab(),
                      buildCategoriesTab(),
                    ],
                  ),
      ),
    );
  }
}

class InteractivePieChart extends StatelessWidget {
  final List<MapEntry<String, double>> entries;
  final ValueChanged<int> onTap;

  const InteractivePieChart({
    super.key,
    required this.entries,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapUp: (details) {
        final box = context.findRenderObject() as RenderBox;
        final localPosition =
            box.globalToLocal(details.globalPosition);

        final center = Offset(
          box.size.width / 2,
          box.size.height / 2,
        );

        final dx = localPosition.dx - center.dx;
        final dy = localPosition.dy - center.dy;

        if (math.sqrt(dx * dx + dy * dy) > 115) return;

        double angle = math.atan2(dy, dx) + math.pi / 2;
        if (angle < 0) angle += 2 * math.pi;

        final total = entries.fold<double>(
          0,
          (sum, entry) => sum + entry.value,
        );

        double currentAngle = 0;

        for (int i = 0; i < entries.length; i++) {
          final sweep = entries[i].value / total * 2 * math.pi;

          if (angle >= currentAngle &&
              angle < currentAngle + sweep) {
            onTap(i);
            return;
          }

          currentAngle += sweep;
        }
      },
      child: CustomPaint(
        size: const Size(double.infinity, 220),
        painter: PieChartPainter(entries),
      ),
    );
  }
}

class PieChartPainter extends CustomPainter {
  final List<MapEntry<String, double>> entries;

  PieChartPainter(this.entries);

  @override
  void paint(Canvas canvas, Size size) {
    final total = entries.fold<double>(
      0,
      (sum, entry) => sum + entry.value,
    );

    if (total <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width / 2, size.height / 2) - 8;

    double startAngle = -math.pi / 2;

    for (int i = 0; i < entries.length; i++) {
      final sweepAngle =
          entries[i].value / total * 2 * math.pi;

      final paint = Paint()
        ..color = chartColors[i % chartColors.length]
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      startAngle += sweepAngle;
    }

    final centerPaint = Paint()
      ..color = cardColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius * 0.48, centerPaint);

    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'SPENDING',
        style: TextStyle(
          color: Colors.white70,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        center.dx - textPainter.width / 2,
        center.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant PieChartPainter oldDelegate) {
    return oldDelegate.entries != entries;
  }
}
