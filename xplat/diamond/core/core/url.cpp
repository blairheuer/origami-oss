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

#include "url.h"

#include <diamond/utils/string.h>
#include <folly/Uri.h>

namespace diamond {
static const std::string fileSchema{"file"};
static const std::string emptyString{};
static const std::vector<std::pair<std::string, std::string>> emptyVec{};

url::url(
    std::optional<folly::Uri> uri,
    std::optional<std::filesystem::path> path)
    : uri_(std::move(uri)), path_(std::move(path)) {}

std::optional<url> url::fromString(const std::string& str) noexcept {
  auto uri = folly::Uri::tryFromString(str);
  if (uri.hasError()) {
    return std::nullopt;
  }
  if (uri->scheme() == fileSchema) {
    return std::make_optional<url>(std::nullopt, str.substr(7));
  }
  return std::make_optional<url>(std::move(uri.value()), std::nullopt);
}

std::optional<url> url::fileWithPath(const std::string& str) noexcept {
  return std::make_optional<url>(std::nullopt, str);
}

std::optional<url> url::urlByAppendingPathComponent(
    const std::string& str) const noexcept {
  try {
    std::string s = string() + "/" + str;
    return url::fromString(s);
  } catch (const std::length_error&) {
    return std::nullopt;
  }
}

bool url::isFileURL() const {
  return path_.has_value();
}

bool url::schemeIsHttpLike(void) const {
  const auto& s = scheme();
  return s == "http" || s == "https";
}

const std::string url::string() const {
  if (uri_.has_value()) {
    return uri_->str();
  } else {
    return fileSchema + "://" + path();
  }
}

const std::string& url::scheme() const {
  if (uri_.has_value()) {
    return uri_->scheme();
  } else {
    return fileSchema;
  }
}

const std::string& url::username() const {
  if (uri_.has_value()) {
    return uri_->username();
  }
  return emptyString;
}

const std::string& url::password() const {
  if (uri_.has_value()) {
    return uri_->password();
  }
  return emptyString;
}

const std::string& url::host() const {
  if (uri_.has_value()) {
    return uri_->host();
  }
  return emptyString;
}

std::string url::hostname() const {
  if (uri_.has_value()) {
    return uri_->hostname();
  }
  return emptyString;
}

uint16_t url::port() const {
  if (uri_.has_value()) {
    return uri_->port();
  }
  return 0;
}

std::string url::path() const {
  if (uri_.has_value()) {
    return uri_->path();
  }
  return path_->lexically_normal().string();
}

const std::string& url::query() const {
  if (uri_.has_value()) {
    return uri_->query();
  }
  return emptyString;
}

const std::string& url::fragment() const {
  if (uri_.has_value()) {
    return uri_->fragment();
  }
  return emptyString;
}

std::string url::authority() const {
  if (uri_.has_value()) {
    return uri_->authority();
  }
  return emptyString;
}

const std::vector<std::pair<std::string, std::string>>& url::getQueryParams() {
  if (uri_.has_value()) {
    return uri_->getQueryParams();
  }
  return emptyVec;
}

std::string url::fileName() const {
  if (path_.has_value()) {
    return path_->filename();
  }
  return emptyString;
}

std::string url::fileExtension() const {
  if (path_.has_value()) {
    return path_->extension();
  }
  return emptyString;
}

bool url::operator==(const url& other) const {
  if (uri_.has_value() && other.uri_.has_value()) {
    return folly::uri_detail::as_tuple(*uri_) ==
        folly::uri_detail::as_tuple(*other.uri_);
  } else if (isFileURL() && other.isFileURL()) {
    return path_ == other.path();
  }
  return false;
}

size_t url::hash() const {
  if (uri_.has_value()) {
    return std::hash<folly::uri_detail::UriTuple>{}(
        folly::uri_detail::as_tuple(*uri_));
  }
  std::hash<std::string> hasher;
  return hasher(string());
}

std::ostream& operator<<(std::ostream& os, const url& v) {
  os << v.string();
  return os;
}
} // namespace diamond

size_t std::hash<diamond::url>::operator()(const diamond::url& url) const {
  return url.hash();
}
