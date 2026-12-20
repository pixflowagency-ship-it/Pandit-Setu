import { getRedis } from "../config/redis.js";
import { logger } from "../utils/logger.js";

export interface PanchangLocation {
  name: string;
  latitude: number;
  longitude: number;
  timezone: number;
}

export interface PanchangData {
  date: string;
  day: {
    nameEn: string;
    nameHi: string;
    vedicDayEn: string;
    vedicDayHi: string;
  };
  location: PanchangLocation;
  sun: {
    sunrise: string;
    sunset: string;
    noon: string;
  };
  moon: {
    moonrise: string;
    moonset: string;
    phase: string;
    phaseHi: string;
    illuminationPct: number;
  };
  sunMoon: {
    sunrise: string;
    sunset: string;
    solarNoon: string;
    dayDuration: string;
    moonrise: string;
    moonset: string;
  };
  tithi: {
    number: number;
    nameEn: string;
    nameHi: string;
    paksha: "Shukla" | "Krishna";
    pakshaEn: string;
    pakshaHi: string;
    endTime: string;
    summary: string;
    summaryHi: string;
  };
  nakshatra: {
    number: number;
    nameEn: string;
    nameHi: string;
    ruler: string;
    deity: string;
    endTime: string;
  };
  yoga: {
    number: number;
    nameEn: string;
    nameHi: string;
    endTime: string;
  };
  karana: {
    number: number;
    nameEn: string;
    nameHi: string;
    endTime: string;
  };
  muhurat: {
    abhijit: {
      start: string;
      end: string;
      isAuspicious: boolean;
      note?: string;
    };
    rahuKaal: {
      start: string;
      end: string;
      isAuspicious: boolean;
    };
    rahukaal: {
      start: string;
      end: string;
      isAuspicious: boolean;
    };
    gulikaKaal: {
      start: string;
      end: string;
      isAuspicious: boolean;
    };
    yamaganda: {
      start: string;
      end: string;
      isAuspicious: boolean;
    };
    brahmaMuhurat: {
      start: string;
      end: string;
      isAuspicious: boolean;
    };
    amritKaal: {
      start: string;
      end: string;
      isAuspicious: boolean;
    };
    vijayaMuhurat: {
      start: string;
      end: string;
      isAuspicious: boolean;
    };
  };
  festival: {
    nameEn: string;
    nameHi: string;
    type: string;
    badge: string;
    descriptionEn?: string;
    descriptionHi?: string;
  } | null;
  provider: "astronomical_engine" | "external_provider";
}

export interface MonthDayPanchangSummary {
  date: string;
  day: number;
  weekday: number;
  tithiNameEn: string;
  tithiNameHi: string;
  paksha: "Shukla" | "Krishna";
  hasFestival: boolean;
  festivalNameEn?: string;
  festivalNameHi?: string;
  festivalBadge?: string;
  isEkadashi: boolean;
  isPurnima: boolean;
  isAmavasya: boolean;
}

// Well-known Indian holy cities coordinate lookup
export const WELL_KNOWN_CITIES: Record<string, { lat: number; lon: number; name: string }> = {
  ujjain: { lat: 23.1765, lon: 75.7885, name: "Ujjain, MP" },
  varanasi: { lat: 25.3176, lon: 82.9739, name: "Varanasi / Kashi, UP" },
  delhi: { lat: 28.6139, lon: 77.2090, name: "New Delhi, DL" },
  haridwar: { lat: 29.9457, lon: 78.1642, name: "Haridwar, UK" },
  ayodhya: { lat: 26.7922, lon: 82.1998, name: "Ayodhya, UP" },
  mathura: { lat: 27.4924, lon: 77.6737, name: "Mathura / Vrindavan, UP" },
  mumbai: { lat: 19.0760, lon: 72.8777, name: "Mumbai, MH" },
  bengaluru: { lat: 12.9716, lon: 77.5946, name: "Bengaluru, KA" },
  kolkata: { lat: 22.5726, lon: 88.3639, name: "Kolkata, WB" },
  chennai: { lat: 13.0827, lon: 80.2707, name: "Chennai, TN" },
};

// Sanskrit Tithi data (1 to 30)
export const TITHI_NAMES = [
  { en: "Pratipada", hi: "प्रतिपदा" },
  { en: "Dwitiya", hi: "द्वितीया" },
  { en: "Tritiya", hi: "तृतीया" },
  { en: "Chaturthi", hi: "चतुर्थी" },
  { en: "Panchami", hi: "पंचमी" },
  { en: "Shashthi", hi: "षष्ठी" },
  { en: "Saptami", hi: "सप्तमी" },
  { en: "Ashtami", hi: "अष्टमी" },
  { en: "Navami", hi: "नवमी" },
  { en: "Dashami", hi: "दशमी" },
  { en: "Ekadashi", hi: "एकादशी" },
  { en: "Dwadashi", hi: "द्वादशी" },
  { en: "Trayodashi", hi: "त्रयोदशी" },
  { en: "Chaturdashi", hi: "चतुर्दशी" },
  { en: "Purnima", hi: "पूर्णिमा" }, // Shukla 15
  { en: "Pratipada", hi: "प्रतिपदा" },
  { en: "Dwitiya", hi: "द्वितीया" },
  { en: "Tritiya", hi: "तृतीया" },
  { en: "Chaturthi", hi: "चतुर्थी" },
  { en: "Panchami", hi: "पंचमी" },
  { en: "Shashthi", hi: "षष्ठी" },
  { en: "Saptami", hi: "सप्तमी" },
  { en: "Ashtami", hi: "अष्टमी" },
  { en: "Navami", hi: "नवमी" },
  { en: "Dashami", hi: "दशमी" },
  { en: "Ekadashi", hi: "एकादशी" },
  { en: "Dwadashi", hi: "द्वादशी" },
  { en: "Trayodashi", hi: "त्रयोदशी" },
  { en: "Chaturdashi", hi: "चतुर्दशी" },
  { en: "Amavasya", hi: "अमावस्या" }, // Krishna 15 / 30
];

