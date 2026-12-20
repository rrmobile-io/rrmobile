import React, { useCallback, useLayoutEffect, useRef, useState } from 'react';
import {
  ActivityIndicator,
  Alert,
  BackHandler,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  TextInputInstance,
  TextInputProps,
  View,
} from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { useFocusEffect, useNavigation } from 'expo-router';
import Animated, {
  FadeIn,
  FadeInUp,
  FadeOut,
  SlideInLeft,
  SlideInRight,
  SlideOutLeft,
  SlideOutRight,
} from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { RRMask } from '../../sdk/Markers';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import {
  Address,
  addressLines,
  customer,
  DeliveryOption,
  deliveryOption,
  deliveryOptions,
  Order,
  Store,
  stores,
} from '../data/shopAccount';
import { formatPrice } from '../data/shopData';
import {
  lineProduct,
  lineTotal,
  Totals,
  totals as totalsOf,
  useShop,
  useShopStore,
} from '../data/shopState';
import {
  EmptyState,
  HeaderIconButton,
  OutlinedButton,
  PrimaryButton,
  ShopField,
  TextButton,
} from '../components/ShopComponents';
import { TotalsTable } from '../components/TotalsTable';
import type { ParamListBase } from 'expo-router/react-navigation';
import type { NativeStackNavigationProp } from 'expo-router';
import { useShopFlow, useShopRoutes } from '../navigation';
import { OrderConfirmation } from './OrderConfirmation';
import {
  cardExpiryText,
  CardForm,
  cardIsComplete,
  cardLast4,
  emptyCard,
  PaymentStep,
} from './PaymentStep';

type Step = 0 | 1 | 2 | 3;

const stepTitles = ['Address', 'Delivery', 'Payment', 'Review'];
const nextTitles = [
  'Continue to delivery',
  'Continue to payment',
  'Review order',
];

/** What the address step collects. */
type AddressForm = {
  name: string;
  street: string;
  apartment: string;
  city: string;
  state: string;
  zip: string;
  country: string;
  phone: string;
};

type AddressField = keyof AddressForm;

const emptyAddress: AddressForm = {
  name: '',
  street: '',
  apartment: '',
  city: '',
  state: '',
  zip: '',
  country: 'United States',
  phone: '',
};

/**
 * What is wrong with each field that is not filled in well enough. The fields take whatever
 * is typed and are checked here: refusing a key while the user types can lose the keys after.
 */
function addressProblems(
  form: AddressForm,
): Partial<Record<AddressField, string>> {
  const problems: Partial<Record<AddressField, string>> = {};
  const check = (
    field: AddressField,
    rule: string,
    isGood: (value: string) => boolean,
  ) => {
    const value = form[field].trim();
    if (value === '') {
      problems[field] = 'Required';
    } else if (!isGood(value)) {
      problems[field] = rule;
    }
  };
  check('name', '', () => true);
  check('street', '', () => true);
  check('city', '', () => true);
  check('state', 'Use 2 letters', value => /^\p{L}{2}$/u.test(value));
  check('zip', 'Use 5 digits', value => /^\d{5}$/.test(value));
  check('phone', 'Not a phone number', value => {
    const digits = value.replace(/\D/g, '').length;
    return digits >= 7 && digits <= 15 && /^[\d+ ()-]+$/.test(value);
  });
  return problems;
}

function addressOf(form: AddressForm): Address {
  return {
    fullName: form.name.trim(),
    street: form.street.trim(),
    apartment: form.apartment.trim(),
    city: form.city.trim(),
    region: form.state.trim().toUpperCase(),
    postalCode: form.zip.trim(),
    country: form.country.trim(),
    phone: form.phone.trim(),
  };
}

/**
 * SHP-09: checkout, in four steps, and the confirmation after it.
 *
 * For a recorder this is the screen where masking matters most: an address, a phone number and
 * a card. It also has a group of radio rows, the system's alert, a wait behind a scrim and a
 * Lottie animation. The address and the card on the review step are inside RRMask.
 */
