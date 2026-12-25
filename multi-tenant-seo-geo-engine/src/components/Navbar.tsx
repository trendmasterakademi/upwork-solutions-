import { useState } from 'react';
import { BRAND_CONFIG } from '../tenant/brand.config.ts';
import { THEME_CONFIG } from '../tenant/theme.config.ts';

export function Navbar() {
  const [mobileOpen, setMobileOpen] = useState(false);

  return (
    <header className="sticky top-0 z-40 w-full backdrop-blur-md bg-[var(--brand-surface-dark)]/90 border-b border-[var(--brand-rule)]">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 h-20 flex items-center justify-between">
        {/* Brand Logo & Name */}
        <a href="/" className="flex items-center gap-3 group text-decoration-none">
          <img
            src={THEME_CONFIG.branding.logoPath}
            alt={BRAND_CONFIG.name}
            width={40}
            height={40}
            className="w-10 h-10 object-contain rounded-lg"
          />
          <span className="font-bold text-lg sm:text-xl tracking-tight text-[var(--brand-ink)] group-hover:text-[var(--brand-accent)] transition-colors">
            {BRAND_CONFIG.name}
          </span>
        </a>

        {/* Desktop Navigation */}
        <nav aria-label="Ana Menü" className="hidden md:flex items-center gap-7 text-sm font-medium">
          <a
            href="/hizmetlerimiz"
            className="text-[var(--brand-ink-secondary)] hover:text-[var(--brand-ink)] transition-colors"
          >
            Hizmetlerimiz
          </a>
          <a
            href="/ekibimiz"
            className="text-[var(--brand-ink-secondary)] hover:text-[var(--brand-ink)] transition-colors"
          >
            Ekibimiz
          </a>
          <a
            href="/blog"
            className="text-[var(--brand-ink-secondary)] hover:text-[var(--brand-ink)] transition-colors"
          >
            Bilgi Merkezi
          </a>
          <a
            href="/hakkimizda"
            className="text-[var(--brand-ink-secondary)] hover:text-[var(--brand-ink)] transition-colors"
          >
            Hakkımızda
          </a>
          <a
            href="/iletisim"
            className="text-[var(--brand-ink-secondary)] hover:text-[var(--brand-ink)] transition-colors"
          >
            İletişim
          </a>
        </nav>

        {/* Contact CTA */}
        <div className="hidden lg:flex items-center gap-4">
          <a
            href={`tel:${BRAND_CONFIG.phone.raw}`}
            className="inline-flex items-center justify-center px-4 py-2 rounded-xl text-sm font-semibold bg-[var(--brand-primary)] hover:bg-[var(--brand-primary-hover)] text-white shadow-sm transition-all"
          >
            {BRAND_CONFIG.phone.display}
          </a>
        </div>

        {/* Mobile Hamburger Toggle */}
        <div className="flex md:hidden">
          <button
            type="button"
            onClick={() => setMobileOpen(!mobileOpen)}
            aria-label="Menüyü Aç/Kapat"
            className="p-2 rounded-lg text-[var(--brand-ink-secondary)] hover:text-[var(--brand-ink)] hover:bg-[var(--brand-surface-card)]"
          >
            <svg className="w-6 h-6" fill="none" viewBox="0 0 24 24" stroke="currentColor">
              {mobileOpen ? (
                <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" />
              ) : (
                <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M4 6h16M4 12h16M4 18h16" />
              )}
            </svg>
          </button>
        </div>
      </div>

      {/* Mobile Drawer */}
      {mobileOpen && (
        <div className="md:hidden border-t border-[var(--brand-rule)] bg-[var(--brand-surface-card)] px-4 pt-3 pb-6 space-y-3">
          <a
            href="/hizmetlerimiz"
            onClick={() => setMobileOpen(false)}
            className="block px-3 py-2 rounded-md text-base font-medium text-[var(--brand-ink)]"
          >
            Hizmetlerimiz
          </a>
          <a
            href="/ekibimiz"
            onClick={() => setMobileOpen(false)}
            className="block px-3 py-2 rounded-md text-base font-medium text-[var(--brand-ink)]"
          >
            Ekibimiz
          </a>
          <a
            href="/blog"
            onClick={() => setMobileOpen(false)}
            className="block px-3 py-2 rounded-md text-base font-medium text-[var(--brand-ink)]"
          >
            Bilgi Merkezi
          </a>
          <a
            href="/hakkimizda"
            onClick={() => setMobileOpen(false)}
            className="block px-3 py-2 rounded-md text-base font-medium text-[var(--brand-ink)]"
          >
            Hakkımızda
          </a>
          <a
            href="/iletisim"
            onClick={() => setMobileOpen(false)}
            className="block px-3 py-2 rounded-md text-base font-medium text-[var(--brand-ink)]"
          >
            İletişim
          </a>
          <div className="pt-2">
            <a
              href={`tel:${BRAND_CONFIG.phone.raw}`}
              className="block w-full text-center px-4 py-3 rounded-xl text-sm font-semibold bg-[var(--brand-primary)] text-white"
            >
              Hemen Arayın: {BRAND_CONFIG.phone.display}
            </a>
          </div>
        </div>
      )}
    </header>
  );
}