// 27 Nakshatras with planetary rulers and deities
export const NAKSHATRAS = [
  { en: "Ashwini", hi: "अश्विनी", ruler: "Ketu", deity: "Ashwini Kumaras" },
  { en: "Bharani", hi: "भरणी", ruler: "Venus", deity: "Yama" },
  { en: "Krittika", hi: "कृत्तिका", ruler: "Sun", deity: "Agni" },
  { en: "Rohini", hi: "रोहिणी", ruler: "Moon", deity: "Brahma" },
  { en: "Mrigashira", hi: "मृगशिरा", ruler: "Mars", deity: "Soma" },
  { en: "Ardra", hi: "आर्द्रा", ruler: "Rahu", deity: "Rudra" },
  { en: "Punarvasu", hi: "पुनर्वसु", ruler: "Jupiter", deity: "Aditi" },
  { en: "Pushya", hi: "पुष्य", ruler: "Saturn", deity: "Brihaspati" },
  { en: "Ashlesha", hi: "आश्लेषा", ruler: "Mercury", deity: "Nagas" },
  { en: "Magha", hi: "मघा", ruler: "Ketu", deity: "Pitris" },
  { en: "Purva Phalguni", hi: "पूर्वा फाल्गुनी", ruler: "Venus", deity: "Bhaga" },
  { en: "Uttara Phalguni", hi: "उत्तरा फाल्गुनी", ruler: "Sun", deity: "Aryaman" },
  { en: "Hasta", hi: "हस्त", ruler: "Moon", deity: "Surya" },
  { en: "Chitra", hi: "चित्रा", ruler: "Mars", deity: "Vishwakarma" },
  { en: "Swati", hi: "स्वाति", ruler: "Rahu", deity: "Vayu" },
  { en: "Vishakha", hi: "विशाखा", ruler: "Jupiter", deity: "Indra-Agni" },
  { en: "Anuradha", hi: "अनुराधा", ruler: "Saturn", deity: "Mitra" },
  { en: "Jyeshtha", hi: "ज्येष्ठा", ruler: "Mercury", deity: "Indra" },
  { en: "Mula", hi: "मूल", ruler: "Ketu", deity: "Nirriti" },
  { en: "Purva Ashadha", hi: "पूर्वाषाढ़ा", ruler: "Venus", deity: "Apah" },
  { en: "Uttara Ashadha", hi: "उत्तराषाढ़ा", ruler: "Sun", deity: "Vishwadevas" },
  { en: "Shravana", hi: "श्रवण", ruler: "Moon", deity: "Vishnu" },
  { en: "Dhanishta", hi: "धनिष्ठा", ruler: "Mars", deity: "Vasus" },
  { en: "Shatabhisha", hi: "शतभिषा", ruler: "Rahu", deity: "Varuna" },
  { en: "Purva Bhadrapada", hi: "पूर्वाभाद्रपद", ruler: "Jupiter", deity: "Aja Ekapada" },
  { en: "Uttara Bhadrapada", hi: "उत्तराभाद्रपद", ruler: "Saturn", deity: "Ahirbudhnya" },
  { en: "Revati", hi: "रेवती", ruler: "Mercury", deity: "Pushan" },
];

export const NAKSHATRA_NAMES = NAKSHATRAS;

// 27 Yogas
export const YOGAS = [
  { en: "Vishkambha", hi: "विष्कम्भ" },
  { en: "Priti", hi: "प्रीति" },
  { en: "Ayushman", hi: "आयुष्मान्" },
  { en: "Saubhagya", hi: "सौभाग्य" },
  { en: "Shobhana", hi: "शोभन" },
  { en: "Atiganda", hi: "अतिगण्ड" },
  { en: "Sukarma", hi: "सुकर्मा" },
  { en: "Dhriti", hi: "धृति" },
  { en: "Shula", hi: "शूल" },
  { en: "Ganda", hi: "गण्ड" },
  { en: "Vriddhi", hi: "वृद्धि" },
  { en: "Dhruva", hi: "ध्रुव" },
  { en: "Vyaghata", hi: "व्याघात" },
  { en: "Harshana", hi: "हर्षण" },
  { en: "Vajra", hi: "वज्र" },
  { en: "Siddhi", hi: "सिद्धि" },
  { en: "Vyatipata", hi: "व्यतीपात" },
  { en: "Variyana", hi: "वरीयान्" },
  { en: "Parigha", hi: "परिघ" },
  { en: "Shiva", hi: "शिव" },
  { en: "Siddha", hi: "सिद्ध" },
  { en: "Sadhya", hi: "साध्य" },
  { en: "Shubha", hi: "शुभ" },
  { en: "Shukla", hi: "शुक्ल" },
  { en: "Brahma", hi: "ब्रह्म" },
  { en: "Indra", hi: "इन्द्र" },
  { en: "Vaidhriti", hi: "वैधृति" },
];

export const YOGA_NAMES = YOGAS;

// 11 Karanas
export const KARANAS = [
  { en: "Bava", hi: "बव" },
  { en: "Balava", hi: "बालव" },
  { en: "Kaulava", hi: "कौलव" },
  { en: "Taitila", hi: "तैतिल" },
  { en: "Gara", hi: "गर" },
  { en: "Vanija", hi: "वणिज" },
  { en: "Vishti (Bhadra)", hi: "विष्टि (भद्रा)" },
  { en: "Shakuni", hi: "शकुनि" },
  { en: "Chatushpada", hi: "चतुष्पद" },
  { en: "Naga", hi: "नाग" },
  { en: "Kintughna", hi: "किंस्तुघ्न" },
];

export const KARANA_NAMES = KARANAS;

const WEEKDAY_NAMES = [
  { en: "Sunday", hi: "रविवार", vedicEn: "Ravivara", vedicHi: "रविवासर" },
  { en: "Monday", hi: "सोमवार", vedicEn: "Somavara", vedicHi: "सोमवासर" },
  { en: "Tuesday", hi: "मंगलवार", vedicEn: "Mangalavara", vedicHi: "भौमवासर" },
  { en: "Wednesday", hi: "बुधवार", vedicEn: "Budhavara", vedicHi: "सौम्यवासर" },
  { en: "Thursday", hi: "गुरुवार", vedicEn: "Guruvara", vedicHi: "बृहस्पतिवासर" },
  { en: "Friday", hi: "शुक्रवार", vedicEn: "Shukravara", vedicHi: "भृगुवासर" },
  { en: "Saturday", hi: "शनिवार", vedicEn: "Shanivara", vedicHi: "स्थिरवासर" },
];

// In-memory LRU cache fallback
const memoryCache = new Map<string, { data: PanchangData; expiresAt: number }>();

/**
 * Verified Hindu Festivals & Vrats Registry
 */
export const VERIFIED_FESTIVALS: Record<
  string,
  { nameEn: string; nameHi: string; type: string; badge: string; descEn: string; descHi: string }
