import React, { useEffect, useRef, useState } from 'react';
import {
  Animated,
  Platform,
  Pressable,
  StyleSheet,
  TextInput,
  TextInputProps,
  View,
} from 'react-native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { monospace, type } from '../../../theme/type';
import { Caption, Element, Readout } from '../../components/Element';
import {
  Body,
  ButtonRow,
  Field,
  FieldGrid,
  FieldLabel,
  FieldRef,
  fieldStyles,
  SmallButton,
} from './ui';

// Rows INP-01 to INP-11 of the Text input section. Every value in a field is made up.

// MARK: - INP-01

export function PlainFields() {
  const colors = useColors();
  const [name, setName] = useState('');
  const [city, setCity] = useState('Brightwater');
  const [search, setSearch] = useState('Linen shirt');
  const [underlined, setUnderlined] = useState('Underlined');
  const [tinted, setTinted] = useState('A tinted underline');
  return (
    <Element
      id="INP-01"
      title="TextField"
      note="Android draws an underline under a TextInput unless the app turns it off. clearButtonMode is iOS only."
    >
      <Caption>A label above, placeholder and placeholderTextColor</Caption>
      <FieldLabel>Full name</FieldLabel>
      <Field
        testID="INP-01-empty"
        placeholder="Robin Ashby"
        placeholderTextColor={colors.outline}
        value={name}
        onChangeText={setName}
      />
      <Caption>Filled</Caption>
      <Field testID="INP-01-filled" value={city} onChangeText={setCity} />
      <Caption>editable false</Caption>
      <Field
        testID="INP-01-not-editable"
        editable={false}
        value="Cannot be changed"
      />
      <Caption>readOnly</Caption>
      <Field testID="INP-01-read-only" readOnly value="Read only" />
      <Caption>iOS: clearButtonMode while-editing and always</Caption>
      <Field
        testID="INP-01-clear-while-editing"
        clearButtonMode="while-editing"
        value={search}
        onChangeText={setSearch}
      />
      <Field
        testID="INP-01-clear-always"
        clearButtonMode="always"
        defaultValue="Always shows the clear button"
      />
      <Caption>
        Android: the default underline, and underlineColorAndroid
      </Caption>
      <TextInput
        testID="INP-01-underline"
        style={[styles.bare, { color: colors.onSurface }]}
        value={underlined}
        onChangeText={setUnderlined}
      />
      <TextInput
        testID="INP-01-underline-color"
        underlineColorAndroid={colors.accent}
        style={[styles.bare, { color: colors.onSurface }]}
        value={tinted}
        onChangeText={setTinted}
      />
    </Element>
  );
}

// MARK: - INP-03

/** "129.5" or "$129.50" read as a number, or null. */
function parsePrice(text: string): number | null {
  const value = Number.parseFloat(text.replace(/[^0-9.]/g, ''));
  return Number.isFinite(value) ? value : null;
}

function formatPrice(value: number): string {
  try {
    return new Intl.NumberFormat('en-US', {
      style: 'currency',
      currency: 'USD',
    }).format(value);
  } catch {
    return `$${value.toFixed(2)}`;
  }
}

/** "15550142" becomes "+1 555 0142": the last seven digits in two groups, the rest a code. */
function formatPhone(text: string): string {
  const digits = text.replace(/\D/g, '');
  if (digits.length <= 3) {
    return digits;
  }
  if (digits.length <= 7) {
    return `${digits.slice(0, 3)} ${digits.slice(3)}`;
  }
  const local = digits.slice(-7);
  return `+${digits.slice(0, -7)} ${local.slice(0, 3)} ${local.slice(3)}`;
}

