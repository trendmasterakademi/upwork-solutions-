import { useState, useEffect } from 'react';
import { Layout } from '../components/Layout.tsx';
import { Hero } from '../components/Hero.tsx';
import { ServicesSection } from '../components/ServicesSection.tsx';
import { SpecialistsSection } from '../components/SpecialistsSection.tsx';
import { ProcessSection } from '../components/ProcessSection.tsx';
import { FaqSection } from '../components/FaqSection.tsx';
import { ContactSection } from '../components/ContactSection.tsx';
import { ServiceClusterHubPage } from '../components/ServiceClusterHubPage.tsx';
import { ServiceClusterSpokePage } from '../components/ServiceClusterSpokePage.tsx';
import { BlogHubPage } from '../components/BlogHubPage.tsx';
import { BlogArticlePage } from '../components/BlogArticlePage.tsx';
import { SpecialistPage } from '../components/SpecialistPage.tsx';
import { PolicyPage } from '../components/PolicyPage.tsx';
import { NotFoundPage } from '../components/NotFoundPage.tsx';

import { normalizePathname, getRouteMeta } from './routeConfig.ts';
import { updateDocumentSeoMeta } from './clientMeta.ts';
import { captureUtmParameters } from './analytics/utmAttribution.ts';
import { getClusterHubByPath, getClusterSpokeByPath } from '../tenant/clusters.config.ts';
import { getBlogArticleBySlug } from '../tenant/blog.config.ts';
import { getTeamMemberBySlug } from '../tenant/team.config.ts';

interface AppProps {
  initialPath?: string;
}

export default function App({ initialPath }: AppProps) {
  const [currentPath, setCurrentPath] = useState<string>(() => {
    if (initialPath) return normalizePathname(initialPath);
    if (typeof window !== 'undefined') {
      return normalizePathname(window.location.pathname);
    }
    return '/';
  });

  useEffect(() => {
    captureUtmParameters();

    const handleLocationChange = () => {
      const p = normalizePathname(window.location.pathname);
      setCurrentPath(p);
      updateDocumentSeoMeta(p);
    };

    window.addEventListener('popstate', handleLocationChange);
    return () => window.removeEventListener('popstate', handleLocationChange);
  }, []);

  const renderContent = () => {
    // 1. Home
    if (currentPath === '/') {
      return (
        <>
          <Hero />
          <ServicesSection />
          <SpecialistsSection />
          <ProcessSection />
          <FaqSection />
          <ContactSection />
        </>
      );
    }

    // 2. Hakkımızda
    if (currentPath === '/hakkimizda') {
      return (
        <>
          <div className="py-12 md:py-16 text-center max-w-4xl mx-auto px-4">
            <h1 className="text-3xl sm:text-5xl font-extrabold text-[var(--brand-ink)] mb-4">
              Hakkımızda &amp; Kurumsal Vizyon
            </h1>
            <p className="text-base sm:text-lg text-[var(--brand-ink-secondary)] leading-relaxed">
              Stratejik danışmanlık, süreç optimizasyonu ve kurumsal dönüşüm alanlarında kanıtlanmış sonuçlar üretiyoruz.
            </p>
          </div>
          <ProcessSection />
          <SpecialistsSection />
          <ContactSection />
        </>
      );
    }

    // 3. Ekibimiz Hub
    if (currentPath === '/ekibimiz') {
      return (
        <>
          <div className="py-12 text-center max-w-3xl mx-auto px-4">
            <h1 className="text-3xl sm:text-4xl font-extrabold text-[var(--brand-ink)] mb-3">
              Uzman Kadromuz
            </h1>
            <p className="text-sm sm:text-base text-[var(--brand-ink-secondary)]">
              Alanında yetkin, akademik akreditasyona sahip danışman ve yönetim kadromuz.
            </p>
          </div>
          <SpecialistsSection />
          <ContactSection />
        </>
      );
    }

    // 4. Specialist Detail Page
    if (currentPath.startsWith('/ekibimiz/')) {
      const slug = currentPath.replace('/ekibimiz/', '');
      const member = getTeamMemberBySlug(slug);
      if (member) {
        return <SpecialistPage member={member} />;
      }
    }

    // 5. Hizmetlerimiz Hub
    if (currentPath === '/hizmetlerimiz') {
      return (
        <>
          <div className="py-12 text-center max-w-3xl mx-auto px-4">
            <h1 className="text-3xl sm:text-4xl font-extrabold text-[var(--brand-ink)] mb-3">
              Danışmanlık ve Çözüm Alanlarımız
            </h1>
            <p className="text-sm sm:text-base text-[var(--brand-ink-secondary)]">
              Kurumunuzun hedeflerine yönelik ölçeklenebilir ve ölçülebilir stratejik çözümler.
            </p>
          </div>
          <ServicesSection />
          <FaqSection />
          <ContactSection />
        </>
      );
    }

    // 6. Dynamic Cluster Hub
    const hub = getClusterHubByPath(currentPath);
    if (hub) {
      return <ServiceClusterHubPage hub={hub} />;
    }

    // 7. Dynamic Cluster Spoke
    const spoke = getClusterSpokeByPath(currentPath);
    if (spoke) {
      return <ServiceClusterSpokePage spoke={spoke} />;
    }

    // 8. Blog Hub
    if (currentPath === '/blog') {
      return <BlogHubPage />;
    }

    // 9. Blog Article Page
    if (currentPath.startsWith('/blog/')) {
      const slug = currentPath.replace('/blog/', '');
      const article = getBlogArticleBySlug(slug);
      if (article) {
        return <BlogArticlePage article={article} />;
      }
    }

    // 10. İletişim Page
    if (currentPath === '/iletisim') {
      return <ContactSection />;
    }

    // 11. Policies and Guides
    const meta = getRouteMeta(currentPath);
    if (meta && meta.path !== '/404') {
      return (
        <PolicyPage
          title={meta.ogTitle || meta.title}
          description={meta.description}
          path={currentPath}
        />
      );
    }

    // Fallback 404
    return <NotFoundPage />;
  };

  return <Layout>{renderContent()}</Layout>;
}
