import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/features/registration/domain/registration_form_data.dart';

void main() {
  String? err(String v) => RegistrationFormData.estimatedDeliveryTimeError(v);

  test('valid estimates pass', () {
    expect(err('25-30 mins'), isNull);
    expect(err('10 mins'), isNull);
    expect(err('45'), isNull);
    expect(err('10-15'), isNull);
  });

  test('empty, no number, under 10 and backwards ranges fail', () {
    expect(err(''), contains('required'));
    expect(err('quick'), contains('minutes'));
    expect(err('5 mins'), contains('at least 10'));
    expect(err('8-12 mins'), contains('at least 10'));
    expect(err('30-20 mins'), contains('second time'));
  });

  group('compliance (Outlet info edit)', () {
    String? c({
      String pan = 'ABCDE1234F',
      String fssai = '12345678901234',
      bool gstOn = false,
      String gst = '',
    }) =>
        complianceError(pan: pan, fssai: fssai, gstRegistered: gstOn, gst: gst);
    test('valid details pass', () {
      expect(c(), isNull);
      expect(c(gstOn: true, gst: '27ABCDE1234F1Z5'), isNull);
      expect(c(gstOn: true, gst: '27abcde1234f1z5'), isNull);
    });
    test('bad FSSAI, GST and PAN are caught', () {
      expect(c(fssai: ''), contains('FSSAI number is required'));
      expect(c(fssai: '1234'), contains('14 digits'));
      expect(c(gstOn: true), contains('GST number is required'));
      expect(c(gstOn: true, gst: '27ABCDE1234F1X5'), contains('GSTIN'));
      expect(c(pan: 'ABC123'), contains('PAN'));
      expect(c(gstOn: false, gst: 'junk'), isNull);
    });
  });
}
