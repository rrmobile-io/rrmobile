import React, { useEffect, useRef, useState } from 'react';
import {
  KeyboardAvoidingView,
  Platform,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  TextInputInstance,
  View,
} from 'react-native';
import { DateTimePickerAndroid } from '@react-native-community/datetimepicker';
import { Ionicons } from '@expo/vector-icons';
import Animated, { css } from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useColors } from '../../settings/Settings';
import { type } from '../../theme/type';
import {
  Checkbox,
  PasswordEyeButton,
  PrimaryButton,
  ShopField,
  ShopFieldFrame,
} from '../components/ShopComponents';
import { useLocalSearchParams } from 'expo-router';
import { useShopFlow, useShopRoutes } from '../navigation';
import { birthDateRange, dateFromKey, dateKey, longDate } from './birthDate';

const maxNotes = 160;

/**
 * SHP-02: sign-up.
 *
 * A demo screen: nothing is sent anywhere. For a recorder it has two password fields that must
 * always be masked, a field that grows with its text, a date picker in a native sheet, and a
 * checkbox with three states.
 */
export function SignUpScreen() {
  const shopRoutes = useShopRoutes();
  const colors = useColors();
  const flow = useShopFlow();
  const insets = useSafeAreaInsets();
  const emailRef = useRef<TextInputInstance>(null);
  const passwordRef = useRef<TextInputInstance>(null);
  const confirmRef = useRef<TextInputInstance>(null);

  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [passwordVisible, setPasswordVisible] = useState(false);
  const [confirm, setConfirm] = useState('');
  const [birthDate, setBirthDate] = useState<string>();
  const [notes, setNotes] = useState('');
  const [terms, setTerms] = useState(false);
  const [news, setNews] = useState(false);
  const [showErrors, setShowErrors] = useState(false);
  const [loading, setLoading] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);

  useEffect(() => () => clearTimeout(timer.current), []);

  // The iOS sheet hands the chosen date back as a parameter of this screen.
  const { birthDate: picked } = useLocalSearchParams<{ birthDate?: string }>();
  useEffect(() => {
    if (picked) {
      setBirthDate(picked);
    }
  }, [picked]);

  const error = (wrong: boolean, message: string) =>
    showErrors && wrong ? message : undefined;

  const valid =
    name.trim() !== '' &&
    email.includes('@') &&
    password.length >= 8 &&
    confirm === password &&
    birthDate !== undefined &&
    terms;

  const submit = () => {
    setShowErrors(true);
    if (!valid) {
      return;
    }
    setLoading(true);
    timer.current = setTimeout(() => {
      setLoading(false);
      flow.enter(true);
    }, 1200);
  };

  // iOS shows the calendar in a native form sheet (catalog rows OVL-08 and OVL-06). Android's
  // date picker is a dialog of its own, as in the Compose app.
  const openDatePicker = () => {
    if (Platform.OS === 'android') {
      DateTimePickerAndroid.open({
        value: birthDate ? dateFromKey(birthDate) : birthDateRange.start,
        mode: 'date',
        display: 'calendar',
        minimumDate: birthDateRange.min,
        maximumDate: birthDateRange.max,
        onChange: (event, date) => {
          if (event.type === 'set' && date) {
            setBirthDate(dateKey(date));
          }
        },
      });
    } else {
      shopRoutes.birthDate(birthDate);
    }
  };

  const allState = terms && news ? true : terms || news ? 'mixed' : false;

  return (
    <KeyboardAvoidingView
      testID="SHP-02"
      style={[styles.page, { backgroundColor: colors.background }]}
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      keyboardVerticalOffset={Platform.OS === 'ios' ? 100 : 0}
    >
      <ScrollView
        keyboardShouldPersistTaps="handled"
        keyboardDismissMode="interactive"
        contentContainerStyle={[
          styles.content,
          { paddingBottom: 24 + insets.bottom },
        ]}
      >
        <Text style={[type.displaySmall, { color: colors.onSurface }]}>
          {'Create your\naccount.'}
        </Text>
        <Text
          style={[
            type.bodyLarge,
            styles.lead,
            { color: colors.onSurfaceVariant },
          ]}
        >
          Save your sizes, track orders and get early access to new drops.
        </Text>

        <View style={styles.fields}>
          <ShopField
            testID="SHP-02-name"
            label="Full name"
            error={error(name.trim() === '', 'Enter your name')}
            value={name}
            onChangeText={setName}
            textContentType="name"
            autoComplete="name"
            autoCapitalize="words"
            returnKeyType="next"
            submitBehavior="submit"
            onSubmitEditing={() => emailRef.current?.focus()}
          />
          <ShopField
            ref={emailRef}
            testID="SHP-02-email"
            label="Email"
            error={error(!email.includes('@'), 'Enter a valid email address')}
            value={email}
            onChangeText={setEmail}
            placeholder="you@example.com"
            keyboardType="email-address"
            textContentType="emailAddress"
            autoComplete="email"
            autoCapitalize="none"
            autoCorrect={false}
            returnKeyType="next"
            submitBehavior="submit"
            onSubmitEditing={() => passwordRef.current?.focus()}
          />
          <View style={styles.passwordBlock}>
            <ShopField
              ref={passwordRef}
              testID="SHP-02-password"
              label="Password"
              error={error(password.length < 8, 'Use at least 8 characters')}
              value={password}
              onChangeText={setPassword}
              secureTextEntry={!passwordVisible}
              textContentType="newPassword"
              autoComplete="new-password"
              autoCapitalize="none"
              autoCorrect={false}
              returnKeyType="next"
              submitBehavior="submit"
              onSubmitEditing={() => confirmRef.current?.focus()}
              trailing={
                <PasswordEyeButton
                  visible={passwordVisible}
                  onPress={() => setPasswordVisible(visible => !visible)}
                  testID="SHP-02-password-toggle"
                />
              }
            />
            <PasswordStrengthMeter password={password} />
          </View>
          <ShopField
            ref={confirmRef}
            testID="SHP-02-confirm"
            label="Confirm password"
            error={error(confirm !== password, 'The passwords do not match')}
            value={confirm}
            onChangeText={setConfirm}
            secureTextEntry
            textContentType="newPassword"
            autoComplete="new-password"
            autoCapitalize="none"
            returnKeyType="done"
          />
          <Pressable
            testID="SHP-02-birth-date"
            accessibilityRole="button"
            accessibilityLabel={`Date of birth, ${
              birthDate ? longDate(birthDate) : 'not chosen'
            }`}
            accessibilityHint="Opens the calendar"
            onPress={openDatePicker}
          >
            <ShopFieldFrame
              label="Date of birth"
              error={error(
                birthDate === undefined,
                'Choose your date of birth',
              )}
              trailing={
                <Ionicons
                  name="calendar-outline"
                  size={22}
                  color={colors.onSurfaceVariant}
                  style={styles.trailingIcon}
                />
              }
            >
              <Text
                style={[
                  type.bodyLarge,
                  {
                    color: birthDate
                      ? colors.onSurface
                      : colors.onSurfaceVariant,
                  },
                ]}
              >
                {birthDate ? longDate(birthDate) : 'Choose a date'}
              </Text>
            </ShopFieldFrame>
          </Pressable>
          <View>
            {/* A field that grows from two to six lines (catalog row INP-03). */}
            <ShopField
              testID="SHP-02-notes"
              label="Style notes (optional)"
              value={notes}
              onChangeText={text => setNotes(text.slice(0, maxNotes))}
              placeholder="Colours you love, fits you avoid…"
              multiline
              maxLength={maxNotes}
              autoCapitalize="sentences"
              style={styles.notes}
            />
            <Text
              style={[
                type.bodySmall,
                styles.counter,
                { color: colors.onSurfaceVariant },
              ]}
            >
              {`${notes.length} / ${maxNotes}`}
            </Text>
          </View>
        </View>

        <View style={styles.agreements}>
          <Checkbox
            testID="SHP-02-agree-all"
            checked={allState}
            onPress={() => {
              const all = !(terms && news);
              setTerms(all);
              setNews(all);
            }}
            label={
              <Text style={[type.titleSmall, { color: colors.onSurface }]}>
                Agree to all
              </Text>
            }
          />
          <View style={styles.indented}>
            <Checkbox
              testID="SHP-02-terms"
              checked={terms}
              onPress={() => setTerms(on => !on)}
              label={
                <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
                  I accept the terms and privacy notice
                </Text>
              }
            />
            {showErrors && !terms ? (
              <Text
                style={[
                  type.bodySmall,
                  styles.termsError,
                  { color: colors.error },
                ]}
              >
                Accept the terms to continue
              </Text>
            ) : null}
            <Checkbox
              testID="SHP-02-news"
              checked={news}
              onPress={() => setNews(on => !on)}
              label={
                <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
                  Email me about new drops
                </Text>
              }
            />
            <Checkbox
              testID="SHP-02-club"
              checked={false}
              disabled
              onPress={() => {}}
              label={
                <Text
                  style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}
                >
                  {"Join the members' club (opens soon)"}
                </Text>
              }
            />
          </View>
        </View>

        <PrimaryButton
          testID="SHP-02-submit"
          title="Create account"
          loading={loading}
          onPress={submit}
          style={styles.submit}
        />
        <Text
          style={[
            type.bodySmall,
            styles.note,
            { color: colors.onSurfaceVariant },
          ]}
        >
          Demo screen. Nothing is sent anywhere.
        </Text>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}

