import React, { memo } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { selectionHaptic } from '../feedback/haptics';

type ForecastCardProps = {
  title: string;
  value: string;
  detail: string;
  color: string;
  foreground: string;
  muted: string;
  onPress?: () => void;
};

function ForecastCardView({
  title,
  value,
  detail,
  color,
  foreground,
  muted,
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
      <View style={styles.iconBadge}>
        <Text style={styles.iconGlyph}>{glyph}</Text>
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
    borderRadius: 26,
    padding: 18,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    overflow: 'hidden',
  },
  copy: { flex: 1, gap: 5, paddingRight: 12 },
  title: { fontSize: 11, fontWeight: '800', letterSpacing: 1.1 },
  value: { fontSize: 27, fontWeight: '800', letterSpacing: -0.9 },
  detail: { fontSize: 12, lineHeight: 17, fontWeight: '500' },
  iconBadge: {
    width: 48,
    height: 48,
    borderRadius: 16,
    backgroundColor: 'rgba(255,255,255,0.16)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  iconGlyph: { color: '#FFFFFF', fontSize: 24, fontWeight: '700' },
});
