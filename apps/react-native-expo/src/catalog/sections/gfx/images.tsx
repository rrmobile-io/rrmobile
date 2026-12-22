import React, { useEffect, useState } from 'react';
import {
  Image as CoreImage,
  ImageRequireSource,
  PixelRatio,
  Platform,
  Pressable,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { Ionicons, MaterialCommunityIcons } from '@expo/vector-icons';
import { Image, ImageBackground, ImageContentFit } from 'expo-image';
import Animated, {
  cancelAnimation,
  Easing,
  useAnimatedProps,
  useSharedValue,
  withRepeat,
  withTiming,
} from 'react-native-reanimated';
import Svg, { Path } from 'react-native-svg';
import {
  Caption,
  Element,
  OtherPlatformOnly,
  Readout,
  SampleRow,
} from '../../components/Element';
import { demoImage, productImage } from '../../../data/demoImages';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { DemoButton, RunSwitch, Tile } from './parts';
import { codeSize, fakeCode, ticketPNG } from './runtimeImage';

// Rows GFX-01 to GFX-06 and GFX-R02: pictures from the app's bundle, from the network and from
// memory. They are drawn by expo-image, Expo's own image view: SDWebImage on iOS, Glide on
// Android. React Native's core Image is kept only for what expo-image does not do.

const pattern: ImageRequireSource = require('./assets/catalog_pattern.png');
const bag: ImageRequireSource = require('./assets/catalog_bag.png');
const tile: ImageRequireSource = require('./assets/catalog_tile.png');
// The two animations carry their format in their names: an Android release build makes a resource
// of each picture, named without its extension, and two of one name stop the build.
const orbitGif: ImageRequireSource = require('./assets/catalog_orbit_gif.gif');
const orbitWebp: ImageRequireSource = require('./assets/catalog_orbit_webp.webp');

// MARK: - GFX-01

// Every contentFit, each on the tile of the core resizeMode it stands for, so the tiles and
// their identifiers stay those of the bare app. expo-image has no repeat; none takes its tile.
const contentFits: { fit: ImageContentFit; tile: string }[] = [
  { fit: 'cover', tile: 'cover' },
  { fit: 'contain', tile: 'contain' },
  { fit: 'fill', tile: 'stretch' },
  { fit: 'none', tile: 'repeat' },
  { fit: 'scale-down', tile: 'center' },
];

const resizeMethods = ['auto', 'resize', 'scale', 'none'] as const;

export function ResourceImages() {
  const colors = useColors();
  const frame = { borderWidth: 1, borderColor: colors.outlineVariant };
  return (
    <Element
      id="GFX-01"
      title="Image from resources"
      note="Pictures that ship inside the app, loaded with require and drawn by expo-image. The same PNG is used for most samples below, so only the option under test changes. The 16-pixel tile and resizeMethod are React Native's core Image on purpose: expo-image has neither repeat nor resizeMethod."
    >
      <Caption>
        {`A PNG bundled at 1x, 2x and 3x. React Native picks the file for this screen's density, ${PixelRatio.get()}x: the white dots in its corner count which. expo-image has no size of its own, so it is given the picture's size`}
      </Caption>
      <Image testID="GFX-01-png" source={pattern} style={styles.pattern} />
      <Caption>
        Every contentFit, in a square frame. The picture is wider than it is
        tall
      </Caption>
      <SampleRow>
        {contentFits.map(({ fit, tile: mode }) => (
          <Tile key={fit} label={fit} testID={`GFX-01-mode-${mode}`}>
            <Image
              source={pattern}
              contentFit={fit}
              style={[styles.square, frame]}
            />
          </Tile>
        ))}
      </SampleRow>
      <Caption>
        React Native's core Image, repeat and center, with a picture smaller
        than its frame: a tile of 16 pixels
      </Caption>
      <SampleRow>
        {(['repeat', 'center'] as const).map(mode => (
          <Tile
            key={mode}
            label={mode}
            width={120}
            testID={`GFX-01-tile-${mode}`}
          >
            <CoreImage
              source={tile}
              resizeMode={mode}
              style={[styles.wide, frame]}
            />
          </Tile>
        ))}
      </SampleRow>
      <Caption>tintColor: a picture in one color, filled with another</Caption>
      <SampleRow>
        <Tile label="none" testID="GFX-01-tint-none">
          <Image source={bag} style={styles.bag} />
        </Tile>
        <Tile label="onSurface" testID="GFX-01-tint-surface">
          <Image source={bag} tintColor={colors.onSurface} style={styles.bag} />
        </Tile>
        <Tile label="accent" testID="GFX-01-tint-accent">
          <Image source={bag} tintColor={colors.accent} style={styles.bag} />
        </Tile>
        <Tile label="#1F6B8A" testID="GFX-01-tint-blue">
          <Image source={bag} style={[styles.bag, styles.blueTint]} />
        </Tile>
      </SampleRow>
      <Caption>opacity</Caption>
      <SampleRow>
        {[1, 0.6, 0.3].map(opacity => (
          <Tile
            key={opacity}
            label={`opacity ${opacity}`}
            testID={`GFX-01-opacity-${opacity}`}
          >
            <Image source={pattern} style={[styles.thumb, { opacity }]} />
          </Tile>
        ))}
      </SampleRow>
      <Caption>blurRadius</Caption>
      <SampleRow>
        {[0, 2, 6].map(blur => (
          <Tile
            key={blur}
            label={`blurRadius ${blur}`}
            testID={`GFX-01-blur-${blur}`}
          >
            <Image source={pattern} blurRadius={blur} style={styles.thumb} />
          </Tile>
        ))}
      </SampleRow>
      <Caption>
        React Native's core Image, resizeMethod: how Android decodes a picture
        larger than its frame
      </Caption>
      {Platform.OS === 'android' ? (
        <SampleRow>
          {resizeMethods.map(method => (
            <Tile
              key={method}
              label={method}
              testID={`GFX-01-method-${method}`}
            >
              <CoreImage
                source={pattern}
                resizeMethod={method}
                style={styles.small}
              />
            </Tile>
          ))}
        </SampleRow>
      ) : (
        <OtherPlatformOnly platform="Android" />
      )}
      <Caption>
        Icons from icon fonts: each icon is one character of a bundled font, in
        a Text, so it is text and not a picture
      </Caption>
      <SampleRow>
        <View testID="GFX-01-ionicons" style={styles.icons}>
          <Ionicons name="bag-handle" size={28} color={colors.onSurface} />
          <Ionicons name="heart" size={28} color={colors.accent} />
          <Ionicons name="star" size={28} color="#E0A100" />
          <Ionicons name="camera" size={28} color={colors.onSurface} />
          <Ionicons name="search" size={28} color={colors.onSurface} />
        </View>
      </SampleRow>
      <Caption>Ionicons, above; Material Design Icons, below</Caption>
      <SampleRow>
        <View testID="GFX-01-mdi" style={styles.icons}>
          <MaterialCommunityIcons
            name="shopping"
            size={28}
            color={colors.onSurface}
          />
          <MaterialCommunityIcons
            name="tshirt-crew"
            size={28}
            color={colors.onSurface}
          />
          <MaterialCommunityIcons
            name="truck-delivery"
            size={28}
            color="#1F6B8A"
          />
          <MaterialCommunityIcons name="tag" size={28} color={colors.accent} />
          <MaterialCommunityIcons
            name="palette"
            size={28}
            color={colors.onSurface}
          />
        </View>
      </SampleRow>
    </Element>
  );
}

// MARK: - GFX-02

export function ClippedImages() {
  const colors = useColors();
  const photo = { uri: productImage(9) };
  return (
    <Element id="GFX-02" title="Image clipped">
      <SampleRow>
        <Tile label="circle" testID="GFX-02-circle">
          <Image
            source={photo}
            style={[
              styles.photo,
              styles.circle,
              { backgroundColor: colors.surfaceContainerHigh },
            ]}
          />
        </Tile>
        <Tile label="each corner its own" testID="GFX-02-corners">
          <Image
            source={photo}
            style={[
              styles.photo,
              styles.corners,
              { backgroundColor: colors.surfaceContainerHigh },
            ]}
          />
        </Tile>
        <Tile label="with a border" testID="GFX-02-border">
          <Image
            source={photo}
            style={[
              styles.photo,
              styles.circle,
              styles.border,
              {
                borderColor: colors.accent,
                backgroundColor: colors.surfaceContainerHigh,
              },
            ]}
          />
        </Tile>
        <Tile label="clipped by its parent" testID="GFX-02-parent">
          <View
            style={[
              styles.clipper,
              { backgroundColor: colors.surfaceContainerHigh },
            ]}
          >
            <Image source={photo} style={styles.overhanging} />
          </View>
        </Tile>
      </SampleRow>
      <Caption>
        The last photo is larger than its parent and moved; the parent has
        overflow hidden and rounded corners
      </Caption>
    </Element>
  );
}

// MARK: - GFX-03

type LoadState = 'loading' | 'loaded' | 'failed';

function NetworkTile({
  label,
  slot,
  url,
  placeholder,
}: {
  label: string;
  slot: string;
  url: string;
  placeholder?: ImageRequireSource;
}) {
  const colors = useColors();
  const [state, setState] = useState<LoadState>('loading');
  const [error, setError] = useState('');
  return (
    <View style={styles.network}>
      <Tile label={label} width={100} testID={`GFX-03-${slot}`}>
        <Image
          source={{ uri: url }}
          placeholder={placeholder}
          placeholderContentFit="contain"
          contentFit="contain"
          onLoadStart={() => setState('loading')}
          onLoad={() => setState('loaded')}
          onError={event => {
            setState('failed');
            setError(event.error);
          }}
          style={[
            styles.networkImage,
            { backgroundColor: colors.surfaceContainerHigh },
          ]}
        />
      </Tile>
      <Readout testID={`GFX-03-${slot}-state`}>{state}</Readout>
      {state === 'failed' && error ? (
        <Text
          numberOfLines={2}
          style={[type.labelSmall, styles.error, { color: colors.error }]}
        >
          {error}
        </Text>
      ) : null}
    </View>
  );
}

// Each cachePolicy on the tile of the core cache option nearest to it, so the tiles and their
// identifiers stay those of the bare app.
const cachePolicies = [
  { policy: 'none', tile: 'reload' },
  { policy: 'disk', tile: 'force-cache' },
  { policy: 'memory', tile: 'only-if-cached' },
] as const;

export function NetworkImages() {
  const [round, setRound] = useState(0);
  // The round is added to the slow address, so "Load again" is never answered from a cache.
  const slow = `${demoImage('catalog-slow-01')}&round=${round}`;
  return (
    <Element
      id="GFX-03"
      title="Network image"
      note="Each expo-image reports its state from onLoadStart, onLoad and onError. The missing file is answered with status 404."
    >
      <SampleRow key={round}>
        <NetworkTile
          label="a photo that loads"
          slot="ok"
          url={demoImage('catalog-photo-01') ?? ''}
        />
        <NetworkTile
          label="held back 3 seconds, with a placeholder"
          slot="slow"
          url={slow}
          placeholder={pattern}
        />
        <NetworkTile
          label="a missing file"
          slot="missing"
          url={demoImage('catalog-missing-01') ?? ''}
        />
        <NetworkTile
          label="an answer that is not a picture"
          slot="notimage"
          url={demoImage('catalog-notimage-01') ?? ''}
        />
      </SampleRow>
      <DemoButton
        title="Load again"
        testID="GFX-03-reload"
        onPress={() => setRound(value => value + 1)}
      />
      <Caption>cachePolicy: the same photo with none, disk and memory</Caption>
      <SampleRow>
        {cachePolicies.map(({ policy, tile }) => (
          <Tile key={policy} label={policy} testID={`GFX-03-cache-${tile}`}>
            <Image
              source={{ uri: demoImage('catalog-photo-01') }}
              cachePolicy={policy}
              contentFit="contain"
              style={styles.thumb}
            />
          </Tile>
        ))}
      </SampleRow>
    </Element>
  );
}

// MARK: - GFX-04

export function SensitiveImage() {
  const url = demoImage('catalog-token-01') ?? '';
  return (
    <Element
      id="GFX-04"
      title="Network image with a sensitive URL"
      note="The address ends in a token, as signed image addresses do. The token and the user here are made up. The app records it with imageUrlParamsToRemove: ['token'], so the token is taken out and the user kept."
    >
      <Image
        testID="GFX-04-image"
        source={{ uri: url }}
        style={styles.tokenImage}
      />
      <Caption>The address it is loaded from</Caption>
      <Readout testID="GFX-04-url">{url}</Readout>
    </Element>
  );
}

// MARK: - GFX-05

export function RuntimeImages() {
  const colors = useColors();
  const [seed, setSeed] = useState(1);
  const png = ticketPNG(seed);
  const code = fakeCode(seed);
  const modules = code
    .flatMap((row, y) =>
      row.map((dark, x) => (dark ? `M${x} ${y}h1v1h-1z` : '')),
    )
    .join('');
  return (
    <Element
      id="GFX-05"
      title="Runtime image"
      note="Neither picture comes from a file or from the network: the app makes them while it runs. The code looks like a QR code and encodes nothing."
    >
      <Caption>
        A PNG built byte by byte, shown from a data: URI in base64
      </Caption>
      <Image testID="GFX-05-png" source={{ uri: png }} style={styles.ticket} />
      <Readout testID="GFX-05-info">
        {`pattern ${seed}: 24 x 24 pixels, ${png.length} characters of base64`}
      </Readout>
      <Caption>A code drawn with react-native-svg: one Path</Caption>
      <View testID="GFX-05-qr" style={styles.codeFrame}>
        <Svg
          width={132}
          height={132}
          viewBox={`-1 -1 ${codeSize + 2} ${codeSize + 2}`}
        >
          <Path d={modules} fill="#121212" />
        </Svg>
      </View>
      <DemoButton
        title="Make another"
        testID="GFX-05-next"
        onPress={() => setSeed(value => value + 1)}
      />
      <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
        The code stays white with dark modules in both themes, as printed codes
        do.
      </Text>
    </Element>
  );
}

// MARK: - GFX-06

const AnimatedPath = Animated.createAnimatedComponent(Path);

// The length of the tick drawn by GFX-06, a little more than the path's own.
const tickLength = 140;

export function AnimatedVectors() {
  const colors = useColors();
  const [running, setRunning] = useState(false);
  const offset = useSharedValue(0);

  useEffect(() => {
    if (running) {
      offset.value = tickLength;
      offset.value = withRepeat(
        withTiming(0, { duration: 1200, easing: Easing.inOut(Easing.ease) }),
        -1,
        true,
      );
    } else {
      cancelAnimation(offset);
      offset.value = 0;
    }
  }, [running, offset]);

  const tickProps = useAnimatedProps(() => ({
    strokeDashoffset: offset.value,
  }));

  return (
    <Element
      id="GFX-06"
      title="Animated vector drawable"
      note={
        Platform.OS === 'android'
          ? 'A path drawn by an animated strokeDashoffset, and two animated pictures in expo-image. Glide plays them through the GIF, APNG and WebP plugin that expo-image includes, without Fresco.'
          : 'A path drawn by an animated strokeDashoffset, and two animated pictures in expo-image, played by SDWebImage.'
      }
    >
      <RunSwitch
        label="Play"
        value={running}
        onValueChange={setRunning}
        testID="GFX-06-running"
      />
      <SampleRow>
        <Tile label="SVG stroke" testID="GFX-06-path">
          <Svg width={64} height={64} viewBox="0 0 64 64">
            <AnimatedPath
              d="M12 34 L26 48 L52 18"
              stroke={colors.accent}
              strokeWidth={6}
              strokeLinecap="round"
              strokeLinejoin="round"
              fill="none"
              strokeDasharray={tickLength}
              animatedProps={tickProps}
            />
          </Svg>
        </Tile>
        <Tile label="GIF" testID="GFX-06-gif">
          {running ? <Image source={orbitGif} style={styles.orbit} /> : <Off />}
        </Tile>
        <Tile label="animated WebP" testID="GFX-06-webp">
          {running ? (
            <Image source={orbitWebp} style={styles.orbit} />
          ) : (
            <Off />
          )}
        </Tile>
      </SampleRow>
      <Caption>
        The GIF and the WebP repeat without end, so they are on screen only
        while Play is on
      </Caption>
    </Element>
  );
}

function Off() {
  const colors = useColors();
  return (
    <View
      style={[
        styles.orbit,
        styles.off,
        { backgroundColor: colors.surfaceContainerHigh },
      ]}
    >
      <Text style={[type.labelSmall, { color: colors.onSurfaceVariant }]}>
        Off
      </Text>
    </View>
  );
}

// MARK: - GFX-R02

export function Backdrops() {
  const colors = useColors();
  const [taps, setTaps] = useState(0);
  const photo = { uri: productImage(6, 'b') };
  return (
    <Element
      id="GFX-R02"
      title="ImageBackground"
      note="expo-image's ImageBackground: a View with an expo-image behind its children. The text and the button are drawn over the photo."
    >
      <ImageBackground
        testID="GFX-R02-cover"
        source={photo}
        contentFit="cover"
        style={styles.backdrop}
        imageStyle={styles.backdropImage}
      >
        <View style={styles.backdropScrim}>
          <Text style={[type.titleLarge, styles.onPhoto]}>
            Night Garden Gown
          </Text>
          <Text style={[type.bodySmall, styles.onPhoto]}>
            contentFit cover, imageStyle with rounded corners
          </Text>
          <Pressable
            testID="GFX-R02-button"
            accessibilityRole="button"
            onPress={() => setTaps(value => value + 1)}
            style={({ pressed }) => [
              styles.photoButton,
              { opacity: pressed ? 0.7 : 1 },
            ]}
          >
            <Text style={[type.labelLarge, styles.photoButtonText]}>
              Shop now
            </Text>
          </Pressable>
        </View>
      </ImageBackground>
      <Readout testID="GFX-R02-taps">{`Taps: ${taps}`}</Readout>
      <Caption>contentFit contain: the photo keeps its whole frame</Caption>
      <ImageBackground
        testID="GFX-R02-contain"
        source={photo}
        contentFit="contain"
        style={[
          styles.backdropSmall,
          { backgroundColor: colors.surfaceContainerHigh },
        ]}
      >
        <Text
          style={[
            type.labelLarge,
            styles.label,
            {
              color: colors.onSurface,
              backgroundColor: colors.surfaceContainerLowest,
            },
          ]}
        >
          Over the photo
        </Text>
      </ImageBackground>
    </Element>
  );
}

const styles = StyleSheet.create({
  pattern: {
    width: 120,
    height: 80,
  },
  square: {
    width: 64,
    height: 64,
  },
  wide: {
    width: 120,
    height: 64,
  },
  thumb: {
    width: 84,
    height: 56,
  },
  small: {
    width: 48,
    height: 32,
  },
  bag: {
    width: 32,
    height: 32,
  },
  blueTint: {
    tintColor: '#1F6B8A',
  },
  icons: {
    flexDirection: 'row',
    gap: 16,
  },
  photo: {
    width: 64,
    height: 64,
  },
  circle: {
    borderRadius: 32,
  },
  corners: {
    borderTopLeftRadius: 4,
    borderTopRightRadius: 24,
    borderBottomRightRadius: 12,
    borderBottomLeftRadius: 32,
  },
  border: {
    borderWidth: 3,
  },
  clipper: {
    width: 64,
    height: 64,
    borderRadius: radius.medium,
    overflow: 'hidden',
  },
  overhanging: {
    width: 110,
    height: 110,
    marginLeft: -30,
    marginTop: -16,
  },
  network: {
    width: 100,
  },
  networkImage: {
    width: 100,
    height: 64,
    borderRadius: radius.small,
  },
  error: {
    marginTop: 2,
  },
  tokenImage: {
    width: 120,
    height: 120,
    borderRadius: radius.medium,
  },
  ticket: {
    width: 96,
    height: 96,
  },
  codeFrame: {
    backgroundColor: '#FFFFFF',
    padding: 8,
  },
  orbit: {
    width: 64,
    height: 64,
    borderRadius: radius.small,
  },
  off: {
    alignItems: 'center',
    justifyContent: 'center',
  },
  backdrop: {
    width: 300,
    height: 180,
  },
  backdropImage: {
    borderRadius: radius.medium,
  },
  backdropScrim: {
    flex: 1,
    justifyContent: 'flex-end',
    padding: 16,
    gap: 4,
    borderRadius: radius.medium,
    backgroundColor: 'rgba(0, 0, 0, 0.35)',
  },
  onPhoto: {
    color: '#FFFFFF',
  },
  photoButton: {
    alignSelf: 'flex-start',
    marginTop: 8,
    backgroundColor: '#FFFFFF',
    borderRadius: radius.extraLarge,
    paddingHorizontal: 16,
    paddingVertical: 8,
  },
  photoButtonText: {
    color: '#121212',
  },
  backdropSmall: {
    width: 300,
    height: 120,
    borderRadius: radius.small,
    alignItems: 'center',
    justifyContent: 'center',
  },
  label: {
    paddingHorizontal: 12,
    paddingVertical: 6,
    borderRadius: radius.extraSmall,
  },
});
