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

#include "photo_library_patches.h"

#include <algorithm>
#include <optional>

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/PhotoAlbum.h>
#include <diamond/foundation/PhotoLibrary.h>
#include <diamond/foundation/PhotoLibraryAsset.h>
#include <diamond/foundation/editor_data.h>
#include <folly/MapUtil.h>

namespace diamond::engine {
#pragma mark - Enums

enum class Rank : uint8_t {
  Ascending = 0,
  Descending = 1,
  MIN = Ascending,
  MAX = Descending,
};

static std::vector<std::string> RankEnumStrings() {
  return {
      "Ascending",
      "Descending",
  };
}

enum class PhotoLibrarySortedBy : uint8_t {
  None = 0,
  CreationDate = 1,
  Size = 2,
  Duration = 3,
  MIN = None,
  MAX = Duration,
};

static std::vector<std::string> photoLibrarySortByStrings() {
  return {
      "None",
      "Creation Date",
      "Size",
      "Duration",
  };
}

enum class PhotoLibraryMediaType : uint8_t {
  All = 0,
  Image = 1,
  Video = 2,
  MIN = All,
  MAX = Video,
};

static std::vector<std::string> photoLibraryMediaTypeStrings() {
  return {
      "All",
      "Photos",
      "Videos",
  };
}

enum class PhotoAlbumsSortedBy : uint8_t {
  Name = 0,
  Count = 1,
  StartDate = 2,
  EndDate = 3,
  MIN = Name,
  MAX = EndDate,
};

static std::vector<std::string> photoAlbumsSortedByStrings() {
  return {
      "Name",
      "Count",
      "Start Date",
      "End Date",
  };
}

#pragma mark - PhotoLibraryPatch

const folly::F14FastSet<PatchObservedEvent>& PhotoLibraryPatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ClientPhotoLibrary,
  };
  return observedEvents;
}

static std::vector<PhotoLibraryAsset> _selectLibraryAssets(
    const PhotoLibrary& photoLibrary,
    const std::string album) {
  // If no album has been provided, then return all the available assets.
  if (album.empty()) {
    return photoLibrary.allAssets;
  }

  // If an album name is provided and does exist in the library, return all the
  // assets associated with it.
  auto photoLibraryAssets =
      folly::get_optional<std::optional>(photoLibrary.assetsByAlbum, album);
  if (photoLibraryAssets.has_value()) {
    return photoLibraryAssets.value();
  }

  // If the album name does not exist in the library then just return an empty
  // vector.
  return {};
}

static std::vector<PhotoLibraryAsset> _requestedLibraryAssets(
    const PhotoLibrary& photoLibrary,
    const PhotoLibrarySortedBy orderBy,
    const enum Rank rank,
    const PhotoLibraryMediaType mediaType,
    const std::string album) {
  std::vector<PhotoLibraryAsset> selectedAssets =
      _selectLibraryAssets(photoLibrary, album);
  std::vector<PhotoLibraryAsset> assets;

  switch (mediaType) {
    case PhotoLibraryMediaType::All:
      assets = std::move(selectedAssets);
      break;
    case PhotoLibraryMediaType::Image:
      std::copy_if(
          selectedAssets.begin(),
          selectedAssets.end(),
          back_inserter(assets),
          [](const PhotoLibraryAsset& asset) -> bool {
            return (asset.type == PhotoLibraryAssetType::IMAGE);
          });
      break;
    case PhotoLibraryMediaType::Video:
      std::copy_if(
          selectedAssets.begin(),
          selectedAssets.end(),
          back_inserter(assets),
          [](const PhotoLibraryAsset& asset) -> bool {
            return (asset.type == PhotoLibraryAssetType::VIDEO);
          });
      break;
  }

  switch (orderBy) {
    case PhotoLibrarySortedBy::None:
      break;
    case PhotoLibrarySortedBy::CreationDate:
      std::sort(
          assets.begin(),
          assets.end(),
          [rank](
              const PhotoLibraryAsset& a, const PhotoLibraryAsset& b) -> bool {
            return (rank == Rank::Ascending)
                ? (a.creationDate > b.creationDate)
                : (a.creationDate < b.creationDate);
          });
      break;
    case PhotoLibrarySortedBy::Size:
      std::sort(
          assets.begin(),
          assets.end(),
          [rank](
              const PhotoLibraryAsset& a, const PhotoLibraryAsset& b) -> bool {
            const Float sizeA = (a.naturalSize.x * a.naturalSize.y);
            const Float sizeB = (b.naturalSize.x * b.naturalSize.y);
            return (rank == Rank::Ascending) ? (sizeA > sizeB)
                                             : (sizeA < sizeB);
          });
      break;
    case PhotoLibrarySortedBy::Duration:
      std::sort(
          assets.begin(),
          assets.end(),
          [rank](
              const PhotoLibraryAsset& a, const PhotoLibraryAsset& b) -> bool {
            return (rank == Rank::Ascending) ? (a.duration > b.duration)
                                             : (a.duration < b.duration);
          });
      break;
  }

  if (assets.size() > LoopMaxCount) {
    assets.resize(LoopMaxCount);
  }

  return assets;
}

void PhotoLibraryPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const auto& photoLibrary = ctx.photoLibrary();
  ctx.writeLoop(Ports::Error, {!photoLibrary.authorized});

  const Loop& inputLoopAlbum = ctx.readLoop(Ports::Album);
  const Loop& inputLoopSort = ctx.readLoop(Ports::Sort);
  const Loop& inputLoopOrder = ctx.readLoop(Ports::Order);
  const Loop& inputLoopMediaType = ctx.readLoop(Ports::MediaType);

  // Note: We only consider the 0th loop index as this outputs loops based on
  // it.
  const LoopIndex loopIndex = 0;

  const std::string album = valueAtLoopIndex(inputLoopAlbum, loopIndex);
  const PhotoLibrarySortedBy orderBy = static_cast<PhotoLibrarySortedBy>(
      static_cast<Integer>(valueAtLoopIndex(inputLoopSort, loopIndex)));
  const enum Rank ranked = static_cast<enum Rank>(
      static_cast<Integer>(valueAtLoopIndex(inputLoopOrder, loopIndex)));
  const PhotoLibraryMediaType mediaType = static_cast<PhotoLibraryMediaType>(
      static_cast<Integer>(valueAtLoopIndex(inputLoopMediaType, loopIndex)));

  const std::vector<PhotoLibraryAsset> requestedAssets =
      _requestedLibraryAssets(photoLibrary, orderBy, ranked, mediaType, album);

  const auto size = requestedAssets.size();

  Loop photoLoop;
  photoLoop.reserve(size);
  Loop indexLoop;
  indexLoop.reserve(size);

  Integer i = 0;
  for (const PhotoLibraryAsset& photoAsset : requestedAssets) {
    photoLoop.emplace_back(Value::Image(photoAsset.identifier));
    indexLoop.emplace_back(i);
    i++;
  }

  ctx.writeLoop(Ports::Photos, std::move(photoLoop));
  ctx.writeLoop(Ports::Index, std::move(indexLoop));
}

Patch PhotoLibraryPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::PHOTO_LIBRARY,
      .name = "Photo Library",
      .prototype = "builtin.photoLibrary",
      .inputs =
          {
              Port{
                  .name = "Sort By",
                  .tag = Ports::Sort,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)PhotoLibrarySortedBy::CreationDate,
                  .editorData =
                      PortEditorData{
                          .enumOptions = photoLibrarySortByStrings(),
                      },
              },
              Port{
                  .name = "Order",
                  .tag = Ports::Order,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)Rank::Ascending,
                  .editorData =
                      PortEditorData{
                          .enumOptions = RankEnumStrings(),
                      },
              },
              Port{
                  .name = "Media Type",
                  .tag = Ports::MediaType,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)PhotoLibraryMediaType::All,
                  .editorData =
                      PortEditorData{
                          .enumOptions = photoLibraryMediaTypeStrings(),
                      },
              },
              Port{
                  .name = "Album",
                  .tag = Ports::Album,
                  .typeInfo = TypeInfo{Type::STRING},
                  .defaultValue = "",
              },
          },
      .outputs =
          {
              Port{
                  .name = "Index",
                  .tag = Ports::Index,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::LoopIndex},
              },
              Port{
                  .name = "Photo Media",
                  .tag = Ports::Photos,
                  .typeInfo = {Type::PHOTO_LIBRARY_ASSET},
                  .defaultValue = Value::PhotoLibraryAsset(IDInvalid),
              },
              Port{
                  .name = "Error",
                  .tag = Ports::Error,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryDevice,
                  },
          },
  };
};

#pragma mark - PhotoAlbumsPatch

const folly::F14FastSet<PatchObservedEvent>& PhotoAlbumsPatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ClientPhotoLibrary,
  };
  return observedEvents;
}

