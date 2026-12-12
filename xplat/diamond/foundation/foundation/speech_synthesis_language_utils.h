/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#pragma once

#include <string>

#include <diamond/foundation/speech_synthesis_info_generated.h>

namespace diamond::engine {

/// Returns the BCP 47 language code for the given SpeechSynthesisLanguage enum.
/// Returns an empty string for Default, which signals to use the system
/// default.
inline std::string languageCodeForSpeechSynthesisLanguage(
    SpeechSynthesisLanguage language) {
  switch (language) {
    case SpeechSynthesisLanguage::Default:
      return ""; // Empty means use system default
    case SpeechSynthesisLanguage::EnglishUS:
      return "en-US";
    case SpeechSynthesisLanguage::EnglishGB:
      return "en-GB";
    case SpeechSynthesisLanguage::EnglishAU:
      return "en-AU";
    case SpeechSynthesisLanguage::Spanish:
      return "es-ES";
    case SpeechSynthesisLanguage::SpanishMX:
      return "es-MX";
    case SpeechSynthesisLanguage::French:
      return "fr-FR";
    case SpeechSynthesisLanguage::FrenchCA:
      return "fr-CA";
    case SpeechSynthesisLanguage::German:
      return "de-DE";
    case SpeechSynthesisLanguage::Italian:
      return "it-IT";
    case SpeechSynthesisLanguage::Portuguese:
      return "pt-BR";
    case SpeechSynthesisLanguage::PortuguesePT:
      return "pt-PT";
    case SpeechSynthesisLanguage::Japanese:
      return "ja-JP";
    case SpeechSynthesisLanguage::Korean:
      return "ko-KR";
    case SpeechSynthesisLanguage::ChineseMandarin:
      return "zh-CN";
    case SpeechSynthesisLanguage::ChineseCantonese:
      return "zh-HK";
    case SpeechSynthesisLanguage::ChineseTW:
      return "zh-TW";
    case SpeechSynthesisLanguage::Arabic:
      return "ar-SA";
    case SpeechSynthesisLanguage::Hindi:
      return "hi-IN";
    case SpeechSynthesisLanguage::Russian:
      return "ru-RU";
    case SpeechSynthesisLanguage::Dutch:
      return "nl-NL";
    case SpeechSynthesisLanguage::Swedish:
      return "sv-SE";
    case SpeechSynthesisLanguage::Norwegian:
      return "nb-NO";
    case SpeechSynthesisLanguage::Danish:
      return "da-DK";
    case SpeechSynthesisLanguage::Finnish:
      return "fi-FI";
    case SpeechSynthesisLanguage::Polish:
      return "pl-PL";
    case SpeechSynthesisLanguage::Turkish:
      return "tr-TR";
    case SpeechSynthesisLanguage::Greek:
      return "el-GR";
    case SpeechSynthesisLanguage::Hebrew:
      return "he-IL";
    case SpeechSynthesisLanguage::Thai:
      return "th-TH";
    case SpeechSynthesisLanguage::Vietnamese:
      return "vi-VN";
    case SpeechSynthesisLanguage::Indonesian:
      return "id-ID";
    case SpeechSynthesisLanguage::Malay:
      return "ms-MY";
    case SpeechSynthesisLanguage::Czech:
      return "cs-CZ";
    case SpeechSynthesisLanguage::Romanian:
      return "ro-RO";
    case SpeechSynthesisLanguage::Hungarian:
      return "hu-HU";
    case SpeechSynthesisLanguage::Ukrainian:
      return "uk-UA";
    case SpeechSynthesisLanguage::Catalan:
      return "ca-ES";
    case SpeechSynthesisLanguage::Slovak:
      return "sk-SK";
    default:
      return ""; // Fallback to system default for unknown values
  }
}

/// Returns the display name for the given SpeechSynthesisLanguage enum.
/// This is useful for UI display purposes.
inline std::string displayNameForSpeechSynthesisLanguage(
    SpeechSynthesisLanguage language) {
  switch (language) {
    case SpeechSynthesisLanguage::Default:
      return "Default";
    case SpeechSynthesisLanguage::EnglishUS:
      return "English (US)";
    case SpeechSynthesisLanguage::EnglishGB:
      return "English (UK)";
    case SpeechSynthesisLanguage::EnglishAU:
      return "English (Australia)";
    case SpeechSynthesisLanguage::Spanish:
      return "Spanish (Spain)";
    case SpeechSynthesisLanguage::SpanishMX:
      return "Spanish (Mexico)";
    case SpeechSynthesisLanguage::French:
      return "French (France)";
    case SpeechSynthesisLanguage::FrenchCA:
      return "French (Canada)";
    case SpeechSynthesisLanguage::German:
      return "German";
    case SpeechSynthesisLanguage::Italian:
      return "Italian";
    case SpeechSynthesisLanguage::Portuguese:
      return "Portuguese (Brazil)";
    case SpeechSynthesisLanguage::PortuguesePT:
      return "Portuguese (Portugal)";
    case SpeechSynthesisLanguage::Japanese:
      return "Japanese";
    case SpeechSynthesisLanguage::Korean:
      return "Korean";
    case SpeechSynthesisLanguage::ChineseMandarin:
      return "Chinese (Mandarin)";
    case SpeechSynthesisLanguage::ChineseCantonese:
      return "Chinese (Cantonese)";
    case SpeechSynthesisLanguage::ChineseTW:
      return "Chinese (Taiwan)";
    case SpeechSynthesisLanguage::Arabic:
      return "Arabic";
    case SpeechSynthesisLanguage::Hindi:
      return "Hindi";
    case SpeechSynthesisLanguage::Russian:
      return "Russian";
    case SpeechSynthesisLanguage::Dutch:
      return "Dutch";
    case SpeechSynthesisLanguage::Swedish:
      return "Swedish";
    case SpeechSynthesisLanguage::Norwegian:
      return "Norwegian";
    case SpeechSynthesisLanguage::Danish:
      return "Danish";
    case SpeechSynthesisLanguage::Finnish:
      return "Finnish";
    case SpeechSynthesisLanguage::Polish:
      return "Polish";
    case SpeechSynthesisLanguage::Turkish:
      return "Turkish";
    case SpeechSynthesisLanguage::Greek:
      return "Greek";
    case SpeechSynthesisLanguage::Hebrew:
      return "Hebrew";
    case SpeechSynthesisLanguage::Thai:
      return "Thai";
    case SpeechSynthesisLanguage::Vietnamese:
      return "Vietnamese";
    case SpeechSynthesisLanguage::Indonesian:
      return "Indonesian";
    case SpeechSynthesisLanguage::Malay:
      return "Malay";
    case SpeechSynthesisLanguage::Czech:
      return "Czech";
    case SpeechSynthesisLanguage::Romanian:
      return "Romanian";
    case SpeechSynthesisLanguage::Hungarian:
      return "Hungarian";
    case SpeechSynthesisLanguage::Ukrainian:
      return "Ukrainian";
    case SpeechSynthesisLanguage::Catalan:
      return "Catalan";
    case SpeechSynthesisLanguage::Slovak:
      return "Slovak";
    default:
      return "Default";
  }
}

} // namespace diamond::engine
