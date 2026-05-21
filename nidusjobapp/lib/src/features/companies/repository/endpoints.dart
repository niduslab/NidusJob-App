class CompanyEndpoints {
  static const list = '/auth/companies/';
  static String detail(String slug) => '/auth/profile/company/$slug/';
  static const toggleSave = '/auth/profile/saved-companies/toggle/';
  static String follow(String slug) => '/auth/companies/$slug/follow/';
  static const followingCompanies = '/auth/profile/following/companies/';
}
