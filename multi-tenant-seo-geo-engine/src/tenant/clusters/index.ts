import type { ClusterHubData, ClusterSpokeData } from './types.ts';
import { SAMPLE_MANAGEMENT_CLUSTER } from './sampleManagementCluster.ts';
import { SAMPLE_STRATEGY_CLUSTER } from './sampleStrategyCluster.ts';

export * from './types.ts';

export const ALL_SERVICE_CLUSTERS: ClusterHubData[] = [
  SAMPLE_MANAGEMENT_CLUSTER,
  SAMPLE_STRATEGY_CLUSTER,
];

export const ALL_SERVICE_HUBS: ClusterHubData[] = ALL_SERVICE_CLUSTERS;

export const ALL_SERVICE_SPOKES: ClusterSpokeData[] = ALL_SERVICE_CLUSTERS.flatMap(
  (hub) => hub.spokes
);

export function getClusterHubByPath(path: string): ClusterHubData | undefined {
  return ALL_SERVICE_HUBS.find((h) => h.path === path);
}

export function getClusterSpokeByPath(path: string): ClusterSpokeData | undefined {
  return ALL_SERVICE_SPOKES.find((s) => s.path === path);
}
