import React, { useEffect, useState } from 'react';
import {
  Image,
  ImageBackground,
  ImageRequireSource,
  ImageResizeMode,
  PixelRatio,
  Platform,
  Pressable,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { MaterialDesignIcons } from '@react-native-vector-icons/material-design-icons';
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
// memory.

const pattern: ImageRequireSource = require('./assets/catalog_pattern.png');
const bag: ImageRequireSource = require('./assets/catalog_bag.png');
const tile: ImageRequireSource = require('./assets/catalog_tile.png');
// The two animations carry their format in their names: an Android release build makes a resource
// of each picture, named without its extension, and two of one name stop the build.
const orbitGif: ImageRequireSource = require('./assets/catalog_orbit_gif.gif');
const orbitWebp: ImageRequireSource = require('./assets/catalog_orbit_webp.webp');

// MARK: - GFX-01

const resizeModes: ImageResizeMode[] = [
  'cover',
  'contain',
  'stretch',
  'repeat',
  'center',
];

const resizeMethods = ['auto', 'resize', 'scale', 'none'] as const;

export function ResourceImages() {
  const colors = useColors();
  const frame = { borderWidth: 1, borderColor: colors.outlineVariant };
  return (
    <Element
      id="GFX-01"
      title="Image from resources"
      note="Pictures that ship inside the app, loaded with require. The same PNG is used for most samples below, so only the option under test changes."
    >
      <Caption>
        {`A PNG bundled at 1x, 2x and 3x. React Native picks the file for this screen's density, ${PixelRatio.get()}x: the white dots in its corner count which`}
      </Caption>
      <Image testID="GFX-01-png" source={pattern} />
      <Caption>
        Every resizeMode, in a square frame. The picture is wider than it is
        tall
      </Caption>
      <SampleRow>
        {resizeModes.map(mode => (
          <Tile key={mode} label={mode} testID={`GFX-01-mode-${mode}`}>
            <Image
              source={pattern}
              resizeMode={mode}
              style={[styles.square, frame]}
            />
          </Tile>
        ))}
      </SampleRow>
      <Caption>
        repeat and center with a picture smaller than its frame: a tile of 16
        pixels
      </Caption>
      <SampleRow>
        {(['repeat', 'center'] as const).map(mode => (
          <Tile
            key={mode}
            label={mode}
            width={120}
            testID={`GFX-01-tile-${mode}`}
          >
            <Image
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
          <Image source={bag} />
        </Tile>
        <Tile label="onSurface" testID="GFX-01-tint-surface">
          <Image source={bag} tintColor={colors.onSurface} />
        </Tile>
        <Tile label="accent" testID="GFX-01-tint-accent">
          <Image source={bag} tintColor={colors.accent} />
        </Tile>
        <Tile label="#1F6B8A" testID="GFX-01-tint-blue">
          <Image source={bag} style={styles.blueTint} />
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
        resizeMethod: how Android decodes a picture larger than its frame
      </Caption>
      {Platform.OS === 'android' ? (
        <SampleRow>
          {resizeMethods.map(method => (
            <Tile
              key={method}
              label={method}
              testID={`GFX-01-method-${method}`}
            >
              <Image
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
          <MaterialDesignIcons
            name="shopping"
            size={28}
            color={colors.onSurface}
          />
          <MaterialDesignIcons
            name="tshirt-crew"
            size={28}
            color={colors.onSurface}
          />
          <MaterialDesignIcons
            name="truck-delivery"
            size={28}
            color="#1F6B8A"
          />
          <MaterialDesignIcons name="tag" size={28} color={colors.accent} />
          <MaterialDesignIcons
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
  defaultSource,
}: {
  label: string;
  slot: string;
  url: string;
  defaultSource?: ImageRequireSource;
}) {
  const colors = useColors();
  const [state, setState] = useState<LoadState>('loading');
  const [error, setError] = useState('');
  return (
    <View style={styles.network}>
      <Tile label={label} width={100} testID={`GFX-03-${slot}`}>
        <Image
          source={{ uri: url }}
          defaultSource={defaultSource}
          resizeMode="contain"
          onLoadStart={() => setState('loading')}
          onLoad={() => setState('loaded')}
          onError={event => {
            setState('failed');
            setError(event.nativeEvent.error);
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

export function NetworkImages() {
  const [round, setRound] = useState(0);
  // The round is added to the slow address, so "Load again" is never answered from a cache.
  const slow = `${demoImage('catalog-slow-01')}&round=${round}`;
  return (
    <Element
      id="GFX-03"
      title="Network image"
      note="Each image reports its state from onLoadStart, onLoad and onError. The missing file is answered with status 404."
    >
      <SampleRow key={round}>
        <NetworkTile
          label="a photo that loads"
          slot="ok"
          url={demoImage('catalog-photo-01') ?? ''}
        />
        <NetworkTile
          label="held back 3 seconds, with defaultSource"
          slot="slow"
          url={slow}
          defaultSource={pattern}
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
      <Caption>
        cache: the same photo with reload, force-cache and only-if-cached
      </Caption>
      {Platform.OS === 'ios' ? (
        <SampleRow>
          {(['reload', 'force-cache', 'only-if-cached'] as const).map(cache => (
            <Tile key={cache} label={cache} testID={`GFX-03-cache-${cache}`}>
              <Image
                source={{ uri: demoImage('catalog-photo-01'), cache }}
                resizeMode="contain"
                style={styles.thumb}
              />
            </Tile>
          ))}
        </SampleRow>
      ) : (
        <OtherPlatformOnly platform="iOS" />
      )}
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
          ? 'A path drawn by an animated strokeDashoffset, and two animated pictures. Android plays GIF and animated WebP only because the app includes Fresco’s animated modules; without them it draws the first frame.'
          : 'A path drawn by an animated strokeDashoffset, and two animated pictures.'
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
      note="A View with an Image behind its children. The text and the button are drawn over the photo."
    >
      <ImageBackground
        testID="GFX-R02-cover"
        source={photo}
        resizeMode="cover"
        style={styles.backdrop}
        imageStyle={styles.backdropImage}
      >
        <View style={styles.backdropScrim}>
          <Text style={[type.titleLarge, styles.onPhoto]}>
            Night Garden Gown
          </Text>
          <Text style={[type.bodySmall, styles.onPhoto]}>
            resizeMode cover, imageStyle with rounded corners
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
      <Caption>resizeMode contain: the photo keeps its whole frame</Caption>
      <ImageBackground
        testID="GFX-R02-contain"
        source={photo}
        resizeMode="contain"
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