static std::vector<PhotoAlbum> _orderedAlbums(
    const PhotoLibrary& photoLibrary,
    const PhotoAlbumsSortedBy orderBy,
    const enum Rank rank) {
  std::vector<PhotoAlbum> albums = photoLibrary.albums;

  switch (orderBy) {
    case PhotoAlbumsSortedBy::Name:
      std::sort(
          albums.begin(),
          albums.end(),
          [rank](const PhotoAlbum& a, const PhotoAlbum& b) -> bool {
            return (rank == Rank::Ascending) ? (a.title > b.title)
                                             : (a.title < b.title);
          });
      break;
    case PhotoAlbumsSortedBy::Count:
      std::sort(
          albums.begin(),
          albums.end(),
          [rank](const PhotoAlbum& a, const PhotoAlbum& b) -> bool {
            return (rank == Rank::Ascending)
                ? (a.estimatedCount > b.estimatedCount)
                : (a.estimatedCount < b.estimatedCount);
          });
      break;
    case PhotoAlbumsSortedBy::StartDate:
      std::sort(
          albums.begin(),
          albums.end(),
          [rank](const PhotoAlbum& a, const PhotoAlbum& b) -> bool {
            return (rank == Rank::Ascending) ? (a.startDate > b.startDate)
                                             : (a.startDate < b.startDate);
          });
      break;
    case PhotoAlbumsSortedBy::EndDate:
      std::sort(
          albums.begin(),
          albums.end(),
          [rank](const PhotoAlbum& a, const PhotoAlbum& b) -> bool {
            return (rank == Rank::Ascending) ? (a.endDate > b.endDate)
                                             : (a.endDate < b.endDate);
          });
      break;
  }

  if (albums.size() > LoopMaxCount) {
    albums.resize(LoopMaxCount);
  }

  return albums;
}

void PhotoAlbumsPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const auto& photoLibrary = ctx.photoLibrary();
  ctx.writeLoop(Ports::Error, {!photoLibrary.authorized});

  const Loop& inputLoopSort = ctx.readLoop(Ports::Sort);
  const Loop& inputLoopOrder = ctx.readLoop(Ports::Order);

  // Note: We only consider the 0th loop index as this outputs loops based on
  // it.
  const LoopIndex loopIndex = 0;

  const PhotoAlbumsSortedBy orderBy = static_cast<PhotoAlbumsSortedBy>(
      static_cast<Integer>(valueAtLoopIndex(inputLoopSort, loopIndex)));
  const enum Rank ranked = static_cast<enum Rank>(
      static_cast<Integer>(valueAtLoopIndex(inputLoopOrder, loopIndex)));

  const std::vector<PhotoAlbum> orderedAlbums =
      _orderedAlbums(photoLibrary, orderBy, ranked);

  const auto size = orderedAlbums.size();

  Loop titleLoop;
  titleLoop.reserve(size);
  Loop countLoop;
  countLoop.reserve(size);
  Loop coverLoop;
  coverLoop.reserve(size);
  Loop indexLoop;
  indexLoop.reserve(size);

  Integer i = 0;
  for (const PhotoAlbum& album : orderedAlbums) {
    titleLoop.emplace_back(album.title);
    countLoop.emplace_back((Integer)album.estimatedCount);

    auto assets = folly::get_optional<std::optional>(
        photoLibrary.assetsByAlbum, album.title);
    if (assets.has_value() && !assets.value().empty()) {
      coverLoop.emplace_back(Value::Image(assets.value().front().identifier));
    } else {
      coverLoop.emplace_back(Value::Image(IDInvalid));
    }

    indexLoop.emplace_back(i);
    i++;
  }

  ctx.writeLoop(Ports::Albums, std::move(titleLoop));
  ctx.writeLoop(Ports::Preview, std::move(coverLoop));
  ctx.writeLoop(Ports::Count, std::move(countLoop));
  ctx.writeLoop(Ports::Index, std::move(indexLoop));
}

Patch PhotoAlbumsPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::PHOTO_ALBUMS,
      .name = "Photo Albums",
      .prototype = "builtin.photoAlbums",
      .inputs =
          {
              Port{
                  .name = "Sort By",
                  .tag = Ports::Sort,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)PhotoAlbumsSortedBy::Name,
                  .editorData =
                      PortEditorData{
                          .enumOptions = photoAlbumsSortedByStrings(),
                      },
              },
              Port{
                  .name = "Order",
                  .tag = Ports::Order,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)Rank::Ascending,
                  .editorData =
                      PortEditorData{
                          .enumOptions = RankEnumStrings(),
                      },
              },
          },
      .outputs =
          {
              Port{
                  .name = "Index",
                  .tag = Ports::Index,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::LoopIndex},
              },
              Port{
                  .name = "Title",
                  .tag = Ports::Albums,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
              },
              Port{
                  .name = "Cover Image",
                  .tag = Ports::Preview,
                  .typeInfo = {Type::IMAGE},
                  .defaultValue = Value::Image(IDInvalid),
              },
              Port{
                  .name = "Count",
                  .tag = Ports::Count,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = Integer(0),
              },
              Port{
                  .name = "Error",
                  .tag = Ports::Error,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryDevice,
                  },
          },
  };
};

#pragma mark - PhotoMediaInfoPatch

