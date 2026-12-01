import 'dart:convert';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:expense_tracker_flutter/core/db/database.dart';
import 'package:expense_tracker_flutter/core/db/tables.dart';
import 'package:expense_tracker_flutter/features/people/data/ledger_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('editing a local person movement updates the balance and the queued copy', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final repo = LedgerRepository(db);
    final pid = await db.into(db.people).insert(PeopleCompanion.insert(name: 'أحمد'));
    final id = await repo.createEntry(
      personId: pid,
      kind: LedgerKind.advance,
      direction: LedgerDirection.gave,
      amount: 2500,
      date: DateTime(2026, 11, 1),
      signedIn: false,
    );

    final e = (await repo.entryById(id))!;
    expect(LedgerRepository.canEdit(e), isTrue);

    await repo.updateEntry(
      id,
      direction: LedgerDirection.received,
      amount: 300,
      date: DateTime(2026, 11, 2),
      description: 'تصحيح',
      paymentMethod: 'كاش',
    );
    final lines = await repo.watchStatement(pid).first;
    expect(lines.single.entry.amount, 300);
    expect(lines.single.runningBalance, -300);
    final payload = jsonDecode((await db.select(db.ledgerOutbox).getSingle()).payload) as Map<String, dynamic>;
    expect((payload['amount'], payload['direction'], payload['date'], payload['description']), (300, 'RECEIVED', '2026-11-02', 'تصحيح'));

    // Once sent to the server (no longer queued) it is locked.
    await (db.update(db.ledgerEntries)..where((x) => x.entryId.equals(id))).write(const LedgerEntriesCompanion(queued: Value(false)));
    expect(LedgerRepository.canEdit((await repo.entryById(id))!), isFalse);
    await expectLater(repo.updateEntry(id, direction: LedgerDirection.gave, amount: 1, date: DateTime(2026, 11, 3)), throwsStateError);
    await db.close();
  });
}
