import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/legal/view/legal_widgets.dart';

class TermsView extends StatelessWidget {
  const TermsView({super.key});

  static const routePath = '/terms';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.black87),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Terms & Conditions',
          style: TextStyle(
            color: AppColors.black87,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LegalHeader(
              title: 'NidusJob Terms & Conditions',
              intro:
                  'Welcome to NidusJob. By accessing or using our website (www.nidusjob.com) and services, you agree to comply with and be bound by the following Terms & Conditions. Please read them carefully before using the platform. If you do not agree with any part of these terms, you must not use our website or services.',
            ),
            const LegalContact(),
            const LegalSection(
              title: 'Acceptance of Terms',
              body:
                  'By accessing or using NidusJob, you confirm that you have read, understood, and agreed to these Terms & Conditions, along with our Privacy Policy. These terms apply to all users of the platform, including job seekers, employers, recruiters, and visitors.',
            ),
            const LegalSection(
              title: 'Services Provided',
              body: 'NidusJob is an online job and recruitment platform that enables:',
              bullets: [
                'Job seekers to create profiles and apply for jobs',
                'Employers and recruiters to post jobs and manage applications',
                'Communication between employers and candidates',
                'Recruitment tools, job alerts, and related hiring services',
              ],
              footer:
                  'NidusJob acts solely as a platform provider and does not guarantee employment, job offers, candidate suitability, or hiring outcomes.',
            ),
            const LegalSection(
              title: 'User Accounts',
              body:
                  'To access certain features, you may be required to create an account. You agree to:',
              bullets: [
                'Provide accurate and up-to-date information',
                'Keep your login credentials confidential',
                'Be responsible for all activities under your account',
              ],
              footer:
                  'We reserve the right to suspend or terminate accounts that provide false information or violate these terms.',
            ),
            const LegalSection(
              title: 'User Responsibilities',
              body:
                  'You agree to use NidusJob only for lawful and legitimate employment-related purposes. You must not:',
              bullets: [
                'Violate any local, national, or international law',
                'Post false, misleading, discriminatory, or fraudulent job listings',
                'Upload offensive, abusive, or unlawful content',
                'Impersonate another person or organization',
                'Attempt unauthorized access to the platform or its systems',
                'Scrape, copy, or extract data using automated tools without permission',
                'Interfere with platform security or performance',
              ],
              footer:
                  'Employers are solely responsible for the accuracy and legality of job postings. Job seekers are responsible for the accuracy of their profiles and applications.',
            ),
            const LegalSection(
              title: 'Job Applications and Hiring',
              body:
                  'NidusJob does not participate in hiring decisions. Any communication, interview, offer, or employment relationship formed is strictly between the employer and the job seeker. We are not responsible for:',
              bullets: [
                'Employer hiring practices',
                'Candidate qualifications or behavior',
                'Employment terms, compensation, or workplace conditions',
              ],
            ),
            const LegalSection(
              title: 'Intellectual Property Rights',
              body:
                  'All content on NidusJob, including text, logos, graphics, software, and design elements, is the property of NidusJob or its licensors and is protected by intellectual property laws.\n\nYou may not reproduce, modify, distribute, or use any platform content without prior written permission. User-generated content (such as resumes and job posts) remains the property of the user, but you grant NidusJob a limited license to display and process such content for platform operations.',
            ),
            const LegalSection(
              title: 'Payments and Subscriptions',
              body:
                  'Certain employer features or services may require payment or subscription. Payment terms, pricing, and billing cycles will be clearly disclosed at the time of purchase.',
              bullets: [
                'All payments are non-refundable, unless explicitly stated otherwise',
                'Failure to make timely payments may result in suspension or termination of paid services',
              ],
            ),
            const LegalSection(
              title: 'Confidentiality',
              body:
                  'We take reasonable steps to protect confidential user data in accordance with our Privacy Policy. However, users acknowledge that information shared publicly on the platform (such as job listings or public profiles) may be viewed by others.',
            ),
            const LegalSection(
              title: 'Limitation of Liability',
              body:
                  'To the fullest extent permitted by law, NidusJob shall not be liable for any indirect, incidental, consequential, or punitive damages, including loss of data, revenue, employment opportunity, or goodwill arising from:',
              bullets: [
                'Use or inability to use the platform',
                'Job applications, hiring decisions, or employment outcomes',
                'Unauthorized access to user accounts',
                'Platform downtime, bugs, or security incidents',
                'Actions or content of other users or third parties',
              ],
              footer:
                  'Our total liability, if any, shall not exceed the amount paid by you to NidusJob for the specific service giving rise to the claim.',
            ),
            const LegalSection(
              title: 'Disclaimers',
              body: 'NidusJob is provided on an "as is" and "as available" basis. We make no warranties regarding:',
              bullets: [
                'Job availability or hiring success',
                'Accuracy of job listings or user profiles',
                'Uninterrupted or error-free service',
              ],
              footer:
                  'We do not guarantee that employers will respond to applications or that candidates will be hired.',
            ),
            const LegalSection(
              title: 'Third-Party Links and Services',
              body:
                  'The platform may contain links to third-party websites or services. NidusJob is not responsible for the content, policies, or practices of third-party platforms. Use of third-party services is at your own risk.',
            ),
            const LegalSection(
              title: 'Termination',
              body:
                  'We reserve the right to suspend or terminate access to NidusJob at any time, without notice, if you violate these Terms & Conditions or misuse the platform.\n\nUsers may close their accounts at any time by contacting support. Certain data may be retained as required by law.',
            ),
            const LegalSection(
              title: 'Governing Law and Dispute Resolution',
              body:
                  'These Terms & Conditions shall be governed by and interpreted in accordance with the laws of the United States and the State of New York, without regard to conflict of law principles.\n\nAny disputes shall first be resolved through good-faith negotiation. If unresolved, disputes shall be settled through binding arbitration under the rules of the American Arbitration Association.',
            ),
            const LegalSection(
              title: 'Changes to These Terms',
              body:
                  'We may update these Terms & Conditions from time to time. Changes will be posted on this page with an updated "Last Updated" date. Continued use of NidusJob after changes indicates acceptance of the updated terms.',
            ),
            const LegalSection(
              title: 'Contact Information',
              body:
                  'For questions or concerns regarding these Terms & Conditions, please contact us via email at info@nidusjob.com. You can also reach us through our website at www.nidusjob.com or via WhatsApp at +880 1750-575661.',
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
