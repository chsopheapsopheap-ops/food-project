import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'storage_service.dart';

/// Stock and expense records used by the admin tools.
/// (KH) កំណត់ត្រាស្តុក និងចំណាយសម្រាប់ឧបករណ៍ admin។
class StockItem {
  final String id;
  final String name;
  final double quantity;
  final String unit;
  final double lowStockAt;

  const StockItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.lowStockAt,
  });

  bool get isLow => quantity <= lowStockAt;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'quantity': quantity,
    'unit': unit,
    'lowStockAt': lowStockAt,
  };

  factory StockItem.fromMap(Map<String, dynamic> map) => StockItem(
    id: map['id'] as String? ?? '',
    name: map['name'] as String? ?? '',
    quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
    unit: map['unit'] as String? ?? 'pcs',
    lowStockAt: (map['lowStockAt'] as num?)?.toDouble() ?? 0,
  );
}

class ExpenseRecord {
  final String id;
  final String title;
  final double amount;
  final DateTime createdAt;

  const ExpenseRecord({
    required this.id,
    required this.title,
    required this.amount,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'amount': amount,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ExpenseRecord.fromMap(Map<String, dynamic> map) => ExpenseRecord(
    id: map['id'] as String? ?? '',
    title: map['title'] as String? ?? '',
    amount: (map['amount'] as num?)?.toDouble() ?? 0,
    createdAt:
        DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}

/// Local persistence for admin-managed stock and shop expenses.
/// (KH) រក្សាទុកស្តុក និងចំណាយហាងដែល admin គ្រប់គ្រងក្នុងឧបករណ៍។
class AdminDataService extends ChangeNotifier {
  AdminDataService._();

  static final AdminDataService instance = AdminDataService._();

  static const _stockKey = 'khmer_eats_admin_stock';
  static const _expensesKey = 'khmer_eats_admin_expenses';

  final List<StockItem> _stock = [];
  final List<ExpenseRecord> _expenses = [];

  List<StockItem> get stock => List.unmodifiable(_stock);
  List<ExpenseRecord> get expenses => List.unmodifiable(_expenses);
  double get totalExpenses =>
      _expenses.fold(0, (total, expense) => total + expense.amount);

  /// Notifies listeners after the current frame so rebuilds never happen
  /// during a build phase or while a dialog route is being torn down
  /// (which would trigger the `_dependents.isEmpty` framework assertion).
  /// (KH) ជូនដំណឹងដល់អ្នកស្តាប់បន្ទាប់ពី frame បច្ចុប្បន្ន
  /// ដើម្បីកុំឱ្យការ rebuild កើតឡើងខណៈកំពុង build ឬកំពុងបិទ dialog។
  void _safeNotify() {
    final binding = WidgetsBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.idle) {
      // No frame in progress — notify on the next event-loop tick so any
      // in-flight route disposal finishes first.
      Future<void>.delayed(Duration.zero, () {
        if (hasListeners) notifyListeners();
      });
    } else {
      binding.addPostFrameCallback((_) {
        if (hasListeners) notifyListeners();
      });
    }
  }

  Future<void> load() async {
    final storage = StorageService.instance;
    _stock
      ..clear()
      ..addAll((await storage.readRows(_stockKey)).map(StockItem.fromMap));
    _expenses
      ..clear()
      ..addAll(
        (await storage.readRows(_expensesKey)).map(ExpenseRecord.fromMap),
      );
  }

  Future<void> saveStockItem(StockItem item) async {
    final index = _stock.indexWhere((existing) => existing.id == item.id);
    if (index < 0) {
      _stock.add(item);
    } else {
      _stock[index] = item;
    }
    await StorageService.instance.writeRows(
      _stockKey,
      _stock.map((entry) => entry.toMap()).toList(),
    );
    _safeNotify();
  }

  Future<void> deleteStockItem(String id) async {
    _stock.removeWhere((item) => item.id == id);
    await StorageService.instance.writeRows(
      _stockKey,
      _stock.map((entry) => entry.toMap()).toList(),
    );
    _safeNotify();
  }

  Future<void> addExpense(String title, double amount) async {
    _expenses.insert(
      0,
      ExpenseRecord(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        amount: amount,
        createdAt: DateTime.now(),
      ),
    );
    await StorageService.instance.writeRows(
      _expensesKey,
      _expenses.map((entry) => entry.toMap()).toList(),
    );
    _safeNotify();
  }

  Future<void> deleteExpense(String id) async {
    _expenses.removeWhere((expense) => expense.id == id);
    await StorageService.instance.writeRows(
      _expensesKey,
      _expenses.map((entry) => entry.toMap()).toList(),
    );
    _safeNotify();
  }
}
