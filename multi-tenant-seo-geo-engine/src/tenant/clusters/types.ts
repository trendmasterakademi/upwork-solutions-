export interface ClusterFaqItem {
  question: string;
  answer: string;
}

export interface ClusterSpokeData {
  id: string;
  slug: string;
  path: string;
  title: string;
  shortTitle: string;
  metaTitle: string;
  metaDescription: string;
  answerFirst: string;
  highlights: string[];
  parentHubSlug: string;
  parentHubPath: string;
  parentHubTitle: string;
  faqItems: ClusterFaqItem[];
}

export interface ClusterHubData {
  id: string;
  slug: string;
  path: string;
  title: string;
  shortTitle: string;
  metaTitle: string;
  metaDescription: string;
  heroSummary: string;
  answerFirst: string;
  spokes: ClusterSpokeData[];
  faqItems: ClusterFaqItem[];
}
