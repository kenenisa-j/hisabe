import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/budget_repository.dart';
import '../../domain/models/budget.dart';

final budgetsProvider = FutureProvider.autoDispose<List<Budget>>((ref) async {
  final repository = ref.watch(budgetRepositoryProvider);
  try {
    return await repository.getBudgets();
  } catch (_) {
    return [];
  }
});