export function FormattedFields() {
  const [price, setPrice] = useState('$129.50');
  const [storedPrice, setStoredPrice] = useState<number | null>(129.5);
  const [phone, setPhone] = useState('+1 555 0142');
  const [code, setCode] = useState('RR');
  return (
    <Element
      id="INP-03"
      title="TextField with a format"
      note="The price and the phone number are formatted when the field is left, never while typing. The code field turns its text to capitals in onChangeText, on every key."
    >
      <Caption>A price, formatted in onEndEditing</Caption>
      <Field
        testID="INP-03-price"
        keyboardType="decimal-pad"
        value={price}
        onChangeText={setPrice}
        onEndEditing={event => {
          const value = parsePrice(event.nativeEvent.text);
          setStoredPrice(value);
          setPrice(value === null ? '' : formatPrice(value));
        }}
      />
      <Readout testID="INP-03-price-stored">{`stored: ${String(
        storedPrice,
      )}`}</Readout>
      <Caption>A phone number, formatted in onEndEditing</Caption>
      <Field
        testID="INP-03-phone"
        keyboardType="phone-pad"
        value={phone}
        onChangeText={setPhone}
        onEndEditing={event => setPhone(formatPhone(event.nativeEvent.text))}
      />
      <Readout testID="INP-03-phone-stored">{`digits: ${phone.replace(
        /\D/g,
        '',
      )}`}</Readout>
      <Caption>Capitals set in onChangeText</Caption>
      <Field
        testID="INP-03-capitals"
        autoCorrect={false}
        value={code}
        onChangeText={text => setCode(text.toUpperCase())}
      />
    </Element>
  );
}

// MARK: - INP-04

export function SecureFields() {
  const [empty, setEmpty] = useState('');
  const [filled, setFilled] = useState('demo-passphrase');
  const [focusable, setFocusable] = useState('demo-passphrase');
  const [focused, setFocused] = useState(false);
  const field = useRef<FieldRef>(null);
  return (
    <Element
      id="INP-04"
      title="SecureField"
      note="Android shows each typed character for a moment before it turns into a dot."
    >
      <Caption>Empty, with a placeholder</Caption>
      <Field
        testID="INP-04-empty"
        secureTextEntry
        placeholder="Password"
        value={empty}
        onChangeText={setEmpty}
      />
      <Caption>Filled</Caption>
      <Field
        testID="INP-04-filled"
        secureTextEntry
        value={filled}
        onChangeText={setFilled}
      />
      <Caption>Focused, when the button is tapped</Caption>
      <Field
        ref={field}
        testID="INP-04-focusable"
        secureTextEntry
        value={focusable}
        onChangeText={setFocusable}
        onFocus={() => setFocused(true)}
        onBlur={() => setFocused(false)}
      />
      <SmallButton
        testID="INP-04-focus"
        title={focused ? 'Take the focus away' : 'Focus the field'}
        onPress={() =>
          focused ? field.current?.blur() : field.current?.focus()
        }
      />
    </Element>
  );
}

// MARK: - INP-05

function FloatingLabelField() {
  const colors = useColors();
  const [text, setText] = useState('');
  const [focused, setFocused] = useState(false);
  const [raised] = useState(() => new Animated.Value(0));
  const up = focused || text !== '';

  useEffect(() => {
    Animated.timing(raised, {
      toValue: up ? 1 : 0,
      duration: 150,
      useNativeDriver: true,
    }).start();
  }, [up, raised]);

  return (
    <View
      testID="INP-05-floating"
      style={[
        styles.frame,
        styles.floatingFrame,
        focused ? styles.focusedBorder : styles.restingBorder,
        { borderColor: focused ? colors.primary : colors.outline },
      ]}
    >
      <Animated.Text
        pointerEvents="none"
        style={[
          type.bodyLarge,
          styles.floatingLabel,
          {
            color: focused ? colors.primary : colors.onSurfaceVariant,
            transform: [
              {
                translateY: raised.interpolate({
                  inputRange: [0, 1],
                  outputRange: [0, -14],
                }),
              },
              {
                scale: raised.interpolate({
                  inputRange: [0, 1],
                  outputRange: [1, 0.75],
                }),
              },
            ],
          },
        ]}
      >
        Email
      </Animated.Text>
      <TextInput
        testID="INP-05-floating-field"
        keyboardType="email-address"
        autoCapitalize="none"
        autoCorrect={false}
        underlineColorAndroid="transparent"
        value={text}
        onChangeText={setText}
        onFocus={() => setFocused(true)}
        onBlur={() => setFocused(false)}
        style={[
          styles.borderless,
          styles.floatingInput,
          { color: colors.onSurface },
        ]}
      />
    </View>
  );
}

