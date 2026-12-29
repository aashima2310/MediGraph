import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/providers.dart';

class LanguageController extends Notifier<Locale> {
  @override
  Locale build() {
    final database = ref.watch(databaseRepositoryProvider);
    if (database != null) {
      database.language().then((code) {
        if (ref.mounted && (code == 'en' || code == 'hi')) state = Locale(code);
      });
    }
    return const Locale('en');
  }

  void select(Locale locale) {
    state = locale;
    ref.read(databaseRepositoryProvider)?.setLanguage(locale.languageCode);
  }
}

final languageProvider = NotifierProvider<LanguageController, Locale>(
  LanguageController.new,
);

String tr(BuildContext context, String english) =>
    Localizations.localeOf(context).languageCode == 'hi'
    ? (_hindi[english] ?? english)
    : english;

const _hindi = <String, String>{
  'Home': 'होम',
  'Timeline': 'समयरेखा',
  'Ask': 'पूछें',
  'Tasks': 'कार्य',
  'Family': 'परिवार',
  'Your family’s medical records, together.':
      'आपके परिवार के मेडिकल रिकॉर्ड एक जगह।',
  'Family profile': 'परिवार की प्रोफ़ाइल',
  'Quick actions': 'त्वरित कार्य',
  'Add document': 'दस्तावेज़ जोड़ें',
  'Upload a medical record': 'मेडिकल रिकॉर्ड अपलोड करें',
  'Ask MediGraph': 'MediGraph से पूछें',
  'Find answers in your records': 'अपने रिकॉर्ड में उत्तर खोजें',
  'Medical timeline': 'मेडिकल समयरेखा',
  'Browse your record history': 'अपने रिकॉर्ड का इतिहास देखें',
  'MediRoute': 'MediRoute',
  'Explore your record journey': 'अपने रिकॉर्ड देखें',
  'Doctor visit': 'डॉक्टर से मुलाक़ात',
  'Prepare for an appointment': 'मुलाक़ात की तैयारी करें',
  'Settings': 'सेटिंग्स',
  'Back': 'वापस',
  'Continue': 'जारी रखें',
  'Get started': 'शुरू करें',
  'Your family’s health story, in one place':
      'आपके परिवार की सेहत की कहानी, एक जगह',
  'Add reports. Ask questions. See the proof.':
      'रिपोर्ट जोड़ें। सवाल पूछें। स्रोत देखें।',
  'Sign in': 'साइन इन',
  'Welcome back': 'फिर से स्वागत है',
  'Enter your email to continue.': 'जारी रखने के लिए अपना ईमेल दर्ज करें।',
  'Open your family’s records': 'अपने परिवार के रिकॉर्ड खोलें',
  'Email': 'ईमेल',
  'Explore demo': 'डेमो देखें',
  'Enter code': 'कोड दर्ज करें',
  'Code': 'कोड',
  'Choose a document': 'दस्तावेज़ चुनें',
  'Choose file': 'फ़ाइल चुनें',
  'Take a photo': 'फ़ोटो लें',
  'Try sample report': 'नमूना रिपोर्ट आज़माएँ',
  'Reading report': 'रिपोर्ट पढ़ रहे हैं',
  'Review the values before saving': 'सहेजने से पहले मान जाँचें',
  'Confirm and save': 'पुष्टि करके सहेजें',
  'Correct value': 'मान सुधारें',
  'I approve this value': 'मैं इस मान की पुष्टि करता हूँ',
  'Source proof': 'मूल स्रोत',
  'Document and page': 'दस्तावेज़ और पृष्ठ',
  'My documents': 'मेरे दस्तावेज़',
  'Delete report': 'रिपोर्ट हटाएँ',
  'Delete report?': 'रिपोर्ट हटाएँ?',
  'Ask a question': 'सवाल पूछें',
  'Ask chat': 'सवाल और जवाब',
  'Answers with source proof': 'स्रोत सहित उत्तर',
  'Your question': 'आपका सवाल',
  'Send': 'भेजें',
  'Compare results': 'परिणामों की तुलना करें',
  'Compare picker': 'जाँच चुनें',
  'Play answer': 'उत्तर सुनें',
  'Allow microphone access to record a question':
      'सवाल रिकॉर्ड करने के लिए माइक्रोफ़ोन की अनुमति दें',
  'Record a question about your records':
      'अपने रिकॉर्ड के बारे में सवाल रिकॉर्ड करें',
  'MediGraph cannot diagnose conditions or recommend medicines. Please discuss medical questions with a qualified clinician.':
      'MediGraph बीमारी का निदान या दवा की सलाह नहीं दे सकता। कृपया चिकित्सा संबंधी सवाल योग्य डॉक्टर से पूछें।',
  'Your family’s medical records, together. Ask questions and see the document and page behind each answer.':
      'परिवार के मेडिकल रिकॉर्ड एक जगह रखें। सवाल पूछें और हर उत्तर का दस्तावेज़ और पृष्ठ देखें।',
  'Choose a recorded test': 'दर्ज की गई जाँच चुनें',
  'Compare chart': 'तुलना चार्ट',
  'Reminders': 'अनुस्मारक',
  'Review suggested tasks': 'सुझाए गए कार्य जाँचें',
  'Review and confirm': 'जाँचें और पुष्टि करें',
  'Confirm reminder?': 'अनुस्मारक की पुष्टि करें?',
  'Confirm': 'पुष्टि करें',
  'Cancel': 'रद्द करें',
  'Save': 'सहेजें',
  'Visit summary': 'मुलाक़ात का सार',
  'Records to bring': 'साथ ले जाने वाले रिकॉर्ड',
  'Questions for your doctor': 'डॉक्टर से सवाल',
  'Voice question': 'आवाज़ से सवाल',
  'Start recording': 'रिकॉर्डिंग शुरू करें',
  'Stop recording': 'रिकॉर्डिंग रोकें',
  'Play recording': 'रिकॉर्डिंग सुनें',
  'Send recording': 'रिकॉर्डिंग भेजें',
  'Microphone off': 'माइक्रोफ़ोन बंद है',
  'Try again': 'फिर कोशिश करें',
  'Language': 'भाषा',
  'English': 'English',
  'Hindi': 'हिन्दी',
  'Add member': 'सदस्य जोड़ें',
  'Insurance': 'बीमा',
  'Emergency card': 'आपातकालीन कार्ड',
  'Empty state': 'कोई रिकॉर्ड नहीं',
  'Upload failed': 'अपलोड विफल',
  'No internet': 'इंटरनेट उपलब्ध नहीं',
  'My family': 'मेरा परिवार',
  'Filter by date': 'तारीख से छाँटें',
  'Clear filter': 'फ़िल्टर हटाएँ',
  'All': 'सभी',
  'Tests': 'जाँच',
  'Visits': 'मुलाक़ातें',
  'No records match this filter.': 'इस फ़िल्टर से कोई रिकॉर्ड नहीं मिला।',
  'Name': 'नाम',
  'Relationship': 'रिश्ता',
  'Other': 'अन्य',
  'Mother': 'माता',
  'Father': 'पिता',
  'Partner': 'जीवनसाथी',
  'Child': 'बच्चा',
  'Sibling': 'भाई या बहन',
  'Self': 'स्वयं',
  'Create a family profile': 'परिवार की प्रोफ़ाइल बनाएँ',
  'Manage your family profiles': 'परिवार की प्रोफ़ाइल प्रबंधित करें',
  'View selected profile’s insurance': 'चुनी हुई प्रोफ़ाइल का बीमा देखें',
  'View emergency contact details': 'आपातकालीन संपर्क देखें',
  'Insurance provider': 'बीमा प्रदाता',
  'Policy number': 'पॉलिसी नंबर',
  'Emergency contact': 'आपातकालीन संपर्क',
  'Contact phone': 'संपर्क फ़ोन',
  'Notes': 'टिप्पणियाँ',
  'Saved': 'सहेजा गया',
  'MediGraph preferences': 'MediGraph की प्राथमिकताएँ',
  'View and delete records': 'रिकॉर्ड देखें और हटाएँ',
  'Manage family profiles': 'परिवार की प्रोफ़ाइल प्रबंधित करें',
  'Records for the selected profile': 'चुनी हुई प्रोफ़ाइल के रिकॉर्ड',
  'No records for this profile or date range.':
      'इस प्रोफ़ाइल या तारीख सीमा में रिकॉर्ड नहीं हैं।',
  'No records available for this profile.':
      'इस प्रोफ़ाइल के लिए रिकॉर्ड उपलब्ध नहीं हैं।',
  'No reminders for this profile.': 'इस प्रोफ़ाइल के लिए अनुस्मारक नहीं हैं।',
  'Needs your approval': 'आपकी पुष्टि आवश्यक है',
  'Confirmed': 'पुष्टि हो गई',
  'No tests available to compare.': 'तुलना के लिए कोई जाँच उपलब्ध नहीं है।',
  'No recorded results for this test.': 'इस जाँच के कोई दर्ज परिणाम नहीं हैं।',
  'Ask about a record': 'किसी रिकॉर्ड के बारे में पूछें',
  'Show my hemoglobin result': 'मेरा हीमोग्लोबिन परिणाम दिखाएँ',
  'Show my vitamin D result': 'मेरा विटामिन डी परिणाम दिखाएँ',
  'Ask about this result': 'इस परिणाम के बारे में पूछें',
  'Demo audio is not transcribed. Here are the available recorded results.':
      'डेमो ऑडियो का प्रतिलेखन नहीं होता। उपलब्ध दर्ज परिणाम यहाँ हैं।',
  'Answers include their document and page. MediGraph cannot diagnose or prescribe.':
      'उत्तर के साथ दस्तावेज़ और पृष्ठ मिलते हैं। MediGraph निदान या दवा की सलाह नहीं देता।',
  'Demo sign-in uses local sample data.':
      'डेमो साइन इन में स्थानीय नमूना डेटा उपयोग होता है।',
  'This is a demo entry screen. No code is sent or verified.':
      'यह डेमो स्क्रीन है। कोई कोड भेजा या सत्यापित नहीं किया जाता।',
  'Demo uploads use a fictional result for review.':
      'डेमो अपलोड में समीक्षा के लिए काल्पनिक परिणाम उपयोग होता है।',
  'Recorded values on this page': 'इस पृष्ठ पर दर्ज मान',
  'Fictional page preview': 'काल्पनिक पृष्ठ का पूर्वावलोकन',
  'This source is unavailable.': 'यह स्रोत उपलब्ध नहीं है।',
  'This report is unavailable.': 'यह रिपोर्ट उपलब्ध नहीं है।',
  'Check your connection and try again':
      'अपना कनेक्शन जाँचें और फिर कोशिश करें',
  'Your document could not be uploaded': 'आपका दस्तावेज़ अपलोड नहीं हो सका',
  'Text & readability': 'टेक्स्ट और पठनीयता',
  'Make reports and buttons easier to read':
      'रिपोर्ट और बटन पढ़ना आसान बनाएँ',
  'Senior-Friendly Mode': 'वरिष्ठ-अनुकूल मोड',
  'Extra large text, bold letters, and stronger contrast':
      'अधिक बड़ा टेक्स्ट, मोटे अक्षर और स्पष्ट कंट्रास्ट',
  'Text size': 'टेक्स्ट का आकार',
  'Standard': 'सामान्य',
  'Large': 'बड़ा',
  'Extra large': 'बहुत बड़ा',
  'Bold text': 'मोटा टेक्स्ट',
  'Thicker letters for easier scanning': 'आसानी से पढ़ने के लिए मोटे अक्षर',
  'High contrast': 'उच्च कंट्रास्ट',
  'Darker text and clearer card borders': 'गहरा टेक्स्ट और स्पष्ट कार्ड बॉर्डर',
  'Preview': 'पूर्वावलोकन',
  'Reset to standard': 'सामान्य पर रीसेट करें',
  'Medicines found': 'दवाइयाँ मिलीं',
  'Your doctor prescribed this medicine. Should I add a reminder?':
      'आपके डॉक्टर ने यह दवाई लिखी है। क्या मैं अनुस्मारक जोड़ दूँ?',
  'Your doctor prescribed': 'आपके डॉक्टर ने लिखी हैं',
  'medicines. Should I add reminders for them?':
      'दवाइयाँ। क्या मैं इनके लिए अनुस्मारक जोड़ दूँ?',
  'Yes, add reminders': 'हाँ, अनुस्मारक जोड़ें',
  'Adding reminders…': 'अनुस्मारक जोड़े जा रहे हैं…',
  'Not now': 'अभी नहीं',
  'Basic health details (optional)': 'बुनियादी स्वास्थ्य जानकारी (वैकल्पिक)',
  'Helps personalize reference ranges and doctor visit summaries.':
      'सामान्य मान और डॉक्टर मुलाक़ात सारांश बेहतर बनाने में मदद करता है।',
  'Age': 'आयु',
  'Gender': 'लिंग',
  'Female': 'महिला',
  'Male': 'पुरुष',
  'Prefer not to say': 'बताना नहीं चाहते',
  'Height (cm)': 'लंबाई (सेमी)',
  'Weight (kg)': 'वज़न (किग्रा)',
  'Blood group': 'रक्त समूह',
  'Allergies (optional)': 'एलर्जी (वैकल्पिक)',
  'Existing conditions (optional)': 'मौजूदा स्थितियाँ (वैकल्पिक)',
  'Dark mode': 'डार्क मोड',
  'Light mode': 'लाइट मोड',
  'Easier on the eyes in low light': 'कम रोशनी में आँखों के लिए आरामदायक',
  'Maps': 'मैप्स',
  'Open in Google Maps': 'Google Maps में खोलें',
  'Confirm appointment': 'अपॉइंटमेंट की पुष्टि करें',
  'Saving…': 'सहेजा जा रहा है…',
  'Find a pharmacy near me': 'मेरे पास की दवा की दुकान खोजें',
  'Book doctor appointment tomorrow at 10 AM':
      'कल सुबह 10 बजे डॉक्टर से अपॉइंटमेंट बुक करें',
};