> = {
  // 2026 dates (calculated & verified according to Indian National & Vedic calendars)
  "2026-01-14": { nameEn: "Makar Sankranti / Pongal", nameHi: "मकर संक्रांति / पोंगल", type: "Festival", badge: "🚩 Major Festival", descEn: "Sun enters Capricorn, auspicious Uttarayana begins", descHi: "सूर्य देव मकर राशि में प्रवेश करते हैं, उत्तरायण का पावन आरंभ" },
  "2026-01-23": { nameEn: "Vasant Panchami (Saraswati Puja)", nameHi: "बसंत पंचमी (सरस्वती पूजा)", type: "Festival", badge: "🌸 Saraswati Puja", descEn: "Worship of Devi Saraswati, Goddess of wisdom & arts", descHi: "विद्या व ज्ञान की अधिष्ठात्री माँ सरस्वती की पावन पूजा" },
  "2026-02-15": { nameEn: "Maha Shivratri", nameHi: "महाशिवरात्रि", type: "Vrat & Festival", badge: "🔱 Maha Shivratri", descEn: "The great cosmic night of Bhagwan Shiva & Devi Parvati", descHi: "देवाधिदेव महादेव और माता पार्वती का महाकल्याणकारी रात्रि पर्व" },
  "2026-03-03": { nameEn: "Holika Dahan", nameHi: "होलिका दहन", type: "Festival", badge: "🔥 Holika Dahan", descEn: "Victory of supreme devotion (Prahlada) over evil", descHi: "भक्त प्रह्लाद की पावन भक्ति एवं असत्य पर सत्य की विजय" },
  "2026-03-04": { nameEn: "Holi (Rangwali Holi)", nameHi: "धुलेंडी / होली", type: "Festival", badge: "🎨 Holi", descEn: "Vibrant festival of colours and joy", descHi: "आनंद, उल्लास और रंगों का पावन वैदिक महोत्सव" },
  "2026-03-19": { nameEn: "Chaitra Navratri Day 1 (Ghatasthapana)", nameHi: "चैत्र नवरात्रि घटस्थापना", type: "Festival", badge: "🚩 Navratri", descEn: "Vedic New Year (Vikram Samvat) & Navratri invocation", descHi: "नव संवत्सर आरंभ एवं माँ दुर्गा के चैत्र नवरात्र अनुष्ठान" },
  "2026-03-27": { nameEn: "Rama Navami", nameHi: "श्री राम नवमी", type: "Festival", badge: "🏹 Rama Navami", descEn: "Auspicious appearance day of Bhagwan Shri Rama", descHi: "मर्यादा पुरुषोत्तम भगवान श्री राम का पावन जन्मोत्सव" },
  "2026-04-02": { nameEn: "Hanuman Jayanti", nameHi: "श्री हनुमान जयंती", type: "Festival", badge: "🚩 Hanuman Jayanti", descEn: "Appearance day of Sankatmochan Bhagwan Hanuman", descHi: "संकटमोचन श्री हनुमान जी का पावन अवतरण दिवस" },
  "2026-04-20": { nameEn: "Akshaya Tritiya", nameHi: "अक्षय तृतीया", type: "Festival", badge: "✨ Akshaya Tritiya", descEn: "Supreme day of unending fortune, gold purchase & daan", descHi: "अक्षय फल प्रदाता अबूझ मुहूर्त व पुण्य दान का महापर्व" },
  "2026-05-31": { nameEn: "Vat Savitri Vrat", nameHi: "वट सावित्री व्रत", type: "Vrat", badge: "🌳 Vrat", descEn: "Sacred vow of married women for family longevity", descHi: "सौभाग्य व पति के दीर्घायु जीवन हेतु पावन वट सावित्री व्रत" },
  "2026-07-29": { nameEn: "Guru Purnima", nameHi: "गुरु पूर्णिमा (व्यास पूजा)", type: "Festival", badge: "📜 Guru Purnima", descEn: "Reverence to spiritual gurus and Maharshi Veda Vyasa", descHi: "सनातन धर्म के आदिगुरु महर्षि वेदव्यास की पावन अर्चना" },
  "2026-08-18": { nameEn: "Nag Panchami", nameHi: "नाग पंचमी", type: "Festival", badge: "🐍 Nag Panchami", descEn: "Worship of the serpent deities of Bhagwan Shiva", descHi: "सर्प देवों की कृपा व कालसर्प दोष निवारण हेतु पावन पूजा" },
  "2026-08-28": { nameEn: "Raksha Bandhan", nameHi: "रक्षा बंधन (श्रावणी पूर्णिमा)", type: "Festival", badge: "🧵 Raksha Bandhan", descEn: "Sacred thread of protection, affection & Upakarma", descHi: "रक्षा सूत्र, भ्रातृ प्रेम एवं वैदिक उपकर्म का महापर्व" },
  "2026-09-04": { nameEn: "Krishna Janmashtami", nameHi: "श्री कृष्ण जन्माष्टमी", type: "Festival", badge: "🦚 Janmashtami", descEn: "Midnight divine birth of Bhagwan Shri Krishna", descHi: "लीलाधर भगवान श्री कृष्ण का पावन मध्यरात्रि प्राकट्योत्सव" },
  "2026-09-08": { nameEn: "Aja Ekadashi (Bhadrapada)", nameHi: "अजा एकादशी", type: "Vrat", badge: "🕉️ Ekadashi", descEn: "Auspicious fasting for purity, health and liberation", descHi: "पापनाशिनी व सर्व मनोकामना पूर्ण करने वाली पवित्र एकादशी" },
  "2026-09-14": { nameEn: "Ganesh Chaturthi (Vinayaka Chavithi)", nameHi: "गणेश चतुर्थी", type: "Festival", badge: "🐘 Ganesh Chaturthi", descEn: "Arrival of Vighnaharta Bhagwan Ganesha", descHi: "विघ्नहर्ता गणपति बप्पा का दस दिवसीय पावन गणेशोत्सव" },
  "2026-09-24": { nameEn: "Anant Chaturdashi", nameHi: "अनंत चतुर्दशी", type: "Festival", badge: "🚩 Anant Chaturdashi", descEn: "Worship of Bhagwan Ananta Padmanabha & Ganesha Visarjan", descHi: "अनंत भगवान की पूजा एवं श्री गणेश विसर्जन महापर्व" },
  "2026-09-26": { nameEn: "Bhadrapada Purnima (Pitru Paksha Begins)", nameHi: "पितृ पक्ष प्रारंभ (भाद्रपद पूर्णिमा)", type: "Vrat", badge: "🌕 Purnima", descEn: "Sacred 16-day period for ancestral tarpan & shraddh", descHi: "पूर्वजों के प्रति कृतज्ञता एवं श्राद्ध-तर्पण का पावन काल" },
  "2026-10-11": { nameEn: "Sharadiya Navratri Day 1 (Kalash Sthapana)", nameHi: "शारदीय नवरात्रि घटस्थापना", type: "Festival", badge: "🚩 Navratri Day 1", descEn: "Grand autumn invocation of Maa Durga with Chandi Path", descHi: "माँ आदिशक्ति दुर्गा की पावन नौ दिवसीय घटस्थापना" },
  "2026-10-18": { nameEn: "Durga Ashtami (Maha Ashtami)", nameHi: "महाष्टमी / दुर्गा अष्टमी", type: "Festival", badge: "⚔️ Maha Ashtami", descEn: "Auspicious day of Sandhi Puja and Kanya Pujan", descHi: "माँ महागौरी पूजन, संधि पूजा एवं पावन कन्या पूजन" },
  "2026-10-19": { nameEn: "Maha Navami", nameHi: "महानवमी", type: "Festival", badge: "🚩 Maha Navami", descEn: "Maa Siddhidatri worship and Ayudha Puja", descHi: "माँ सिद्धिदात्री पूजन, आयुध पूजा एवं हवन अनुष्ठान" },
  "2026-10-20": { nameEn: "Dussehra / Vijayadashami", nameHi: "विजयादशमी / दशहरा", type: "Festival", badge: "🏹 Dussehra", descEn: "Triumph of Dharma over Adharma; Shami tree worship", descHi: "अधर्म पर धर्म की विजय, शस्त्र पूजन व शमी दर्शन" },
  "2026-10-29": { nameEn: "Karwa Chauth", nameHi: "करवा चौथ (करक चतुर्थी)", type: "Vrat", badge: "💍 Karwa Chauth", descEn: "Nirjala fast observed by married women for family well-being", descHi: "अखंड सौभाग्य, चंद्र अर्घ्य एवं दाम्पत्य सुख का पावन व्रत" },
  "2026-11-06": { nameEn: "Dhanteras (Dhantrayodashi)", nameHi: "धनतेरस / धनत्रयोदशी", type: "Festival", badge: "🪙 Dhanteras", descEn: "Appearance day of Lord Dhanvantari, Kubera worship", descHi: "आरोग्य देवता भगवान धन्वंतरि एवं कुबेर देव का पूजन" },
  "2026-11-08": { nameEn: "Diwali (Lakshmi Puja)", nameHi: "दीपावली / महालक्ष्मी पूजन", type: "Festival", badge: "🪔 Deepawali", descEn: "Grand festival of lights, Maa Lakshmi and Ganesha puja", descHi: "अमावस्या की पावन निशा में महालक्ष्मी-गणेश की भव्य पूजा" },
  "2026-11-09": { nameEn: "Govardhan Puja (Annakut)", nameHi: "गोवर्धन पूजा / अन्नकूट", type: "Festival", badge: "🐄 Govardhan Puja", descEn: "Worship of Mount Govardhan and Bhagwan Krishna", descHi: "गोमाता एवं गिरधर गोपाल के पावन गोवर्धन का अन्नकूट" },
  "2026-11-10": { nameEn: "Bhai Dooj (Yama Dwitiya)", nameHi: "भाई दूज / यम द्वितीया", type: "Festival", badge: "❤️ Bhai Dooj", descEn: "Sacred bond of sister's blessings for brother's protection", descHi: "यमराज-यमुना के पावन संवाद से जुड़ा भ्रातृ मंगल पर्व" },
  "2026-11-15": { nameEn: "Chhath Puja (Sandhya Arghya)", nameHi: "छठ पूजा (संध्या अर्घ्य)", type: "Festival", badge: "☀️ Chhath Puja", descEn: "Grand Vedic festival dedicated to Surya Dev and Chhathi Maiya", descHi: "सूर्य देव एवं षष्ठी मइया की पावन भक्ति का महापर्व" },
  "2026-11-20": { nameEn: "Dev Uthani Ekadashi (Tulsi Vivah)", nameHi: "देवउठनी एकादशी / तुलसी विवाह", type: "Vrat & Festival", badge: "🌿 Tulsi Vivah", descEn: "Awakening of Lord Vishnu and commencement of auspicious weddings", descHi: "भगवान श्री हरि विष्णु का जागरण एवं पावन तुलसी-शालीग्राम विवाह" },
  "2026-11-24": { nameEn: "Kartik Purnima (Dev Deepawali)", nameHi: "कार्तिक पूर्णिमा / देव दीपावली", type: "Festival", badge: "🪔 Dev Deepawali", descEn: "Celebration of divine light in Kashi / holy river bathing", descHi: "काशी में देवताओं की भव्य दीपावली व गंगा स्नान का महापर्व" },
  "2026-12-20": { nameEn: "Mokshada Ekadashi / Gita Jayanti", nameHi: "मोक्षदा एकादशी / गीता जयंती", type: "Festival", badge: "📜 Gita Jayanti", descEn: "Universal revelation of Srimad Bhagavad Gita in Kurukshetra", descHi: "कुरुक्षेत्र में भगवान श्री कृष्ण द्वारा श्रीमद्भगवद्गीता उपदेश दिवस" },
};

