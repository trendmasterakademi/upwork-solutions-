export type SectorPreset = 'health-ymyl' | 'legal' | 'b2b-corporate' | 'local-premium';

export interface AreaServedItem {
  '@type': 'City' | 'AdministrativeArea' | 'Country';
  name: string;
  sameAs?: string;
}

export interface AmenityFeatureItem {
  name: string;
  value: boolean;
}

export interface OpeningHourItem {
  dayOfWeek: string[];
  opens: string;
  closes: string;
}

export interface BrandConfig {
  preset: SectorPreset;
  name: string;
  legalName: string;
  canonicalOrigin: string;
  description: string;
  address: {
    streetAddress: string;
    unit: string;
    locality: string;
    region: string;
    postalCode: string;
    country: string;
  };
  geo: {
    latitude: number;
    longitude: number;
  };
  phone: {
    display: string;
    raw: string;
    mobileDisplay: string;
    mobileRaw: string;
  };
  email: string;
  openingHours: OpeningHourItem[];
  maps: {
    googleMapsUrl: string;
    embedUrl: string;
  };
  areaServed: AreaServedItem[];
  amenityFeature: AmenityFeatureItem[];
  sameAs: string[];
  indexNowKey: string;
  priceRange: string;
  lastmodDate: string;
}

export const BRAND_CONFIG: BrandConfig = {
  preset: "b2b-corporate",
  name: "Örnek Teknoloji & Danışmanlık A.Ş.",
  legalName: "Örnek Teknoloji ve Stratejik Danışmanlık Anonim Şirketi",
  canonicalOrigin: "https://ornekdomain.com",
  description: "Kurumsal dijital dönüşüm, stratejik yönetim ve uçtan uca sürdürülebilir teknoloji çözümleri sunan profesyonel danışmanlık merkezi.",
  address: {
      "streetAddress": "Büyükdere Caddesi, Levent Plaza No:192",
      "unit": "Kat: 8, No: 42",
      "locality": "Şişli",
      "region": "İstanbul",
      "postalCode": "34394",
      "country": "TR"
  },
  geo: {
      "latitude": 41.0825,
      "longitude": 29.0125
  },
  phone: {
      "display": "+90 (212) 555 01 99",
      "raw": "+902125550199",
      "mobileDisplay": "+90 (532) 555 01 99",
      "mobileRaw": "+905325550199"
  },
  email: "info@ornekdomain.com",
  openingHours: [
      {
          "dayOfWeek": [
              "Monday",
              "Tuesday",
              "Wednesday",
              "Thursday",
              "Friday"
          ],
          "opens": "09:00",
          "closes": "18:00"
      }
  ],
  maps: {
      "googleMapsUrl": "https://maps.google.com/?q=41.0825,29.0125",
      "embedUrl": "https://www.google.com/maps/embed?pb=ornek-harita-konumu"
  },
  areaServed: [
      {
          "@type": "City",
          "name": "İstanbul",
          "sameAs": "https://www.wikidata.org/wiki/Q406"
      },
      {
          "@type": "AdministrativeArea",
          "name": "Şişli",
          "sameAs": "https://www.wikidata.org/wiki/Q388147"
      },
      {
          "@type": "AdministrativeArea",
          "name": "Levent"
      },
      {
          "@type": "AdministrativeArea",
          "name": "Maslak"
      }
  ],
  amenityFeature: [
      {
          "name": "Kapalı ve Açık Misafir Otoparkı",
          "value": true
      },
      {
          "name": "Engelsiz ve Asansörlü Erişim",
          "value": true
      },
      {
          "name": "Yüksek Hızlı Konferans Salonu",
          "value": true
      },
      {
          "name": "Uçtan Uca Şifreli Online Toplantı Altyapısı",
          "value": true
      }
  ],
  sameAs: [
      "https://www.linkedin.com/company/ornek-danismanlik",
      "https://x.com/ornekdanismanlik",
      "https://github.com/ornek-danismanlik"
  ],
  indexNowKey: "3e4edd3142dca108d173e1ac2a8b4a9b",
  priceRange: "₺₺₺",
  lastmodDate: "2026-11-11",
};
