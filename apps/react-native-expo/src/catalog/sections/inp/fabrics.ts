// What the search screens of INP-12 and INP-13 look through: the same fabrics as the SwiftUI
// app's search rows, with the family each belongs to.

export type Fabric = {
  name: string;
  family: 'Plant' | 'Animal' | 'Man-made';
};

export const fabrics: Fabric[] = [
  { name: 'Linen', family: 'Plant' },
  { name: 'Cotton poplin', family: 'Plant' },
  { name: 'Cotton twill', family: 'Plant' },
  { name: 'Denim', family: 'Plant' },
  { name: 'Corduroy', family: 'Plant' },
  { name: 'Hemp', family: 'Plant' },
  { name: 'Merino wool', family: 'Animal' },
  { name: 'Lambswool', family: 'Animal' },
  { name: 'Cashmere', family: 'Animal' },
  { name: 'Mohair', family: 'Animal' },
  { name: 'Silk twill', family: 'Animal' },
  { name: 'Leather', family: 'Animal' },
  { name: 'Suede', family: 'Animal' },
  { name: 'Viscose', family: 'Man-made' },
  { name: 'Lyocell', family: 'Man-made' },
  { name: 'Nylon ripstop', family: 'Man-made' },
  { name: 'Polyester fleece', family: 'Man-made' },
  { name: 'Elastane', family: 'Man-made' },
];

/** The fabrics whose name holds the query, in any case. An empty query matches them all. */
export function matchingFabrics(query: string): Fabric[] {
  const needle = query.trim().toLowerCase();
  return needle === ''
    ? fabrics
    : fabrics.filter(fabric => fabric.name.toLowerCase().includes(needle));
}

/** A test id part made from a fabric's name: "Merino wool" becomes "merino-wool". */
export function slug(name: string): string {
  return name.toLowerCase().replace(/[^a-z0-9]+/g, '-');
}
