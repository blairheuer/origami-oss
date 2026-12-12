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
#include <tuple>

namespace diamond::engine::shortcut {
enum km {
  None = 0,
  Ctrl = (1 << 0),
  Opt = (1 << 1),
  Shift = (1 << 2),
  Cmd = (1 << 3),
};

static const std::string SHORTCUT_CMD_STRING = "\u2318";
static const std::string SHORTCUT_OPT_STRING = "\u2325";
static const std::string SHORTCUT_CTL_STRING = "\u2303";
static const std::string SHORTCUT_SHIFT_STRING = "\u21E7";

inline std::string keyModifierString(uint16_t modifier) {
  std::string result;
  if (modifier == km::None) {
    return result;
  }

  if (modifier & km::Ctrl) {
    result += SHORTCUT_CTL_STRING;
  }

  if (modifier & km::Opt) {
    result += SHORTCUT_OPT_STRING;
  }

  if (modifier & km::Shift) {
    result += SHORTCUT_SHIFT_STRING;
  }

  if (modifier & km::Cmd) {
    result += SHORTCUT_CMD_STRING;
  }
  return result;
}

inline std::string toString(std::string key, uint16_t modifier) {
  return keyModifierString(modifier) + key;
}

inline std::tuple<std::string, km> fromString(std::string str) {
  km modifier = km::None;

  std::size_t lastModifierIndex = 0;

  std::size_t cmdIndex = str.find(SHORTCUT_CMD_STRING);
  if (cmdIndex != std::string::npos) {
    modifier = (km)(modifier | km::Cmd);
    lastModifierIndex += SHORTCUT_CMD_STRING.size();
  }

  std::size_t ctrlIndex = str.find(SHORTCUT_CTL_STRING);
  if (ctrlIndex != std::string::npos) {
    modifier = (km)(modifier | km::Ctrl);
    lastModifierIndex += SHORTCUT_CTL_STRING.size();
  }

  std::size_t shiftIndex = str.find(SHORTCUT_SHIFT_STRING);
  if (shiftIndex != std::string::npos) {
    modifier = (km)(modifier | km::Shift);
    lastModifierIndex += SHORTCUT_SHIFT_STRING.size();
  }

  std::size_t optIndex = str.find(SHORTCUT_OPT_STRING);
  if (optIndex != std::string::npos) {
    modifier = (km)(modifier | km::Opt);
    lastModifierIndex += SHORTCUT_OPT_STRING.size();
  }

  auto key = str.substr(lastModifierIndex);
  std::transform(key.begin(), key.end(), key.begin(), ::tolower);

  return {key, modifier};
}

// Patch shortcuts
static const std::string ClassicAnimationShortcut =
    toString("C", shortcut::km::Opt);
static const std::string PopAnimationShortcut =
    shortcut::toString("A", shortcut::km::Opt);
static const std::string InteractionShortcut =
    shortcut::toString("I", shortcut::km::Opt);
static const std::string KeyboardPatchShortcut =
    shortcut::toString("K", shortcut::km::Opt);
static const std::string ANDShortcut = toString("A", km::Opt | km::Shift);
static const std::string EqualShortcut = toString("E", km::Opt);
static const std::string EqualsExactlyShortcut =
    toString("E", km::Opt | km::Shift);
static const std::string GreaterThanShortcut = toString(".", km::Opt);
static const std::string LessThanShortcut = toString(",", km::Opt);
static const std::string NOTShortcut = toString("N", km::Opt | km::Shift);
static const std::string ORShortcut = toString("O", km::Opt | km::Shift);
static const std::string SubstractionShortcut = toString("-", km::Opt);
static const std::string AdditionShortcut = toString("=", km::Opt);
static const std::string MultiplyShortcut = toString("8", km::Opt);
static const std::string DivideShortcut = toString("/", km::Opt);
static const std::string ModuloShortcut = toString("5", km::Opt);
static const std::string PowerShortcut = toString("6", km::Opt);
static const std::string DelayShortcut = toString("D", km::Opt);
static const std::string OptionPickerShortcut = toString("O", km::Opt);
static const std::string OptionSwitchShortcut =
    toString("I", km::Opt | km::Shift);
static const std::string ProgressShortcut = toString("R", km::Opt | km::Shift);
static const std::string ReverseProgressShortcut = toString("R", km::Opt);
static const std::string PulseShortcut = toString("U", km::Opt);
static const std::string SplitterShortcut = toString("X", km::Opt);
static const std::string SwitchShortcut = toString("S", km::Opt);
static const std::string TransitionShortcut = toString("T", km::Opt);
static const std::string JavascriptShortcut = toString("J", km::Opt);

static const std::string WirelessBroadcastHotkey = "W";
static const uint16_t WirelessBroadcastModifier = km::Opt;
static const std::string WirelessReceiverHotkey = "W";
static const uint16_t WirelessReceiverModifier = (km::Opt | km::Shift);
static const std::string WirelessBroadcasterShortcut =
    toString(WirelessBroadcastHotkey, WirelessBroadcastModifier);
static const std::string WirelessReceiverShortcut =
    toString(WirelessReceiverHotkey, WirelessReceiverModifier);

static const std::string ScrollShortcut = toString("Q", km::Opt);
static const std::string ScrollSettingsShortcut =
    toString("Q", km::Opt | km::Shift);

static const std::string CollapseLayersShortcut = toString("L", km::Opt);
} // namespace diamond::engine::shortcut
