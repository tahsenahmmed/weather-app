import React, { useEffect, useRef, useState } from 'react';
import { AccessibilityInfo, Animated, AppState, StyleSheet, View } from 'react-native';

type Props = {
  weatherCode: number;
  isDay: boolean;
  accent: string;
  muted: string;
};

const CLOUD = '#EAF4F8';

export function WeatherScene({ weatherCode, isDay, accent, muted }: Props) {
  const motion = useRef(new Animated.Value(0)).current;
  const drift = useRef(new Animated.Value(0)).current;
  const [motionAllowed, setMotionAllowed] = useState(true);
  const [active, setActive] = useState(AppState.currentState === 'active');

  useEffect(() => {
    let mounted = true;
    AccessibilityInfo.isReduceMotionEnabled().then(value => {
      if (mounted) setMotionAllowed(!value);
    }).catch(() => undefined);
    const subscription = AccessibilityInfo.addEventListener('reduceMotionChanged', value => {
      setMotionAllowed(!value);
    });
    const appState = AppState.addEventListener('change', state => setActive(state === 'active'));
    return () => {
      mounted = false;
      subscription.remove();
      appState.remove();
    };
  }, []);

  useEffect(() => {
    if (!motionAllowed || !active) {
      motion.stopAnimation();
      drift.stopAnimation();
      motion.setValue(0.35);
      drift.setValue(0.35);
      return;
    }
    const breathe = Animated.loop(Animated.sequence([
      Animated.timing(motion, { toValue: 1, duration: 3600, useNativeDriver: true, isInteraction: false }),
      Animated.timing(motion, { toValue: 0, duration: 3600, useNativeDriver: true, isInteraction: false }),
    ]));
    const glide = Animated.loop(Animated.sequence([
      Animated.timing(drift, { toValue: 1, duration: 7200, useNativeDriver: true, isInteraction: false }),
      Animated.timing(drift, { toValue: 0, duration: 7200, useNativeDriver: true, isInteraction: false }),
    ]));
    breathe.start();
    glide.start();
    return () => { breathe.stop(); glide.stop(); };
  }, [active, drift, motion, motionAllowed]);

  const isRain = (weatherCode >= 51 && weatherCode <= 67) || (weatherCode >= 80 && weatherCode <= 82);
  const isSnow = (weatherCode >= 71 && weatherCode <= 77) || weatherCode === 85 || weatherCode === 86;
  const isStorm = weatherCode >= 95;
  const isFog = weatherCode === 45 || weatherCode === 48;
  const isClear = weatherCode <= 1;
  const night = !isDay;

  const sunScale = motion.interpolate({ inputRange: [0, 1], outputRange: [0.94, 1.06] });
  const cloudX = drift.interpolate({ inputRange: [0, 1], outputRange: [-5, 7] });
  const glowOpacity = motion.interpolate({ inputRange: [0, 1], outputRange: [0.16, 0.34] });
  const rainY = motion.interpolate({ inputRange: [0, 1], outputRange: [-2, 17] });
  const snowY = motion.interpolate({ inputRange: [0, 1], outputRange: [-7, 9] });

  return (
    <View pointerEvents="none" accessible={false} style={styles.scene}>
      {(isClear || night) ? (
        <>
          <Animated.View style={[styles.glow, { backgroundColor: accent, opacity: glowOpacity, transform: [{ scale: sunScale }] }]} />
          <Animated.View style={[styles.sun, { backgroundColor: night ? '#D9E6F5' : '#FFE2A0', transform: [{ scale: sunScale }] }]} />
          {night ? <View style={styles.moonShade} /> : null}
          <View style={[styles.spark, styles.sparkOne, { backgroundColor: accent }]} />
          <View style={[styles.spark, styles.sparkTwo, { backgroundColor: accent }]} />
        </>
      ) : null}
      {!isClear || isFog ? (
        <Animated.View style={[styles.cloudGroup, { transform: [{ translateX: cloudX }] }]}>
          <View style={[styles.cloudShadow, { backgroundColor: accent }]} />
          <View style={styles.cloudBack} />
          <View style={styles.cloudFront} />
          <View style={styles.cloudBase} />
        </Animated.View>
      ) : null}
      {isFog ? (
        <>
          <Animated.View style={[styles.fogLine, { opacity: glowOpacity, transform: [{ translateX: cloudX }] }]} />
          <View style={[styles.fogLine, styles.fogLineTwo, { opacity: 0.22 }]} />
        </>
      ) : null}
      {isRain || isStorm ? (
        <View style={styles.precipitation}>
          {[0, 1, 2, 3, 4].map((item) => (
            <Animated.View key={item} style={[
              styles.raindrop,
              { left: 25 + item * 17, top: 65 + (item % 2) * 8, backgroundColor: accent,
                opacity: 0.35 + (item % 3) * 0.13,
                transform: [{ translateY: rainY }] },
            ]} />
          ))}
        </View>
      ) : null}
      {isSnow ? (
        <View style={styles.precipitation}>
          {[0, 1, 2, 3, 4, 5].map(item => (
            <Animated.View key={item} style={[
              styles.snowflake,
              { left: 22 + item * 15, top: 67 + (item % 3) * 8, backgroundColor: '#E8F7FF',
                transform: [{ translateY: snowY }, { scale: item % 2 ? 0.8 : 1 }] },
            ]} />
          ))}
        </View>
      ) : null}
      {isStorm ? <View style={[styles.lightning, { borderBottomColor: '#FFE28A' }]} /> : null}
    </View>
  );
}

