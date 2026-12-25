import type { SectorPreset } from '../../tenant/brand.config.ts';
import type { SectorPresetConfig } from './types.ts';
import { HEALTH_YMYL_PRESET } from './healthYmylPreset.ts';
import { LEGAL_PRESET } from './legalPreset.ts';
import { B2B_CORPORATE_PRESET } from './b2bCorporatePreset.ts';
import { LOCAL_PREMIUM_PRESET } from './localPremiumPreset.ts';

export * from './types.ts';
export { HEALTH_YMYL_PRESET, LEGAL_PRESET, B2B_CORPORATE_PRESET, LOCAL_PREMIUM_PRESET };

export const SECTOR_PRESETS: Record<SectorPreset, SectorPresetConfig> = {
  'health-ymyl': HEALTH_YMYL_PRESET,
  'legal': LEGAL_PRESET,
  'b2b-corporate': B2B_CORPORATE_PRESET,
  'local-premium': LOCAL_PREMIUM_PRESET,
};

export function getSectorPreset(presetId: SectorPreset): SectorPresetConfig {
  const preset = SECTOR_PRESETS[presetId];
  if (!preset) {
    return B2B_CORPORATE_PRESET;
  }
  return preset;
}