export function DecoratedFields() {
  const colors = useColors();
  const [framed, setFramed] = useState('');
  const [framedFocused, setFramedFocused] = useState(false);
  const [search, setSearch] = useState('Wool coat');
  return (
    <Element
      id="INP-05"
      title="A field with its own decoration"
      note="Each field here has no frame of its own. The frames, the label and the icons are views the app draws around it."
    >
      <Caption>A borderless field in a rounded frame of the row's own</Caption>
      <View
        testID="INP-05-frame"
        style={[
          styles.frame,
          framedFocused ? styles.focusedBorder : styles.restingBorder,
          { borderColor: framedFocused ? colors.primary : colors.outline },
        ]}
      >
        <FieldLabel>Email</FieldLabel>
        <TextInput
          testID="INP-05-framed"
          placeholder="you@example.com"
          placeholderTextColor={colors.onSurfaceVariant}
          keyboardType="email-address"
          autoCapitalize="none"
          underlineColorAndroid="transparent"
          value={framed}
          onChangeText={setFramed}
          onFocus={() => setFramedFocused(true)}
          onBlur={() => setFramedFocused(false)}
          style={[styles.borderless, { color: colors.onSurface }]}
        />
      </View>
      <Caption>A floating label that moves up with Animated</Caption>
      <FloatingLabelField />
      <Caption>A leading icon and a trailing clear button</Caption>
      <View
        testID="INP-05-icons"
        style={[
          styles.frame,
          styles.iconFrame,
          { borderColor: colors.outline },
        ]}
      >
        <Ionicons name="search" size={18} color={colors.onSurfaceVariant} />
        <TextInput
          testID="INP-05-search"
          placeholder="Search the shop"
          placeholderTextColor={colors.onSurfaceVariant}
          underlineColorAndroid="transparent"
          value={search}
          onChangeText={setSearch}
          style={[styles.borderless, styles.grow, { color: colors.onSurface }]}
        />
        {search !== '' ? (
          <Pressable
            testID="INP-05-clear"
            accessibilityRole="button"
            accessibilityLabel="Clear the search"
            hitSlop={12}
            onPress={() => setSearch('')}
          >
            <Ionicons
              name="close-circle"
              size={18}
              color={colors.onSurfaceVariant}
            />
          </Pressable>
        ) : null}
      </View>
    </Element>
  );
}

// MARK: - INP-06

type Variant<Key extends keyof TextInputProps> = {
  name: string;
  value: NonNullable<TextInputProps[Key]>;
};

const keyboardTypes: Variant<'keyboardType'>[] = [
  { name: 'default', value: 'default' },
  { name: 'number-pad', value: 'number-pad' },
  { name: 'decimal-pad', value: 'decimal-pad' },
  { name: 'numeric', value: 'numeric' },
  { name: 'email-address', value: 'email-address' },
  { name: 'phone-pad', value: 'phone-pad' },
  { name: 'url', value: 'url' },
  ...(Platform.OS === 'ios'
    ? ([
        { name: 'ascii-capable', value: 'ascii-capable' },
        { name: 'numbers-and-punctuation', value: 'numbers-and-punctuation' },
        { name: 'name-phone-pad', value: 'name-phone-pad' },
        { name: 'twitter', value: 'twitter' },
        { name: 'web-search', value: 'web-search' },
        { name: 'ascii-capable-number-pad', value: 'ascii-capable-number-pad' },
      ] as const)
    : ([{ name: 'visible-password', value: 'visible-password' }] as const)),
];