/** One point each for: eight characters, a digit, both cases, a symbol. */
function strength(password: string): number {
  let score = 0;
  if (password.length >= 8) {
    score += 1;
  }
  if (/\d/.test(password)) {
    score += 1;
  }
  if (/[A-Z]/.test(password) && /[a-z]/.test(password)) {
    score += 1;
  }
  if (/[^A-Za-z0-9]/.test(password)) {
    score += 1;
  }
  return score;
}

/**
 * How strong a password is, as a bar made of views and a word (catalog row PRG-01). The bar's
 * width changes with a Reanimated CSS transition.
 */
function PasswordStrengthMeter({ password }: { password: string }) {
  const colors = useColors();
  const score = strength(password);
  const label =
    password === ''
      ? ''
      : score <= 1
      ? 'Weak'
      : score === 2
      ? 'Fair'
      : score === 3
      ? 'Good'
      : 'Strong';
  const color =
    score <= 1 ? colors.error : score === 2 ? colors.accent : colors.primary;
  const fraction = password === '' ? 0 : score / 4;
  return (
    <View style={styles.meter}>
      <View
        testID="SHP-02-strength"
        accessible
        accessibilityRole="progressbar"
        accessibilityLabel="Password strength"
        accessibilityValue={{ text: label || 'None' }}
        style={[styles.meterTrack, { backgroundColor: colors.outlineVariant }]}
      >
        <Animated.View
          style={[
            styles.meterFill,
            {
              backgroundColor: color,
              width: `${fraction * 100}%`,
            },
            transitions.width,
          ]}
        />
      </View>
      <Text
        style={[
          type.labelMedium,
          styles.meterLabel,
          { color: colors.onSurfaceVariant },
        ]}
      >
        {label}
      </Text>
    </View>
  );
}

