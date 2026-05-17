import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/legal/view/legal_widgets.dart';

class PrivacyPolicyView extends StatelessWidget {
  const PrivacyPolicyView({super.key});

  static const routePath = '/privacy-policy';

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
          'Privacy Policy',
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
              title: 'NidusJob Privacy Policy',
              intro:
                  'NidusJob is committed to respecting your privacy and protecting your personal data. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you visit our website (www.nidusjob.com), create an account, apply for jobs, post jobs, or communicate with us through any channel.\n\nBy accessing or using NidusJob\'s website or services, you acknowledge that you have read, understood, and agreed to the terms of this Privacy Policy.',
            ),
            const LegalContact(),
            const LegalSection(
              title: 'Who We Are',
              body:
                  'NidusJob is an online job and recruitment platform designed to connect job seekers with employers. We provide tools and services for job searching, job posting, candidate screening, employer branding, and recruitment management. To deliver these services effectively, we collect and process certain personal data from users, employers, and visitors.',
            ),
            const LegalSection(
              title: 'Information We Collect',
              body: 'When you interact with NidusJob, we may collect:',
              bullets: [
                'Job Seekers: Full name, email, phone, resume, cover letter, work experience, education, skills, portfolio, profile photo',
                'Employers & Recruiters: Company name, contact details, job postings, recruitment data',
                'General Inquiries: Name, email, phone, message content from forms or support channels',
              ],
            ),
            const LegalSection(
              title: 'Automatically Collected Information',
              body:
                  'When you browse our website, we automatically collect certain technical and usage data, including:',
              bullets: [
                'IP address',
                'Browser type and version',
                'Operating system',
                'Device type',
                'Referring and exit pages',
                'Pages viewed, session duration, and interaction data',
                'Approximate location (city/country level)',
              ],
              footer:
                  'This data is collected using tools such as Google Analytics, Leadfeeder, Crazy Egg, Pipedrive, and Mailchimp to help us analyze usage patterns and improve platform performance.',
            ),
            const LegalSection(
              title: 'Information from Third Parties',
              body:
                  'We may collect publicly available data from third-party platforms (such as LinkedIn or professional networks) when permitted by law, to enhance recruitment services and improve employer–candidate matching.',
            ),
            const LegalSection(
              title: 'How We Use Your Information',
              body: 'We use personal data for the following purposes:',
              bullets: [
                'To create and manage user accounts',
                'To enable job applications and job postings',
                'To match job seekers with relevant job opportunities',
                'To communicate with users regarding applications and notifications',
                'To send newsletters, alerts, and promotional content (with consent)',
                'To improve platform functionality, usability, and security',
                'To analyze usage trends and prevent fraud or misuse',
                'To comply with legal obligations and enforce our terms',
              ],
              footer:
                  'Job applicant data is used strictly for recruitment-related purposes and is shared only with relevant employers or authorized parties.',
            ),
            const LegalSection(
              title: 'Cookies and Tracking Technologies',
              body:
                  'NidusJob uses cookies and similar technologies to enhance user experience, remember preferences, analyze traffic, and deliver relevant content. Cookies may be session-based or persistent.\n\nYou can control or disable cookies through your browser settings. Please note that disabling cookies may affect certain features and functionality of the website.',
            ),
            const LegalSection(
              title: 'Third-Party Services and Data Sharing',
              body:
                  'We do not sell your personal data.\n\nWe may share your information with trusted third-party service providers who assist us in operating the platform, such as:',
              bullets: [
                'Web hosting and cloud infrastructure providers',
                'Analytics and performance tools',
                'CRM and customer support systems',
                'Email communication and marketing platforms',
                'Recruitment and applicant tracking tools',
              ],
              footer:
                  'Examples include: Google Analytics, Pipedrive, Crazy Egg, Leadfeeder, and Mailchimp. These providers are contractually required to protect your information in accordance with applicable data protection laws.',
            ),
            const LegalSection(
              title: 'Data Security',
              body:
                  'We implement reasonable administrative, technical, and organizational measures to protect your personal data, including encryption, access controls, secure servers, and regular security reviews.\n\nHowever, no method of transmission or storage is 100% secure. We encourage users to take precautions when sharing information online.',
            ),
            const LegalSection(
              title: 'International Data Transfers',
              body:
                  'If you access NidusJob from outside the United States, your information may be transferred to and stored in countries with different data protection laws. Where required, we use lawful transfer mechanisms to protect your rights, especially for users in the European Economic Area (EEA).',
            ),
            const LegalSection(
              title: 'Your Rights and Choices',
              body:
                  'Depending on your location and applicable laws (including GDPR and CCPA), you may have the right to:',
              bullets: [
                'Access your personal data',
                'Correct inaccurate or incomplete information',
                'Request deletion of your data',
                'Restrict or object to data processing',
                'Request data portability',
                'Withdraw consent at any time',
              ],
              footer:
                  'To exercise these rights, please contact us at info@nidusjob.com. We may require identity verification before processing your request.',
            ),
            const LegalSection(
              title: "Children's Privacy",
              body:
                  'NidusJob is not intended for children under the age of 13. We do not knowingly collect personal data from children. If such data is identified, we will delete it promptly.',
            ),
            const LegalSection(
              title: 'Policy Updates',
              body:
                  'We may update this Privacy Policy periodically to reflect legal, technical, or operational changes. Any updates will be posted on this page with a revised "Last Updated" date. We encourage users to review this policy regularly.',
            ),
            const LegalSection(
              title: 'How to Contact Us',
              body:
                  'If you have questions about this Privacy Policy or our data practices, or if you wish to file a complaint or exercise your rights, you may contact us via email at info@nidusjob.com. You can also reach us through our website at www.nidusjob.com or via WhatsApp at +880 1750-575661.',
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
