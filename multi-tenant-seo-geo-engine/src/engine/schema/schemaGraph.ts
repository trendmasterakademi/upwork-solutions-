import { BRAND_CONFIG } from '../../tenant/brand.config.ts';
import { THEME_CONFIG } from '../../tenant/theme.config.ts';
import { TEAM_MEMBERS, getTeamMemberBySlug } from '../../tenant/team.config.ts';
import { getClusterHubByPath, getClusterSpokeByPath } from '../../tenant/clusters.config.ts';
import { getBlogArticleBySlug } from '../../tenant/blog.config.ts';
import { getSectorPreset } from '../presets/index.ts';
import { CANONICAL_ORIGIN, getRouteMeta, normalizePathname } from '../routeConfig.ts';

export interface SchemaNode {
  '@type': string | string[];
  '@id': string;
  [key: string]: unknown;
}

export interface SchemaGraphResult {
  '@context': 'https://schema.org';
  '@graph': SchemaNode[];
}

export function buildOrganizationNode(): SchemaNode {
  const preset = getSectorPreset(BRAND_CONFIG.preset);

  const baseNode: Record<string, unknown> = {
    '@type': preset.schemaType,
    '@id': `${CANONICAL_ORIGIN}/#organization`,
    name: BRAND_CONFIG.name,
    alternateName: BRAND_CONFIG.legalName,
    url: `${CANONICAL_ORIGIN}/`,
    logo: {
      '@type': 'ImageObject',
      '@id': `${CANONICAL_ORIGIN}/#logo`,
      inLanguage: 'tr-TR',
      url: `${CANONICAL_ORIGIN}${THEME_CONFIG.branding.logoPath}`,
      contentUrl: `${CANONICAL_ORIGIN}${THEME_CONFIG.branding.logoPath}`,
      width: THEME_CONFIG.branding.logoWidth,
      height: THEME_CONFIG.branding.logoHeight,
      caption: `${BRAND_CONFIG.name} Logosu`,
    },
    image: [
      `${CANONICAL_ORIGIN}${THEME_CONFIG.branding.defaultOgImage}`,
      `${CANONICAL_ORIGIN}${THEME_CONFIG.branding.heroImage}`,
    ],
    description: BRAND_CONFIG.description,
    telephone: BRAND_CONFIG.phone.raw,
    email: BRAND_CONFIG.email,
    address: {
      '@type': 'PostalAddress',
      streetAddress: `${BRAND_CONFIG.address.streetAddress} ${BRAND_CONFIG.address.unit}`,
      addressLocality: BRAND_CONFIG.address.locality,
      addressRegion: BRAND_CONFIG.address.region,
      postalCode: BRAND_CONFIG.address.postalCode,
      addressCountry: BRAND_CONFIG.address.country,
    },
    geo: {
      '@type': 'GeoCoordinates',
      latitude: BRAND_CONFIG.geo.latitude,
      longitude: BRAND_CONFIG.geo.longitude,
    },
    hasMap: BRAND_CONFIG.maps.googleMapsUrl,
    openingHoursSpecification: BRAND_CONFIG.openingHours.map((oh) => ({
      '@type': 'OpeningHoursSpecification',
      dayOfWeek: oh.dayOfWeek,
      opens: oh.opens,
      closes: oh.closes,
    })),
    priceRange: BRAND_CONFIG.priceRange,
    areaServed: BRAND_CONFIG.areaServed,
    amenityFeature: BRAND_CONFIG.amenityFeature.map((af) => ({
      '@type': 'LocationFeatureSpecification',
      name: af.name,
      value: af.value,
    })),
    sameAs: BRAND_CONFIG.sameAs,
  };

  const founder = TEAM_MEMBERS.find((m) => m.isFounder);
  if (founder) {
    baseNode.founder = {
      '@id': `${CANONICAL_ORIGIN}/ekibimiz/${founder.slug}#person`,
    };
  }

  return preset.customizeOrganizationNode(baseNode, BRAND_CONFIG) as SchemaNode;
}

export function buildWebSiteNode(): SchemaNode {
  return {
    '@type': 'WebSite',
    '@id': `${CANONICAL_ORIGIN}/#website`,
    url: `${CANONICAL_ORIGIN}/`,
    name: BRAND_CONFIG.name,
    inLanguage: 'tr-TR',
    publisher: {
      '@id': `${CANONICAL_ORIGIN}/#organization`,
    },
  };
}

export function buildPersonNodes(): SchemaNode[] {
  return TEAM_MEMBERS.map((member) => ({
    '@type': 'Person',
    '@id': `${CANONICAL_ORIGIN}/ekibimiz/${member.slug}#person`,
    name: member.name,
    jobTitle: member.jobTitle,
    description: member.bio,
    image: member.image.startsWith('http') ? member.image : `${CANONICAL_ORIGIN}${member.image}`,
    url: `${CANONICAL_ORIGIN}/ekibimiz/${member.slug}`,
    worksFor: {
      '@id': `${CANONICAL_ORIGIN}/#organization`,
    },
    alumniOf: member.alumniOf,
    knowsAbout: member.knowsAbout,
    sameAs: member.sameAs,
  }));
}

