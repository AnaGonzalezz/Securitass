import 'package:intl/intl.dart';

/// Utilidad centralizada para formateo de fechas y horas.
class DateFormatHelper {
  DateFormatHelper._();

  static String formatDate(DateTime date, {String pattern = 'dd/MM/yyyy'}) {
    return DateFormat(pattern).format(date);
  }

  static String formatDateTime(DateTime date) {
    return DateFormat('dd/MM/yyyy HH:mm').format(date);
  }
}
