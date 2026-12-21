import React, { useRef } from 'react';
import {
  Keyboard,
  Platform,
  ScrollView,
  StyleSheet,
  Switch,
  Text,
  TextInputInstance,
  View,
} from 'react-native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import LinearGradient from 'react-native-linear-gradient';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import {
  customer,
  fullName,
  testCardCVV,
  testCardExpiry,
  testCardNumber,
} from '../data/shopAccount';
import { OutlinedButton, ShopField } from '../components/ShopComponents';

/**
 * What the payment step collects. The fields keep the text as it is typed, and it is checked
 * when the user goes on: changing a field's text under the user can lose the keys that
 * follow. The picture of the card shows the number in groups of four instead.
 */
export type CardForm = {
  /** As typed: digits, with or without spaces. */
  number: string;
  /** As typed: "1234" or "12/34". */
  expiry: string;
  cvv: string;
  name: string;
  save: boolean;
};

export const emptyCard: CardForm = {
  number: '',
  expiry: '',
  cvv: '',
  name: '',
  save: false,
};

const onlyDigits = (text: string) => text.replace(/\D/g, '');

export function cardProblems(card: CardForm) {
  const digits = onlyDigits(card.number);
  const expiryDigits = onlyDigits(card.expiry);
  const month = Number(expiryDigits.slice(0, 2));
  return {
    number:
      card.number.trim() === ''
        ? 'Required'
        : digits.length === 16 && /^[\d ]+$/.test(card.number)
        ? undefined
        : 'Enter all 16 digits.',
    expiry:
      card.expiry.trim() === ''
        ? 'Required'
        : expiryDigits.length === 4 &&
          month >= 1 &&
          month <= 12 &&
          /^[\d/]+$/.test(card.expiry)
        ? undefined
        : 'Use MM/YY',
    cvv:
      card.cvv === ''
        ? 'Required'
        : /^\d{3,4}$/.test(card.cvv)
        ? undefined
        : '3 or 4 digits',
    name: card.name.trim() === '' ? 'Required' : undefined,
  };
}

export function cardIsComplete(card: CardForm): boolean {
  return Object.values(cardProblems(card)).every(problem => !problem);
}

export function cardLast4(card: CardForm): string {
  return onlyDigits(card.number).slice(-4);
}

/** The expiry as "MM/YY", however it was typed. */
export function cardExpiryText(card: CardForm): string {
  const digits = onlyDigits(card.expiry).slice(0, 4);
  return digits.length > 2
    ? `${digits.slice(0, 2)}/${digits.slice(2)}`
    : digits;
}

/** The digits in groups of four, with dots for those not typed yet: "4242 42•• •••• ••••". */
function previewNumber(card: CardForm): string {
  const padded = onlyDigits(card.number).slice(0, 16).padEnd(16, '•');
  return [0, 4, 8, 12].map(start => padded.slice(start, start + 4)).join(' ');
}

/**
 * Step 3: the card. A demo: no card is charged and nothing is sent. The button fills in a
 * test card number that payment providers publish for testing.
 */
export function PaymentStep({
  card,
  onChange,
  showErrors,
}: {
  card: CardForm;
  onChange: (card: CardForm) => void;
  showErrors: boolean;
}) {
  const colors = useColors();
  const problems = showErrors ? cardProblems(card) : undefined;
  const expiryField = useRef<TextInputInstance>(null);
  const cvvField = useRef<TextInputInstance>(null);
  const nameField = useRef<TextInputInstance>(null);
  const set = (change: Partial<CardForm>) => onChange({ ...card, ...change });

  return (
    <ScrollView
      testID="SHP-09-payment"
      keyboardDismissMode="interactive"
      keyboardShouldPersistTaps="handled"
      contentContainerStyle={styles.content}
    >
      <CardPreview card={card} />
      <View style={styles.testCard}>
        <OutlinedButton
          testID="SHP-09-test-card"
          title="Use the test card"
          onPress={() => {
            onChange({
              ...card,
              number: testCardNumber,
              expiry: testCardExpiry,
              cvv: testCardCVV,
              name: fullName(customer),
            });
            Keyboard.dismiss();
          }}
        />
      </View>

      <ShopField
        testID="SHP-09-card-number"
        label="Card number"
        error={problems?.number}
        value={card.number}
        onChangeText={number => set({ number })}
        keyboardType="number-pad"
        textContentType="creditCardNumber"
        autoComplete="cc-number"
        returnKeyType="next"
        onSubmitEditing={() => expiryField.current?.focus()}
        style={styles.tabular}
        trailing={
          <Ionicons
            name="card-outline"
            size={20}
            color={colors.onSurfaceVariant}
            style={styles.trailingIcon}
          />
        }
      />
      <View style={styles.pair}>
        <View style={styles.half}>
          <ShopField
            ref={expiryField}
            testID="SHP-09-card-expiry"
            label="Expiry (MM/YY)"
            accessibilityLabel="Expiry"
            error={problems?.expiry}
            value={card.expiry}
            onChangeText={expiry => set({ expiry })}
            keyboardType="number-pad"
            autoComplete="cc-exp"
            returnKeyType="next"
            onSubmitEditing={() => cvvField.current?.focus()}
            style={styles.tabular}
          />
        </View>
        <View style={styles.half}>
          <ShopField
            ref={cvvField}
            testID="SHP-09-card-cvv"
            label="CVV"
            error={problems?.cvv}
            value={card.cvv}
            onChangeText={cvv => set({ cvv })}
            keyboardType="number-pad"
            autoComplete="cc-csc"
            secureTextEntry
            returnKeyType="next"
            onSubmitEditing={() => nameField.current?.focus()}
          />
        </View>
      </View>
      <ShopField
        ref={nameField}
        testID="SHP-09-card-name"
        label="Name on card"
        error={problems?.name}
        value={card.name}
        onChangeText={name => set({ name })}
        textContentType="name"
        autoComplete="cc-name"
        autoCapitalize="words"
        returnKeyType="done"
      />
      <View style={styles.saveRow}>
        <Text
          style={[type.bodyLarge, styles.saveText, { color: colors.onSurface }]}
        >
          Save this card for next time
        </Text>
        <Switch
          testID="SHP-09-card-save"
          accessibilityLabel="Save this card for next time"
          value={card.save}
          onValueChange={save => set({ save })}
          trackColor={{ true: colors.accent, false: colors.surfaceVariant }}
        />
      </View>
      <View style={styles.note}>
        <Ionicons
          name="lock-closed-outline"
          size={14}
          color={colors.onSurfaceVariant}
        />
        <Text
          style={[
            type.bodySmall,
            styles.noteText,
            { color: colors.onSurfaceVariant },
          ]}
        >
          Demo only: no card is charged and nothing is sent.
        </Text>
      </View>
    </ScrollView>
  );
}

