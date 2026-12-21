import React, { useState } from 'react';
import {
  ColorValue,
  DynamicColorIOS,
  FilterFunction,
  Platform,
  PlatformColor,
  StyleSheet,
  Text,
  View,
  ViewStyle,
} from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { LinearGradient } from 'expo-linear-gradient';
import Svg, {
  Circle,
  ClipPath,
  Defs,
  Ellipse,
  G,
  LinearGradient as SvgLinearGradient,
  Mask,
  Path,
  Polygon,
  RadialGradient,
  Rect,
  Stop,
  SvgXml,
  Text as SvgText,
} from 'react-native-svg';
import {
  Caption,
  Element,
  OtherPlatformOnly,
  SampleRow,
} from '../../components/Element';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { DemoButton, Tile } from './parts';

// Rows GFX-08 to GFX-12, GFX-53 and GFX-R01: the style props that change how a view is drawn,
// shapes, colors and SVG.

/** The picture most samples here change: a gradient square with a white icon. */
function Swatch({ style }: { style?: ViewStyle }) {
  return (
    <View style={[styles.swatch, style]}>
      <Ionicons name="shirt" size={26} color="#FFFFFF" />
    </View>
  );
}

// MARK: - GFX-08

const shadows: [string, string][] = [
  ['0 4px 8px', '0 4px 8px rgba(0, 0, 0, 0.35)'],
  ['spread 6px', '0 0 0 6px rgba(255, 75, 31, 0.45)'],
  ['inset', 'inset 0 4px 10px rgba(0, 0, 0, 0.5)'],
  [
    'three shadows',
    '-6px -6px 0 rgba(47, 111, 235, 0.8), 6px 6px 0 rgba(255, 75, 31, 0.8), 0 0 16px 2px rgba(0, 0, 0, 0.3)',
  ],
];

const filters: [string, FilterFunction][] = [
  ['brightness 1.5', { brightness: 1.5 }],
  ['blur 3', { blur: 3 }],
  ['contrast 2', { contrast: 2 }],
  ['grayscale 1', { grayscale: 1 }],
  ['hueRotate 120deg', { hueRotate: '120deg' }],
  ['invert 1', { invert: 1 }],
  ['opacity 0.4', { opacity: 0.4 }],
  ['saturate 3', { saturate: 3 }],
  ['sepia 1', { sepia: 1 }],
  [
    'dropShadow',
    {
      dropShadow: {
        offsetX: 4,
        offsetY: 4,
        standardDeviation: 3,
        color: 'rgba(0, 0, 0, 0.6)',
      },
    },
  ],
];

const blendModes = [
  'multiply',
  'screen',
  'overlay',
  'difference',
  'color-burn',
  'hue',
] as const;

export function DrawModifiers() {
  const colors = useColors();
  return (
    <Element
      id="GFX-08"
      title="Draw modifiers"
      note={
        Platform.OS === 'ios'
          ? 'Every tile is the same picture with one style. iOS draws only some filter functions: the others leave the picture as it is.'
          : 'Every tile is the same picture with one style. Android draws blur and dropShadow from Android 12.'
      }
    >
      <Caption>opacity</Caption>
      <SampleRow>
        {[1, 0.6, 0.3].map(opacity => (
          <Tile
            key={opacity}
            label={`opacity ${opacity}`}
            testID={`GFX-08-opacity-${opacity}`}
          >
            <Swatch style={{ opacity }} />
          </Tile>
        ))}
      </SampleRow>
      <Caption>boxShadow</Caption>
      <SampleRow>
        {shadows.map(([label, shadow], index) => (
          <Tile key={label} label={label} testID={`GFX-08-shadow-${index}`}>
            <View
              style={[
                styles.shadowBox,
                {
                  backgroundColor: colors.surfaceContainerLowest,
                  boxShadow: shadow,
                },
              ]}
            />
          </Tile>
        ))}
      </SampleRow>
      <Caption>filter, one function each</Caption>
      <SampleRow>
        {filters.map(([label, filter]) => (
          <Tile
            key={label}
            label={label}
            testID={`GFX-08-filter-${Object.keys(filter)[0]}`}
          >
            <Swatch style={{ filter: [filter] }} />
          </Tile>
        ))}
      </SampleRow>
      <Caption>
        mixBlendMode: an orange circle over a blue one, in a parent with
        isolation isolate
      </Caption>
      <SampleRow>
        {blendModes.map(mode => (
          <Tile key={mode} label={mode} testID={`GFX-08-blend-${mode}`}>
            <View style={styles.blendGroup}>
              <View style={[styles.blendCircle, styles.blendBlue]} />
              <View
                style={[
                  styles.blendCircle,
                  styles.blendOrange,
                  { mixBlendMode: mode },
                ]}
              />
            </View>
          </Tile>
        ))}
      </SampleRow>
    </Element>
  );
}

