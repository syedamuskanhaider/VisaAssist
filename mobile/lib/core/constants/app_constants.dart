/// Core domain constants derived from Visa Assist SRS & Consultancy Workflow.
class AppConstants {
  AppConstants._();

  static const List<String> visaCategories = [
    'Study Visa',
    'Visit Visa',
    'Family Reunion Visa',
    'Work Visa',
  ];

  static const List<String> euDestinationCountries = [
    'Germany',
    'Italy',
    'France',
    'Spain',
    'Netherlands',
    'Austria',
    'Belgium',
    'Sweden',
    'Portugal',
    'Poland',
    'Hungary',
    'Finland',
    'Denmark',
    'Ireland',
    'Czech Republic',
    'Greece',
  ];

  /// Exact 7 workflow stages specified by the user & SRS.
  static const List<StageDefinition> workflowStages = [
    StageDefinition(
      key: 'FILE_CHECKING',
      title: 'File Checking',
      urduTitle: 'فائل چیکنگ',
      subtitle: 'OCR & AI cross-check of Birth Certificate, Nikkah Nama, FRC, CNIC & Passport',
    ),
    StageDefinition(
      key: 'NOTARY_PUBLIC_STAMP',
      title: 'Notary Public Stamp',
      urduTitle: 'نوٹری پبلک اسٹیمپ',
      subtitle: 'Legal verification & notary stamp on required personal/academic copies',
    ),
    StageDefinition(
      key: 'MOFA_GENERAL_ATTESTATION',
      title: 'MOFA General Attestation',
      urduTitle: 'موفا جنرل تصدیق',
      subtitle: 'Ministry of Foreign Affairs general attestation of documents',
    ),
    StageDefinition(
      key: 'APOSTILLE_ATTESTATION',
      title: 'Apostille Attestation',
      urduTitle: 'اپوسٹیل تصدیق',
      subtitle: 'AI checks MOFA Apostille portal every 15 mins for appointment slots',
    ),
    StageDefinition(
      key: 'TRANSLATION',
      title: 'Translation',
      urduTitle: 'ترجمہ (ٹرانسلیشن)',
      subtitle: 'Certified translation into EU destination country official language',
    ),
    StageDefinition(
      key: 'FILE_PREPARATION',
      title: 'File Preparation',
      urduTitle: 'فائل کی تیاری',
      subtitle: 'Embassy checklist assembly, forms, cover letter & appointment coordination',
    ),
    StageDefinition(
      key: 'COMPLETION',
      title: 'Completion',
      urduTitle: 'تکمیل',
      subtitle: 'Final file handed over & application completed',
    ),
  ];

  /// Core documents checked during File Checking (FR-10 to FR-23 & user prompt).
  static const List<RequiredDocSpec> requiredDocuments = [
    RequiredDocSpec(
      docType: 'BIRTH_CERTIFICATE',
      label: 'Birth Certificate',
      urduLabel: 'پیدائش سرٹیفکیٹ',
      description: 'NADRA computerized birth certificate (name, DOB & father name checked)',
    ),
    RequiredDocSpec(
      docType: 'NIKKAH_NAMA',
      label: 'Nikkah Nama',
      urduLabel: 'نکاح نامہ',
      description: 'Registered marriage certificate / MRC (if applicable)',
    ),
    RequiredDocSpec(
      docType: 'FRC',
      label: 'FRC (Family Registration)',
      urduLabel: 'ایف آر سی (فیملی رجسٹریشن)',
      description: 'NADRA Family Registration Certificate for parent/family consistency',
    ),
    RequiredDocSpec(
      docType: 'ID_CARD',
      label: 'ID Card (CNIC)',
      urduLabel: 'شناختی کارڈ',
      description: 'Valid front & back CNIC / NICOP scan',
    ),
    RequiredDocSpec(
      docType: 'PASSPORT',
      label: 'Passport',
      urduLabel: 'پاسپورٹ',
      description: 'Bio page & validity check (must match all spelling & DOB records)',
    ),
    RequiredDocSpec(
      docType: 'SUPPORTING',
      label: 'Supporting Documents',
      urduLabel: 'اضافی دستاویزات',
      description: 'Admission letter, job contract, sponsorship, or bank statement',
    ),
  ];
}

class StageDefinition {
  final String key;
  final String title;
  final String urduTitle;
  final String subtitle;

  const StageDefinition({
    required this.key,
    required this.title,
    required this.urduTitle,
    required this.subtitle,
  });
}

class RequiredDocSpec {
  final String docType;
  final String label;
  final String urduLabel;
  final String description;

  const RequiredDocSpec({
    required this.docType,
    required this.label,
    required this.urduLabel,
    required this.description,
  });
}
