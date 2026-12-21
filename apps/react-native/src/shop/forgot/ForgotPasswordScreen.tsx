import React, { useEffect, useRef, useState } from 'react';
import {
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  TextInputInstance,
  View,
} from 'react-native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import Animated, {
  css,
  FadeIn,
  SlideInLeft,
  SlideInRight,
  SlideOutLeft,
  SlideOutRight,
  ZoomIn,
} from 'react-native-reanimated';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import {
  PasswordEyeButton,
  PrimaryButton,
  ShopField,
  TextButton,
} from '../components/ShopComponents';
import { AuthScreenProps } from '../navigation';

type Step = 1 | 2 | 3 | 4;

/**
 * SHP-03: forgot password, in three steps and a success state.
 *
 * A demo screen: any six digits are accepted as the code. For a recorder it has a one-time code
 * typed into one hidden field and drawn as six boxes, a countdown that changes every second, a
 * new password that must be masked, and steps that slide in and out with Reanimated.
 */
export function ForgotPasswordScreen({
  navigation,
}: AuthScreenProps<'ForgotPassword'>) {
  const colors = useColors();
  const [step, setStep] = useState<Step>(1);
  const [forward, setForward] = useState(true);
  const [email, setEmail] = useState('');
  const [emailError, setEmailError] = useState<string>();
  const [code, setCode] = useState('');
  const [secondsLeft, setSecondsLeft] = useState(30);
  const [newPassword, setNewPassword] = useState('');
  const [passwordVisible, setPasswordVisible] = useState(false);

  const go = (next: Step) => {
    setForward(next > step);
    setStep(next);
  };

  // The countdown: one second at a time while the code step is on screen.
  useEffect(() => {
    if (step !== 2 || secondsLeft <= 0) {
      return;
    }
    const timer = setTimeout(() => setSecondsLeft(left => left - 1), 1000);
    return () => clearTimeout(timer);
  }, [step, secondsLeft]);

  const sendCode = () => {
    if (!email.includes('@')) {
      setEmailError('Enter a valid email address');
      return;
    }
    setSecondsLeft(30);
    go(2);
  };

  const entering = forward ? SlideInRight : SlideInLeft;
  const exiting = forward ? SlideOutLeft : SlideOutRight;

  const header = (title: string, text: string) => (
    <View style={styles.header}>
      <Text style={[type.displaySmall, { color: colors.onSurface }]}>
        {title}
      </Text>
      <Text style={[type.bodyLarge, { color: colors.onSurfaceVariant }]}>
        {text}
      </Text>
    </View>
  );

  let body: React.ReactNode;
  if (step === 1) {
    body = (
      <>
        {header(
          'Forgot your\npassword?',
          "Enter the email you signed up with and we'll send you a six-digit code.",
        )}
        <ShopField
          testID="SHP-03-email"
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
          returnKeyType="done"
          onSubmitEditing={sendCode}
        />
        <PrimaryButton
          testID="SHP-03-send"
          title="Send code"
          onPress={sendCode}
          style={styles.gapLarge}
        />
      </>
    );
  } else if (step === 2) {
    body = (
      <>
        {header(
          'Check your\ninbox.',
          `We sent a code to ${email}. Demo screen: any six digits work.`,
        )}
        <CodeBoxes code={code} onChange={setCode} />
        <View style={styles.codeActions}>
          <TextButton
            testID="SHP-03-resend"
            title={
              secondsLeft > 0
                ? `Resend in 0:${String(secondsLeft).padStart(2, '0')}`
                : 'Resend code'
            }
            disabled={secondsLeft > 0}
            onPress={() => setSecondsLeft(30)}
          />
          <TextButton title="Change email" onPress={() => go(1)} />
        </View>
        <PrimaryButton
          testID="SHP-03-verify"
          title="Verify"
          disabled={code.length !== 6}
          onPress={() => go(3)}
          style={styles.gapSmall}
        />
      </>
    );
  } else if (step === 3) {
    body = (
      <>
        {header(
          'Set a new\npassword.',
          "Use at least 8 characters. You'll use it next time you log in.",
        )}
        <Text style={[type.labelMedium, { color: colors.onSurfaceVariant }]}>
          NEW PASSWORD
        </Text>
        <View style={styles.bigField}>
          <TextInput
            testID="SHP-03-new-password"
            accessibilityLabel="New password"
            value={newPassword}
            onChangeText={setNewPassword}
            secureTextEntry={!passwordVisible}
            textContentType="newPassword"
            autoComplete="new-password"
            autoCapitalize="none"
            autoCorrect={false}
            returnKeyType="done"
            style={[
              type.headlineSmall,
              styles.bigInput,
              { color: colors.onSurface },
            ]}
          />
          <PasswordEyeButton
            visible={passwordVisible}
            onPress={() => setPasswordVisible(visible => !visible)}
            testID="SHP-03-password-toggle"
          />
        </View>
        <View
          style={[
            styles.underline,
            {
              backgroundColor:
                newPassword.length < 8 ? colors.outline : colors.accent,
            },
          ]}
        />
        <Text
          style={[
            type.bodySmall,
            styles.gapTiny,
            { color: colors.onSurfaceVariant },
          ]}
        >
          {`${newPassword.length} characters`}
        </Text>
        <PrimaryButton
          testID="SHP-03-save"
          title="Save password"
          disabled={newPassword.length < 8}
          onPress={() => go(4)}
          style={styles.gapXLarge}
        />
      </>
    );
  }

  return (
    <View
      testID="SHP-03"
      style={[styles.page, { backgroundColor: colors.background }]}
    >
      {step !== 4 ? (
        <View
          testID="SHP-03-progress"
          accessible
          accessibilityRole="progressbar"
          accessibilityLabel={`Step ${step} of 3`}
          style={[styles.progress, { backgroundColor: colors.outlineVariant }]}
        >
          <Animated.View
            style={[
              styles.progressFill,
              {
                backgroundColor: colors.primary,
                width: `${(step / 3) * 100}%`,
              },
              transitions.width,
            ]}
          />
        </View>
      ) : null}
      {step === 4 ? (
        // The success state comes in with a zoom (catalog row ANI-01).
        <Animated.View
          testID="SHP-03-done"
          entering={ZoomIn.duration(300)}
          style={styles.done}
        >
          <Ionicons
            name="checkmark-circle"
            size={88}
            color={colors.accent}
            accessibilityElementsHidden
            importantForAccessibility="no"
          />
          <Text
            style={[
              type.headlineMedium,
              styles.doneTitle,
              { color: colors.onSurface },
            ]}
          >
            Password changed.
          </Text>
          <Text
            style={[
              type.bodyLarge,
              styles.doneText,
              { color: colors.onSurfaceVariant },
            ]}
          >
            You can log in with your new password now.
          </Text>
          <PrimaryButton
            testID="SHP-03-back-to-login"
            title="Back to log in"
            onPress={() => navigation.popTo('Login')}
            style={styles.doneButton}
          />
        </Animated.View>
      ) : (
        <Animated.View
          key={step}
          entering={entering.duration(300)}
          exiting={exiting.duration(300)}
          style={styles.stepBox}
        >
          <ScrollView
            keyboardShouldPersistTaps="handled"
            keyboardDismissMode="interactive"
            contentContainerStyle={styles.content}
          >
            {body}
          </ScrollView>
        </Animated.View>
      )}
    </View>
  );
}

