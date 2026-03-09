const workOrderStatuses = ['estimate', 'approved', 'in_progress', 'completed', 'invoiced'];

const workCategories = [
  'engine',
  'electrical',
  'fiberglass',
  'bottom_paint',
  'rigging',
  'general',
];

const hullTypes = ['fiberglass', 'aluminum', 'steel', 'wood'];

const bayTypes = ['bay', 'slip', 'lift'];

const bayStatuses = ['available', 'occupied'];

const damageSeverities = ['minor', 'moderate', 'severe'];

String formatStatus(String value) =>
    value.replaceAll('_', ' ').split(' ').map((w) =>
        w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}').join(' ');

String formatCategory(String value) => formatStatus(value);