const styles = StyleSheet.create({
  page: {
    flex: 1,
  },
  content: {
    paddingHorizontal: 24,
    paddingTop: 8,
  },
  lead: {
    marginTop: 8,
    marginBottom: 24,
  },
  fields: {
    gap: 12,
  },
  passwordBlock: {
    gap: 6,
  },
  trailingIcon: {
    width: 44,
    textAlign: 'center',
  },
  notes: {
    minHeight: 44,
    maxHeight: 132,
    textAlignVertical: 'top',
  },
  counter: {
    alignSelf: 'flex-end',
    marginTop: 4,
    paddingHorizontal: 16,
  },
  agreements: {
    marginTop: 12,
  },
  indented: {
    paddingStart: 28,
  },
  termsError: {
    paddingStart: 34,
    paddingBottom: 4,
  },
  submit: {
    marginTop: 16,
  },
  note: {
    marginTop: 8,
  },
  meter: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingHorizontal: 4,
  },
  meterTrack: {
    flex: 1,
    height: 4,
    borderRadius: 2,
    overflow: 'hidden',
  },
  meterFill: {
    height: 4,
    borderRadius: 2,
  },
  meterLabel: {
    width: 52,
  },
});

// A bar that grows or shrinks smoothly, with a Reanimated CSS transition.
const transitions = css.create({
  width: {
    transitionProperty: 'width',
    transitionDuration: 200,
  },
});