// MARK: - GFX-09

const transforms: [string, ViewStyle['transform']][] = [
  ['translateX 12', [{ translateX: 12 }]],
  ['rotate 30deg', [{ rotate: '30deg' }]],
  ['scale 0.6', [{ scale: 0.6 }]],
  ['skewX 20deg', [{ skewX: '20deg' }]],
  [
    'matrix',
    [{ matrix: [1, 0.3, 0, 0, -0.2, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1] }],
  ],
  ['rotateX 50deg', [{ perspective: 300 }, { rotateX: '50deg' }]],
  ['rotateY 50deg', [{ perspective: 300 }, { rotateY: '50deg' }]],
  ['string', 'rotate(-15deg) scale(0.9)'],
];

const origins = ['center', 'top left', 'bottom right'];

export function TransformsAndLayers() {
  const colors = useColors();
  const [flipped, setFlipped] = useState(false);
  const outline = { borderWidth: 1, borderColor: colors.outlineVariant };
  return (
    <Element
      id="GFX-09"
      title="Transforms and layers"
      note="A transform draws the view somewhere else. Layout still sees the old frame, which the thin outline shows."
    >
      <Caption>transform</Caption>
      <SampleRow>
        {transforms.map(([label, transform]) => (
          <Tile
            key={label}
            label={label}
            testID={`GFX-09-${label.split(' ')[0]}`}
          >
            <View style={[styles.frame, outline]}>
              <Swatch style={{ transform }} />
            </View>
          </Tile>
        ))}
      </SampleRow>
      <Caption>transformOrigin: rotate 25deg around another point</Caption>
      <SampleRow>
        {origins.map(origin => (
          <Tile
            key={origin}
            label={origin}
            testID={`GFX-09-origin-${origin.replace(' ', '-')}`}
          >
            <View style={[styles.frame, outline]}>
              <Swatch
                style={{
                  transformOrigin: origin,
                  transform: [{ rotate: '25deg' }],
                }}
              />
            </View>
          </Tile>
        ))}
      </SampleRow>
      <Caption>
        backfaceVisibility: two faces turned by rotateY. The back face is hidden
        while it looks away
      </Caption>
      <SampleRow>
        {(['visible', 'hidden'] as const).map(visibility => (
          <Tile
            key={visibility}
            label={`backface ${visibility}`}
            testID={`GFX-09-backface-${visibility}`}
          >
            <View style={styles.card}>
              <View
                style={[
                  styles.face,
                  {
                    backgroundColor: colors.inverseSurface,
                    backfaceVisibility: visibility,
                    transform: [
                      { perspective: 400 },
                      { rotateY: flipped ? '180deg' : '0deg' },
                    ],
                  },
                ]}
              >
                <Text
                  style={[type.labelLarge, { color: colors.inverseOnSurface }]}
                >
                  Front
                </Text>
              </View>
              <View
                style={[
                  styles.face,
                  styles.backFace,
                  {
                    backgroundColor: colors.accent,
                    backfaceVisibility: visibility,
                    transform: [
                      { perspective: 400 },
                      { rotateY: flipped ? '0deg' : '-180deg' },
                    ],
                  },
                ]}
              >
                <Text style={[type.labelLarge, { color: colors.onAccent }]}>
                  Back
                </Text>
              </View>
            </View>
          </Tile>
        ))}
      </SampleRow>
      <DemoButton
        title={flipped ? 'Turn to the front' : 'Turn to the back'}
        testID="GFX-09-flip"
        onPress={() => setFlipped(value => !value)}
      />
    </Element>
  );
}

// MARK: - GFX-10