export function CheckoutScreen() {
  const navigation = useNavigation<NativeStackNavigationProp<ParamListBase>>();
  const shopRoutes = useShopRoutes();
  const colors = useColors();
  const shop = useShop();
  const store = useShopStore();
  const flow = useShopFlow();
  const insets = useSafeAreaInsets();

  const [step, setStep] = useState<Step>(0);
  const [forward, setForward] = useState(true);
  const [showErrors, setShowErrors] = useState(false);
  const [address, setAddress] = useState(emptyAddress);
  const [delivery, setDelivery] = useState<DeliveryOption>('standard');
  const [card, setCard] = useState<CardForm>(emptyCard);
  const [placing, setPlacing] = useState(false);
  const [placedOrder, setPlacedOrder] = useState<Order>();
  const placingTimer = useRef<ReturnType<typeof setTimeout>>(undefined);

  const pickUpStore = stores.find(item => item.id === shop.pickUpStoreId);
  const totals = totalsOf(shop, delivery);

  const stepIsValid =
    step === 0
      ? Object.keys(addressProblems(address)).length === 0
      : step === 1
      ? delivery !== 'pickUp' || pickUpStore !== undefined
      : step === 2
      ? cardIsComplete(card)
      : true;

  const go = (next: Step) => {
    setForward(next > step);
    setShowErrors(false);
    setStep(next);
  };

  // Back to the shop's first screen of the bag tab, then to another tab.
  const leaveFor = useCallback(
    (tab: 'home' | 'profile') => {
      navigation.popToTop();
      flow.showTab(tab);
    },
    [navigation, flow],
  );

  /** The back button: a step back, out of the checkout, or, once placed, home. */
  const goBack = useCallback(() => {
    if (placedOrder) {
      leaveFor('home');
    } else if (step > 0) {
      setForward(false);
      setShowErrors(false);
      setStep((step - 1) as Step);
    } else {
      navigation.goBack();
    }
  }, [placedOrder, step, navigation, leaveFor]);

  // Android's back button and gesture do what the header's back button does.
  useFocusEffect(
    useCallback(() => {
      const subscription = BackHandler.addEventListener(
        'hardwareBackPress',
        () => {
          goBack();
          return true;
        },
      );
      return () => subscription.remove();
    }, [goBack]),
  );

  useFocusEffect(
    useCallback(() => () => clearTimeout(placingTimer.current), []),
  );

  const renderBack = useCallback(
    () => (
      <HeaderIconButton
        icon={placedOrder ? 'close' : 'chevron-back'}
        label={placedOrder ? 'Close' : 'Back'}
        testID="SHP-09-back"
        onPress={goBack}
      />
    ),
    [placedOrder, goBack],
  );

  useLayoutEffect(() => {
    navigation.setOptions({
      title: placedOrder ? 'Order placed' : 'Checkout',
      headerBackVisible: false,
      headerLeft: renderBack,
    });
  }, [navigation, placedOrder, renderBack]);

  /** The fake payment: a short wait behind a scrim, then the order exists. */
  const placeOrder = () => {
    setPlacing(true);
    placingTimer.current = setTimeout(() => {
      setPlacing(false);
      setPlacedOrder(store.placeOrder(totals.total));
    }, 1200);
  };

  const goForward = () => {
    if (!stepIsValid) {
      setShowErrors(true);
      return;
    }
    if (step < 3) {
      go((step + 1) as Step);
      return;
    }
    // The system's alert, to confirm the order (catalog row OVL-07).
    Alert.alert(
      'Place your order?',
      `You will pay ${formatPrice(
        totals.total,
      )} with the card ending in ${cardLast4(
        card,
      )}. This is a demo: nothing is charged.`,
      [
        { text: 'Not yet', style: 'cancel' },
        { text: 'Place order', onPress: placeOrder },
      ],
    );
  };

  if (placedOrder) {
    return (
      <Animated.View
        testID="SHP-09"
        entering={FadeIn.duration(300)}
        style={[styles.page, { backgroundColor: colors.background }]}
      >
        <OrderConfirmation
          order={placedOrder}
          onContinueShopping={() => leaveFor('home')}
          onViewOrders={() => leaveFor('profile')}
        />
      </Animated.View>
    );
  }

  if (shop.bag.length === 0) {
    return (
      <View
        testID="SHP-09"
        style={[styles.page, { backgroundColor: colors.background }]}
      >
        <EmptyState
          title="Nothing to check out"
          text="Your bag is empty."
          action={
            <OutlinedButton title="Back" onPress={() => navigation.goBack()} />
          }
        />
      </View>
    );
  }

  let content: React.ReactNode;
  if (step === 0) {
    content = (
      <AddressStep
        form={address}
        onChange={setAddress}
        showErrors={showErrors}
        signedIn={shop.signedIn}
      />
    );
  } else if (step === 1) {
    content = (
      <DeliveryStep
        option={delivery}
        onChange={setDelivery}
        store={pickUpStore}
        showErrors={showErrors}
        standardPrice={totalsOf(shop, 'standard').delivery}
        onChooseStore={() => shopRoutes.stores(true)}
      />
    );
  } else if (step === 2) {
    content = (
      <PaymentStep card={card} onChange={setCard} showErrors={showErrors} />
    );
  } else {
    content = (
      <ReviewStep
        address={address}
        delivery={delivery}
        store={pickUpStore}
        card={card}
        totals={totals}
        onEdit={go}
      />
    );
  }

  return (
    <View
      testID="SHP-09"
      style={[styles.page, { backgroundColor: colors.background }]}
    >
      <StepIndicator current={step} onSelect={go} />
      {/* A step slides in from the side it comes from, and the old one leaves the other way. */}
      <Animated.View
        key={step}
        entering={(forward ? SlideInRight : SlideInLeft).duration(300)}
        exiting={(forward ? SlideOutLeft : SlideOutRight).duration(300)}
        style={styles.page}
      >
        {content}
      </Animated.View>
      <View
        style={[
          styles.bar,
          {
            paddingBottom: 12 + insets.bottom,
            backgroundColor: colors.surfaceContainerLow,
            borderTopColor: colors.outlineVariant,
          },
        ]}
      >
        <PrimaryButton
          testID="SHP-09-continue"
          title={
            step === 3
              ? `Place order · ${formatPrice(totals.total)}`
              : nextTitles[step]
          }
          disabled={placing}
          onPress={goForward}
        />
      </View>
      {placing ? (
        <Animated.View
          testID="SHP-09-placing"
          entering={FadeIn.duration(200)}
          exiting={FadeOut.duration(200)}
          style={[StyleSheet.absoluteFill, styles.scrim]}
        >
          <View
            style={[
              styles.placingCard,
              { backgroundColor: colors.surfaceContainerHigh },
            ]}
          >
            <ActivityIndicator size="large" color={colors.onSurface} />
            <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
              Placing your order…
            </Text>
          </View>
        </Animated.View>
      ) : null}
    </View>
  );
}

