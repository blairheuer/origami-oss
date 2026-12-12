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

#include <filesystem>
#include <memory>
#include <optional>

#include <folly/Uri.h>
#if __OBJC__
#import <Foundation/Foundation.h>
#endif

namespace diamond {
/// A wrapper class on top of folly::Uri that adds a few convinence methods
/// and initializers.
class url {
 public:
  explicit url(
      std::optional<folly::Uri> uri,
      std::optional<std::filesystem::path> path);

  /// Creates and returns an url object with a provided url string. Returns
  /// nullptr if the url is malformed.
  static std::optional<url> fromString(const std::string& str) noexcept;

  /// Creates and returns a newly created url object as a file url with a
  /// specified path.
  static std::optional<url> fileWithPath(const std::string& str) noexcept;

  /// Creates a new url by appending  a path component to the original url.
  std::optional<url> urlByAppendingPathComponent(
      const std::string& str) const noexcept;

  /// Returns true if the url refers to a file resource.
  bool isFileURL() const;

  /// Returns whether the scheme is http-like, i.e. http or https.
  bool schemeIsHttpLike(void) const;

#if __OBJC__
  NSURL* nsurl() const;
#endif

  const std::string string() const;
  const std::string& scheme() const;
  const std::string& username() const;
  const std::string& password() const;
  const std::string& host() const;
  std::string hostname() const;
  uint16_t port() const;
  std::string path() const;
  const std::string& query() const;
  const std::string& fragment() const;
  std::string authority() const;
  const std::vector<std::pair<std::string, std::string>>& getQueryParams();
  std::string fileName() const;
  std::string fileExtension() const;

  bool operator==(const url& other) const;
  size_t hash() const;
  friend std::ostream& operator<<(std::ostream& s, const url& v);

 private:
  std::optional<folly::Uri> uri_;
  std::optional<std::filesystem::path> path_;
};
} // namespace diamond

namespace std {
template <>
struct hash<diamond::url> {
  size_t operator()(const diamond::url& url) const;
};
} // namespace std
