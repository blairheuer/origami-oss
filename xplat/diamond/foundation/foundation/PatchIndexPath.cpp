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

#include "PatchIndexPath.h"

#include <iomanip>
#include <ostream>
#include <sstream>
#include <utility>

#include <diamond/utils/hash.h>

namespace diamond::engine {
PatchIndexPath::PatchIndexPath(
    const PatchID patchID,
    const LoopIndex loopIndex) {
  storage_ = {PatchIDLoopIndex{patchID, loopIndex}};
}

PatchIndexPath::PatchIndexPath(const PatchIndexPath& other) // copy constructor
    = default;

PatchIndexPath::PatchIndexPath(PatchIndexPath&& other) noexcept
    : // move constructor
      storage_(std::move(other.storage_)) {}

PatchIndexPath& PatchIndexPath::operator=(
    const PatchIndexPath& other) // copy assignment
{
  if (this != &other) {
    storage_ = other.storage_;
  }
  return *this;
}

PatchIndexPath& PatchIndexPath::operator=(
    PatchIndexPath&& other) noexcept // move assignment
{
  std::swap(storage_, other.storage_);
  return *this;
}

PatchID PatchIndexPath::legacyPatchID(void) const {
  PatchID legacyPatchID = 0;
  for (const auto& element : storage_) {
    legacyPatchID ^= element.patchID;
  }
  return legacyPatchID;
}

LoopIndex PatchIndexPath::legacyLoopIndex(void) const {
  return lastLoopIndex();
}

PatchID PatchIndexPath::lastPatchID(void) const {
  return storage_.empty() ? 0 : storage_.back().patchID;
}

LoopIndex PatchIndexPath::lastLoopIndex(void) const {
  return storage_.empty() ? 0 : storage_.back().loopIndex;
}

PatchIndexPath PatchIndexPath::child(
    const PatchID patchID,
    const LoopIndex loopIndex) const {
  PatchIndexPath result;
  result.storage_ = storage_;
  result.storage_.emplace_back(PatchIDLoopIndex{patchID, loopIndex});
  return result;
}

std::optional<PatchIndexPath> PatchIndexPath::parent(void) const {
  if (storage_.empty()) {
    return std::nullopt;
  }

  PatchIndexPath result;
  if (storage_.size() > 1) {
    result.storage_ =
        PatchIndexPathStorage(storage_.begin(), storage_.end() - 1);
  }
  return result;
}

PatchIndexPath PatchIndexPath::withLastLoopIndex(
    const LoopIndex loopIndex) const {
  if (storage_.empty() || lastLoopIndex() == loopIndex) {
    return *this;
  }

  PatchIndexPath result = *this;
  result.storage_.back().loopIndex = loopIndex;
  return result;
}

size_t PatchIndexPath::depth(void) const {
  return storage_.size();
}

bool PatchIndexPath::empty(void) const {
  return storage_.empty();
}

void PatchIndexPath::enumerate(
    std::function<bool(
        const PatchID patchID,
        const LoopIndex loopIndex,
        const size_t depth)> eachFn) const {
  for (size_t idx = 0; idx < storage_.size(); ++idx) {
    const auto& pair = storage_.at(idx);
    if (!eachFn(pair.patchID, pair.loopIndex, idx)) {
      return;
    }
  }
}

size_t PatchIndexPath::hash() const {
  size_t hash = 0;
  for (const auto& pair : storage_) {
    diamond::hash_combine(hash, pair.patchID);
    diamond::hash_combine(hash, pair.loopIndex);
  }
  return hash;
}

bool PatchIndexPath::isDirectChildOf(
    const PatchIndexPath& potentialParent) const {
  const size_t potentialParentDepth = potentialParent.depth();

  // Only possible if depth is one more than the potential parent.
  if (depth() != potentialParentDepth + 1) {
    return false;
  }

  // Check storage from parent depth up to root.
  for (size_t idx = potentialParentDepth; idx > 0; --idx) {
    if (storage_.at(idx - 1) != potentialParent.storage_.at(idx - 1)) {
      return false;
    }
  }

  return true;
}

// This is similar to ==, but it is useful when you don't want to compare the
// loop index
bool PatchIndexPath::matchesParentAndPatchID(
    const PatchIndexPath& potentialParent,
    const PatchID patchID) const {
  return this->lastPatchID() == patchID &&
      this->isDirectChildOf(potentialParent);
}

bool PatchIndexPath::operator==(const PatchIndexPath& other) const {
  return storage_ == other.storage_;
}

bool PatchIndexPath::operator!=(const PatchIndexPath& other) const {
  return !(*this == other);
}

bool PatchIndexPath::operator<(const PatchIndexPath& other) const {
  return storage_ < other.storage_;
}

const PatchIndexPath& emptyPatchIndexPath(void) {
  static PatchIndexPath root = PatchIndexPath();
  return root;
}

#if PrintIndexPathAsHex
static std::string _hexStringFromID(const PatchID identifier) {
  uint32_t low = identifier & 0xffffffff;
  uint32_t high = (identifier >> 32) & 0xffffffff;

  std::stringstream stream;
  stream << std::setfill('0') << std::hex << low << "-" << std::hex << high;
  return stream.str();
}

#endif

static std::string _stringFromID(const PatchID identifier) {
#if PrintIndexPathAsHex
  return _hexStringFromID(identifier);
#else
  std::stringstream stream;
  stream << identifier;
  return stream.str();
#endif
}

std::string to_string(const PatchIndexPath& p) {
  std::stringstream ss;
  for (const auto& pair : p.storage_) {
    ss << _stringFromID(pair.patchID) << ":" << pair.loopIndex << "::";
  }
  return ss.str();
}

std::vector<std::string> split(
    const std::string& str,
    const std::string& delimiter) {
  std::vector<std::string> tokens;
  size_t start = 0;
  size_t end = str.find(delimiter);
  while (end != std::string::npos) {
    tokens.push_back(str.substr(start, end - start));
    start = end + delimiter.length();
    end = str.find(delimiter, start);
  }
  tokens.push_back(str.substr(start));
  return tokens;
}

PatchIndexPath from_string(const std::string& str) {
  PatchIndexPath path;
  auto elements = split(str, "::");

  for (const auto& element : elements) {
    if (!element.empty()) {
      size_t delimiterPos = element.find(':');
      if (delimiterPos != std::string::npos) {
        PatchID patchID = std::stoull(element.substr(0, delimiterPos));
        LoopIndex loopIndex = std::stoul(element.substr(delimiterPos + 1));
        path = path.child(patchID, loopIndex);
      }
    }
  }

  return path;
}

std::ostream& operator<<(std::ostream& os, const PatchIndexPath& p) {
  os << to_string(p);
  return os;
}
} // namespace diamond::engine

size_t std::hash<diamond::engine::PatchIndexPath>::operator()(
    const diamond::engine::PatchIndexPath& patchIndexPath) const {
  return patchIndexPath.hash();
}