/**
 * The four steps in a row: done, active and still to come. A finished step can be tapped to
 * go back to it (catalog row PRG-04).
 */
function StepIndicator({
  current,
  onSelect,
}: {
  current: Step;
  onSelect: (step: Step) => void;
}) {
  const colors = useColors();
  return (
    <View testID="SHP-09-steps" style={styles.steps}>
      {stepTitles.map((title, index) => {
        const done = index < current;
        const active = index === current;
        return (
          <Pressable
            key={title}
            testID={`SHP-09-step-${index}`}
            accessibilityRole="button"
            accessibilityLabel={`Step ${index + 1}, ${title}${
              done ? ', done' : ''
            }`}
            accessibilityState={{ selected: active, disabled: !done }}
            disabled={!done}
            onPress={() => onSelect(index as Step)}
            style={styles.step}
          >
            <View
              style={[
                styles.stepCircle,
                {
                  backgroundColor:
                    done || active ? colors.primary : colors.surfaceVariant,
                },
              ]}
            >
              {done ? (
                <Ionicons name="checkmark" size={13} color={colors.onPrimary} />
              ) : (
                <Text
                  style={[
                    type.labelMedium,
                    {
                      color: active
                        ? colors.onPrimary
                        : colors.onSurfaceVariant,
                    },
                  ]}
                >
                  {index + 1}
                </Text>
              )}
            </View>
            <Text
              numberOfLines={1}
              style={[
                type.labelMedium,
                { color: active ? colors.onSurface : colors.onSurfaceVariant },
              ]}
            >
              {title}
            </Text>
          </Pressable>
        );
      })}
    </View>
  );
}

type FieldSpec = {
  field: AddressField;
  label: string;
  input: TextInputProps;
};

