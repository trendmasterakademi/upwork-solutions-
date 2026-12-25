import type { ReactNode } from 'react';
import { RegulatoryBanner } from './RegulatoryBanner.tsx';
import { Navbar } from './Navbar.tsx';
import { Footer } from './Footer.tsx';
import { ConsentBanner } from './ConsentBanner.tsx';

interface LayoutProps {
  children: ReactNode;
}

export function Layout({ children }: LayoutProps) {
  return (
    <div className="min-h-screen flex flex-col bg-[var(--brand-surface)] text-[var(--brand-ink)]">
      <RegulatoryBanner />
      <Navbar />
      <main className="flex-1">
        {children}
      </main>
      <Footer />
      <ConsentBanner />
    </div>
  );
}