export function Backgrounds() {
  const colors = useColors();
  return (
    <Element id="GFX-10" title="Backgrounds">
      <Caption>backgroundColor</Caption>
      <SampleRow>
        <Tile label="theme color" testID="GFX-10-color">
          <View
            style={[styles.background, { backgroundColor: colors.accent }]}
          />
        </Tile>
        <Tile label="with alpha" testID="GFX-10-alpha">
          <View style={[styles.background, styles.alphaFill]} />
        </Tile>
      </SampleRow>
      <Caption>
        backgroundImage: CSS gradients, drawn by React Native itself
      </Caption>
      <SampleRow>
        <Tile label="linear-gradient" testID="GFX-10-css-linear">
          <View style={[styles.background, styles.cssLinear]} />
        </Tile>
        <Tile label="three stops" testID="GFX-10-css-stops">
          <View style={[styles.background, styles.cssStops]} />
        </Tile>
        <Tile label="radial-gradient" testID="GFX-10-css-radial">
          <View style={[styles.background, styles.cssRadial]} />
        </Tile>
        <Tile label="experimental_ name" testID="GFX-10-css-experimental">
          <View style={[styles.background, styles.cssExperimental]} />
        </Tile>
      </SampleRow>
      <Caption>expo-linear-gradient: a native view of the library</Caption>
      <SampleRow>
        <Tile label="start and end" testID="GFX-10-lg-points">
          <LinearGradient
            colors={['#FF4B1F', '#2F6FEB']}
            start={{ x: 0, y: 0 }}
            end={{ x: 1, y: 1 }}
            style={styles.background}
          />
        </Tile>
        <Tile label="locations" testID="GFX-10-lg-locations">
          <LinearGradient
            colors={['#121212', '#FF4B1F', '#FFE1D6']}
            locations={[0, 0.2, 1]}
            style={styles.background}
          />
        </Tile>
        {/* expo-linear-gradient takes no angle: 45 degrees is a start and an end point. */}
        <Tile label="45 degrees" testID="GFX-10-lg-angle">
          <LinearGradient
            colors={['#7B3FE4', '#A8E0F0']}
            start={{ x: 0, y: 1 }}
            end={{ x: 1, y: 0 }}
            style={styles.background}
          />
        </Tile>
      </SampleRow>
    </Element>
  );
}

// MARK: - GFX-11

export function Borders() {
  const colors = useColors();
  const fill = { backgroundColor: colors.surfaceContainerHigh };
  const line = { borderColor: colors.outline };
  return (
    <Element id="GFX-11" title="Borders">
      <Caption>Widths and colors by side</Caption>
      <SampleRow>
        <Tile label="by side" testID="GFX-11-sides">
          <View style={[styles.border, fill, styles.bySide]} />
        </Tile>
        <Tile label="start and end" testID="GFX-11-start-end">
          <View
            style={[
              styles.border,
              fill,
              styles.startEndWidths,
              {
                borderStartColor: colors.accent,
                borderEndColor: colors.onSurface,
              },
            ]}
          />
        </Tile>
      </SampleRow>
      <Caption>borderStyle</Caption>
      <SampleRow>
        {(['solid', 'dashed', 'dotted'] as const).map(style => (
          <Tile key={style} label={style} testID={`GFX-11-style-${style}`}>
            <View
              style={[
                styles.border,
                styles.styled,
                { borderStyle: style, borderColor: colors.onSurface },
              ]}
            />
          </Tile>
        ))}
      </SampleRow>
      <Caption>Radii by corner</Caption>
      <SampleRow>
        <Tile label="each corner" testID="GFX-11-radii">
          <View style={[styles.border, fill, line, styles.eachCorner]} />
        </Tile>
        <Tile label="start and end" testID="GFX-11-radii-start-end">
          <View style={[styles.border, fill, line, styles.startEndCorners]} />
        </Tile>
        <Tile label="borderCurve continuous" testID="GFX-11-curve">
          <View style={[styles.border, fill, line, styles.continuous]} />
        </Tile>
      </SampleRow>
      <Caption>outline: drawn outside the border, and it takes no room</Caption>
      <SampleRow>
        {(['solid', 'dashed', 'dotted'] as const).map((style, index) => (
          <Tile
            key={style}
            label={`outline ${style}`}
            testID={`GFX-11-outline-${style}`}
          >
            <View
              style={[
                styles.outlined,
                fill,
                {
                  outlineWidth: 2 + index,
                  outlineStyle: style,
                  outlineOffset: index * 3,
                  outlineColor: colors.accent,
                },
              ]}
            />
          </Tile>
        ))}
      </SampleRow>
    </Element>
  );
}

