import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/features/auth/domain/restaurant_model.dart';
import 'package:food_user_application/features/registration/domain/registration_form_data.dart';
import 'package:food_user_application/features/restaurant_profile/presentation/widgets/edit_field_sheet.dart';

void main() {
  test('only changed compliance values are checked', () {
    // Nothing about an old bad GST/PAN is passed, so FSSAI alone can change.
    expect(complianceEditError(fssai: '12345678901234'), isNull);
    expect(complianceEditError(fssai: '123'), contains('14 digits'));
    expect(complianceEditError(fssai: ''), contains('14 digits'));
    expect(complianceEditError(pan: 'AYCPT3344A'), isNull);
    expect(complianceEditError(pan: 'AYCPT'), contains('PAN'));
    expect(complianceEditError(gst: 'X'), contains('GSTIN'));
    expect(
      complianceEditError(gstSwitchedOn: true, gstDetailsComplete: false),
      contains('required'),
    );
  });

  test('pending fields come from the staged changes', () {
    final r = RestaurantModel.fromJson({
      'fssaiNumber': '1',
      'pendingProfileChanges': {
        'hasPendingUpdate': true,
        'proposed': {'fssaiNumber': '2'},
      },
    });
    expect(r.fssaiNumber, '2');
    expect(r.pendingFields, {'fssaiNumber'});
    expect(r.withFssai(null).pendingFields, {'fssaiNumber'});
  });

  testWidgets('sheet shows errors inside, then saves only what changed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final saves = <Map<String, dynamic>>[];
    var fail = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showEditFieldSheet(
                context: context,
                title: 'Edit',
                fields: [
                  const EditFieldSpec(
                    key: 'name',
                    label: 'Name',
                    initialValue: 'deepak',
                    required: true,
                  ),
                  const EditFieldSpec(
                    key: 'upiId',
                    label: 'UPI ID',
                    initialValue: '',
                  ),
                  const EditFieldSpec.options(
                    key: 'cuisines',
                    label: 'Cuisines',
                    options: cuisineOptions,
                    initialSelection: ['Chinese'],
                    maxSelected: maxCuisines,
                  ),
                ],
                onSave: (changed) async {
                  if (fail) throw Exception('server');
                  saves.add(changed);
                },
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('You have not changed anything yet.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Name is required'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'ravi');
    await tester.tap(find.text('Cafe'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    // Failed save: still open, typed text kept.
    expect(find.byType(SheetErrorText), findsOneWidget);
    expect(find.text('ravi'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('ravi'), findsNothing);
    expect(saves.single, {
      'name': 'ravi',
      'cuisines': ['Chinese', 'Cafe'],
    });
  });
}