const addressFields: FieldSpec[] = [
  {
    field: 'name',
    label: 'Full name',
    input: {
      textContentType: 'name',
      autoComplete: 'name',
      autoCapitalize: 'words',
    },
  },
  {
    field: 'street',
    label: 'Street address',
    input: {
      textContentType: 'streetAddressLine1',
      autoComplete: 'address-line1',
      autoCapitalize: 'words',
    },
  },
  {
    field: 'apartment',
    label: 'Apartment, suite (optional)',
    input: {
      textContentType: 'streetAddressLine2',
      autoComplete: 'address-line2',
      autoCapitalize: 'words',
    },
  },
  {
    field: 'city',
    label: 'City',
    input: {
      textContentType: 'addressCity',
      autoComplete: 'postal-address-locality',
      autoCapitalize: 'words',
    },
  },
  {
    field: 'state',
    label: 'State',
    input: {
      textContentType: 'addressState',
      autoComplete: 'postal-address-region',
      autoCapitalize: 'characters',
    },
  },
  {
    field: 'zip',
    label: 'ZIP code',
    input: {
      textContentType: 'postalCode',
      autoComplete: 'postal-code',
      keyboardType: 'number-pad',
    },
  },
  {
    field: 'country',
    label: 'Country',
    input: {
      textContentType: 'countryName',
      autoComplete: 'country',
      autoCapitalize: 'words',
    },
  },
  {
    field: 'phone',
    label: 'Phone',
    input: {
      textContentType: 'telephoneNumber',
      autoComplete: 'tel',
      keyboardType: 'phone-pad',
    },
  },
];

/**
 * Step 1: where the order goes. Every field says what it holds, so the keyboard can offer the
 * user's own address.
 */
function AddressStep({
  form,
  onChange,
  showErrors,
  signedIn,
}: {
  form: AddressForm;
  onChange: (form: AddressForm) => void;
  showErrors: boolean;
  signedIn: boolean;
}) {
  const colors = useColors();
  const problems = showErrors ? addressProblems(form) : {};
  const inputs = useRef<
    Partial<Record<AddressField, TextInputInstance | null>>
  >({});

  const field = (spec: FieldSpec, index: number) => {
    const next = addressFields[index + 1]?.field;
    return (
      <ShopField
        key={spec.field}
        ref={input => {
          inputs.current[spec.field] = input;
        }}
        testID={`SHP-09-address-${spec.field}`}
        label={spec.label}
        error={problems[spec.field]}
        value={form[spec.field]}
        onChangeText={text => onChange({ ...form, [spec.field]: text })}
        // Capitals once the field is left, not while it is typed in.
        onBlur={
          spec.field === 'state'
            ? () => onChange({ ...form, state: form.state.toUpperCase() })
            : undefined
        }
        autoCorrect={false}
        returnKeyType={next ? 'next' : 'done'}
        submitBehavior={next ? 'submit' : 'blurAndSubmit'}
        onSubmitEditing={() =>
          next ? inputs.current[next]?.focus() : undefined
        }
        {...spec.input}
      />
    );
  };

  return (
    <ScrollView
      testID="SHP-09-address"
      keyboardDismissMode="interactive"
      keyboardShouldPersistTaps="handled"
      contentContainerStyle={styles.stepContent}
    >
      <Text
        style={[type.titleLarge, styles.stepTitle, { color: colors.onSurface }]}
      >
        Where should it go?
      </Text>
      {signedIn ? (
        <TextButton
          testID="SHP-09-saved-address"
          title="Use my saved address"
          icon="location-outline"
          onPress={() => {
            const saved = customer.address;
            onChange({
              name: saved.fullName,
              street: saved.street,
              apartment: saved.apartment,
              city: saved.city,
              state: saved.region,
              zip: saved.postalCode,
              country: saved.country,
              phone: saved.phone,
            });
          }}
        />
      ) : null}
      {addressFields.slice(0, 4).map((spec, index) => field(spec, index))}
      <View style={styles.pair}>
        <View style={styles.half}>{field(addressFields[4], 4)}</View>
        <View style={styles.half}>{field(addressFields[5], 5)}</View>
      </View>
      {field(addressFields[6], 6)}
      {field(addressFields[7], 7)}
    </ScrollView>
  );
}

