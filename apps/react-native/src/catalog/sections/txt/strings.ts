// The string table of catalog row TXT-56: the same strings as the SwiftUI app's string catalog
// (txt56.welcome), in English, Spanish and Arabic, and a count whose noun follows the number.
// A real app would load such a table per language; here all three sit side by side.

export type Language = 'en' | 'es' | 'ar';

export const languages: Language[] = ['en', 'es', 'ar'];

type PluralForms = Partial<Record<Intl.LDMLPluralRule, string>> & {
  other: string;
};

export const strings: {
  welcome: Record<Language, string>;
  itemsInBag: Record<Language, PluralForms>;
  thai: string;
} = {
  welcome: {
    en: 'Welcome to the shop',
    es: 'Bienvenido a la tienda',
    ar: 'مرحبا بك في المتجر',
  },
  itemsInBag: {
    en: {
      one: '{count} item in your bag',
      other: '{count} items in your bag',
    },
    es: {
      one: '{count} artículo en tu bolsa',
      other: '{count} artículos en tu bolsa',
    },
    ar: {
      zero: 'لا توجد سلع في حقيبتك',
      one: 'سلعة واحدة في حقيبتك',
      two: 'سلعتان في حقيبتك',
      few: '{count} سلع في حقيبتك',
      many: '{count} سلعة في حقيبتك',
      other: '{count} سلعة في حقيبتك',
    },
  },
  thai: 'ยินดีต้อนรับสู่ร้านค้า',
};

/** True when the JavaScript engine has Intl.PluralRules. Hermes may not. */
export const hasPluralRules =
  typeof Intl === 'object' && typeof Intl.PluralRules === 'function';

/**
 * The plural category of a count. Intl.PluralRules chooses it where the engine has it; without
 * it, the CLDR rules of the three languages stand in.
 */
export function pluralCategory(
  language: Language,
  count: number,
): Intl.LDMLPluralRule {
  if (hasPluralRules) {
    try {
      return new Intl.PluralRules(language).select(count);
    } catch {
      // Fall through to the app's own rules.
    }
  }
  if (language !== 'ar') {
    return count === 1 ? 'one' : 'other';
  }
  const lastTwo = count % 100;
  if (count === 0) {
    return 'zero';
  }
  if (count === 1) {
    return 'one';
  }
  if (count === 2) {
    return 'two';
  }
  if (lastTwo >= 3 && lastTwo <= 10) {
    return 'few';
  }
  if (lastTwo >= 11) {
    return 'many';
  }
  return 'other';
}

/** "3 items in your bag", in a language, with the plural form its rules pick. */
export function itemsInBag(language: Language, count: number): string {
  const forms = strings.itemsInBag[language];
  const form = forms[pluralCategory(language, count)] ?? forms.other;
  return form.replace('{count}', count.toLocaleString(language));
}