const styles = StyleSheet.create({
  scene: { width: 112, height: 112, alignItems: 'center', justifyContent: 'center', overflow: 'visible' },
  glow: { position: 'absolute', width: 94, height: 94, borderRadius: 47, top: 7, right: 4 },
  sun: { position: 'absolute', width: 58, height: 58, borderRadius: 29, top: 25, right: 22, shadowColor: '#FFD98A', shadowOpacity: 0.42, shadowRadius: 17, elevation: 5 },
  moonShade: { position: 'absolute', width: 52, height: 58, borderRadius: 29, top: 19, right: 7, backgroundColor: '#27384D' },
  spark: { position: 'absolute', width: 4, height: 4, borderRadius: 2 },
  sparkOne: { top: 19, left: 19 },
  sparkTwo: { top: 48, left: 7, width: 3, height: 3 },
  cloudGroup: { position: 'absolute', width: 105, height: 76, top: 19, left: 4 },
  cloudShadow: { position: 'absolute', width: 72, height: 27, borderRadius: 18, top: 35, left: 19, opacity: 0.3 },
  cloudBack: { position: 'absolute', width: 40, height: 40, borderRadius: 22, top: 13, left: 27, backgroundColor: '#DCEAF2' },
  cloudFront: { position: 'absolute', width: 45, height: 45, borderRadius: 24, top: 8, left: 48, backgroundColor: CLOUD },
  cloudBase: { position: 'absolute', width: 83, height: 28, borderRadius: 17, top: 32, left: 12, backgroundColor: CLOUD },
  fogLine: { position: 'absolute', width: 86, height: 3, borderRadius: 2, top: 76, left: 13, backgroundColor: '#DCEAF2' },
  fogLineTwo: { position: 'absolute', width: 72, height: 3, borderRadius: 2, top: 86, left: 23, backgroundColor: '#DCEAF2' },
  precipitation: { position: 'absolute', top: 0, left: 0, width: 112, height: 112 },
  raindrop: { position: 'absolute', width: 3, height: 14, borderRadius: 3, transform: [{ rotate: '18deg' }] },
  snowflake: { position: 'absolute', width: 5, height: 5, borderRadius: 3 },
  lightning: { position: 'absolute', top: 59, right: 32, width: 0, height: 0, borderLeftWidth: 8, borderRightWidth: 8, borderBottomWidth: 27, borderLeftColor: 'transparent', borderRightColor: 'transparent', transform: [{ rotate: '15deg' }] },
});
