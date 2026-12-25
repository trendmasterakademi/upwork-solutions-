export interface ThemeConfig {
  colors: {
    brandSurface: string;
    brandSurfaceCard: string;
    brandSurfaceDark: string;
    brandSurfaceDarkCard: string;
    brandPrimary: string;
    brandPrimaryHover: string;
    brandPrimaryWash: string;
    brandPrimaryBorder: string;
    brandAccent: string;
    brandAccentHover: string;
    brandAccentWash: string;
    brandAccentLight: string;
    brandInk: string;
    brandInkSecondary: string;
    brandInkMuted: string;
    brandRule: string;
    brandRuleStrong: string;
    brandRuleSubtle: string;
  };
  typography: {
    fontSans: string;
    fontSerif: string;
    fontMono: string;
  };
  branding: {
    logoPath: string;
    logoWidth: number;
    logoHeight: number;
    heroImage: string;
    defaultOgImage: string;
  };
}

export const THEME_CONFIG: ThemeConfig = {
  colors: {
    brandSurface: '#0F172A',         // Slate 900
    brandSurfaceCard: '#1E293B',     // Slate 800
    brandSurfaceDark: '#0B0F19',     // Slate 950
    brandSurfaceDarkCard: '#161F30', // Slate 900+
    brandPrimary: '#0284C7',         // Sky 600
    brandPrimaryHover: '#0369A1',    // Sky 700
    brandPrimaryWash: '#0C4A6E',     // Sky 900
    brandPrimaryBorder: '#38BDF8',   // Sky 400
    brandAccent: '#38BDF8',          // Sky 400
    brandAccentHover: '#7DD3FC',     // Sky 300
    brandAccentWash: '#0369A1',      // Sky 700
    brandAccentLight: '#BAE6FD',     // Sky 200
    brandInk: '#F8FAFC',             // Slate 50
    brandInkSecondary: '#CBD5E1',    // Slate 300
    brandInkMuted: '#94A3B8',        // Slate 400
    brandRule: '#334155',            // Slate 700
    brandRuleStrong: '#475569',      // Slate 600
    brandRuleSubtle: '#1E293B',      // Slate 800
  },
  typography: {
    fontSans: "'Plus Jakarta Sans', system-ui, -apple-system, sans-serif",
    fontSerif: "'Source Serif 4', Georgia, serif",
    fontMono: "'IBM Plex Mono', monospace",
  },
  branding: {
    logoPath: '/favicon.svg',
    logoWidth: 512,
    logoHeight: 512,
    heroImage: '/site-media/hero.webp',
    defaultOgImage: '/site-media/og-cover.jpg',
  },
};