const inputModes: Variant<'inputMode'>[] = (
  [
    'none',
    'text',
    'decimal',
    'numeric',
    'tel',
    'search',
    'email',
    'url',
  ] as const
).map(mode => ({ name: mode, value: mode }));

const returnKeys: Variant<'returnKeyType'>[] = [
  ...(['done', 'go', 'next', 'search', 'send'] as const),
  ...(Platform.OS === 'ios'
    ? ([
        'default',
        'emergency-call',
        'google',
        'join',
        'route',
        'yahoo',
      ] as const)
    : (['none', 'previous'] as const)),
].map(key => ({ name: key, value: key }));

const enterKeyHints: Variant<'enterKeyHint'>[] = (
  ['enter', 'done', 'next', 'previous', 'search', 'send', 'go'] as const
).map(hint => ({ name: hint, value: hint }));

const capitalizations: Variant<'autoCapitalize'>[] = (
  ['none', 'sentences', 'words', 'characters'] as const
).map(mode => ({ name: mode, value: mode }));

const submitBehaviors: Variant<'submitBehavior'>[] = (
  ['submit', 'blurAndSubmit', 'newline'] as const
).map(behavior => ({ name: behavior, value: behavior }));

export function KeyboardsAndReturnKeys() {
  const [submitted, setSubmitted] = useState('nothing yet');
  const street = useRef<FieldRef>(null);
  const city = useRef<FieldRef>(null);
  const otherKeyboards =
    Platform.OS === 'ios'
      ? 'Android only, not shown: visible-password.'
      : 'iOS only, not shown: ascii-capable, numbers-and-punctuation, name-phone-pad, twitter, web-search, ascii-capable-number-pad.';
  const otherReturnKeys =
    Platform.OS === 'ios'
      ? 'Android only, not shown: none, previous.'
      : 'iOS only, not shown: default, emergency-call, google, join, route, yahoo.';
  return (
    <Element
      id="INP-06"
      title="Keyboard types and actions"
      note="Each field's placeholder names its value. A number pad has no return key: scroll the page to put it away."
    >
      <Caption>keyboardType</Caption>
      <FieldGrid>
        {keyboardTypes.map(variant => (
          <Field
            key={variant.name}
            testID={`INP-06-keyboard-${variant.name}`}
            placeholder={variant.name}
            keyboardType={variant.value}
            autoCapitalize="none"
            autoCorrect={false}
            style={fieldStyles.half}
          />
        ))}
      </FieldGrid>
      <Readout>{otherKeyboards}</Readout>
      <Caption>inputMode</Caption>
      <FieldGrid>
        {inputModes.map(variant => (
          <Field
            key={variant.name}
            testID={`INP-06-mode-${variant.name}`}
            placeholder={variant.name}
            inputMode={variant.value}
            autoCapitalize="none"
            style={fieldStyles.half}
          />
        ))}
      </FieldGrid>
      <Caption>returnKeyType, with onSubmitEditing</Caption>
      <FieldGrid>
        {returnKeys.map(variant => (
          <Field
            key={variant.name}
            testID={`INP-06-return-${variant.name}`}
            placeholder={variant.name}
            returnKeyType={variant.value}
            onSubmitEditing={() =>
              setSubmitted(`returnKeyType ${variant.name}`)
            }
            style={fieldStyles.half}
          />
        ))}
      </FieldGrid>
      <Readout>{otherReturnKeys}</Readout>
      <Caption>enterKeyHint</Caption>
      <FieldGrid>
        {enterKeyHints.map(variant => (
          <Field
            key={variant.name}
            testID={`INP-06-hint-${variant.name}`}
            placeholder={variant.name}
            enterKeyHint={variant.value}
            onSubmitEditing={() => setSubmitted(`enterKeyHint ${variant.name}`)}
            style={fieldStyles.half}
          />
        ))}
      </FieldGrid>
      <Readout testID="INP-06-submitted">{`onSubmitEditing ran for: ${submitted}`}</Readout>
      <Caption>autoCapitalize</Caption>
      <FieldGrid>
        {capitalizations.map(variant => (
          <Field
            key={variant.name}
            testID={`INP-06-caps-${variant.name}`}
            placeholder={variant.name}
            autoCapitalize={variant.value}
            style={fieldStyles.half}
          />
        ))}
      </FieldGrid>
      <Caption>autoCorrect false</Caption>
      <Field
        testID="INP-06-no-autocorrect"
        placeholder="no corrections"
        autoCorrect={false}
      />
      <Caption>submitBehavior, on multi-line fields</Caption>
      <FieldGrid>
        {submitBehaviors.map(variant => (
          <Field
            key={variant.name}
            testID={`INP-06-submit-${variant.name}`}
            placeholder={variant.name}
            multiline
            submitBehavior={variant.value}
            onSubmitEditing={() =>
              setSubmitted(`submitBehavior ${variant.name}`)
            }
            style={fieldStyles.half}
          />
        ))}
      </FieldGrid>
      <Caption>Return moves to the next field, through a ref</Caption>
      <Field
        testID="INP-06-chain-name"
        placeholder="Name"
        returnKeyType="next"
        submitBehavior="submit"
        onSubmitEditing={() => street.current?.focus()}
      />
      <Field
        ref={street}
        testID="INP-06-chain-street"
        placeholder="Street"
        returnKeyType="next"
        submitBehavior="submit"
        onSubmitEditing={() => city.current?.focus()}
      />
      <Field
        ref={city}
        testID="INP-06-chain-city"
        placeholder="City"
        returnKeyType="done"
        onSubmitEditing={() => setSubmitted('the last field of the chain')}
      />
    </Element>
  );
}

