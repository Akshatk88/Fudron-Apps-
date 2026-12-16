import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/features/registration/domain/registration_form_data.dart';
import 'package:food_user_application/features/zones/domain/zone_model.dart';

ZoneModel area(String id) => ZoneModel.fromJson({
  '_id': id,
  'name': 'Vijay Nagar',
  'coordinates': [
    {'latitude': 22.0, 'longitude': 75.0},
    {'latitude': 22.0, 'longitude': 76.0},
    {'latitude': 23.0, 'longitude': 76.0},
    {'latitude': 23.0, 'longitude': 75.0},
  ],
});

void main() {
  test('reads the server polygon', () {
    expect(area('a').points.length, 4);
  });

  test('a selected area never restricts the pin', () {
    List<String> errors(String areaId) =>
        (RegistrationFormData()
              ..latitude = 24
              ..longitude = 75.5
              ..serviceAreas = [area('a')]
              ..serviceAreaId = areaId)
            .errorsForStep(0);
    expect(errors('a'), errors(''));
  });

  test('sent with step 1 and survives the draft', () async {
    final form = RegistrationFormData()..serviceAreaId = 'a';
    final fields = Map.fromEntries((await form.stepFormData(1)).fields);
    expect(fields['serviceAreaId'], 'a');
    final restored = RegistrationFormData()..applyDraft(form.toDraftJson(0));
    expect(restored.serviceAreaId, 'a');
  });

  test('server draft accepts a plain or populated id', () {
    for (final v in [
      'a',
      {'_id': 'a', 'name': 'x'},
    ]) {
      final form = RegistrationFormData()
        ..applyServerDraft({'zoneId': 'z', 'serviceAreaId': v});
      expect(form.serviceAreaId, 'a');
    }
  });
}
