/// Job search filter options (label → API value), shared by the Home search
/// sheet and the Jobs tab filters so both offer exactly the same choices.
/// Values are what `POST /ai/search/jobs/` takes (web: JobSearchBar).
library;

const kJobTypeOptions = {
  'Full time': 'full_time',
  'Part time': 'part_time',
  'Internship': 'internship',
  'Freelance': 'freelance',
  'Temporary': 'temporary',
};

const kExperienceOptions = {
  '0-1 yr': '0_1_years',
  '1-2 yrs': '1_2_years',
  '2-4 yrs': '2_4_years',
  '4-5 yrs': '4_5_years',
  '6-7 yrs': '6_7_years',
  '8-9 yrs': '8_9_years',
};

const kEducationOptions = {
  'High School': 'high_school',
  'Diploma': 'diploma',
  'Associate Degree': 'associate',
  'Bachelor Degree': 'bachelor',
  'Master Degree': 'master',
  'PhD': 'phd',
  'Certificate': 'certificate',
  'Professional Certification': 'professional',
  'Not Required': 'none',
};

/// Built-in categories, used until the live list (`GET /jobs/categories/`)
/// arrives.
const kCategoryOptions = {
  'Sales': 'sales',
  'Marketing': 'marketing',
  'Human Resources': 'human_resources',
  'Management': 'management',
  'Development': 'development',
  'AI': 'ai',
  'AI Engineer': 'ai-engineer',
  'Business': 'business',
  'Customer Service': 'customer_service',
  'Design': 'design',
  'HR & Recruiting': 'hr-recruiting',
  'IT & Software': 'it_software',
  'Law & Firm': 'law-firm',
  'Security': 'security',
};

/// Monthly salary ranges (BDT).
const kPayRangeOptions = {
  '0 – 10,000': '0_10000',
  '10,000 – 30,000': '10000_30000',
  '30,000 – 80,000': '30000_80000',
  '80,000 – 150,000': '80000_150000',
  '150,000 – 500,000': '150000_500000',
};

/// "it_software" / "ai-engineer" → "It Software" / "Ai Engineer": a readable
/// label for a value that isn't in a list.
String labelFromSlug(String slug) => slug
    .trim()
    .replaceAll(RegExp(r'[_-]'), ' ')
    .replaceAllMapped(RegExp(r'\b\w'), (m) => m[0]!.toUpperCase());

/// The label for [value] in [options], or a readable form of the value.
String labelFor(Map<String, String> options, String value) {
  for (final e in options.entries) {
    if (e.value == value) return e.key;
  }
  return labelFromSlug(value);
}