// MARK: - INP-07

const noteLimit = 200;

export function MultiLineInput() {
  const colors = useColors();
  const [note, setNote] = useState(
    'Leave the parcel with the neighbour at number 29 if nobody answers.',
  );
  return (
    <Element
      id="INP-07"
      title="Multi-line input"
      note="The first field grows with its text up to 120 points, then scrolls. maxLength stops it at 200 characters."
    >
      <Caption>Grows up to a maxHeight, with maxLength and a counter</Caption>
      <Field
        testID="INP-07-growing"
        multiline
        maxLength={noteLimit}
        value={note}
        onChangeText={setNote}
        style={styles.growing}
      />
      <Readout testID="INP-07-counter">{`${note.length} / ${noteLimit}`}</Readout>
      <Caption>numberOfLines 4</Caption>
      <Field
        testID="INP-07-four-lines"
        multiline
        numberOfLines={4}
        defaultValue="Four lines tall, whatever its text."
      />
      <Caption>textAlignVertical top and center</Caption>
      <View style={styles.sideBySide}>
        <Field
          testID="INP-07-align-top"
          multiline
          textAlignVertical="top"
          defaultValue="Top"
          style={[styles.tall, { borderColor: colors.outline }]}
        />
        <Field
          testID="INP-07-align-center"
          multiline
          textAlignVertical="center"
          defaultValue="Center"
          style={[styles.tall, { borderColor: colors.outline }]}
        />
      </View>
    </Element>
  );
}

// MARK: - INP-08

/** The typed digits in groups of four: "4242 4242 42". */
function grouped(card: string): string {
  const digits = card.replace(/\D/g, '').slice(0, 16);
  return (digits.match(/.{1,4}/g) ?? []).join(' ');
}

