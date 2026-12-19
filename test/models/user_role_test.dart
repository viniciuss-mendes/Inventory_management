import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/user_role.dart';

void main() {
  group('UserRole.fromLabel', () {
    test('parses the labels stored in Firestore', () {
      expect(UserRole.fromLabel('Administrador'), UserRole.admin);
      expect(UserRole.fromLabel('Funcionário'), UserRole.employee);
      expect(UserRole.fromLabel('Aguardando permissão'), UserRole.pending);
    });

    test('falls back to pending for unknown or missing values', () {
      expect(UserRole.fromLabel(null), UserRole.pending);
      expect(UserRole.fromLabel('root'), UserRole.pending);
    });
  });

  group('permissions', () {
    test('pending users can do nothing', () {
      expect(UserRole.pending.canManageStock, isFalse);
      expect(UserRole.pending.canManageUsers, isFalse);
    });

    test('employees manage stock but not users', () {
      expect(UserRole.employee.canManageStock, isTrue);
      expect(UserRole.employee.canManageUsers, isFalse);
    });

    test('admins manage stock and users', () {
      expect(UserRole.admin.canManageStock, isTrue);
      expect(UserRole.admin.canManageUsers, isTrue);
    });
  });
}
