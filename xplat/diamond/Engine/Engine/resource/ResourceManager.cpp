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

#include "ResourceManager.h"

#include <algorithm>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <iterator>
#include <sstream>
#include <string>
#include <vector>

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/DataFileResource.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/KeyframesResource.h>
#include <diamond/foundation/ScriptResource.h>
#include <diamond/foundation/SoundResource.h>
#include <diamond/foundation/VideoResource.h>
#include <folly/MapUtil.h>
#include <unistd.h>

namespace diamond::engine {
ResourceManager::ResourceManager(std::shared_ptr<const EngineConfig> config)
    : config_(std::move(config)) {};

void ResourceManager::addResource(
    const ID opaque,
    std::shared_ptr<const Resource> resource) {
  if (opaque) {
    resources_[opaque] = std::move(resource);
  } else {
    DEReportMustFix("Attempted to add resource with identifier 0.");
  }
}

void ResourceManager::removeResource(const ID opaque) {
  resources_.erase(opaque);
}

const std::shared_ptr<const Resource>& ResourceManager::getResource(
    const ID opaque) const {
  static const std::shared_ptr<const Resource> nullResource = nullptr;
  return folly::get_ref_default(resources_, opaque, nullResource);
}

const std::string& ResourceManager::getJavascriptScript(
    const ID opaque,
    std::string* outError) const {
  static std::string nullResult;

  const auto& resource = getResource(opaque);
  if (!resourceIsScript(resource)) {
    if (outError) {
      *outError =
          "ERROR: The JavaScript file for this patch could not be found.";
    }
    return nullResult;
  }

  return resourceAsScript(resource)->text();
}

std::ifstream ResourceManager::fileStreamForFile(
    std::shared_ptr<ResourceFile> file) const {
  const std::string& cacheFileName = file->cacheFileName;
  const std::string& cacheDirectory = config_->resourceCachePath();
  const std::string path = cacheDirectory + "/" + cacheFileName;
  std::ifstream input(path, std::istream::ate | std::istream::binary);
  return input;
}

bool ResourceManager::hasValidCacheDirectory() const {
  const std::string& cacheDirectory = config_->resourceCachePath();
  return cacheDirectory.length() > 0;
}

void ResourceManager::copyFileToCache(
    const std::string& filePath,
    const std::string& cacheFileName) const {
  namespace fs = std::filesystem;
  const std::string& cacheDirectory = config_->resourceCachePath();
  if (!cacheDirectory.empty()) {
    const std::string outputPath = cacheDirectory + "/" + cacheFileName;
    const auto copyOptions = fs::copy_options::overwrite_existing;
    try {
      fs::copy_file(filePath, outputPath, copyOptions);
    } catch (fs::filesystem_error& e) {
      DEReportWarning(
          "Could not copy %s to %s -> err:%s",
          filePath.c_str(),
          outputPath.c_str(),
          e.what());
    }
  }
}

bool ResourceManager::ensureDataInCacheForResourceFile(
    const std::shared_ptr<ResourceFile>& file) const {
  if (file == nullptr || file->type == ResourceFileType::INVALID) {
    return false;
  }

  // Determine the cache path.
  const std::string path = cachedFilePathForFile(file);

  // Check if the file exists.
  bool fileExists = (access(path.c_str(), R_OK) == 0);
  if (fileExists) {
    return true;
  }

  // File doesn't already exist and we have the data to write it, so make it so!
  const auto& data = file->data;
  if (data.empty()) {
    return false;
  }

  std::ofstream output(path, std::ios::out | std::ofstream::binary);
  output.write(reinterpret_cast<const char*>(data.data()), data.size());
  return true;
}

std::string ResourceManager::cachedFilePathForFile(
    const std::shared_ptr<ResourceFile>& file) const {
  if (file == nullptr) {
    return "";
  }

  // Determine the cache path.
  const std::string cacheFileName = file->cacheFileName;
  if (file->cacheFileName.length() == 0) {
    return "";
  }

  const std::string& cacheDirectory = config_->resourceCachePath();
  return cacheDirectory + "/" + cacheFileName;
}

UInteger ResourceManager::resourceFileSize(
    const std::shared_ptr<ResourceFile>& file) const {
  if (file == nullptr) {
    return 0;
  }

  // We grab the size from the cache, so make sure it is in there in the first
  // place.
  ensureDataInCacheForResourceFile(file);

  const Integer resourceSize = fileStreamForFile(file).tellg();
  if (resourceSize == -1) {
    std::cout << "Unable to determine size of resource. May indicate a bug!"
              << std::endl;
    return 0; // Return file size of 0 so the unsigned -1 won't become a signed
              // max float and cause problems.
  }

  return (UInteger)resourceSize;
}

// Returns whether the resource file was updated.
bool ResourceManager::ensureDataInMemoryForResourceFile(
    const std::shared_ptr<ResourceFile>& file) const {
  // Data is available, so we're good.
  if (!file->data.empty()) {
    return true;
  }

  // If no no config (and thus no cache path) or cacheFileName, then we cannot
  // load it, so just return as is.
  if (!config_ || file->cacheFileName.empty()) {
    std::cout << "Error: Couldn't load " << file->cacheFileName
              << " because config is not specified." << std::endl;
    return false;
  }

  // Determine the cache path and see how large the file is.
  const std::string cacheFileName = file->cacheFileName;
  std::ifstream input = fileStreamForFile(file);
  const std::ifstream::pos_type fileSize = input.tellg();

  // If no data, then just return as is.
  if (fileSize == -1) {
    std::cout << "Warning: Couldn't load " << file->cacheFileName
              << " because file is empty." << std::endl;
    return false;
  }

  // Load the data into the vector.
  std::vector<uint8_t> data;
  data.reserve((size_t)fileSize);
  input.seekg(0); // move back to start
  input.unsetf(std::ios::skipws);
  data.insert(
      data.begin(),
      std::istream_iterator<uint8_t>(input),
      std::istream_iterator<uint8_t>());

  // Update data and cacheFileName on the file.
  file->data = data;
  file->cacheFileName = cacheFileName;

  // Successfully loaded if we have data. Double checking just to be sure here.
  return !file->data.empty();
}

ResourceManager::ResourceIterable ResourceManager::resources(void) const {
  return ResourceIterable(resources_);
}

ResourceManager::ResourceMap::const_iterator ResourceManager::begin(
    void) const {
  return resources_.cbegin();
}

ResourceManager::ResourceMap::const_iterator ResourceManager::end(void) const {
  return resources_.cend();
}

std::string ResourceManager::uniqueResourceName(
    const std::string& fileName) const {
  bool exists = resourceExistsWithName(fileName);

  // Does not already exist as is, so use it.
  if (!exists) {
    return fileName;
  }

  size_t dotIndex = fileName.find_last_of('.');
  std::string name = fileName.substr(0, dotIndex);
  std::string extension = fileName.substr(dotIndex + 1, std::string::npos);

  // Try "<NAME> 2", "<NAME> 3", ... until you find a name that is unique.

  int number = 1;

  // Try to continue from last number, by taking everything after the last
  // space, converting it to a number, and using it if all of the characters
  // after the space contribute towards the number.
  size_t spaceIndex = name.find_last_of(' ');
  if (spaceIndex != std::string::npos) {
    size_t endOfNumberIndex;
    std::string possibleNumberString =
        name.substr(spaceIndex + 1, std::string::npos);
    int numberFromString = 0;
    try {
      // std::stoi can throw std::invalid_argument if no conversion could be
      // performed or std::out_of_range if the converted value would fall out of
      // the range of the result type
      numberFromString = std::stoi(possibleNumberString, &endOfNumberIndex);
    } catch (std::invalid_argument x) {
    } catch (std::out_of_range x) {
    }

    if (numberFromString > 0 &&
        spaceIndex + endOfNumberIndex + 1 == name.size()) {
      name = name.substr(0, spaceIndex);
      number = numberFromString;
    }
  }

  std::string uniqueName;
  const size_t nameLength = name.length();
  while (exists) {
    number++;

    // Build the suffix first (##.EXT) so we know how much space it takes up.
    std::ostringstream osSuffix;
    osSuffix << " " << number << "." << extension;
    std::string suffix = osSuffix.str();
    const size_t suffixLength = suffix.length();

    // Make sure adding the number doesn't exceed the filesystem name length.
    std::ostringstream os;
    if (nameLength + suffixLength > NAME_MAX) {
      os << name.substr(0, NAME_MAX - suffixLength);
    } else {
      os << name;
    }
    os << suffix;
    uniqueName = os.str();

    exists = resourceExistsWithName(uniqueName);
  }

  return uniqueName;
}

bool ResourceManager::resourceExistsWithName(const std::string& name) const {
  for (const auto& r : resources_) {
    if (fileNamesAreEqual(name, r.second->name())) {
      return true;
    }
  }
  return false;
}

// TODO(6510202): Use boost::locale::fold to compare instead of simple lowercase
// comparison, as this will not capture all cases where two filenames will
// collide, but it will capture the majority of them.
bool ResourceManager::fileNamesAreEqual(
    const std::string& a,
    const std::string& b) const {
  return std::equal(
      a.begin(), a.end(), b.begin(), b.end(), [](char aChar, char bChar) {
        return tolower(aChar) == tolower(bChar);
      });
}

#pragma mark - IPatchEvaluationContextResourceManager

std::string ResourceManager::urlCacheDirectory(void) const {
  return config_->resourceCachePath() + "/URLCache/";
}

bool ResourceManager::resourceExistsForID(const ID resourceID) const {
  return resources_.contains(resourceID);
}

const std::string& ResourceManager::fileNameForResourceID(
    const ID opaque) const {
  static std::string nullName;
  const auto& resource = getResource(opaque);
  if (!resource) {
    DEReportMustFix("Failed to get name for resource file.");
    return nullName;
  }
  return resource->file()->cacheFileName;
}

const std::vector<uint8_t>& ResourceManager::dataForResourceID(
    const ID opaque) const {
  static std::vector<uint8_t> nullData = {};
  const auto& resource = getResource(opaque);
  if (!resource) {
    DEReportMustFix(
        "Failed to ensure data in memory for resource file. Data will be empty.");
    return nullData;
  }
  if (!ensureDataInMemoryForResourceFile(resource->file())) {
    DEReportMustFix(
        "Failed to ensure data in memory for resource file. Data will be empty.");
  }
  return resource->file()->data;
}
} // namespace diamond::engine