export function ShownAndHiddenPassword() {
  const colors = useColors();
  const [password, setPassword] = useState('demo-passphrase');
  const [shown, setShown] = useState(false);
  const [card, setCard] = useState('');
  const groups = grouped(card);
  return (
    <Element
      id="INP-08"
      title="Shown and hidden password"
      note="The eye flips secureTextEntry on the same field. The card number is grouped beside its field, not in it, as in the SwiftUI row."
    >
      <Caption>secureTextEntry, flipped by a button</Caption>
      <View
        style={[
          styles.frame,
          styles.iconFrame,
          { borderColor: colors.outline },
        ]}
      >
        <TextInput
          testID="INP-08-password"
          secureTextEntry={!shown}
          autoCapitalize="none"
          autoCorrect={false}
          textContentType="password"
          underlineColorAndroid="transparent"
          value={password}
          onChangeText={setPassword}
          style={[styles.borderless, styles.grow, { color: colors.onSurface }]}
        />
        <Pressable
          testID="INP-08-eye"
          accessibilityRole="button"
          accessibilityLabel={shown ? 'Hide the password' : 'Show the password'}
          hitSlop={12}
          onPress={() => setShown(value => !value)}
        >
          <Ionicons
            name={shown ? 'eye-off-outline' : 'eye-outline'}
            size={20}
            color={colors.onSurfaceVariant}
          />
        </Pressable>
      </View>
      <Caption>A card number, grouped while it is typed</Caption>
      <Field
        testID="INP-08-card"
        placeholder="4242424242424242"
        keyboardType="number-pad"
        textContentType="creditCardNumber"
        autoComplete="cc-number"
        maxLength={19}
        value={card}
        onChangeText={setCard}
      />
      <Body
        testID="INP-08-card-grouped"
        style={[
          type.titleLarge,
          monospace,
          groups === '' && { color: colors.onSurfaceVariant },
        ]}
      >
        {groups === '' ? '•••• •••• •••• ••••' : groups}
      </Body>
    </Element>
  );
}

// MARK: - INP-09

type ContentType = {
  key: string;
  autoComplete: NonNullable<TextInputProps['autoComplete']>;
  textContentType: NonNullable<TextInputProps['textContentType']>;
  keyboardType?: TextInputProps['keyboardType'];
  secure?: boolean;
};

const contentTypes: ContentType[] = [
  { key: 'username', autoComplete: 'username', textContentType: 'username' },
  {
    key: 'password',
    autoComplete: 'current-password',
    textContentType: 'password',
    secure: true,
  },
  {
    key: 'new-password',
    autoComplete: 'new-password',
    textContentType: 'newPassword',
    secure: true,
  },
  {
    key: 'one-time-code',
    autoComplete: Platform.OS === 'ios' ? 'one-time-code' : 'sms-otp',
    textContentType: 'oneTimeCode',
    keyboardType: 'number-pad',
  },
  {
    key: 'email',
    autoComplete: 'email',
    textContentType: 'emailAddress',
    keyboardType: 'email-address',
  },
  {
    key: 'card-number',
    autoComplete: 'cc-number',
    textContentType: 'creditCardNumber',
    keyboardType: 'number-pad',
  },
  {
    key: 'postal-address',
    autoComplete: 'street-address',
    textContentType: 'fullStreetAddress',
  },
  {
    key: 'postal-code',
    autoComplete: 'postal-code',
    textContentType: 'postalCode',
  },
];

export function ContentTypes() {
  return (
    <Element
      id="INP-09"
      title="Autofill content types"
      note="Each field names what it holds, so the system may offer a saved value. textContentType is iOS only; Android reads autoComplete as autofill hints. Those offers are the system's own."
    >
      {contentTypes.map(content => (
        <View key={content.key} style={styles.labeled}>
          <FieldLabel>{`${content.key}: autoComplete ${content.autoComplete}, textContentType ${content.textContentType}`}</FieldLabel>
          <Field
            testID={`INP-09-${content.key}`}
            placeholder={content.key}
            autoComplete={content.autoComplete}
            textContentType={content.textContentType}
            importantForAutofill="yes"
            keyboardType={content.keyboardType}
            secureTextEntry={content.secure}
            autoCapitalize="none"
            autoCorrect={false}
          />
        </View>
      ))}
      <Caption>Android: importantForAutofill no</Caption>
      <Field
        testID="INP-09-not-important"
        placeholder="Promo code, never filled in"
        importantForAutofill="no"
        autoComplete="off"
        autoCapitalize="characters"
      />
    </Element>
  );
}

// MARK: - INP-10