export function generateRouteSchemaGraph(rawPath: string): SchemaGraphResult {
  const normalized = normalizePathname(rawPath);
  const meta = getRouteMeta(normalized);
  const preset = getSectorPreset(BRAND_CONFIG.preset);

  const graph: SchemaNode[] = [
    buildOrganizationNode(),
    buildWebSiteNode(),
    ...buildPersonNodes(),
  ];

  // Breadcrumbs
  const breadcrumbItems = [
    {
      '@type': 'ListItem',
      position: 1,
      name: 'Ana Sayfa',
      item: `${CANONICAL_ORIGIN}/`,
    },
  ];

  if (normalized !== '/') {
    const parts = normalized.replace(/^\/+/, '').split('/');
    let currentPath = '';
    parts.forEach((part, idx) => {
      currentPath += `/${part}`;
      const partMeta = getRouteMeta(currentPath);
      breadcrumbItems.push({
        '@type': 'ListItem',
        position: idx + 2,
        name: partMeta.ogTitle || part,
        item: `${CANONICAL_ORIGIN}${currentPath}`,
      });
    });
  }

  graph.push({
    '@type': 'BreadcrumbList',
    '@id': `${CANONICAL_ORIGIN}${normalized}#breadcrumb`,
    itemListElement: breadcrumbItems,
  });

  // Page Node
  let pageType = preset.webPageType;
  if (normalized.startsWith('/blog/')) {
    pageType = preset.articleType;
  }

  const pageNode: SchemaNode = {
    '@type': pageType,
    '@id': `${CANONICAL_ORIGIN}${normalized}#webpage`,
    url: `${CANONICAL_ORIGIN}${normalized}`,
    name: meta.title,
    description: meta.description,
    inLanguage: 'tr-TR',
    isPartOf: {
      '@id': `${CANONICAL_ORIGIN}/#website`,
    },
    breadcrumb: {
      '@id': `${CANONICAL_ORIGIN}${normalized}#breadcrumb`,
    },
    speakable: {
      '@type': 'SpeakableSpecification',
      cssSelector: ['h1', '[data-geo-summary="true"]'],
    },
  };

  // If blog article, enrich author and reviewer
  if (normalized.startsWith('/blog/')) {
    const articleSlug = normalized.replace('/blog/', '');
    const article = getBlogArticleBySlug(articleSlug);
    if (article) {
      pageNode.headline = article.title;
      pageNode.datePublished = article.publishedAt;
      pageNode.dateModified = article.updatedAt;
      const author = getTeamMemberBySlug(article.authorSlug);
      if (author) {
        pageNode.author = {
          '@id': `${CANONICAL_ORIGIN}/ekibimiz/${author.slug}#person`,
        };
      }
      const reviewer = getTeamMemberBySlug(article.reviewedBySlug);
      if (reviewer) {
        pageNode.reviewedBy = {
          '@id': `${CANONICAL_ORIGIN}/ekibimiz/${reviewer.slug}#person`,
        };
      }

      // Add FAQPage node if article has FAQs
      if (article.faqItems && article.faqItems.length > 0) {
        graph.push({
          '@type': 'FAQPage',
          '@id': `${CANONICAL_ORIGIN}${normalized}#faq`,
          mainEntity: article.faqItems.map((f) => ({
            '@type': 'Question',
            name: f.question,
            acceptedAnswer: {
              '@type': 'Answer',
              text: f.answer,
            },
          })),
        });
      }
    }
  }

  // If Cluster Hub or Spoke, add Service node and FAQPage node
  const hub = getClusterHubByPath(normalized);
  if (hub) {
    graph.push({
      '@type': 'Service',
      '@id': `${CANONICAL_ORIGIN}${normalized}#service`,
      name: hub.title,
      description: hub.metaDescription,
      provider: {
        '@id': `${CANONICAL_ORIGIN}/#organization`,
      },
      serviceType: hub.shortTitle,
    });
    if (hub.faqItems && hub.faqItems.length > 0) {
      graph.push({
        '@type': 'FAQPage',
        '@id': `${CANONICAL_ORIGIN}${normalized}#faq`,
        mainEntity: hub.faqItems.map((f) => ({
          '@type': 'Question',
          name: f.question,
          acceptedAnswer: {
            '@type': 'Answer',
            text: f.answer,
          },
        })),
      });
    }
  }

  const spoke = getClusterSpokeByPath(normalized);
  if (spoke) {
    graph.push({
      '@type': 'Service',
      '@id': `${CANONICAL_ORIGIN}${normalized}#service`,
      name: spoke.title,
      description: spoke.metaDescription,
      provider: {
        '@id': `${CANONICAL_ORIGIN}/#organization`,
      },
      serviceType: spoke.shortTitle,
    });
    if (spoke.faqItems && spoke.faqItems.length > 0) {
      graph.push({
        '@type': 'FAQPage',
        '@id': `${CANONICAL_ORIGIN}${normalized}#faq`,
        mainEntity: spoke.faqItems.map((f) => ({
          '@type': 'Question',
          name: f.question,
          acceptedAnswer: {
            '@type': 'Answer',
            text: f.answer,
          },
        })),
      });
    }
  }

  graph.push(pageNode);

  return {
    '@context': 'https://schema.org',
    '@graph': graph,
  };
}