// MARK: - GFX-12

export function Shapes() {
  const colors = useColors();
  return (
    <Element id="GFX-12" title="Shapes">
      <Caption>Made of a View: a radius, and borders that meet</Caption>
      <SampleRow>
        <Tile label="circle" testID="GFX-12-view-circle">
          <View
            style={[styles.viewCircle, { backgroundColor: colors.accent }]}
          />
        </Tile>
        <Tile label="pill" testID="GFX-12-view-pill">
          <View style={[styles.pill, { backgroundColor: colors.primary }]} />
        </Tile>
        <Tile label="triangle" testID="GFX-12-view-triangle">
          <View style={styles.triangle} />
        </Tile>
      </SampleRow>
      <Caption>
        react-native-svg: each shape is a native view of the library
      </Caption>
      <SampleRow>
        <Tile label="Rect" testID="GFX-12-svg-rect">
          <Svg width={64} height={64}>
            <Rect
              x={6}
              y={12}
              width={52}
              height={40}
              rx={8}
              fill={colors.accentContainer}
              stroke={colors.accent}
              strokeWidth={3}
            />
          </Svg>
        </Tile>
        <Tile label="Circle" testID="GFX-12-svg-circle">
          <Svg width={64} height={64}>
            <Circle cx={32} cy={32} r={26} fill="#1F6B8A" />
          </Svg>
        </Tile>
        <Tile label="Ellipse" testID="GFX-12-svg-ellipse">
          <Svg width={64} height={64}>
            <Ellipse
              cx={32}
              cy={32}
              rx={28}
              ry={16}
              fill="none"
              stroke={colors.onSurface}
              strokeWidth={3}
            />
          </Svg>
        </Tile>
        <Tile label="Polygon" testID="GFX-12-svg-polygon">
          <Svg width={64} height={64}>
            <Polygon
              points="32,4 39,24 60,24 43,37 49,58 32,45 15,58 21,37 4,24 25,24"
              fill="#E0A100"
            />
          </Svg>
        </Tile>
        <Tile label="Path, dashed" testID="GFX-12-svg-path">
          <Svg width={64} height={64}>
            <Path
              d="M8 48 C20 8, 44 8, 56 48"
              fill="none"
              stroke={colors.accent}
              strokeWidth={4}
              strokeDasharray="8 6"
              strokeLinecap="round"
            />
          </Svg>
        </Tile>
      </SampleRow>
    </Element>
  );
}

// MARK: - GFX-53

// Each color string: a key for its testID, the label shown and the color itself.
const cssColors: [string, string, string][] = [
  ['named', 'tomato', 'tomato'],
  ['hex', '#1F6B8A', '#1F6B8A'],
  ['hex-short', '#F80', '#F80'],
  ['hex-alpha', '#1F6B8A80', '#1F6B8A80'],
  ['rgb', 'rgb()', 'rgb(47, 111, 235)'],
  ['rgba', 'rgba()', 'rgba(47, 111, 235, 0.4)'],
  ['hsl', 'hsl()', 'hsl(280, 70%, 55%)'],
  ['hsla', 'hsla()', 'hsla(280, 70%, 55%, 0.4)'],
  ['hwb', 'hwb()', 'hwb(150 10% 20%)'],
];

const platformColors: [string, ColorValue][] = Platform.select({
  ios: [
    ['systemBlue', PlatformColor('systemBlue')],
    ['systemRed', PlatformColor('systemRed')],
    ['label', PlatformColor('label')],
    ['systemBackground', PlatformColor('systemBackground')],
    ['secondarySystemFill', PlatformColor('secondarySystemFill')],
  ],
  default: [
    ['holo_blue_bright', PlatformColor('@android:color/holo_blue_bright')],
    ['holo_orange_dark', PlatformColor('@android:color/holo_orange_dark')],
    ['textColorPrimary', PlatformColor('?android:attr/textColorPrimary')],
    ['colorBackground', PlatformColor('?android:attr/colorBackground')],
    [
      'system_accent1_500',
      // A dynamic color from Android 12, with an older color in its place before that.
      PlatformColor(
        '@android:color/system_accent1_500',
        '@android:color/holo_purple',
      ),
    ],
  ],
});