const keywordValues = [
  { keyword: 'Password', value: 'demo-pass-4' },
  { keyword: 'Card number', value: '4242 4242 4242 4242' },
  { keyword: 'CVV', value: '123' },
  { keyword: 'SSN', value: '000-12-3456' },
];

const keywordSlug = (keyword: string) =>
  keyword.toLowerCase().replace(/ /g, '-');

export function KeywordCases() {
  const colors = useColors();
  return (
    <Element
      id="INP-10"
      title="Keyword masking cases"
      note="Nothing here is a secure field. Only a word such as “password”, in one place or another, says the value is sensitive. The ids of the first two cases are numbered so they hold no keyword. Every value is made up."
    >
      <Caption>The keyword in the placeholder</Caption>
      {keywordValues.map(({ keyword }, index) => (
        <Field
          key={keyword}
          testID={`INP-10-placeholder-${index + 1}`}
          placeholder={keyword}
          autoCorrect={false}
        />
      ))}
      <Caption>The keyword in the value</Caption>
      {keywordValues.map(({ keyword, value }, index) => (
        <Field
          key={keyword}
          testID={`INP-10-value-${index + 1}`}
          defaultValue={`${keyword}: ${value}`}
          autoCorrect={false}
        />
      ))}
      <Caption>The keyword in the testID</Caption>
      {keywordValues.map(({ keyword, value }) => (
        <Field
          key={keyword}
          testID={`INP-10-${keywordSlug(keyword)}`}
          defaultValue={value}
          autoCorrect={false}
        />
      ))}
      <Caption>The keyword in the nativeID</Caption>
      {keywordValues.map(({ keyword, value }, index) => (
        <Field
          key={keyword}
          testID={`INP-10-native-${index + 1}`}
          nativeID={keywordSlug(keyword)}
          defaultValue={value}
          autoCorrect={false}
        />
      ))}
      <Caption>The keyword in the accessibilityLabel</Caption>
      {keywordValues.map(({ keyword, value }, index) => (
        <Field
          key={keyword}
          testID={`INP-10-label-${index + 1}`}
          accessibilityLabel={keyword}
          defaultValue={value}
          autoCorrect={false}
        />
      ))}
      <Caption>One Text holding the keyword and the value</Caption>
      {keywordValues.map(({ keyword, value }, index) => (
        <Body key={keyword} testID={`INP-10-text-${index + 1}`}>
          {`${keyword}: ${value}`}
        </Body>
      ))}
      <Caption>The keyword and the value in two Texts</Caption>
      {keywordValues.map(({ keyword, value }, index) => (
        <View key={keyword} style={styles.pair}>
          <Body style={[styles.pairLabel, { color: colors.onSurfaceVariant }]}>
            {keyword}
          </Body>
          <Body testID={`INP-10-pair-${index + 1}`}>{value}</Body>
        </View>
      ))}
    </Element>
  );
}

// MARK: - INP-11

