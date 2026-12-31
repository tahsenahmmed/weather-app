export type EuropeanAqiInfo = {
  label: string;
  color: string;
  advice: string;
};

const AQI_BANDS: Array<{ max: number; label: string; color: string; advice: string }> = [
  { max: 20, label: 'Good', color: '#43BFA5', advice: 'Air quality is good. Enjoy your usual outdoor activities.' },
  { max: 40, label: 'Fair', color: '#8DBB55', advice: 'Air quality is acceptable. Usual outdoor activities are generally fine.' },
  { max: 60, label: 'Moderate', color: '#E2B84F', advice: 'If you are sensitive to air pollution, consider reducing intense outdoor activity if symptoms occur.' },
  { max: 80, label: 'Poor', color: '#E98245', advice: 'Consider reducing intense outdoor activity, especially if you notice coughing, sore eyes, or a sore throat.' },
  { max: 100, label: 'Very poor', color: '#D85C63', advice: 'Reduce strenuous outdoor activity. Sensitive groups should limit outdoor exertion.' },
  { max: Number.POSITIVE_INFINITY, label: 'Extremely poor', color: '#A96BC4', advice: 'Avoid strenuous outdoor activity and spend more time in cleaner indoor air.' },
];

export function getEuropeanAqiInfo(value: number | null): EuropeanAqiInfo {
  if (value == null || !Number.isFinite(value) || value < 0) {
    return {
      label: 'Unavailable',
      color: '#8B9299',
      advice: 'No overall air-quality index is available right now. Check again later.',
    };
  }

  const band = AQI_BANDS.find(item => value <= item.max) ?? AQI_BANDS[AQI_BANDS.length - 1]!;
  return { label: band.label, color: band.color, advice: band.advice };
}
