String formatDate(String? date) {
  if (date == null || date.isEmpty) return '';

  try {
    final parsed = DateTime.parse(date);
    return "${parsed.day}/${parsed.month}/${parsed.year}";
  } catch (e) {
    return date; // fallback if already formatted
  }
}