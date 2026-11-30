class TransactionFormValidator {
  /// Validates transaction amount input string
  static String? validateAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter an amount';
    }
    final numericAmount = double.tryParse(value.trim());
    if (numericAmount == null) {
      return 'Please enter a valid numeric value';
    }
    if (numericAmount <= 0) {
      return 'Amount must be greater than zero';
    }
    if (numericAmount > 1000000000) {
      return 'Amount exceeds maximum allowable transaction limit';
    }
    return null;
  }

  /// Validates account selection
  static String? validateAccount(
    String? accountId,
    List<String> availableAccountIds,
  ) {
    if (accountId == null || accountId.trim().isEmpty) {
      return 'Please select an account';
    }
    if (!availableAccountIds.contains(accountId)) {
      return 'Selected account is no longer valid or accessible';
    }
    return null;
  }

  /// Validates category field
  static String? validateCategory(String? category) {
    if (category == null || category.trim().isEmpty) {
      return 'Please select or enter a category';
    }
    return null;
  }
}
