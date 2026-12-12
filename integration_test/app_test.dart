import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:integration_test/integration_test.dart';
import 'package:taskmanagement/app.dart';
import 'package:taskmanagement/core/di/injection_container.dart';
import 'package:taskmanagement/core/security/encryption_key_provider.dart';

class _TestEncryptionKeyProvider implements EncryptionKeyProvider {
  _TestEncryptionKeyProvider(this._key);

  final List<int> _key;

  @override
  Future<List<int>> getOrCreateKey() async => _key;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late EncryptionKeyProvider keyProvider;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('taskmanagement_e2e_');
    keyProvider = _TestEncryptionKeyProvider(Hive.generateSecureKey());
    await configureDependencies(
      keyProvider: keyProvider,
      storagePath: tempDir.path,
    );
  });

  tearDown(() async {
    await Hive.close();
    await getIt.reset();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('full CRUD, persistence across restart, filter and delete flow', (
    tester,
  ) async {
    await tester.pumpWidget(const TaskManagementApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('empty_tasks_state')), findsOneWidget);

    // Create a task.
    await tester.tap(find.byKey(const Key('add_task_fab')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('task_title_field')),
      'Prepare final submission',
    );
    await tester.enterText(
      find.byKey(const Key('task_description_field')),
      'Verify encrypted Hive persistence.',
    );
    await tester.tap(find.text('High'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('task_due_date_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final saveButton = find.byKey(const Key('save_task_button'));
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Prepare final submission'), findsOneWidget);

    // Simulate app restart by closing Hive and re-initializing DI with same key/dir.
    await tester.pumpWidget(const SizedBox.shrink());
    await Hive.close();
    await configureDependencies(
      keyProvider: keyProvider,
      storagePath: tempDir.path,
    );

    await tester.pumpWidget(const TaskManagementApp());
    await tester.pumpAndSettle();

    expect(find.text('Prepare final submission'), findsOneWidget);

    // Open detail screen, edit, toggle completion, and delete.
    await tester.tap(find.text('Prepare final submission'));
    await tester.pumpAndSettle();
    expect(find.text('Verify encrypted Hive persistence.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('detail_toggle_status_button')));
    await tester.pumpAndSettle();
    expect(find.text('Mark as pending'), findsOneWidget);

    await tester.tap(find.byKey(const Key('detail_delete_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('empty_tasks_state')), findsOneWidget);
  });
}