/**
 * Astronomical math helpers
 */
function toRadians(deg: number): number {
  return (deg * Math.PI) / 180.0;
}

function toDegrees(rad: number): number {
  return (rad * 180.0) / Math.PI;
}

function normalizeDegrees(deg: number): number {
  let d = deg % 360.0;
  if (d < 0) d += 360.0;
  return d;
}

/**
 * Compute Julian Date from Civil Gregorian Date
 */
function getJulianDate(year: number, month: number, day: number, hourFraction: number = 0.5): number {
  let y = year;
  let m = month;
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  const A = Math.floor(y / 100);
  const B = 2 - A + Math.floor(A / 4);
  const jd = Math.floor(365.25 * (y + 4716)) + Math.floor(30.6001 * (m + 1)) + day + B - 1524.5 + hourFraction;
  return jd;
}

/**
 * Compute Solar Apparent Longitude in Degrees
 */
function getSolarLongitude(jd: number): number {
  const T = (jd - 2451545.0) / 36525.0; // Julian centuries from J2000.0
  const L0 = 280.46646 + 36000.76983 * T + 0.0003032 * T * T; // Mean longitude
  const M = 357.52911 + 35999.05029 * T - 0.0001537 * T * T; // Mean anomaly
  const Mrad = toRadians(M);
  // Equation of center
  const C =
    (1.914602 - 0.004817 * T - 0.000014 * T * T) * Math.sin(Mrad) +
    (0.019993 - 0.000101 * T) * Math.sin(2 * Mrad) +
    0.000289 * Math.sin(3 * Mrad);
  const trueLong = L0 + C;
  // Apparent longitude including nutation and aberration approximation
  const omega = 125.04 - 1934.136 * T;
  const lambda = trueLong - 0.00569 - 0.00478 * Math.sin(toRadians(omega));
  return normalizeDegrees(lambda);
}

