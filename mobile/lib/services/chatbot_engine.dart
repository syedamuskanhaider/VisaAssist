class ChatbotReply {
  final String text;
  final bool isAmbiguousClarification;
  final bool requiresConsultantHandoff;

  const ChatbotReply({
    required this.text,
    this.isAmbiguousClarification = false,
    this.requiresConsultantHandoff = false,
  });
}

/// Consistent general-information AI visa chatbot for all clients (FR-34 to FR-39).
class ChatbotEngine {
  ChatbotEngine._();

  static ChatbotReply generateReply(String rawQuery, {bool isUrduUi = false}) {
    final q = rawQuery.trim().toLowerCase();

    // 1. Critical / case-specific / uncertain triggers -> Route to Consultant (FR-37)
    final criticalKeywords = [
      'reject',
      'refus',
      'ban',
      'overstay',
      'deport',
      'mistake',
      'spelling',
      'mismatch',
      'wrong dob',
      'galti',
      'masla',
      'urgent',
      'emergency',
      'expire',
      'missing',
      'nadra',
      'my case',
      'mera case',
      'my application',
      'consultant',
      'lawyer',
      'appeal',
      'criminal',
      'police',
      'fake',
    ];

    if (criticalKeywords.any((k) => q.contains(k))) {
      return ChatbotReply(
        requiresConsultantHandoff: true,
        text: isUrduUi
            ? 'یہ معاملہ آپ کے ذاتی کیس یا اہم/حساس معلومات سے متعلق ہے جس کے لیے انسانی کنسلٹنٹ کی رہنمائی ضروری ہے۔ میں آپ کا یہ سوال اور گفتگو آپ کے تفویض کردہ کنسلٹنٹ کو فوری اطلاع کے ساتھ بھیج سکتا ہوں۔'
            : 'This appears to be a critical or case-specific matter (such as a document discrepancy, refusal history, urgent deadline, or personal eligibility question). Under Visa Assist policy, I cannot make case decisions—please tap "Notify & Hand Off to Consultant" below so your assigned consultant receives this query immediately.',
      );
    }

    // 2. Ambiguous short queries -> Ask follow-up clarification (FR-36)
    if (q.length < 12 ||
        q == 'visa' ||
        q == 'documents' ||
        q == 'help' ||
        q == 'fees' ||
        q == 'time' ||
        q == 'process') {
      return ChatbotReply(
        isAmbiguousClarification: true,
        text: isUrduUi
            ? 'براہ کرم وضاحت کریں کہ آپ کس ویزا کیٹیگری (Study, Visit, Family Reunion, Work) اور کس یورپی ملک (مثلاً جرمنی، اٹلی، فرانس، اسپین) کے بارے میں پوچھ رہے ہیں؟'
            : 'Could you please clarify which visa category (Study, Visit, Family Reunion, or Work) and which EU destination country (e.g., Germany, Italy, France, Spain) you are asking about?',
      );
    }

    // 3. Attestation stages: Notary, MOFA, Apostille, Translation
    if (q.contains('apostille') || q.contains('mofa') || q.contains('notary') || q.contains('attest')) {
      return ChatbotReply(
        text: isUrduUi
            ? 'دستاویزات کی تصدیق کے مراحل:\n1. نوٹری پبلک اسٹیمپ: کاپیوں کی ابتدائی قانونی تصدیق۔\n2. MOFA جنرل اٹیسٹیشن: وزارتِ خارجہ سے بنیادی تصدیق۔\n3. Apostille اٹیسٹیشن: ہیگ کنونشن کے تحت یورپی ممالک کے لیے اپوسٹیل اسٹیمپ (ہمارا AI ہر 15 منٹ بعد اپائنٹمنٹ سلاٹس چیک کرتا ہے)۔\n4. ترجمہ: منزل ملک کی زبان میں مصدقہ ترجمہ۔'
            : 'Attestation Workflow for EU Visas:\n1. Notary Public Stamp: Initial legal notarization of copies.\n2. MOFA General Attestation: Ministry of Foreign Affairs verification.\n3. Apostille Attestation: Hague Apostille stamp required by EU states (our AI monitors portal slots every 15 mins for your consultant).\n4. Certified Translation: Official translation into the destination EU language.',
      );
    }

    // 4. Required core documents
    if (q.contains('document') ||
        q.contains('birth') ||
        q.contains('nikkah') ||
        q.contains('frc') ||
        q.contains('passport') ||
        q.contains('cnic')) {
      return ChatbotReply(
        text: isUrduUi
            ? 'بنیادی دستاویزات جو ہر فائل میں چیک کی جاتی ہیں:\n• پیدائش سرٹیفکیٹ (Birth Certificate)\n• نکاح نامہ (شادی شدہ افراد کے لیے)\n• ایف آر سی (FRC)\n• شناختی کارڈ (CNIC)\n• پاسپورٹ (کم از کم 6 ماہ کی میعاد کے ساتھ)\n\nتمام دستاویزات میں نام کے ہجے اور تاریخ پیدائش ایک جیسی ہونی چاہیے۔'
            : 'Core Personal Documents Checked in File Checking:\n• Birth Certificate (NADRA computerized)\n• Nikkah Nama / MRC (if applicable)\n• FRC (Family Registration Certificate)\n• ID Card (CNIC)\n• Passport (valid 6+ months beyond intended stay)\n\nNote: Spelling of names and Dates of Birth must match across every document.',
      );
    }

    // 5. Study Visa
    if (q.contains('study') || q.contains('student') || q.contains('university') || q.contains('germany') || q.contains('italy')) {
      return ChatbotReply(
        text: isUrduUi
            ? 'EU اسٹڈی ویزا کی عمومی معلومات:\n• یونیورسٹی کا داخلہ لیٹر (Offer Letter)\n• تعلیمی اسناد (Notary + MOFA + Apostille)\n• مالی ثبوت / بلاکڈ اکاؤنٹ (مثلاً جرمنی کے لیے)\n• پاسپورٹ، پیدائش سرٹیفکیٹ، FRC، ہیلتھ انشورنس۔'
            : 'EU Study Visa General Guide:\n• University Admission / Offer Letter\n• Academic Transcripts & Degrees (Notary + MOFA + Apostille)\n• Financial proof / Blocked Account (e.g., Germany) or Scholarship letter\n• Valid Passport, Birth Certificate, FRC & Travel Health Insurance.',
      );
    }

    // 6. Family Reunion / Work / Visit
    if (q.contains('family') || q.contains('reunion') || q.contains('spouse')) {
      return const ChatbotReply(
        text:
            'EU Family Reunion Visa General Guide:\n• Valid Passport, CNIC, Birth Certificate & FRC\n• Nikkah Nama & Marriage Registration Certificate (Apostilled & Translated)\n• Sponsor residence permit, housing & income proof in the EU member state.',
      );
    }

    if (q.contains('work') || q.contains('job')) {
      return const ChatbotReply(
        text:
            'EU Work Visa General Guide:\n• Signed Employment Contract / Work Permit approval from EU employer\n• Attested & Apostilled Degrees, Experience Letters, Birth Certificate & Passport\n• Police Character Certificate & Health Insurance.',
      );
    }

    if (q.contains('visit') || q.contains('tourist') || q.contains('schengen')) {
      return const ChatbotReply(
        text:
            'EU Visit / Schengen Visa General Guide:\n• Valid Passport, CNIC, FRC\n• Bank Statement (last 6 months) & Employment/Business proof\n• Hotel reservation, return flight itinerary & Schengen travel insurance (€30,000 coverage).',
      );
    }

    if (q.contains('urdu') || q.contains('سلام') || q.contains('مدد')) {
      return const ChatbotReply(
        text:
            'وعلیکم السلام! میں ویزا اسسٹ AI چیٹ بوٹ ہوں۔ آپ مجھ سے Study، Visit، Family Reunion یا Work ویزا، Notary، MOFA، Apostille اور ضروری دستاویزات کے بارے میں عمومی سوالات پوچھ سکتے ہیں۔ اگر کوئی خاص یا پیچیدہ مسئلہ ہو تو آپ فوراً کنسلٹنٹ کو مطلع کر سکتے ہیں۔',
      );
    }

    // Fallback: offer clarification or consultant handoff
    return ChatbotReply(
      requiresConsultantHandoff: true,
      text: isUrduUi
          ? 'اس سوال کا حتمی جواب عمومی معلومات سے باہر ہے یا کیس کے لحاظ سے مختلف ہو سکتا ہے۔ آپ چاہیں تو نیچے بٹن دبا کر یہ سوال اپنے کنسلٹنٹ کو بھیج سکتے ہیں۔'
          : 'I can provide general information on EU Study, Visit, Family Reunion, and Work visas as well as Notary/MOFA/Apostille steps. Because your question may need tailored guidance, you can hand this off to your assigned consultant below.',
    );
  }
}
