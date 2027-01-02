import React, { memo } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { selectionHaptic } from '../feedback/haptics';
import { radii, spacing, typeScale } from '../theme/designTokens';

type ForecastCardProps = {
  title: string;
  value: string;
  detail: string;
  color: string;
  foreground: string;
  muted: string;
  iconBackground: string;
  onPress?: () => void;
};

function ForecastCardView({
  title,
  value,
  detail,
  color,
  foreground,
  muted,
  iconBackground,
  onPress,
}: ForecastCardProps) {
  const glyph = title.toLowerCase().includes('rain')
    ? '☂'
    : title.toLowerCase().includes('air')
      ? '◉'
      : '↗';

  const content = (
    <>
      <View style={styles.copy}>
        <Text style={[styles.title, { color: muted }]}>{title}</Text>
        <Text style={[styles.value, { color: foreground }]}>{value}</Text>
        <Text style={[styles.detail, { color: muted }]}>{detail}</Text>
      </View>
      <View style={[styles.iconBadge, { backgroundColor: iconBackground }]}>
        <Text style={[styles.iconGlyph, { color: foreground }]}>{glyph}</Text>
      </View>
    </>
  );

  if (!onPress) {
    return <View style={[styles.card, { backgroundColor: color }]}>{content}</View>;
  }

  return (
    <Pressable
      accessibilityRole="button"
      onPress={() => { selectionHaptic(); onPress(); }}
      style={({ pressed }) => [
        styles.card,
        { backgroundColor: color, transform: [{ scale: pressed ? 0.985 : 1 }] },
      ]}
    >
      {content}
    </Pressable>
  );
}

export const ForecastCard = memo(ForecastCardView);

const styles = StyleSheet.create({
  card: {
    minHeight: 118,
    borderRadius: radii.xl,
    padding: spacing.lg,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    overflow: 'hidden',
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: 'rgba(255,255,255,0.08)',
  },
  copy: { flex: 1, gap: spacing.xs + 1, paddingRight: spacing.md },
  title: { fontSize: typeScale.label + 1, fontWeight: '800', letterSpacing: 1.1 },
  value: { fontSize: typeScale.headline - 1, fontWeight: '800', letterSpacing: -0.9 },
  detail: { fontSize: typeScale.caption, lineHeight: 17, fontWeight: '500' },
  iconBadge: {
    width: 48,
    height: 48,
    borderRadius: radii.md,
    alignItems: 'center',
    justifyContent: 'center',
  },
  iconGlyph: { fontSize: 24, fontWeight: '700' },
});