/**
 * Six boxes drawn over one hidden text field. The field takes the typing and the code that
 * the system offers from a message (catalog row INP-09); the boxes show it.
 */
function CodeBoxes({
  code,
  onChange,
}: {
  code: string;
  onChange: (code: string) => void;
}) {
  const colors = useColors();
  const input = useRef<TextInputInstance>(null);
  const [focused, setFocused] = useState(false);
  return (
    <Pressable
      accessible={false}
      onPress={() => input.current?.focus()}
      style={styles.codeRow}
    >
      {[0, 1, 2, 3, 4, 5].map(index => {
        const active = focused && index === Math.min(code.length, 5);
        return (
          <View
            key={index}
            style={[
              styles.codeBox,
              {
                borderColor: active ? colors.accent : colors.outline,
              },
              active ? styles.thick : styles.thin,
            ]}
          >
            {code[index] ? (
              <Animated.Text
                entering={FadeIn.duration(120)}
                style={[type.headlineMedium, { color: colors.onSurface }]}
              >
                {code[index]}
              </Animated.Text>
            ) : null}
          </View>
        );
      })}
      <TextInput
        ref={input}
        testID="SHP-03-code"
        accessibilityLabel="Six-digit code"
        value={code}
        onChangeText={text => onChange(text.replace(/\D/g, '').slice(0, 6))}
        onFocus={() => setFocused(true)}
        onBlur={() => setFocused(false)}
        keyboardType="number-pad"
        textContentType="oneTimeCode"
        autoComplete="sms-otp"
        maxLength={6}
        caretHidden
        contextMenuHidden
        style={styles.hiddenInput}
      />
    </Pressable>
  );
}

const styles = StyleSheet.create({
  page: {
    flex: 1,
  },
  progress: {
    height: 4,
    marginHorizontal: 24,
    borderRadius: 2,
    overflow: 'hidden',
  },
  progressFill: {
    height: 4,
  },
  stepBox: {
    flex: 1,
  },
  content: {
    paddingHorizontal: 24,
    paddingBottom: 24,
  },
  header: {
    gap: 8,
    paddingTop: 24,
    paddingBottom: 28,
  },
  gapTiny: {
    marginTop: 8,
  },
  gapSmall: {
    marginTop: 8,
  },
  gapLarge: {
    marginTop: 16,
  },
  gapXLarge: {
    marginTop: 24,
  },
  codeRow: {
    flexDirection: 'row',
    gap: 8,
    // A code reads left to right in every language.
    direction: 'ltr',
  },
  codeBox: {
    flex: 1,
    aspectRatio: 0.85,
    borderRadius: radius.small,
    borderCurve: 'continuous',
    alignItems: 'center',
    justifyContent: 'center',
  },
  hiddenInput: {
    ...StyleSheet.absoluteFill,
    color: 'transparent',
    opacity: 0.02,
  },
  codeActions: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    marginTop: 16,
  },
  bigField: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  bigInput: {
    flex: 1,
    paddingVertical: 12,
  },
  underline: {
    height: 2,
  },
  done: {
    alignItems: 'center',
    paddingTop: 64,
    paddingHorizontal: 24,
  },
  doneTitle: {
    marginTop: 24,
  },
  doneText: {
    marginTop: 8,
    textAlign: 'center',
  },
  doneButton: {
    width: 220,
    marginTop: 32,
  },
  thick: {
    borderWidth: 2,
  },
  thin: {
    borderWidth: 1,
  },
});

// A bar that grows or shrinks smoothly, with a Reanimated CSS transition.
const transitions = css.create({
  width: {
    transitionProperty: 'width',
    transitionDuration: 300,
  },
});
