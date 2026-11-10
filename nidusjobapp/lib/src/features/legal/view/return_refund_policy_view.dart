import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/legal/view/legal_widgets.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

class ReturnRefundPolicyView extends StatelessWidget {
  const ReturnRefundPolicyView({super.key});

  static const routePath = '/return-refund-policy';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const AppHeader(title: 'Return & Refund Policy', showBell: false),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LegalHeader(
              title: 'NidusJob Return & Refund Policy',
              intro:
                  'This Return and Refund Policy outlines the terms under which NidusJob processes refund requests for paid services and subscription plans. By purchasing any paid plan or service on NidusJob, you agree to the terms described below.\n\nPlease read this policy carefully before making any purchase.',
            ),
            const LegalContact(),
            const LegalSection(
              title: 'General Policy',
              body:
                  'All payments made on NidusJob are generally non-refundable. Once a subscription or service is activated, charges are considered earned and will not be reversed except in the specific circumstances outlined in this policy.',
              bullets: [
                'Subscription fees are non-refundable once the billing period has started',
                'Partial refunds for unused time within an active billing period are not provided',
                'Promotional or discounted purchases are non-refundable under any circumstances',
              ],
            ),
            const LegalSection(
              title: 'Subscription Plans',
              body:
                  'NidusJob offers monthly and annual subscription plans for job seekers and employers. The following terms apply to all subscription purchases:',
              bullets: [
                'Monthly plans: charged at the start of each billing cycle; cancellation stops future billing but does not trigger a refund for the current period',
                'Annual plans: charged upfront for the full year; eligible for a pro-rated refund only if a verified technical issue prevented access for a continuous period exceeding 7 days',
                'Free trials (where offered): no charge is applied until the trial period ends; you may cancel before the trial ends to avoid charges',
              ],
              footer:
                  'You can cancel your subscription at any time from the Settings > Subscription screen. Cancellation takes effect at the end of the current billing period.',
            ),
            const LegalSection(
              title: 'Exceptions & Eligible Refunds',
              body:
                  'Refunds may be considered under the following exceptional circumstances:',
              bullets: [
                'Duplicate charge: you were charged more than once for the same subscription or service due to a technical error',
                'Unauthorized charge: a charge was made on your account without your consent (report immediately to info@nidusjob.com)',
                'Service unavailability: a verified platform outage prevented you from accessing paid features for more than 7 consecutive days',
                'Billing error: an incorrect amount was charged due to a system error on our side',
              ],
              footer:
                  'All refund requests are reviewed on a case-by-case basis. Approval is at the sole discretion of NidusJob and subject to verification.',
            ),
            const LegalSection(
              title: 'How to Request a Refund',
              body:
                  'To submit a refund request, please contact our support team with the following information:',
              bullets: [
                'Your registered email address',
                'Date and amount of the charge',
                'Reason for the refund request',
                'Any supporting screenshots or documentation',
              ],
              footer:
                  'Send your request to info@nidusjob.com or reach us via WhatsApp at +880 1750-575661. Requests submitted more than 14 days after the charge date will not be considered.',
            ),
            const LegalSection(
              title: 'Refund Processing Time',
              body:
                  'Once a refund is approved, the amount will be credited back to the original payment method. Processing times vary by provider:',
              bullets: [
                'Credit/debit cards: 5–10 business days',
                'Mobile banking or digital wallets: 3–7 business days',
                'Bank transfers: 7–14 business days',
              ],
              footer:
                  'NidusJob is not responsible for delays caused by your bank or payment provider.',
            ),
            const LegalSection(
              title: 'Changes to This Policy',
              body:
                  'NidusJob reserves the right to update this Return and Refund Policy at any time. Changes will be posted on this page with a revised effective date. Continued use of our services after any modification constitutes acceptance of the updated policy.',
            ),
            const LegalSection(
              title: 'Contact Us',
              body:
                  'If you have questions about this policy or need assistance with a refund request, please reach out to our support team at info@nidusjob.com. You can also contact us through our website at www.nidusjob.com or via WhatsApp at +880 1750-575661.',
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
