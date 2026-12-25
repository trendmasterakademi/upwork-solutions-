import { BRAND_CONFIG } from '../../tenant/brand.config.ts';
import { getSectorPreset } from '../presets/index.ts';

export interface ComplianceViolation {
  keyword: string;
  location: string;
  suggestedReplacement?: string;
}

export interface ComplianceAuditResult {
  passed: boolean;
  presetId: string;
  standardName: string;
  violations: ComplianceViolation[];
  scannedCount: number;
}

export function scanTextForCompliance(text: string, location: string, presetId = BRAND_CONFIG.preset): ComplianceViolation[] {
  const preset = getSectorPreset(presetId);
  const violations: ComplianceViolation[] = [];
  const lower = text.toLowerCase();

  for (const keyword of preset.regulatory.restrictedKeywords) {
    const kwLower = keyword.toLowerCase();
    if (lower.includes(kwLower)) {
      violations.push({
        keyword,
        location,
        suggestedReplacement: preset.regulatory.replacementMap[keyword],
      });
    }
  }

  return violations;
}