function Chip({ color }: { color: ColorValue }) {
  const colors = useColors();
  return (
    <View
      style={[
        styles.chip,
        { backgroundColor: color, borderColor: colors.outlineVariant },
      ]}
    />
  );
}

export function Colors() {
  return (
    <Element id="GFX-53" title="Colors">
      <Caption>Color strings: named, hex, rgb, rgba, hsl, hsla and hwb</Caption>
      <SampleRow>
        {cssColors.map(([key, label, color]) => (
          <Tile
            key={label}
            label={label}
            width={72}
            height={44}
            testID={`GFX-53-css-${key}`}
          >
            <Chip color={color} />
          </Tile>
        ))}
      </SampleRow>
      <Caption>
        PlatformColor: colors of the system, which follow its theme
      </Caption>
      <SampleRow>
        {platformColors.map(([label, color]) => (
          <Tile
            key={label}
            label={label}
            width={92}
            height={44}
            testID={`GFX-53-platform-${label}`}
          >
            <Chip color={color} />
          </Tile>
        ))}
      </SampleRow>
      <Caption>
        DynamicColorIOS: one color with a light and a dark value
      </Caption>
      {Platform.OS === 'ios' ? (
        <SampleRow>
          <Tile
            label="orange, or blue in dark"
            width={120}
            height={44}
            testID="GFX-53-dynamic"
          >
            <Chip
              color={DynamicColorIOS({ light: '#FF4B1F', dark: '#5AA9E6' })}
            />
          </Tile>
          <Tile
            label="with high contrast"
            width={120}
            height={44}
            testID="GFX-53-dynamic-contrast"
          >
            <Chip
              color={DynamicColorIOS({
                light: '#8A847C',
                dark: '#8C867E',
                highContrastLight: '#121212',
                highContrastDark: '#FFFFFF',
              })}
            />
          </Tile>
        </SampleRow>
      ) : (
        <OtherPlatformOnly platform="iOS" />
      )}
    </Element>
  );
}

// MARK: - GFX-R01

const xml = `<svg viewBox="0 0 120 64" xmlns="http://www.w3.org/2000/svg">
  <rect x="2" y="2" width="116" height="60" rx="12" fill="#1F6B8A"/>
  <circle cx="32" cy="32" r="16" fill="#FF4B1F"/>
  <path d="M60 44 L76 20 L92 44 Z" fill="#FFFFFF"/>
</svg>`;

export function SvgRow() {
  const colors = useColors();
  return (
    <Element
      id="GFX-R01"
      title="SVG"
      note="react-native-svg turns each element into a native view of its own that draws itself: the groups, the shapes, the gradients and the text."
    >
      <Caption>
        Groups with transforms, a linear and a radial gradient, a ClipPath, a
        Mask and Text
      </Caption>
      <View testID="GFX-R01-svg">
        <Svg width={312} height={140} viewBox="0 0 312 140">
          <Defs>
            <SvgLinearGradient id="sunset" x1="0" y1="0" x2="1" y2="1">
              <Stop offset="0" stopColor="#FF4B1F" />
              <Stop offset="1" stopColor="#7B3FE4" />
            </SvgLinearGradient>
            <RadialGradient id="glow" cx="50%" cy="50%" r="50%">
              <Stop offset="0" stopColor="#FFD36E" />
              <Stop offset="1" stopColor="#FFD36E" stopOpacity="0" />
            </RadialGradient>
            <ClipPath id="round">
              <Circle cx="40" cy="40" r="34" />
            </ClipPath>
            <Mask id="fade">
              <Rect x="0" y="0" width="80" height="80" fill="#FFFFFF" />
              <Rect x="0" y="40" width="80" height="40" fill="#555555" />
            </Mask>
          </Defs>
          <G transform="translate(8, 8)">
            <Rect
              width="80"
              height="80"
              fill="url(#sunset)"
              clipPath="url(#round)"
            />
          </G>
          <G transform="translate(104, 8)">
            <Rect width="80" height="80" fill="url(#glow)" />
          </G>
          <G transform="translate(200, 8) rotate(12, 40, 40)">
            <Rect
              width="80"
              height="80"
              rx="10"
              fill="#1F6B8A"
              mask="url(#fade)"
            />
          </G>
          <SvgText
            x="8"
            y="124"
            fill={colors.onSurface}
            fontSize="16"
            fontWeight="bold"
          >
            Clip, glow and mask
          </SvgText>
        </Svg>
      </View>
      <Caption>SvgXml: the same library, from a string of SVG</Caption>
      <View testID="GFX-R01-xml">
        <SvgXml xml={xml} width={120} height={64} />
      </View>
    </Element>
  );
}

