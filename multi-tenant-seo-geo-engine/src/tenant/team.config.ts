export interface AlumniItem {
  '@type': 'EducationalOrganization';
  name: string;
  degree?: string;
  year?: number;
}

export interface TeamMember {
  slug: string;
  name: string;
  jobTitle: string;
  bio: string;
  image: string;
  isFounder: boolean;
  alumniOf: AlumniItem[];
  certifications: string[];
  knowsAbout: string[];
  sameAs: string[];
  acceptingAppointments: boolean;
  order: number;
}

export const TEAM_MEMBERS: TeamMember[] = [
  {
    slug: 'ornek-uzman',
    name: 'Dr. Deniz Yılmaz',
    jobTitle: 'Kıdemli Yönetim Danışmanı & Kurucu Ortak',
    bio: 'Boğaziçi Üniversitesi Endüstri Mühendisliği lisans ve INSEAD MBA mezunu. 15 yılı aşkın süredir çok uluslu kurumlarda stratejik dönüşüm, operasyonel verimlilik ve teknoloji mimarisi liderliği yürütmektedir.',
    image: '/team-media/ornek-uzman.webp',
    isFounder: true,
    alumniOf: [
      {
        '@type': 'EducationalOrganization',
        name: 'Boğaziçi Üniversitesi',
        degree: 'Endüstri Mühendisliği Lisans',
        year: 2008,
      },
      {
        '@type': 'EducationalOrganization',
        name: 'INSEAD',
        degree: 'Executive MBA',
        year: 2014,
      },
    ],
    certifications: [
      'PMP (Project Management Professional)',
      'TOGAF 9.2 Enterprise Architect',
      'Certified Scrum Master (CSM)',
      'Lean Six Sigma Black Belt',
    ],
    knowsAbout: [
      'Kurumsal Dijital Dönüşüm',
      'Stratejik Portföy Yönetimi',
      'Kurumsal Mimari ve Entegrasyon',
      'Süreç Optimizasyonu ve Yalın Yönetim',
      'Değişim Yönetimi ve Yönetici Koçluğu',
    ],
    sameAs: [
      'https://www.linkedin.com/in/ornek-uzman',
      'https://scholar.google.com/citations?user=ornek-uzman',
    ],
    acceptingAppointments: true,
    order: 1,
  },
];

export function getTeamMemberBySlug(slug: string): TeamMember | undefined {
  return TEAM_MEMBERS.find((m) => m.slug === slug);
}
