const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String displayDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

String displayShortDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]}';