const styles = StyleSheet.create({
  swatch: {
    width: 56,
    height: 56,
    borderRadius: radius.small,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundImage: 'linear-gradient(135deg, #FF4B1F, #2F6FEB)',
  },
  shadowBox: {
    width: 52,
    height: 52,
    borderRadius: radius.small,
  },
  blendGroup: {
    width: 64,
    height: 56,
    isolation: 'isolate',
  },
  blendCircle: {
    position: 'absolute',
    width: 40,
    height: 40,
    borderRadius: 20,
  },
  blendBlue: {
    left: 4,
    top: 4,
    backgroundColor: '#2F6FEB',
  },
  blendOrange: {
    left: 20,
    top: 14,
    backgroundColor: '#FF4B1F',
  },
  frame: {
    width: 64,
    height: 64,
    alignItems: 'center',
    justifyContent: 'center',
  },
  card: {
    width: 72,
    height: 56,
  },
  face: {
    position: 'absolute',
    width: 72,
    height: 56,
    borderRadius: radius.small,
    alignItems: 'center',
    justifyContent: 'center',
  },
  backFace: {
    top: 0,
    left: 0,
  },
  alphaFill: {
    backgroundColor: 'rgba(31, 107, 138, 0.4)',
  },
  cssLinear: {
    backgroundImage: 'linear-gradient(135deg, #FF4B1F 0%, #2F6FEB 100%)',
  },
  cssStops: {
    backgroundImage: 'linear-gradient(to right, #FFE1D6, #FF4B1F 50%, #3A0F00)',
  },
  cssRadial: {
    backgroundImage:
      'radial-gradient(circle at center, #FFD36E 0%, #FF4B1F 60%, #3A0F00 100%)',
  },
  // The name the prop had before React Native made it stable.
  cssExperimental: {
    experimental_backgroundImage: 'linear-gradient(180deg, #1F6B8A, #A8E0F0)',
  },
  bySide: {
    borderTopWidth: 2,
    borderRightWidth: 6,
    borderBottomWidth: 10,
    borderLeftWidth: 4,
    borderTopColor: '#FF4B1F',
    borderRightColor: '#2F6FEB',
    borderBottomColor: '#1F6B8A',
    borderLeftColor: '#E0A100',
  },
  startEndWidths: {
    borderStartWidth: 8,
    borderEndWidth: 2,
  },
  styled: {
    borderWidth: 3,
    borderRadius: radius.small,
  },
  eachCorner: {
    borderWidth: 2,
    borderTopLeftRadius: 0,
    borderTopRightRadius: 12,
    borderBottomRightRadius: 24,
    borderBottomLeftRadius: 6,
  },
  startEndCorners: {
    borderWidth: 2,
    borderTopStartRadius: 24,
    borderBottomEndRadius: 24,
  },
  continuous: {
    borderWidth: 2,
    borderRadius: 20,
    borderCurve: 'continuous',
  },
  background: {
    width: 72,
    height: 56,
    borderRadius: radius.small,
  },
  border: {
    width: 64,
    height: 52,
  },
  outlined: {
    width: 52,
    height: 40,
    borderRadius: radius.extraSmall,
  },
  viewCircle: {
    width: 52,
    height: 52,
    borderRadius: 26,
  },
  pill: {
    width: 72,
    height: 28,
    borderRadius: 14,
  },
  triangle: {
    width: 0,
    height: 0,
    borderLeftWidth: 28,
    borderRightWidth: 28,
    borderBottomWidth: 48,
    borderLeftColor: 'transparent',
    borderRightColor: 'transparent',
    borderBottomColor: '#1F6B8A',
  },
  chip: {
    width: 44,
    height: 44,
    borderRadius: radius.small,
    borderWidth: StyleSheet.hairlineWidth,
  },
});