/** A picture of the card that fills in as the fields are typed. Text, not an input. */
function CardPreview({ card }: { card: CardForm }) {
  const name = card.name.trim();
  return (
    <LinearGradient
      testID="SHP-09-card-preview"
      colors={['#26323F', '#4A5F73', '#7D6A55']}
      start={{ x: 0, y: 0 }}
      end={{ x: 1, y: 1 }}
      accessible
      accessibilityLabel={`Shop card, ${previewNumber(card)}`}
      style={styles.card}
    >
      <View style={styles.cardTop}>
        <Text style={[type.titleMedium, styles.white]}>Shop card</Text>
        <Ionicons name="card-outline" size={22} color="#FFFFFF" />
      </View>
      <View style={styles.cardSpacer} />
      <Text style={[type.labelSmall, styles.dim]}>Card number</Text>
      <Text
        testID="SHP-09-card-preview-number"
        numberOfLines={1}
        adjustsFontSizeToFit
        minimumFontScale={0.6}
        style={[styles.cardNumber, styles.white]}
      >
        {previewNumber(card)}
      </Text>
      <View style={styles.cardBottom}>
        <View style={styles.cardHolder}>
          <Text style={[type.labelSmall, styles.dim]}>Cardholder</Text>
          <Text numberOfLines={1} style={[type.bodyMedium, styles.white]}>
            {name === '' ? 'YOUR NAME' : card.name.toUpperCase()}
          </Text>
        </View>
        <View>
          <Text style={[type.labelSmall, styles.dim]}>Expires</Text>
          <Text style={[type.bodyMedium, styles.white, styles.tabular]}>
            {card.expiry === '' ? 'MM/YY' : cardExpiryText(card)}
          </Text>
        </View>
      </View>
    </LinearGradient>
  );
}

// The card picture keeps its own colours in both themes, as a real card does.
const styles = StyleSheet.create({
  content: {
    padding: 16,
    gap: 12,
  },
  testCard: {
    alignItems: 'flex-end',
  },
  tabular: {
    fontVariant: ['tabular-nums'],
  },
  trailingIcon: {
    marginEnd: 12,
  },
  pair: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    gap: 12,
  },
  half: {
    flex: 1,
  },
  saveRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingTop: 4,
  },
  saveText: {
    flex: 1,
  },
  note: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
  },
  noteText: {
    flex: 1,
  },
  card: {
    aspectRatio: 1.586,
    padding: 20,
    borderRadius: radius.large,
    borderCurve: 'continuous',
    overflow: 'hidden',
    // A card reads left to right in every language.
    direction: 'ltr',
  },
  cardTop: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  cardSpacer: {
    flex: 1,
    minHeight: 12,
  },
  cardNumber: {
    fontFamily: Platform.select({ ios: 'Menlo', default: 'monospace' }),
    fontSize: 20,
    fontWeight: '600',
  },
  cardBottom: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'flex-start',
    gap: 12,
    paddingTop: 12,
  },
  cardHolder: {
    flex: 1,
  },
  white: {
    color: '#FFFFFF',
  },
  dim: {
    color: 'rgba(255, 255, 255, 0.7)',
  },
});