const folly::F14FastSet<PatchObservedEvent>&
PhotoMediaInfoPatch::observedEvents(void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ClientPhotoLibrary,
  };
  return observedEvents;
}

class ComparatorPhotoLibrary final {
 public:
  static struct _CompareIdentifierField {
    bool operator()(const diamond::engine::PhotoLibraryAsset& left, ID right) {
      return (left.identifier < right);
    }

    bool operator()(ID left, const diamond::engine::PhotoLibraryAsset& right) {
      return left < right.identifier;
    }
  } CompareIdentifierField;
};

void PhotoMediaInfoPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopAsset = ctx.readLoop(Ports::Asset);

  Loop outputLoopImage = ctx.copyOutputLoop(Ports::Image, inputLoopCount);
  Loop outputLoopVideo = ctx.copyOutputLoop(Ports::Video, inputLoopCount);
  Loop outputLoopNaturalSize =
      ctx.copyOutputLoop(Ports::NaturalSize, inputLoopCount);
  Loop outputLoopIsPlayable =
      ctx.copyOutputLoop(Ports::isPlayable, inputLoopCount);
  Loop outputLoopIsFavorite =
      ctx.copyOutputLoop(Ports::isFavorite, inputLoopCount);

  const auto& photoLibrary = ctx.photoLibrary();

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const ID assetID = valueAtLoopIndex(inputLoopAsset, loopIndex);

    // allAssets is orderded by identifier, so we can do a binary search here.
    const auto asset = std::lower_bound(
        photoLibrary.allAssets.begin(),
        photoLibrary.allAssets.end(),
        assetID,
        ComparatorPhotoLibrary::CompareIdentifierField);

    // Defaults that can be overridden by asset, if found
    ID imageID = IDInvalid;
    ID videoID = IDInvalid;
    FloatVec2 naturalSize = FloatVec2Zero;
    bool isPlayable = false;
    bool isFavorite = false;

    if (asset != photoLibrary.allAssets.end()) {
      switch (asset->type) {
        case PhotoLibraryAssetType::IMAGE:
          imageID = assetID;
          break;
        case PhotoLibraryAssetType::VIDEO:
          imageID = assetID; // you can still get an image (thumbnail) out of
                             // the video.
          videoID = assetID;
          isPlayable = true;
          break;
        default:
        case PhotoLibraryAssetType::UNKNOWN:
          // Keep default values
          break;
      }

      naturalSize = asset->naturalSize;
      isFavorite = asset->isFavorite;
    }

    outputLoopImage[loopIndex] = Value::Image(imageID);
    outputLoopVideo[loopIndex] = Value::Video(videoID);
    outputLoopNaturalSize[loopIndex] = Value(naturalSize);
    outputLoopIsPlayable[loopIndex] = Value(isPlayable);
    outputLoopIsFavorite[loopIndex] = Value(isFavorite);
  }

  ctx.writeLoop(Ports::Image, std::move(outputLoopImage));
  ctx.writeLoop(Ports::Video, std::move(outputLoopVideo));
  ctx.writeLoop(Ports::NaturalSize, std::move(outputLoopNaturalSize));
  ctx.writeLoop(Ports::isPlayable, std::move(outputLoopIsPlayable));
  ctx.writeLoop(Ports::isFavorite, std::move(outputLoopIsFavorite));
}

Patch PhotoMediaInfoPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::PHOTO_MEDIA_INFO,
      .name = "Photo Library Media",
      .prototype = "builtin.photoMediaInfo",
      .inputs =
          {
              Port{
                  .name = "Asset",
                  .tag = Ports::Asset,
                  .typeInfo = TypeInfo{Type::PHOTO_LIBRARY_ASSET},
                  .defaultValue = Value::PhotoLibraryAsset(IDInvalid),
              },
          },
      .outputs =
          {Port{
               .name = "Image",
               .tag = Ports::Image,
               .typeInfo = {Type::IMAGE},
               .defaultValue = Value::Image(IDInvalid),
           },
           Port{
               .name = "Video",
               .tag = Ports::Video,
               .typeInfo = {Type::VIDEO},
               .defaultValue = Value::Video(IDInvalid),
           },
           Port{
               .name = "Natural Size",
               .tag = Ports::NaturalSize,
               .typeInfo = {Type::VEC2, SubtypeFloat::Size},
               .defaultValue = FloatVec2{0, 0},
           },
           Port{
               .name = "isPlayable",
               .tag = Ports::isPlayable,
               .typeInfo = {Type::BOOLEAN},
               .defaultValue = false,
           },
           Port{
               .name = "isFavorite",
               .tag = Ports::isFavorite,
               .typeInfo = {Type::BOOLEAN},
               .defaultValue = false,
           }},
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryMedia,
                  },
          },
  };
}
} // namespace diamond::engine
