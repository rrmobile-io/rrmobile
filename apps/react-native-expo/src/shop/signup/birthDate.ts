// The date of birth is kept as a key such as "2000-01-31", so it can travel as a navigation
// parameter, and shown as "31 January 2000", as the other apps write it.

const months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/** Born between 1926 and 2012. The calendar opens on 1 January 2000. */
export const birthDateRange = {
  min: new Date(1926, 0, 1),
  max: new Date(2012, 11, 31),
  start: new Date(2000, 0, 1),
};

export function dateKey(date: Date): string {
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  return `${date.getFullYear()}-${month}-${day}`;
}

export function dateFromKey(key: string): Date {
  const [year, month, day] = key.split('-').map(Number);
  return new Date(year, month - 1, day);
}

export function longDate(key: string): string {
  const date = dateFromKey(key);
  return `${date.getDate()} ${months[date.getMonth()]} ${date.getFullYear()}`;
}