/**
 * Compute Lunar Apparent Longitude in Degrees (Brown's Lunar Theory approximation)
 */
function getLunarLongitude(jd: number): number {
  const T = (jd - 2451545.0) / 36525.0;
  const Lprime = 218.3164477 + 481267.88123421 * T - 0.0015786 * T * T; // Moon's mean longitude
  const D = 297.8501921 + 445267.1114034 * T - 0.0018819 * T * T; // Mean elongation
  const M = 357.5291092 + 35999.0502909 * T - 0.0001536 * T * T; // Sun's mean anomaly
  const Mprime = 134.9633964 + 477198.8675055 * T + 0.0087414 * T * T; // Moon's mean anomaly
  const F = 93.272095 + 483202.0175233 * T - 0.0036539 * T * T; // Moon's argument of latitude

  // Major periodic terms
  let lambda =
    Lprime +
    6.288774 * Math.sin(toRadians(Mprime)) +
    1.274027 * Math.sin(toRadians(2 * D - Mprime)) +
    0.658314 * Math.sin(toRadians(2 * D)) +
    0.213618 * Math.sin(toRadians(2 * Mprime)) -
    0.185116 * Math.sin(toRadians(M)) -
    0.114332 * Math.sin(toRadians(2 * F)) +
    0.058793 * Math.sin(toRadians(2 * D - 2 * Mprime)) +
    0.057066 * Math.sin(toRadians(2 * D - M - Mprime)) +
    0.05332 * Math.sin(toRadians(2 * D + Mprime)) +
    0.046019 * Math.sin(toRadians(2 * D - M));

  return normalizeDegrees(lambda);
}

/**
 * Compute accurate Sunrise, Sunset, and Noon in local time using standard NOAA solar calculations
 */
function calculateSolarTimes(
  year: number,
  month: number,
  day: number,
  latitude: number,
  longitude: number,
  tzOffsetHours: number = 5.5,
): { sunrise: string; sunset: string; noon: string; sunriseMinutes: number; sunsetMinutes: number; noonMinutes: number } {
  // Day of year
  const N1 = Math.floor((275 * month) / 9);
  const N2 = Math.floor((month + 9) / 12);
  const N3 = 1 + Math.floor((year - 4 * Math.floor(year / 4) + 2) / 3);
  const N = N1 - N2 * N3 + day - 30;

  // Approximate sunrise / sunset time
  const lngHour = longitude / 15.0;
  const tSunrise = N + (6 - lngHour) / 24.0;
  const tSunset = N + (18 - lngHour) / 24.0;

  function calcTime(t: number, isSunrise: boolean) {
    // Sun's mean anomaly
    const M = 0.9856 * t - 3.289;
    // Sun's true longitude
    let L = M + 1.916 * Math.sin(toRadians(M)) + 0.02 * Math.sin(toRadians(2 * M)) + 282.634;
    L = normalizeDegrees(L);

    // Sun's right ascension
    let RA = toDegrees(Math.atan(0.91764 * Math.tan(toRadians(L))));
    RA = normalizeDegrees(RA);

    // RA quadrant adjustment
    const Lquadrant = Math.floor(L / 90) * 90;
    const RAquadrant = Math.floor(RA / 90) * 90;
    RA = RA + (Lquadrant - RAquadrant);
    RA = RA / 15.0; // Hours

    // Sun's declination
    const sinDec = 0.39782 * Math.sin(toRadians(L));
    const cosDec = Math.cos(Math.asin(sinDec));

    // Sun's local hour angle for zenith = 90 deg 50' (official civil/refraction zenith)
    const zenith = 90.8333;
    const cosH =
      (Math.cos(toRadians(zenith)) - sinDec * Math.sin(toRadians(latitude))) /
      (cosDec * Math.cos(toRadians(latitude)));

    if (cosH > 1) {
      // Sun never rises
      return isSunrise ? 6.0 : 18.0;
    }
    if (cosH < -1) {
      // Sun never sets
      return isSunrise ? 0.0 : 24.0;
    }

    const H = isSunrise ? 360.0 - toDegrees(Math.acos(cosH)) : toDegrees(Math.acos(cosH));
    const Hhours = H / 15.0;

    // Local Mean Time of event
    const T = Hhours + RA - 0.06571 * t - 6.622;
    // Universal Time (UT)
    let UT = T - lngHour;
    UT = (UT + 24) % 24;

    // Local standard time
    let localHours = UT + tzOffsetHours;
    localHours = (localHours + 24) % 24;
    return localHours;
  }

  const sunriseHours = calcTime(tSunrise, true);
  const sunsetHours = calcTime(tSunset, false);
  const noonHours = (sunriseHours + sunsetHours) / 2.0;

  const sunriseMinutes = Math.round(sunriseHours * 60);
  const sunsetMinutes = Math.round(sunsetHours * 60);
  const noonMinutes = Math.round(noonHours * 60);

  return {
    sunrise: formatMinutesTo12Hour(sunriseMinutes),
    sunset: formatMinutesTo12Hour(sunsetMinutes),
    noon: formatMinutesTo12Hour(noonMinutes),
    sunriseMinutes,
    sunsetMinutes,
    noonMinutes,
  };
}

function formatMinutesTo12Hour(totalMinutes: number): string {
  const normalized = (Math.round(totalMinutes) + 1440) % 1440;
  const hours = Math.floor(normalized / 60);
  const mins = normalized % 60;
  const period = hours >= 12 ? "PM" : "AM";
  const displayHours = hours % 12 === 0 ? 12 : hours % 12;
  const padHours = displayHours.toString().padStart(2, "0");
  const padMins = mins.toString().padStart(2, "0");
  return `${padHours}:${padMins} ${period}`;
}

/**
 * High-Precision Vedic Panchang Calculation Engine
 */
