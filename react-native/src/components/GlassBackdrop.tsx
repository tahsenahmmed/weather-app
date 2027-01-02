import React from 'react';
import { StyleSheet, View } from 'react-native';
import { BlurView } from 'expo-blur';
import { LinearGradient } from 'expo-linear-gradient';

type GlassBackdropProps = {
  accent: string;
  intensity?: number;
  tint?: 'light' | 'dark' | 'default';
};

/**
 * A lightweight, weather-tinted glass layer.
 * Blur is deliberately restrained; the gradient and highlight keep the
 * surface legible when Android falls back to a less capable blur path.
 */
export function GlassBackdrop({
  accent,
  intensity = 40,
  tint = 'dark',
}: GlassBackdropProps) {
  return (
    <View pointerEvents="none" style={StyleSheet.absoluteFill}>
      <BlurView
        intensity={intensity}
        tint={tint}
        experimentalBlurMethod="dimezisBlurView"
        style={StyleSheet.absoluteFill}
      />
      <LinearGradient
        colors={[
          `${accent}38`,
          'rgba(255,255,255,0.075)',
          'rgba(8,12,20,0.28)',
        ]}
        locations={[0, 0.48, 1]}
        style={StyleSheet.absoluteFill}
      />
      <View style={styles.topHighlight} />
    </View>
  );
}

const styles = StyleSheet.create({
  topHighlight: {
    position: 'absolute',
    top: 0,
    left: 18,
    right: 18,
    height: StyleSheet.hairlineWidth,
    backgroundColor: 'rgba(255,255,255,0.34)',
  },
});
