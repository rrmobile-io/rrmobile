import React, { useEffect, useRef, useState } from 'react';
import {
  KeyboardAvoidingView,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
  TextInputInstance,
  View,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useColors } from '../../settings/Settings';
import { type } from '../../theme/type';
import {
  Checkbox,
  LabeledDivider,
  OutlinedButton,
  PasswordEyeButton,
  PrimaryButton,
  ShopField,
  ShopWordmark,
  TextButton,
} from '../components/ShopComponents';
import { AuthScreenProps, useShopFlow } from '../navigation';

/**
 * SHP-01: shop login.
 *
 * A demo screen: any email and a password of six characters or more "logs in". Nothing is sent
 * anywhere. What a recorder must get right here is masking: the password is always masked, and
 * the email is typed input. The password is one TextInput whose secureTextEntry the eye button
 * flips (catalog row INP-08).
 */
export function LoginScreen({ navigation }: AuthScreenProps<'Login'>) {
  const colors = useColors();
  const flow = useShopFlow();
  const insets = useSafeAreaInsets();
  const passwordRef = useRef<TextInputInstance>(null);

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [passwordVisible, setPasswordVisible] = useState(false);
  const [rememberMe, setRememberMe] = useState(true);
  const [emailError, setEmailError] = useState<string>();
  const [passwordError, setPasswordError] = useState<string>();
  const [loading, setLoading] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);

  useEffect(() => () => clearTimeout(timer.current), []);

  const submit = () => {
    const nextEmailError = email.includes('@')
      ? undefined
      : 'Enter a valid email address';
    const nextPasswordError =
      password.length >= 6 ? undefined : 'Use at least 6 characters';
    setEmailError(nextEmailError);
    setPasswordError(nextPasswordError);
    if (nextEmailError || nextPasswordError) {
      return;
    }
    setLoading(true);
    timer.current = setTimeout(() => {
      setLoading(false);
      flow.enter(true);
    }, 900);
  };

  return (
    <KeyboardAvoidingView
      testID="SHP-01"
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
        <ShopWordmark />
        <Text
          style={[
            type.displayMedium,
            styles.title,
            { color: colors.onSurface },
          ]}
        >
          {'Welcome\nback.'}
        </Text>
        <Text
          style={[
            type.bodyLarge,
            styles.lead,
            { color: colors.onSurfaceVariant },
          ]}
        >
          Log in to see your orders, saved sizes and wishlist.
        </Text>

        <View style={styles.fields}>
          <ShopField
            testID="SHP-01-email"
            label="Email"
            error={emailError}
            value={email}
            onChangeText={text => {
              setEmail(text);
              setEmailError(undefined);
            }}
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
          <ShopField
            ref={passwordRef}
            testID="SHP-01-password"
            label="Password"
            error={passwordError}
            value={password}
            onChangeText={text => {
              setPassword(text);
              setPasswordError(undefined);
            }}
            secureTextEntry={!passwordVisible}
            textContentType="password"
            autoComplete="current-password"
            autoCapitalize="none"
            autoCorrect={false}
            returnKeyType="done"
            onSubmitEditing={submit}
            trailing={
              <PasswordEyeButton
                visible={passwordVisible}
                onPress={() => setPasswordVisible(visible => !visible)}
                testID="SHP-01-password-toggle"
              />
            }
          />
        </View>

        <View style={styles.optionsRow}>
          <Checkbox
            testID="SHP-01-remember"
            checked={rememberMe}
            onPress={() => setRememberMe(on => !on)}
            label={
              <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
                Remember me
              </Text>
            }
          />
          <TextButton
            testID="SHP-01-forgot"
            title="Forgot password?"
            onPress={() => navigation.navigate('ForgotPassword')}
          />
        </View>

        <PrimaryButton
          testID="SHP-01-submit"
          title="Log in"
          loading={loading}
          onPress={submit}
          style={styles.submit}
        />

        <View style={styles.divider}>
          <LabeledDivider text="or" />
        </View>

        <OutlinedButton
          testID="SHP-01-guest"
          title="Continue as guest"
          disabled={loading}
          onPress={() => flow.enter(false)}
        />

        <View style={styles.signUpRow}>
          <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
            New here?
          </Text>
          <TextButton
            testID="SHP-01-sign-up"
            title="Create an account"
            onPress={() => navigation.navigate('SignUp')}
          />
        </View>

        <Text
          style={[
            type.bodySmall,
            styles.note,
            { color: colors.onSurfaceVariant },
          ]}
        >
          Demo screen. Any email and a password of 6 or more characters work.
          Nothing is sent anywhere.
        </Text>
      </ScrollView>
    </KeyboardAvoidingView>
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
  title: {
    marginTop: 32,
  },
  lead: {
    marginTop: 12,
  },
  fields: {
    marginTop: 32,
    gap: 12,
  },
  optionsRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginTop: 4,
  },
  submit: {
    marginTop: 12,
  },
  divider: {
    marginVertical: 20,
  },
  signUpRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 4,
    marginTop: 12,
  },
  note: {
    marginTop: 8,
  },
});