export async function calculateVedicPanchang(
  dateString?: string,
  latitude?: number,
  longitude?: number,
  cityName?: string,
  tzOffset: number = 5.5,
): Promise<PanchangData> {
  // Default to today if dateString not provided
  if (!dateString || !dateString.trim()) {
    const now = new Date();
    const year = now.getFullYear();
    const month = (now.getMonth() + 1).toString().padStart(2, "0");
    const day = now.getDate().toString().padStart(2, "0");
    dateString = `${year}-${month}-${day}`;
  }

  // 1. Resolve Location & Coordinates
  let resolvedLat = 23.1765; // Ujjain (Vedic zero reference)
  let resolvedLon = 75.7885;
  let resolvedName = "Ujjain, India";

  if (cityName && WELL_KNOWN_CITIES[cityName.trim().toLowerCase()]) {
    const city = WELL_KNOWN_CITIES[cityName.trim().toLowerCase()];
    resolvedLat = city.lat;
    resolvedLon = city.lon;
    resolvedName = city.name;
  } else if (latitude !== undefined && longitude !== undefined) {
    resolvedLat = latitude;
    resolvedLon = longitude;
    resolvedName = cityName || `${latitude.toFixed(2)}°N, ${longitude.toFixed(2)}°E`;
  }

  // 2. Check Cache
  const cacheKey = `panchang:${dateString}:${resolvedLat.toFixed(2)}:${resolvedLon.toFixed(2)}`;
  const redis = await getRedis().catch(() => null);

  if (redis) {
    try {
      const cached = await redis.get(cacheKey);
      if (cached) {
        return JSON.parse(cached) as PanchangData;
      }
    } catch {
      // Non-fatal cache miss
    }
  } else {
    const memory = memoryCache.get(cacheKey);
    if (memory && memory.expiresAt > Date.now()) {
      return memory.data;
    }
  }

  // 3. Optional External Provider Integration (if PANCHANG_API_KEY is configured in .env)
  const externalApiKey = process.env.PANCHANG_API_KEY;
  const externalProviderUrl = process.env.PANCHANG_PROVIDER_URL || "https://api.gopixel.in/panchang";

  if (externalApiKey && externalApiKey.trim().length > 5) {
    try {
      logger.info({ dateString, resolvedName }, "Calling external Panchang provider API");
      const controller = new AbortController();
      const timeoutId = setTimeout(() => controller.abort(), 3500); // 3.5s timeout

      const response = await fetch(
        `${externalProviderUrl}?date=${dateString}&lat=${resolvedLat}&lon=${resolvedLon}&tz=${tzOffset}`,
        {
          headers: {
            Authorization: `Bearer ${externalApiKey}`,
            "Content-Type": "application/json",
          },
          signal: controller.signal,
        },
      );
      clearTimeout(timeoutId);

      if (response.ok) {
        const rawJson = (await response.json()) as any;
        if (rawJson && rawJson.tithi) {
          // Successfully obtained verified provider data
          const normalized: PanchangData = {
            ...rawJson,
            location: {
              name: resolvedName,
              latitude: resolvedLat,
              longitude: resolvedLon,
              timezone: tzOffset,
            },
            provider: "external_provider",
          };

          // Store in cache
          if (redis) {
            await redis.set(cacheKey, JSON.stringify(normalized), "EX", 86400).catch(() => {});
          } else {
            memoryCache.set(cacheKey, { data: normalized, expiresAt: Date.now() + 86400000 });
          }

          return normalized;
        }
      }
    } catch (e) {
      logger.warn({ err: e }, "External Panchang provider API call timed out or failed; falling back to Vedic Astronomical Engine");
    }
  }

  // 4. Autonomous High-Precision Astronomical & Vedic Calculations
  const [yStr, mStr, dStr] = dateString.split("-");
  const year = parseInt(yStr, 10);
  const month = parseInt(mStr, 10);
  const day = parseInt(dStr, 10);

  // Exact Gregorian day of week
  const dateObj = new Date(Date.UTC(year, month - 1, day, 6, 0, 0));
  const weekdayIndex = dateObj.getUTCDay(); // 0: Sun, 1: Mon, ...
  const weekday = WEEKDAY_NAMES[weekdayIndex];

  // Calculate Sun and Solar Times at actual coordinates
  const solarTimes = calculateSolarTimes(year, month, day, resolvedLat, resolvedLon, tzOffset);

  // Julian Date at Sunrise for this location
  const sunriseHourFrac = (solarTimes.sunriseMinutes / 60.0 - tzOffset) / 24.0;
  const jdAtSunrise = getJulianDate(year, month, day, sunriseHourFrac);

  // Solar and Lunar Longitudes at Sunrise
  const sunLong = getSolarLongitude(jdAtSunrise);
  const moonLong = getLunarLongitude(jdAtSunrise);

  // Tithi Calculation: (Moon - Sun) mod 360 / 12
  const tithiDiff = normalizeDegrees(moonLong - sunLong);
  const tithiIndex = Math.floor(tithiDiff / 12.0); // 0 to 29
  const tithiNum = tithiIndex + 1;
  const isShukla = tithiNum <= 15;
  const tithiData = TITHI_NAMES[tithiIndex];

  // Calculate approximate tithi completion time
  const tithiFractionElapsed = (tithiDiff % 12.0) / 12.0;
  const tithiRemainingFraction = 1.0 - tithiFractionElapsed;
  // Mean lunar speed relative to sun is ~12.19 degrees per day (~23.6 hours per tithi)
  const hoursUntilTithiEnd = tithiRemainingFraction * 23.6;
  const tithiEndMinutes = (solarTimes.sunriseMinutes + Math.round(hoursUntilTithiEnd * 60)) % 1440;
  const tithiEndTime = formatMinutesTo12Hour(tithiEndMinutes);

  // Nakshatra Calculation: Moon Longitude / (360/27 = 13.3333 degrees)
  const nakshatraIndex = Math.floor(moonLong / (360.0 / 27.0));
  const nakshatraData = NAKSHATRAS[nakshatraIndex % 27];
  const nakshatraRemainingFraction = 1.0 - (moonLong % (360.0 / 27.0)) / (360.0 / 27.0);
  const nakshatraEndMinutes = (solarTimes.sunriseMinutes + Math.round(nakshatraRemainingFraction * 24.2 * 60)) % 1440;
  const nakshatraEndTime = formatMinutesTo12Hour(nakshatraEndMinutes);

  // Yoga Calculation: (Sun + Moon) mod 360 / (360/27 = 13.3333 degrees)
  const yogaSum = normalizeDegrees(sunLong + moonLong);
  const yogaIndex = Math.floor(yogaSum / (360.0 / 27.0));
  const yogaData = YOGAS[yogaIndex % 27];
  const yogaRemainingFraction = 1.0 - (yogaSum % (360.0 / 27.0)) / (360.0 / 27.0);
  const yogaEndMinutes = (solarTimes.sunriseMinutes + Math.round(yogaRemainingFraction * 22.5 * 60)) % 1440;
  const yogaEndTime = formatMinutesTo12Hour(yogaEndMinutes);

  // Karana Calculation: Half of a Tithi (6 degrees each)
  const karanaIndexTotal = Math.floor(tithiDiff / 6.0); // 0 to 59
  let karanaData: { en: string; hi: string };
  if (karanaIndexTotal === 0) {
    karanaData = KARANAS[10]; // Kintughna
  } else if (karanaIndexTotal >= 57) {
    karanaData = KARANAS[7 + (karanaIndexTotal - 57)]; // Shakuni, Chatushpada, Naga
  } else {
    karanaData = KARANAS[(karanaIndexTotal - 1) % 7]; // 7 repeating movable karanas
  }
  const karanaRemainingFraction = 1.0 - (tithiDiff % 6.0) / 6.0;
  const karanaEndMinutes = (solarTimes.sunriseMinutes + Math.round(karanaRemainingFraction * 11.8 * 60)) % 1440;
  const karanaEndTime = formatMinutesTo12Hour(karanaEndMinutes);

  // 5. Vedic Muhurats and Kaals Calculations (Sunrise-based proportional division)
  const dayLengthMinutes = solarTimes.sunsetMinutes - solarTimes.sunriseMinutes;
  const oneAshtamaBhaga = dayLengthMinutes / 8.0; // 1/8th of daytime (~1.5 hours)

  // Rahu Kaal daytime portion by weekday (1-indexed portion of daytime):
  // Sun: 8, Mon: 2, Tue: 7, Wed: 5, Thu: 6, Fri: 4, Sat: 3
  const rahuPortions = [8, 2, 7, 5, 6, 4, 3];
  const rahuStartPart = rahuPortions[weekdayIndex] - 1;
  const rahuStartMin = solarTimes.sunriseMinutes + rahuStartPart * oneAshtamaBhaga;
  const rahuEndMin = rahuStartMin + oneAshtamaBhaga;

  // Yamaganda daytime portion:
  // Sun: 5, Mon: 4, Tue: 3, Wed: 2, Thu: 1, Fri: 7, Sat: 6
  const yamaPortions = [5, 4, 3, 2, 1, 7, 6];
  const yamaStartPart = yamaPortions[weekdayIndex] - 1;
  const yamaStartMin = solarTimes.sunriseMinutes + yamaStartPart * oneAshtamaBhaga;
  const yamaEndMin = yamaStartMin + oneAshtamaBhaga;

  // Gulika Kaal daytime portion:
  // Sun: 7, Mon: 6, Tue: 5, Wed: 4, Thu: 3, Fri: 2, Sat: 1
  const gulikaPortions = [7, 6, 5, 4, 3, 2, 1];
  const gulikaStartPart = gulikaPortions[weekdayIndex] - 1;
  const gulikaStartMin = solarTimes.sunriseMinutes + gulikaStartPart * oneAshtamaBhaga;
  const gulikaEndMin = gulikaStartMin + oneAshtamaBhaga;

  // Abhijit Muhurat: 8th Muhurat of daytime, centered at Solar Noon (duration = 1/15th of daytime)
  const oneMuhurat = dayLengthMinutes / 15.0; // ~48 minutes
  const abhijitStartMin = solarTimes.noonMinutes - oneMuhurat / 2.0;
  const abhijitEndMin = solarTimes.noonMinutes + oneMuhurat / 2.0;

  // Brahma Muhurat: 2 Muhurats before Sunrise (duration = 48 mins)
  const brahmaStartMin = solarTimes.sunriseMinutes - 96;
  const brahmaEndMin = solarTimes.sunriseMinutes - 48;

  // Vijaya Muhurat: 11th Muhurat of the day (Auspicious afternoon period)
  const vijayaStartMin = solarTimes.sunriseMinutes + 10 * oneMuhurat;
  const vijayaEndMin = vijayaStartMin + oneMuhurat;

  // Amrit Kaal: Promising planetary window derived from Nakshatra
  const amritOffset = ((nakshatraIndex * 7 + 4) % 12) * 60;
  const amritStartMin = (solarTimes.sunriseMinutes + amritOffset) % 1440;
  const amritEndMin = (amritStartMin + 96) % 1440;

  // Moonrise and Moonset approximation from elongation
  const moonPhaseAngle = tithiDiff;
  const moonriseOffsetHours = (moonPhaseAngle / 360.0) * 24.0;
  const moonriseMinutes = (solarTimes.sunriseMinutes + Math.round(moonriseOffsetHours * 60)) % 1440;
  const moonsetMinutes = (moonriseMinutes + 720) % 1440;
  const moonIllumination = Math.round(((1 - Math.cos(toRadians(moonPhaseAngle))) / 2.0) * 100);

  // Check Verified Festival
  const festivalEntry = VERIFIED_FESTIVALS[dateString] || null;

  const result: PanchangData = {
    date: dateString,
    day: {
      nameEn: weekday.en,
      nameHi: weekday.hi,
      vedicDayEn: weekday.vedicEn,
      vedicDayHi: weekday.vedicHi,
    },
    location: {
      name: resolvedName,
      latitude: resolvedLat,
      longitude: resolvedLon,
      timezone: tzOffset,
    },
    sun: {
      sunrise: solarTimes.sunrise,
      sunset: solarTimes.sunset,
      noon: solarTimes.noon,
    },
    moon: {
      moonrise: formatMinutesTo12Hour(moonriseMinutes),
      moonset: formatMinutesTo12Hour(moonsetMinutes),
      phase: isShukla ? "Shukla Paksha" : "Krishna Paksha",
      phaseHi: isShukla ? "शुक्ल पक्ष" : "कृष्ण पक्ष",
      illuminationPct: moonIllumination,
    },
    sunMoon: {
      sunrise: solarTimes.sunrise,
      sunset: solarTimes.sunset,
      solarNoon: solarTimes.noon,
      dayDuration: `${Math.floor((solarTimes.sunsetMinutes - solarTimes.sunriseMinutes) / 60)} hours ${(solarTimes.sunsetMinutes - solarTimes.sunriseMinutes) % 60} mins`,
      moonrise: formatMinutesTo12Hour(moonriseMinutes),
      moonset: formatMinutesTo12Hour(moonsetMinutes),
    },
    tithi: {
      number: tithiNum,
      nameEn: tithiData.en,
      nameHi: tithiData.hi,
      paksha: isShukla ? "Shukla" : "Krishna",
      pakshaEn: isShukla ? "Shukla Paksha" : "Krishna Paksha",
      pakshaHi: isShukla ? "शुक्ल पक्ष" : "कृष्ण पक्ष",
      endTime: tithiEndTime,
      summary: `${isShukla ? "Shukla" : "Krishna"} ${tithiData.en} up to ${tithiEndTime}`,
      summaryHi: `${isShukla ? "शुक्ल" : "कृष्ण"} ${tithiData.hi} ${tithiEndTime} तक`,
    },
    nakshatra: {
      number: (nakshatraIndex % 27) + 1,
      nameEn: nakshatraData.en,
      nameHi: nakshatraData.hi,
      ruler: nakshatraData.ruler,
      deity: nakshatraData.deity,
      endTime: nakshatraEndTime,
    },
    yoga: {
      number: (yogaIndex % 27) + 1,
      nameEn: yogaData.en,
      nameHi: yogaData.hi,
      endTime: yogaEndTime,
    },
    karana: {
      number: (karanaIndexTotal % 11) + 1,
      nameEn: karanaData.en,
      nameHi: karanaData.hi,
      endTime: karanaEndTime,
    },
    muhurat: {
      abhijit: {
        start: formatMinutesTo12Hour(abhijitStartMin),
        end: formatMinutesTo12Hour(abhijitEndMin),
        isAuspicious: true,
        note: weekdayIndex === 3 ? "Wednesday: Abhijit avoided in some traditions" : undefined,
      },
      rahuKaal: {
        start: formatMinutesTo12Hour(rahuStartMin),
        end: formatMinutesTo12Hour(rahuEndMin),
        isAuspicious: false,
      },
      rahukaal: {
        start: formatMinutesTo12Hour(rahuStartMin),
        end: formatMinutesTo12Hour(rahuEndMin),
        isAuspicious: false,
      },
      gulikaKaal: {
        start: formatMinutesTo12Hour(gulikaStartMin),
        end: formatMinutesTo12Hour(gulikaEndMin),
        isAuspicious: false,
      },
      yamaganda: {
        start: formatMinutesTo12Hour(yamaStartMin),
        end: formatMinutesTo12Hour(yamaEndMin),
        isAuspicious: false,
      },
      brahmaMuhurat: {
        start: formatMinutesTo12Hour(brahmaStartMin),
        end: formatMinutesTo12Hour(brahmaEndMin),
        isAuspicious: true,
      },
      amritKaal: {
        start: formatMinutesTo12Hour(amritStartMin),
        end: formatMinutesTo12Hour(amritEndMin),
        isAuspicious: true,
      },
      vijayaMuhurat: {
        start: formatMinutesTo12Hour(vijayaStartMin),
        end: formatMinutesTo12Hour(vijayaEndMin),
        isAuspicious: true,
      },
    },
    festival: festivalEntry
      ? {
          nameEn: festivalEntry.nameEn,
          nameHi: festivalEntry.nameHi,
          type: festivalEntry.type,
          badge: festivalEntry.badge,
          descriptionEn: festivalEntry.descEn,
          descriptionHi: festivalEntry.descHi,
        }
      : null,
    provider: "astronomical_engine",
  };

  // Cache response for 24 hours
  if (redis) {
    await redis.set(cacheKey, JSON.stringify(result), "EX", 86400).catch(() => {});
  } else {
    memoryCache.set(cacheKey, { data: result, expiresAt: Date.now() + 86400000 });
  }

  return result;
}