/** Step 2: three radio rows, and the store when the order is picked up (catalog row SEL-03). */
function DeliveryStep({
  option,
  onChange,
  store,
  showErrors,
  standardPrice,
  onChooseStore,
}: {
  option: DeliveryOption;
  onChange: (option: DeliveryOption) => void;
  store?: Store;
  showErrors: boolean;
  standardPrice: number;
  onChooseStore: () => void;
}) {
  const colors = useColors();
  return (
    <ScrollView contentContainerStyle={styles.stepContent}>
      <Text style={[type.titleLarge, { color: colors.onSurface }]}>
        How should it arrive?
      </Text>
      <View
        testID="SHP-09-delivery"
        accessibilityRole="radiogroup"
        style={styles.choices}
      >
        {deliveryOptions.map(choice => {
          const selected = choice.id === option;
          const price = choice.id === 'standard' ? standardPrice : choice.price;
          return (
            <Pressable
              key={choice.id}
              testID={`SHP-09-delivery-${choice.id.toLowerCase()}`}
              accessibilityRole="radio"
              accessibilityState={{ checked: selected }}
              onPress={() => onChange(choice.id)}
              style={[
                styles.choice,
                {
                  borderColor: selected
                    ? colors.primary
                    : colors.outlineVariant,
                },
                selected ? styles.thick : styles.thin,
              ]}
            >
              <Ionicons
                name={selected ? 'radio-button-on' : 'radio-button-off'}
                size={22}
                color={selected ? colors.primary : colors.outline}
              />
              <View style={styles.choiceText}>
                <Text style={[type.titleMedium, { color: colors.onSurface }]}>
                  {choice.title}
                </Text>
                <Text
                  style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}
                >
                  {choice.detail}
                </Text>
              </View>
              <Text style={[type.titleSmall, { color: colors.onSurface }]}>
                {price === 0 ? 'Free' : formatPrice(price)}
              </Text>
            </Pressable>
          );
        })}
      </View>
      {option === 'pickUp' ? (
        <Animated.View
          entering={FadeInUp.duration(200)}
          exiting={FadeOut.duration(150)}
          style={[styles.storeRow, { borderColor: colors.outlineVariant }]}
        >
          <Ionicons
            name="storefront-outline"
            size={20}
            color={colors.onSurface}
          />
          <Text
            testID="SHP-09-store"
            style={[
              type.bodyLarge,
              styles.storeName,
              {
                color: !store && showErrors ? colors.error : colors.onSurface,
              },
            ]}
          >
            {store?.name ?? 'No store chosen yet'}
          </Text>
          <TextButton
            testID="SHP-09-choose-store"
            title={store ? 'Change' : 'Choose'}
            onPress={onChooseStore}
          />
        </Animated.View>
      ) : null}
    </ScrollView>
  );
}

/** Step 4: everything once more, each part with a way back to its step. */
function ReviewStep({
  address,
  delivery,
  store,
  card,
  totals,
  onEdit,
}: {
  address: AddressForm;
  delivery: DeliveryOption;
  store?: Store;
  card: CardForm;
  totals: Totals;
  onEdit: (step: Step) => void;
}) {
  const colors = useColors();
  const shop = useShop();
  const shipping = addressOf(address);
  const option = deliveryOption(delivery);
  const big = [type.bodyLarge, { color: colors.onSurface }];
  const small = [type.bodyMedium, { color: colors.onSurface }];
  return (
    <ScrollView
      testID="SHP-09-review"
      contentContainerStyle={styles.stepContent}
    >
      <Text style={[type.titleLarge, { color: colors.onSurface }]}>
        Check your order
      </Text>
      <ReviewSection
        title={delivery === 'pickUp' ? 'Billing address' : 'Ship to'}
        onEdit={() => onEdit(0)}
      >
        {/* The address and the card are private: these two blocks are masked. */}
        <RRMask testID="SHP-09-review-address">
          <Text style={big}>{shipping.fullName}</Text>
          {addressLines(shipping).map(line => (
            <Text key={line} style={small}>
              {line}
            </Text>
          ))}
          <Text style={small}>{shipping.phone}</Text>
        </RRMask>
      </ReviewSection>
      <ReviewSection title="Delivery" onEdit={() => onEdit(1)}>
        <Text style={big}>{option.title}</Text>
        <Text style={small}>
          {delivery === 'pickUp' ? store?.name ?? '' : option.detail}
        </Text>
      </ReviewSection>
      <ReviewSection title="Payment" onEdit={() => onEdit(2)}>
        <RRMask testID="SHP-09-review-card">
          <Text style={big}>{`Card ending in ${cardLast4(card)}`}</Text>
          <Text style={small}>{`Expires ${cardExpiryText(card)} · ${
            card.name
          }`}</Text>
        </RRMask>
      </ReviewSection>
      <ReviewSection title={`Items (${shop.bagCount})`}>
        <View style={styles.items}>
          {shop.bag.map(line => (
            <View key={line.id} style={styles.itemRow}>
              <Text style={[small, styles.itemName]}>
                {`${line.quantity} × ${lineProduct(line).name}, ${
                  line.color
                }, ${line.size}`}
              </Text>
              <Text style={[small, styles.tabular]}>
                {formatPrice(lineTotal(line))}
              </Text>
            </View>
          ))}
        </View>
      </ReviewSection>
      <View style={styles.reviewTotals}>
        <TotalsTable
          totals={totals}
          discountLabel={shop.promoCode?.code}
          tag="SHP-09-totals"
        />
      </View>
    </ScrollView>
  );
}