export function CursorAndSelection() {
  const colors = useColors();
  const first = useRef<FieldRef>(null);
  const second = useRef<FieldRef>(null);
  const [focused, setFocused] = useState('none');
  const [autoFocusShown, setAutoFocusShown] = useState(false);
  const [text, setText] = useState('Select a part of this sentence.');
  const [selection, setSelection] = useState({ start: 0, end: 0 });
  const length = selection.end - selection.start;
  return (
    <Element
      id="INP-11"
      title="Cursor and selection in a field"
      note="Press and hold a word for the edit menu; the menu and the handles are the system's. cursorColor and selectionHandleColor are Android only."
    >
      <Caption>focus() and blur() from buttons</Caption>
      <Field
        ref={first}
        testID="INP-11-first"
        defaultValue="First field"
        onFocus={() => setFocused('first')}
        onBlur={() => setFocused(value => (value === 'first' ? 'none' : value))}
      />
      <Field
        ref={second}
        testID="INP-11-second"
        defaultValue="Second field"
        onFocus={() => setFocused('second')}
        onBlur={() =>
          setFocused(value => (value === 'second' ? 'none' : value))
        }
      />
      <ButtonRow>
        <SmallButton
          testID="INP-11-focus-first"
          title="First"
          onPress={() => first.current?.focus()}
        />
        <SmallButton
          testID="INP-11-focus-second"
          title="Second"
          onPress={() => second.current?.focus()}
        />
        <SmallButton
          testID="INP-11-focus-none"
          title="None"
          onPress={() => {
            first.current?.blur();
            second.current?.blur();
          }}
        />
      </ButtonRow>
      <Readout testID="INP-11-focused">{`focused: ${focused}`}</Readout>
      <Caption>autoFocus: the field takes the focus when it appears</Caption>
      <SmallButton
        testID="INP-11-show-autofocus"
        title={
          autoFocusShown ? 'Remove the field' : 'Show a field with autoFocus'
        }
        onPress={() => setAutoFocusShown(value => !value)}
      />
      {autoFocusShown ? (
        <Field
          testID="INP-11-autofocus"
          autoFocus
          placeholder="Focused as it appeared"
        />
      ) : null}
      <Caption>A controlled selection, with onSelectionChange</Caption>
      <Field
        testID="INP-11-selection"
        value={text}
        onChangeText={setText}
        selection={selection}
        onSelectionChange={event => setSelection(event.nativeEvent.selection)}
      />
      <SmallButton
        testID="INP-11-select-word"
        title="Select the first word"
        onPress={() => {
          const space = text.indexOf(' ');
          setSelection({ start: 0, end: space < 0 ? text.length : space });
        }}
      />
      <Readout testID="INP-11-selection-readout">
        {length === 0
          ? `selection: cursor at ${selection.start}`
          : `selection: ${length} characters from ${selection.start}`}
      </Readout>
      <Caption>selectTextOnFocus</Caption>
      <Field
        testID="INP-11-select-on-focus"
        selectTextOnFocus
        defaultValue="All of this is selected on focus"
      />
      <Caption>selectionColor, cursorColor and selectionHandleColor</Caption>
      <Field
        testID="INP-11-colors"
        selectionColor={colors.accent}
        cursorColor={colors.accent}
        selectionHandleColor={colors.accent}
        defaultValue="Selected and edited in the accent color"
      />
      <Caption>caretHidden</Caption>
      <Field
        testID="INP-11-caret-hidden"
        caretHidden
        defaultValue="No cursor is drawn here"
      />
      <Caption>contextMenuHidden</Caption>
      <Field
        testID="INP-11-no-menu"
        contextMenuHidden
        defaultValue="No edit menu on a long press"
      />
    </Element>
  );
}

const styles = StyleSheet.create({
  bare: {
    alignSelf: 'stretch',
    fontSize: 15,
  },
  frame: {
    alignSelf: 'stretch',
    borderRadius: radius.medium,
    paddingHorizontal: 16,
    paddingVertical: 8,
  },
  focusedBorder: {
    borderWidth: 2,
  },
  restingBorder: {
    borderWidth: 1,
  },
  floatingFrame: {
    height: 60,
    justifyContent: 'flex-end',
  },
  floatingLabel: {
    position: 'absolute',
    left: 16,
    top: 18,
    // Scaling from the left edge keeps the label's start in place as it shrinks.
    transformOrigin: 'left center',
  },
  floatingInput: {
    paddingTop: 12,
  },
  iconFrame: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 10,
    borderWidth: 1,
  },
  borderless: {
    fontSize: 15,
    paddingVertical: 4,
    paddingHorizontal: 0,
  },
  grow: {
    flex: 1,
  },
  growing: {
    minHeight: 48,
    maxHeight: 120,
  },
  sideBySide: {
    alignSelf: 'stretch',
    flexDirection: 'row',
    gap: 8,
  },
  tall: {
    flex: 1,
    height: 90,
  },
  labeled: {
    alignSelf: 'stretch',
    gap: 4,
  },
  pair: {
    flexDirection: 'row',
  },
  pairLabel: {
    width: 120,
  },
});