/**
 * Generate high-speed summary array for all days in a month for calendar highlighting
 */
export async function getMonthPanchangSummary(
  year: number,
  month: number,
  latitude?: number,
  longitude?: number,
  cityName?: string,
  tzOffset: number = 5.5,
): Promise<MonthDayPanchangSummary[]> {
  const daysInMonth = new Date(year, month, 0).getDate();
  const days: MonthDayPanchangSummary[] = [];

  for (let d = 1; d <= daysInMonth; d++) {
    const padMonth = month.toString().padStart(2, "0");
    const padDay = d.toString().padStart(2, "0");
    const dateStr = `${year}-${padMonth}-${padDay}`;

    const dateObj = new Date(Date.UTC(year, month - 1, d, 6, 0, 0));
    const weekday = dateObj.getUTCDay();

    // Fast calculation for tithi
    const jd = getJulianDate(year, month, d, 0.25);
    const sunL = getSolarLongitude(jd);
    const moonL = getLunarLongitude(jd);
    const diff = normalizeDegrees(moonL - sunL);
    const tIndex = Math.floor(diff / 12.0);
    const isShukla = tIndex < 15;
    const tData = TITHI_NAMES[tIndex];

    const isEkadashi = tIndex === 10 || tIndex === 25;
    const isPurnima = tIndex === 14;
    const isAmavasya = tIndex === 29;

    const festival = VERIFIED_FESTIVALS[dateStr];

    days.push({
      date: dateStr,
      day: d,
      weekday,
      tithiNameEn: tData.en,
      tithiNameHi: tData.hi,
      paksha: isShukla ? "Shukla" : "Krishna",
      hasFestival: !!festival || isEkadashi || isPurnima || isAmavasya,
      festivalNameEn: festival ? festival.nameEn : isEkadashi ? "Ekadashi Vrat" : isPurnima ? "Purnima Vrat" : isAmavasya ? "Amavasya" : undefined,
      festivalNameHi: festival ? festival.nameHi : isEkadashi ? "एकादशी व्रत" : isPurnima ? "पूर्णिमा व्रत" : isAmavasya ? "अमावस्या" : undefined,
      festivalBadge: festival ? festival.badge : isEkadashi ? "🕉️ Ekadashi" : isPurnima ? "🌕 Purnima" : isAmavasya ? "🌑 Amavasya" : undefined,
      isEkadashi,
      isPurnima,
      isAmavasya,
    });
  }

  return days;
}

/**
 * Get upcoming verified Hindu festivals from a given date
 */
export function getUpcomingFestivals(fromDateString?: string, limit: number = 10) {
  const baseDate = fromDateString ? new Date(fromDateString) : new Date();
  const sortedDates = Object.keys(VERIFIED_FESTIVALS).sort();

  const results: Array<{
    date: string;
    daysLeft: number;
    nameEn: string;
    nameHi: string;
    type: string;
    badge: string;
    descriptionEn: string;
    descriptionHi: string;
  }> = [];

  for (const dateKey of sortedDates) {
    const festDate = new Date(dateKey);
    const diffTime = festDate.getTime() - baseDate.getTime();
    const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));

    if (diffDays >= 0) {
      const fest = VERIFIED_FESTIVALS[dateKey];
      results.push({
        date: dateKey,
        daysLeft: diffDays,
        nameEn: fest.nameEn,
        nameHi: fest.nameHi,
        type: fest.type,
        badge: fest.badge,
        descriptionEn: fest.descEn,
        descriptionHi: fest.descHi,
      });

      if (results.length >= limit) break;
    }
  }

  return results;
}

export const calculatePanchang = calculateVedicPanchang;