function ReviewSection({
  title,
  onEdit,
  children,
}: {
  title: string;
  onEdit?: () => void;
  children: React.ReactNode;
}) {
  const colors = useColors();
  return (
    <View style={[styles.section, { borderColor: colors.outlineVariant }]}>
      <View style={styles.sectionHeader}>
        <Text
          style={[
            type.labelLarge,
            styles.sectionTitle,
            { color: colors.onSurfaceVariant },
          ]}
        >
          {title}
        </Text>
        {onEdit ? (
          <TextButton
            title="Edit"
            accessibilityLabel={`Edit ${title.toLowerCase()}`}
            onPress={onEdit}
          />
        ) : null}
      </View>
      {children}
    </View>
  );
}

const styles = StyleSheet.create({
  page: {
    flex: 1,
  },
  steps: {
    flexDirection: 'row',
    paddingHorizontal: 16,
    paddingVertical: 8,
  },
  step: {
    flex: 1,
    alignItems: 'center',
    gap: 6,
  },
  stepCircle: {
    width: 24,
    height: 24,
    borderRadius: 12,
    alignItems: 'center',
    justifyContent: 'center',
  },
  stepContent: {
    padding: 16,
    gap: 12,
  },
  stepTitle: {
    marginBottom: 4,
  },
  pair: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    gap: 12,
  },
  half: {
    flex: 1,
  },
  choices: {
    gap: 12,
  },
  choice: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    padding: 12,
    borderRadius: radius.medium,
    borderCurve: 'continuous',
  },
  choiceText: {
    flex: 1,
    gap: 2,
  },
  storeRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingStart: 16,
    paddingEnd: 8,
    paddingVertical: 4,
    borderWidth: 1,
    borderRadius: radius.medium,
    borderCurve: 'continuous',
  },
  storeName: {
    flex: 1,
  },
  section: {
    paddingStart: 16,
    paddingEnd: 8,
    paddingTop: 4,
    paddingBottom: 16,
    borderWidth: 1,
    borderRadius: radius.medium,
    borderCurve: 'continuous',
  },
  sectionHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    minHeight: 44,
  },
  sectionTitle: {
    flex: 1,
  },
  items: {
    gap: 4,
  },
  itemRow: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    gap: 8,
  },
  itemName: {
    flex: 1,
  },
  tabular: {
    fontVariant: ['tabular-nums'],
  },
  reviewTotals: {
    paddingTop: 4,
  },
  bar: {
    paddingHorizontal: 16,
    paddingTop: 12,
    borderTopWidth: 1,
  },
  scrim: {
    backgroundColor: 'rgba(0, 0, 0, 0.4)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  placingCard: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 16,
    padding: 24,
    borderRadius: radius.large,
    borderCurve: 'continuous',
  },
  thick: {
    borderWidth: 2,
  },
  thin: {
    borderWidth: 1,
  },
});
