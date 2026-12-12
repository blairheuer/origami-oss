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

#include "flatbuffers_serializer.h"

#include <sstream>

#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/core/didentifier.h>
#include <diamond/core/map.h>
#include <diamond/foundation/DataFileResource.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/KeyframesResource.h>
#include <diamond/foundation/LottieResource.h>
#include <diamond/foundation/ScriptResource.h>
#include <diamond/foundation/SoundResource.h>
#include <diamond/foundation/VideoResource.h>
#include <diamond/foundation/flatbuffers_verifier.h>
#include <diamond/foundation/graph_generated.h>
#include <diamond/foundation/variables_generated.h>
#include <diamond/utils/string.h>
#include <folly/MapUtil.h>
#include <folly/container/F14Set.h>
#include "../composition/migration/CompositionMigrator.h"
#include "../resource/ResourceManager.h"

namespace diamond::engine {
/// Checks if the extension is supported by Origami.
static bool isValidExtension(const std::string& extension) {
  thread_local std::set<std::string> validExtensions = {
      // Images
      "jpg",
      "png",
      "gif",
      "jpeg",
      "tiff",
      "tif",
      "webp",
      // Videos
      "mp4",
      "mov",
      "m4v",
      // Sounds
      "mp3",
      "aif",
      "aiff",
      "wav",
      "m4a",
      // Data
      "json",
      "js",
      // Animations
      "kf",
      "lottie",
      "jlottie",
      // Effects
      "arexport",
      // 3D
      "dae",
      "usdz"};
  std::string ext = extension;
  std::transform(ext.begin(), ext.end(), ext.begin(), ::tolower);
  return validExtensions.find(ext) != validExtensions.end();
}

/// Gets the extension from a resource name.
/// If you need to validate that the extension is supported in Origami pass true
/// as the second parameter and if the extension is not supported the return ext
/// would be .unknown
static std::string extensionFromResourceName(
    const std::string& resourceName,
    const bool validate) {
  const std::string extension = string::file_extension(resourceName);
  if (isValidExtension(extension)) {
    return extension;
  } else if (validate) {
#if DEBUG
    DEReportMustFix("Unsupported extension. Did you just add a new file type?");
#endif
  }
  return "";
}

/// Helper method that returns the file name for the resource using the
/// identifier naming-scheme.
static std::string _resourceFileNameUsingID(
    const ID resourceID,
    const std::string& resourceName,
    const std::string extension,
    const ResourceFileType fileType) {
  // First we derive the cacheFileName from the resourceID, type and path
  // E.g
  // resourceID = 15512132751707973254
  // resourceName = "resources/Screen Shot 2020-06-08 at 3.55.18 PM.png"
  // for type MAIN -> "15512132751707973254.png"
  // for type BOOKMARK -> "15512132751707973254.bookmark"
  // for type PREVIEW -> "15512132751707973254.preview.png"
  std::stringstream stream;
  stream << resourceID;

  switch (fileType) {
    case ResourceFileType::MAIN: {
      if (!extension.empty()) {
        stream << "." << extension;
      }
    } break;
    case ResourceFileType::BOOKMARK:
      stream << ".bookmark";
      break;
    case ResourceFileType::PREVIEW:
      stream << ".preview.png";
      break;
    case ResourceFileType::INVALID:
    default:
      DEReportWarning("Unsupported resource file type to read from path.");
      return "";
  }
  return stream.str();
}

/// Helper to return the full path for a file name.
static inline std::string resourcePathForFileName(const std::string& fileName) {
  if (fileName.length() == 0) {
    return "";
  }
  return "resources/" + fileName;
}

static std::string resourcePathForReadingUsingID(
    const ID resourceID,
    const std::string& resourceName,
    const ResourceFileType fileType) {
  // Grab the file extension off of the resource name. As this is only for
  // reading, don't validate the extension.
  const std::string extension = extensionFromResourceName(resourceName, false);
  const std::string fileName =
      _resourceFileNameUsingID(resourceID, resourceName, extension, fileType);
  return resourcePathForFileName(fileName);
}

static std::string resourcePathForWritingUsingID(
    const ID resourceID,
    const std::string& resourceName,
    const ResourceFileType fileType) {
  // Grab the file extension off of the resource name with validations enabled,
  // to avoid issues with extra large extensions.
  const std::string extension = extensionFromResourceName(resourceName, true);
  const std::string fileName =
      _resourceFileNameUsingID(resourceID, resourceName, extension, fileType);
  return resourcePathForFileName(fileName);
}

/// Helper method that returns the file name for the resource using the name
/// naming-scheme.
static std::string resourceFileNameUsingName(
    const std::string& resourceName,
    const ResourceFileType fileType) {
  if (resourceName.length() == 0) {
    return "";
  }

  switch (fileType) {
    case ResourceFileType::MAIN: {
      return resourceName;
      case ResourceFileType::BOOKMARK:
        return resourceName + ".bookmark";
      case ResourceFileType::PREVIEW:
        return resourceName + ".preview.png";
      case ResourceFileType::INVALID:
      default:
        DEReportWarning("Unsupported resource file type to read from path.");
        return "";
    }
  }
}

/// Helper to get the resource path using the name-naming scheme.
static std::string resourcePathUsingName(
    const std::string& resourceName,
    const ResourceFileType fileType) {
  const std::string fileName =
      resourceFileNameUsingName(resourceName, fileType);
  return resourcePathForFileName(fileName);
}

std::optional<std::string> resourceSourcePath(
    const ResourceInfo& resourceInfo,
    const ResourceFileType fileType,
    const folly::F14FastMap<std::string, std::vector<uint8_t>>& serialized) {
  // First check using the new identifier-naming scheme.
  std::string path = resourcePathForReadingUsingID(
      resourceInfo.opaque, resourceInfo.name, fileType);
  auto it = serialized.find(path);
  if (it == serialized.end()) {
    // If not found using the new identifier-naming scheme, fallback to the
    // name-naming scheme.
    path = resourcePathUsingName(resourceInfo.name, fileType);
    it = serialized.find(path);
  }

  if (it == serialized.end()) {
    return std::nullopt;
  }

  return std::string(it->second.begin(), it->second.end());
}

std::string cacheFileNameForType(
    const ResourceInfo& resourceInfo,
    const ResourceFileType fileType) {
  // Cache reads/writes using the identifier naming-scheme.
  const std::string extension =
      extensionFromResourceName(resourceInfo.name, false);
  return _resourceFileNameUsingID(
      resourceInfo.opaque, resourceInfo.name, extension, fileType);
}

ResourceInfo resourceInfoForResource(
    const ID opaque,
    const std::shared_ptr<const Resource>& resource,
    const bool includeFilenames) {
  std::string filePath = "";
  std::string bookmarkPath = "";
  std::string previewPath = "";

  if (includeFilenames) {
    const auto& file = resource->file();
    if (file) {
      filePath = file->cacheFileName;
    }

    const auto& bookmark = resource->bookmark();
    if (bookmark) {
      bookmarkPath = bookmark->cacheFileName;
    }

    const auto& preview = resource->preview();
    if (preview) {
      previewPath = preview->cacheFileName;
    }
  }

  ResourceInfo reference = {
      .opaque = opaque,
      .resourceType = resource->type(),
      // Everything has a main file
      .name = resource->name(),
      .fileName = filePath,
      .bookmarkName = bookmarkPath,
      .previewName = previewPath,
  };

  // We don't need to send any actual data here
  switch (resource->type()) {
    case Type::IMAGE: {
      const auto& image = resourceAsImage(resource);
      reference.width = image->width();
      reference.height = image->height();
      reference.scale = image->scale();
      reference.imageFormat = image->format();
      break;
    }

    case Type::VIDEO: {
      const auto& video = resourceAsVideo(resource);
      reference.width = video->width();
      reference.height = video->height();
      reference.mediaContainer = video->container();
      reference.duration = video->duration();
      break;
    }

    case Type::SOUND: {
      const auto& sound = resourceAsSound(resource);
      reference.mediaContainer = sound->container();
      reference.duration = sound->duration();
      break;
    }

    case Type::KEYFRAMES: {
      const auto& keyframes = resourceAsKeyframes(resource);
      reference.width = keyframes->width();
      reference.height = keyframes->height();
      reference.duration = keyframes->duration();
      break;
    }

    case Type::LOTTIE_ANIMATION: {
      const auto& lottie = resourceAsLottie(resource);
      reference.width = lottie->width();
      reference.height = lottie->height();
      reference.duration = lottie->duration();
      break;
    }

    // Nothing extra to add for these resources
    case Type::SPARK_EFFECT:
    case Type::DATAFILE:
    case Type::SCRIPT:
    case Type::MODEL_3D:
      break;

    // Rest of Data types that are not resources
    case Type::FLOAT:
    case Type::VEC2:
    case Type::VEC3:
    case Type::VEC4:
    case Type::BOOLEAN:
    case Type::INTEGER:
    case Type::PATH:
    case Type::STRING:
    case Type::UNSTRUCTURED:
    case Type::DIMENSION:
    case Type::DIMENSION_VEC2:
    case Type::TEXT_ATTRIBUTES:
    case Type::SPACING:
    case Type::SPACING_VEC2:
    case Type::PHOTO_LIBRARY_ASSET:
    case Type::PATCH_INDEX_PATH:
    case Type::COLOR:
    default: {
      DEReportWarning("Unexpected type");
      break;
    }
  }

  return reference;
}

namespace serializerHelper {
inline folly::F14FastSet<ID> findAllUsedResourceIDInContainer(
    const Patch& container,
    const DValueMap& staticValues) {
  folly::F14FastSet<ID> result;
  for (const Port& input : container.inputs) {
    input.defaultValue.addReferencedResourceIDs(result);
  }
  for (const Port& output : container.outputs) {
    // Output ports can't have static values, so we only need to check the
    // default value
    output.defaultValue.addReferencedResourceIDs(result);
  }

  if (const auto libraryInfo = container.editorData.find("libraryInfo");
      libraryInfo != container.editorData.end()) {
    const diamond::engine::Unstructured::Map libraryInfoMap =
        libraryInfo->second.asMap();
    if (const auto exampleImages = libraryInfoMap.find("exampleImages");
        exampleImages != libraryInfoMap.end()) {
      const diamond::engine::Unstructured::Map exampleImagesMap =
          exampleImages->second.asMap();
      for (const auto& device : exampleImagesMap) {
        const diamond::engine::Unstructured::Array deviceExampleImagesArray =
            device.second.asArray();
        for (const diamond::engine::Unstructured& imageIdentifier :
             deviceExampleImagesArray) {
          result.insert(imageIdentifier.asId());
        }
      }
    }
  }

  // Recurse!
  for (const Patch& instance : container.subpatches) {
    for (const Port& input : instance.inputs) {
      input.defaultValue.addReferencedResourceIDs(result);
      // Input ports might have a static value set on them which refers to the
      // resource
      const auto& staticValueIt = staticValues.find(input.identifier);
      if (staticValueIt != staticValues.end()) {
        staticValueIt->second.addReferencedResourceIDs(result);
      }
    }
    for (const Port& output : instance.outputs) {
      // Output ports can't have static values, so we only need to check the
      // default value
      output.defaultValue.addReferencedResourceIDs(result);
    }

    // Resources that are stored as part of the "Rasterization" we need to still
    // mark them as being used.
    const auto rasterizedData = folly::get_default(
                                    instance.editorData,
                                    "rasterizedHierarchy",
                                    Unstructured::emptyMap())
                                    .asMap();
    const auto resourcesIdentifiers =
        folly::get_default(
            rasterizedData, "resourcesIdentifiers", Unstructured::emptyArray())
            .asArray();
    for (const auto& resourceID : resourcesIdentifiers) {
      result.insert(resourceID.asId());
    }
  }
  return result;
}
} // namespace serializerHelper

static dflatbuffers::Offset<PatchF> serializePatchWithValues(
    dflatbuffers::FlatBufferBuilder& _fbb,
    const Patch& object,
    std::vector<dflatbuffers::Offset<IDValue>>* flatValues,
    const DValueMap& mapVal) {
  // Inputs
  std::vector<dflatbuffers::Offset<PortF>> inputsFlatVector;
  inputsFlatVector.reserve(object.inputs.size());

  for (const auto& input : object.inputs) {
    if (flatValues != nullptr) {
      const auto& search = mapVal.find(input.identifier);
      if (search != mapVal.end() && search->second != input.defaultValue) {
        flatValues->emplace_back(
            CreateIDValue(_fbb, search->first, pack(_fbb, search->second)));
      }
    }
    inputsFlatVector.emplace_back(pack(_fbb, input));
  }
  auto inputsFlatBuffer =
      inputsFlatVector.size() ? _fbb.CreateVector(inputsFlatVector) : 0;

  // Outputs
  std::vector<dflatbuffers::Offset<PortF>> outputsFlatVector;
  outputsFlatVector.reserve(object.outputs.size());

  for (const auto& output : object.outputs) {
    // NOTE: We never persist values on output ports.
    outputsFlatVector.emplace_back(pack(_fbb, output));
  }
  auto outputsFlatBuffer =
      outputsFlatVector.size() ? _fbb.CreateVector(outputsFlatVector) : 0;

  // Subpatches
  std::vector<dflatbuffers::Offset<PatchF>> subpatchesFlatVector;
  subpatchesFlatVector.reserve(object.subpatches.size());

  std::set<PatchID> ephemeralPatches;

  for (const auto& subpatch : object.subpatches) {
    if (!subpatch.patchIsEphemeral) {
      subpatchesFlatVector.emplace_back(
          serializePatchWithValues(_fbb, subpatch, flatValues, mapVal));
    } else {
      ephemeralPatches.emplace(subpatch.identifier);
    }
  }

  auto subpatchesFlatBuffer =
      subpatchesFlatVector.size() ? _fbb.CreateVector(subpatchesFlatVector) : 0;

  // Layer Hierarchy
  auto layerHierarchy = ModelLayer(object.layerHierarchy, ephemeralPatches);
  auto layerHierarchyFlatBuffer = pack(_fbb, layerHierarchy);

  // Connections
  std::vector<dflatbuffers::Offset<ConnectionF>> connectionsFlatVector;
  connectionsFlatVector.reserve(object.connections.size());

  for (const auto& connection : object.connections) {
    connectionsFlatVector.emplace_back(pack(_fbb, connection));
  }
  auto connectionsFlatBuffer = connectionsFlatVector.size()
      ? _fbb.CreateVector(connectionsFlatVector)
      : 0;

  // Misc
  const auto prototypeFlatString = _fbb.CreateString(object.prototype);
  const auto nameFlatString = _fbb.CreateString(object.name);
  const auto editorDataFlatbuffer = pack(_fbb, object.editorData);

  return CreatePatchF(
      _fbb,
      object.identifier,
      object.builtin,
      prototypeFlatString,
      layerHierarchyFlatBuffer,
      nameFlatString,
      inputsFlatBuffer,
      outputsFlatBuffer,
      0,
      editorDataFlatbuffer,
      subpatchesFlatBuffer,
      connectionsFlatBuffer,
      object.kind,
      pack(_fbb, object.componentReference));
}

std::vector<uint8_t> FlatbuffersSerializer::serialize(
    const Patch& object,
    std::vector<dflatbuffers::Offset<IDValue>>* flatValues,
    const DValueMap& mapVal) const {
  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(serializePatchWithValues(builder, object, flatValues, mapVal));
  return std::vector<uint8_t>(
      builder.GetBufferPointer(),
      builder.GetBufferPointer() + builder.GetSize());
}

inline static void _writeResourceFileToPath(
    const std::shared_ptr<ResourceFile>& file,
    const std::string& path,
    const std::shared_ptr<ResourceManager>& resourceManager,
    folly::F14FastMap<std::string, std::vector<uint8_t>>& result) {
  if (file && file->type != ResourceFileType::INVALID) {
    const auto r = result.emplace(
        path,
        std::vector<uint8_t>(
            file->cacheFileName.begin(), file->cacheFileName.end()));
    const bool didInsert = r.second;
    if (didInsert) {
      // If this is the first time we visit this resource
      // make sure data is in the cache for saving.
      resourceManager->ensureDataInCacheForResourceFile(file);
    }
  }
}

inline static folly::F14FastMap<ID, ResourceInfo> _serializeResourcesWithIDs(
    const folly::F14FastSet<ID>& resourceIDs,
    const std::shared_ptr<ResourceManager>& resourceManager,
    folly::F14FastMap<std::string, std::vector<uint8_t>>& result) {
  folly::F14FastMap<ID, ResourceInfo> resources;
  resources.reserve(resourceIDs.size());

  // Enumerate used resources, add them to flatbuffer
  // resources that are not used get garbage collected
  for (const auto resourceID : resourceIDs) {
    const auto& resource = resourceManager->getResource(resourceID);
    // The resource must exist in the resource manager and its
    // name must be present for it to be a persistent resource
    if (!resource) {
      continue;
    }
    const auto& resourceName = resource->name();
    if (resourceName.length() == 0) {
      continue;
    }

    _writeResourceFileToPath(
        resource->file(),
        resourcePathForWritingUsingID(
            resourceID, resourceName, ResourceFileType::MAIN),
        resourceManager,
        result);
    _writeResourceFileToPath(
        resource->bookmark(),
        resourcePathForWritingUsingID(
            resourceID, resourceName, ResourceFileType::BOOKMARK),
        resourceManager,
        result);
    _writeResourceFileToPath(
        resource->preview(),
        resourcePathForWritingUsingID(
            resourceID, resourceName, ResourceFileType::PREVIEW),
        resourceManager,
        result);

    resources.emplace(
        resourceID,
        resourceInfoForResource(
            resourceID,
            resource,
            false // includeFullPaths
            ));
  }
  return resources;
}

template <class Type, class TypeF>
inline static dflatbuffers::Offset<
    dflatbuffers::Vector<dflatbuffers::Offset<TypeF>>>
_packVector(
    dflatbuffers::FlatBufferBuilder& builder,
    const std::vector<Type>& items) {
  if (items.empty()) {
    return 0;
  }

  std::vector<dflatbuffers::Offset<TypeF>> packed;
  packed.reserve(items.size());
  for (const auto& item : items) {
    packed.emplace_back(pack(builder, item));
  }
  if (packed.empty()) {
    return 0;
  }
  return builder.CreateVector(packed);
}

template <class Type, class TypeF>
inline static std::vector<Type> _unpackVector(
    const dflatbuffers::Vector<dflatbuffers::Offset<TypeF>>* items) {
  std::vector<Type> unpacked;
  if (items) {
    unpacked.reserve(items->size());
    for (dflatbuffers::uoffset_t i = 0; i < items->size(); ++i) {
      unpacked.emplace_back(unpack(items->Get(i)));
    }
  }
  return unpacked;
}

/// This store a modified version of the ExternalComponent to take out any
/// dependencies recursively and stick them into the storedExternalComponents
/// map instead. Those will also be deflated such that none of them contain
/// direct dependencies. Instead the ExternalComponent will have
/// directDependencyComponentReferences populated with component references for
/// direct dependencies so that it can later be inflated to contain the direct
/// dependencies recursively. The processFn will also be called on each
/// ExternalComponent and deflated dependency.
static bool deflateExternalComponent(
    const diamond::engine::ComponentReference& componentReference,
    ExternalComponent externalComponent,
    folly::F14FastMap<ComponentReference, ExternalComponent>&
        storedExternalComponents,
    std::function<void(ExternalComponent&)> processFn) {
  // If we have already processed this component, then just return as we already
  // have a deflated copy of it (and all its recursive dependencies).
  if (storedExternalComponents.contains(componentReference)) {
    return true;
  }

  // Pull out each dependency and store a deflated version of it (and
  // recursively all of its dependencies) and then store the component
  // reference on this ExternalComponent to be able to inflate later.
  folly::F14FastSet<ComponentReference> directDependencyComponentReferences;
  directDependencyComponentReferences.reserve(
      externalComponent.directDependencies.size());
  for (auto& [_, directDependency] : externalComponent.directDependencies) {
    const auto& directDependencyComponentReference =
        directDependency.container.patch.componentReference;
    if (directDependencyComponentReference.isEmpty()) {
      DEReportMustFix(
          "Unable to deflate direct dependency with prototype %s because it has no component reference.",
          directDependency.container.patch.prototype.c_str());
      return false;
    }

    const bool recursiveSuccess = deflateExternalComponent(
        directDependencyComponentReference,
        directDependency,
        storedExternalComponents,
        processFn);

    if (!recursiveSuccess) {
      DEReportMustFix(
          "Unable to deflate external component with prototype %s because it had a direct dependency without a component reference.",
          directDependency.container.patch.prototype.c_str());
      return false;
    }

    // Store the reference so that we know how to inflate this external
    // component.
    directDependencyComponentReferences.emplace(
        directDependencyComponentReference);
  }

  // Store the references so that we will know how to inflate this external
  // component.
  externalComponent.directDependencyComponentReferences =
      std::move(directDependencyComponentReferences);

  // Be sure to call process function on every component we successfully visit.
  processFn(externalComponent);

  // Store this deflated component.
  storedExternalComponents[componentReference] = std::move(externalComponent);
  return true;
}

/// This will a ExternalComponent for the reference with all direct dependencies
/// referenced in directDependencyComponentReferences replaced with
/// inflated versions of those in directDependencies. We should only inflate
/// an ExternalComponent or dependency once as we will store inflated versions
/// and reuse that one before inflating from the deflated stored versions, as
/// that is done recursively. We also call the processFn on every inflated
/// ExternalComponent and dependency.
static ExternalComponent inflateExternalComponent(
    const diamond::engine::ComponentReference& externalComponentReference,
    const folly::F14FastMap<ComponentReference, ExternalComponent>&
        storedExternalComponents,
    folly::F14FastMap<ComponentReference, ExternalComponent>&
        inflatedExternalComponents,
    std::function<void(ExternalComponent&)> processFn) {
  // Bail if the component reference is empty because we will never find it.
  if (externalComponentReference.isEmpty()) {
    DEReportMustFix(
        "Uh-oh, we tried to inflate an external component with an empty component reference! This is not good!");
    return {};
  }

  // If we have already inflated this external component, then return it.
  if (auto it = inflatedExternalComponents.find(externalComponentReference);
      it != inflatedExternalComponents.end()) {
    return it->second;
  }

  // Find the deflated stored version to inflate.
  const auto* storedExternalComponent =
      folly::get_ptr(storedExternalComponents, externalComponentReference);
  if (!storedExternalComponent) {
    DEReportMustFix(
        "Uh-oh, we couldn't find this external component to inflate! This is not good!");
    return {};
  }

  // Get a copy to modify.
  ExternalComponent externalComponent = *storedExternalComponent;

  // Be sure to call process function on every component we visit.
  processFn(externalComponent);

  // Get an inflated copy of every dependency which will do this recursively.
  diamond::map<std::string, diamond::engine::ExternalComponent>
      directDependencies;
  diamond::map_reserve(
      directDependencies,
      externalComponent.directDependencyComponentReferences.size());
  for (const auto& directDependencyComponentReference :
       externalComponent.directDependencyComponentReferences) {
    auto directDependency = inflateExternalComponent(
        directDependencyComponentReference,
        storedExternalComponents,
        inflatedExternalComponents,
        processFn);

    // If this didn't return the actual dependency, the do not include it.
    // This will report above if it wasn't found and just returned an empty
    // external component.
    if (directDependency.container.patch.componentReference !=
        directDependencyComponentReference) {
      continue;
    }

    directDependencies[directDependency.container.patch.prototype] =
        std::move(directDependency);
  }
  externalComponent.directDependencies = std::move(directDependencies);

  // Clear the references out because we have inflated it.
  externalComponent.directDependencyComponentReferences.clear();

  // Store a copy of the inflated version for any other references to this
  // external component.
  inflatedExternalComponents[externalComponentReference] = externalComponent;

  return externalComponent;
}

folly::F14FastMap<std::string, std::vector<uint8_t>>
FlatbuffersSerializer::serialize(
    const std::shared_ptr<Composition>& composition,
    const std::shared_ptr<ResourceManager>& resourceManager) const {
  folly::F14FastMap<std::string, std::vector<uint8_t>> result;
  dflatbuffers::FlatBufferBuilder builder;

  const DValueMap& rootAndDocumentComponentValuesByPort = composition->values();

  // Root (patch, values, and resources)
  dflatbuffers::Offset<diamond::engine::PatchF> fOffsetRootPatch = 0;
  dflatbuffers::Offset<diamond::engine::MapIDValue> fOffsetRootValues = 0;
  dflatbuffers::Offset<dflatbuffers::Vector<
      dflatbuffers::Offset<diamond::engine::ResourceInfoF>>>
      fOffsetRootResources = 0;
  {
    const Patch& rootPatch = *(composition->rootPatch());

    // Patch
    std::vector<dflatbuffers::Offset<IDValue>> idValueMapVector;
    fOffsetRootPatch = serializePatchWithValues(
        builder,
        rootPatch,
        &idValueMapVector,
        rootAndDocumentComponentValuesByPort);

    // Values
    fOffsetRootValues = CreateMapIDValue(
        builder, builder.CreateVectorOfSortedTables(&idValueMapVector));

    // Resources
    const auto usedResourceIDsForRoot =
        serializerHelper::findAllUsedResourceIDInContainer(
            rootPatch, rootAndDocumentComponentValuesByPort);
    if (!usedResourceIDsForRoot.empty()) {
      const auto rootResourceInfos = _serializeResourcesWithIDs(
          usedResourceIDsForRoot, resourceManager, result);

      std::vector<dflatbuffers::Offset<ResourceInfoF>> packedResources;
      packedResources.reserve(rootResourceInfos.size());
      for (const auto& [_, resourceInfo] : rootResourceInfos) {
        packedResources.emplace_back(pack(builder, resourceInfo));
      }

      if (!packedResources.empty()) {
        fOffsetRootResources = builder.CreateVector(packedResources);
      }
    }
  }

  // Document Components
  dflatbuffers::Offset<MapStringComponentAndValues> fOffsetDocumentComponents =
      0;
  if (const auto& documentComponents = composition->documentComponents();
      !documentComponents.empty()) {
    std::vector<dflatbuffers::Offset<StringComponentAndValues>>
        documentComponentsMapVector;
    documentComponentsMapVector.reserve(documentComponents.size());

    for (const auto& [prototype, documentComponent] : documentComponents) {
      dflatbuffers::Offset<diamond::engine::PatchF> fOffsetComponentPatch = 0;
      dflatbuffers::Offset<diamond::engine::MapIDValue> fOffsetComponentValues =
          0;
      dflatbuffers::Offset<diamond::engine::MapIDResourceInfo>
          fOffsetComponentResources = 0;

      std::vector<dflatbuffers::Offset<IDValue>> componentIdValueMapVector;

      // Patch
      // This should use the values from the document component instead of the
      // composition eventually.
      const diamond::engine::Patch& container = documentComponent.patch;
      fOffsetComponentPatch = serializePatchWithValues(
          builder,
          container,
          &componentIdValueMapVector,
          rootAndDocumentComponentValuesByPort);

      // Values
      fOffsetComponentValues = CreateMapIDValue(
          builder,
          builder.CreateVectorOfSortedTables(&componentIdValueMapVector));

      // Resources
      // This should use the resources from the document component instead of
      // the composition eventually.
      const auto usedResourceIDs =
          serializerHelper::findAllUsedResourceIDInContainer(
              container, rootAndDocumentComponentValuesByPort);
      if (!usedResourceIDs.empty()) {
        const auto usedResources = _serializeResourcesWithIDs(
            usedResourceIDs, resourceManager, result);

        std::vector<dflatbuffers::Offset<IDResourceInfo>> packedResources;
        packedResources.reserve(usedResources.size());
        for (const auto& [_, resourceInfo] : usedResources) {
          packedResources.emplace_back(CreateIDResourceInfo(
              builder, resourceInfo.opaque, pack(builder, resourceInfo)));
        }

        if (!packedResources.empty()) {
          fOffsetComponentResources = CreateMapIDResourceInfo(
              builder, builder.CreateVectorOfSortedTables(&packedResources));
        }
      }

      documentComponentsMapVector.emplace_back(CreateStringComponentAndValues(
          builder,
          builder.CreateString(prototype),
          CreateComponentAndValuesF(
              builder,
              fOffsetComponentPatch,
              fOffsetComponentValues,
              fOffsetComponentResources)));
    }
    fOffsetDocumentComponents = CreateMapStringComponentAndValues(
        builder,
        builder.CreateVectorOfSortedTables(&documentComponentsMapVector));
  }

  // External components
  dflatbuffers::Offset<diamond::engine::MapStringExternalComponent>
      fOffsetCachedExternalComponents = 0;
  dflatbuffers::Offset<dflatbuffers::Vector<
      dflatbuffers::Offset<diamond::engine::ExternalComponentF>>>
      fOffsetExternalComponents = 0;
  dflatbuffers::Offset<dflatbuffers::Vector<
      dflatbuffers::Offset<diamond::engine::ComponentReferenceF>>>
      fOffsetDirectExternalComponentReferences = 0;
  if (const auto& externalComponents = composition->externalComponents();
      !externalComponents.empty()) {
    diamond::map<std::string, ExternalComponent> externalComponentsToSerialize =
        externalComponents;
    // If we fail to deflate any of the external components, we will copy them
    // here to serialize the old way.
    diamond::map<std::string, ExternalComponent>
        externalComponentsToSerializeWithoutDeflation = {};

    const auto processFn = [&resourceManager,
                            &result](ExternalComponent& externalComponent) {
      const auto usedResourceIDs =
          serializerHelper::findAllUsedResourceIDInContainer(
              externalComponent.container.patch,
              externalComponent.container.values);
      const auto usedResources =
          _serializeResourcesWithIDs(usedResourceIDs, resourceManager, result);
      externalComponent.container.resources = usedResources;
    };

    // Process each external component, deflating and pulling out
    // dependencies.
    folly::F14FastMap<ComponentReference, ExternalComponent>
        deflatedExternalComponents;
    deflatedExternalComponents.reserve(externalComponentsToSerialize.size());
    folly::F14FastSet<ComponentReference> directExternalComponentReferences;
    directExternalComponentReferences.reserve(
        externalComponentsToSerialize.size());
    for (auto& [prototype, externalComponent] : externalComponentsToSerialize) {
      bool deflateSuccess = false;
      const auto& componentReference =
          externalComponent.container.patch.componentReference;
      if (!componentReference.isEmpty()) {
        deflateSuccess = deflateExternalComponent(
            componentReference,
            externalComponent,
            deflatedExternalComponents,
            processFn);
        if (deflateSuccess) {
          directExternalComponentReferences.emplace(componentReference);
        } else {
          DEReportMustFix(
              "Unable to deflate external component with prototype %s because it or a direct dependency did not have a component reference.",
              externalComponent.container.patch.prototype.c_str());
        }
      }
      if (!deflateSuccess) {
        // We couldn't deflate this external component, so we will store it the
        // old way.
        externalComponentsToSerializeWithoutDeflation[prototype] =
            externalComponent;
      }
    }

    // If we have any deflated external components (which we must have had),
    // then pack them for storage.
    if (!deflatedExternalComponents.empty()) {
      std::vector<dflatbuffers::Offset<ExternalComponentF>>
          packedExternalComponents;
      packedExternalComponents.reserve(deflatedExternalComponents.size());
      for (auto& [_, deflatedExternalComponent] : deflatedExternalComponents) {
        // We know this component is deflated, so remove the direct dependencies
        // before storing it.
        deflatedExternalComponent.directDependencies.clear();

        packedExternalComponents.emplace_back(
            pack(builder, deflatedExternalComponent));
      }
      if (!packedExternalComponents.empty()) {
        fOffsetExternalComponents =
            builder.CreateVector(packedExternalComponents);
      }
    }

    // If we had any direct external components (which we must have had), then
    // pack them for storage.
    if (!directExternalComponentReferences.empty()) {
      std::vector<dflatbuffers::Offset<ComponentReferenceF>>
          packedDirectExternalComponentReferences;
      packedDirectExternalComponentReferences.reserve(
          directExternalComponentReferences.size());
      for (auto& directExternalComponentReference :
           directExternalComponentReferences) {
        packedDirectExternalComponentReferences.emplace_back(
            pack(builder, directExternalComponentReference));
      }
      if (!packedDirectExternalComponentReferences.empty()) {
        fOffsetDirectExternalComponentReferences =
            builder.CreateVector(packedDirectExternalComponentReferences);
      }
    }

    // If we couldn't deflate any external components, store them the old way
    // here.
    if (!externalComponentsToSerializeWithoutDeflation.empty()) {
      for (auto& [_, externalComponent] :
           externalComponentsToSerializeWithoutDeflation) {
        enumerateExternalComponentAndAllDependencies(
            externalComponent, processFn);
      }
      fOffsetCachedExternalComponents =
          pack(builder, externalComponentsToSerializeWithoutDeflation);
    }
  }

  // Variable Value Items
  auto fOffsetVariableValueItems =
      _packVector<VariableValueItem, VariableValueItemF>(
          builder, composition->getVariableValueItems());

  dflatbuffers::Offset<OrigamiFile> origamiFile = CreateOrigamiFile(
      builder,
      OrigamiFileVersionOldestThatCanOpenThisFile,
      OrigamiFileVersionCurrent,
      fOffsetRootResources,
      fOffsetRootValues,
      fOffsetRootPatch,
      builder.CreateString(composition->fileId()),
      pack(builder, composition->styleLibrary()),
      fOffsetVariableValueItems,
      pack(builder, composition->getMetadata()),
      fOffsetDocumentComponents,
      fOffsetCachedExternalComponents,
      builder.CreateString(
          static_cast<const std::string&>(composition->componentSourceUUID())),
      fOffsetExternalComponents,
      fOffsetDirectExternalComponentReferences);
  FinishOrigamiFileBuffer(builder, origamiFile);

  result["graph"] = std::vector<uint8_t>(
      builder.GetBufferPointer(),
      builder.GetBufferPointer() + builder.GetSize());
  return result;
}

static Array<Patch> subpatchesWithInferredKind(Array<Patch> subpatches) {
  if (subpatches.empty()) {
    return subpatches;
  }

  return subpatches.map([](const Patch& instance) {
    auto result = instance;
    result.kind = instance.subpatches.empty() ? PatchKind::BUILTIN_INSTANCE
                                              : PatchKind::COMPONENT_INSTANCE;
    result.subpatches = subpatchesWithInferredKind(instance.subpatches);
    return result;
  });
}

static void setInferredPatchKindsInContainer(
    Patch& container,
    PatchKind kindForContainer) {
  container.kind = kindForContainer;
  container.subpatches = subpatchesWithInferredKind(container.subpatches);
}

static void setFilenamesOnResourceInfos(
    folly::F14FastMap<ID, ResourceInfo>& resourceInfos,
    const folly::F14FastMap<std::string, std::vector<uint8_t>>& serialized) {
  for (auto& refIt : resourceInfos) {
    ResourceInfo& resourceInfo = refIt.second;

    // Only matters if there is a main source file for this resource,
    // otherwise skip.
    if (resourceSourcePath(resourceInfo, ResourceFileType::MAIN, serialized)) {
      // Main
      resourceInfo.fileName =
          cacheFileNameForType(resourceInfo, ResourceFileType::MAIN);

      // Bookmark, if present
      if (resourceSourcePath(
              resourceInfo, ResourceFileType::BOOKMARK, serialized)) {
        resourceInfo.bookmarkName =
            cacheFileNameForType(resourceInfo, ResourceFileType::BOOKMARK);
      }

      // Preview, if present
      if (resourceSourcePath(
              resourceInfo, ResourceFileType::PREVIEW, serialized)) {
        resourceInfo.previewName =
            cacheFileNameForType(resourceInfo, ResourceFileType::PREVIEW);
      }
    }
  }
}

static std::string _fileTooOldErrorDescription(
    const uint32_t fileFormatVersion) {
  std::string origamiVersionToUse = "";
  if (fileFormatVersion <
      to_underlying(
          diamond::engine::OrigamiFileVersion::AddedUnstructuredBooleanType)) {
    origamiVersionToUse = "204";
  }

  if (origamiVersionToUse.empty()) {
    return "Open using an older Origami version to update this file.";
  } else {
    return "Open using Origami v" + origamiVersionToUse +
        " to update this file.";
  }
}

bool FlatbuffersSerializer::deserialize(
    const std::vector<uint8_t>& serialized,
    Patch& result) const {
  auto verifier = dflatbuffers::OrigamiVerifier(
      (const uint8_t*)serialized.data(), serialized.size());
  // Check the integrity of the buffer.
  // This is mostly helpful if the pasteboard comes from an earlier version of
  // Studio that uses msgpack
  if (verifier.VerifyBuffer<diamond::engine::PatchF>()) {
    result = unpack(
        dflatbuffers::GetRoot<diamond::engine::PatchF>(serialized.data()));
    PatchKind kindForRoot = (result.inputs.empty() && result.outputs.empty())
        ? PatchKind::ROOT
        : PatchKind::COMPONENT;
    setInferredPatchKindsInContainer(result, kindForRoot);
    return true;
  }
  return false;
}

bool FlatbuffersSerializer::deserialize(
    const folly::F14FastMap<std::string, std::vector<uint8_t>>& serialized,
    const std::shared_ptr<ResourceManager>& parentResourceManager,
    CompositionPtr& result,
    DValueMap& rootValues,
    folly::F14FastMap<ID, ResourceInfo>& rootResources,
    uint32_t& readFileVersion,
    uint32_t& readFileCompatibilityVersion,
    ErrorCode& errCode,
    std::string& errorDescription,
    std::string& errorTitle,
    std::string& errorRecoveryURL) const {
  errCode = ErrorCode::NoErr;

  // Only serializing one thing now, not serializing e.g. included patches.
  auto it = serialized.find("graph");

  if (it == serialized.end()) {
    errCode = ErrorCode::CouldNotReadGraph;
    errorDescription = "graph file is not present";
    return false;
  }

  const std::vector<uint8_t>& serializedGraph = it->second;

  const unsigned char* bufferGraph = serializedGraph.data();

  // Check if it's valid flatbuffer data
  auto verifier =
      dflatbuffers::OrigamiVerifier(bufferGraph, serializedGraph.size());
  if (!VerifyOrigamiFileBuffer(verifier)) {
    errCode = ErrorCode::CouldNotReadGraph;
    errorDescription = "Corrupted file.";
    // The buffer is not valid. Probably the data is corrupted
    return false;
  }

  // Check that it has a file identifier and thus is new enough for us to
  // read.
  if (!OrigamiFileBufferHasIdentifier(bufferGraph)) {
    errCode = ErrorCode::FormatTooOld;
    errorDescription =
        "File too old. Use an older Origami version to open this file.";
    return false;
  }

  // At this point we feel good about the data so we can proceed
  const OrigamiFile* origamiFile = GetOrigamiFile(bufferGraph);
  CompositionPtr composition = std::make_shared<Composition>();

  std::string fileId;
  if (origamiFile->identifier() == NULL ||
      origamiFile->identifier()->str().empty()) {
    fileId = std::to_string(DIdentifierCreate());
  } else {
    fileId = origamiFile->identifier()->str();
  }

  if (origamiFile->componentSourceUUID() != NULL) {
    composition->setComponentSourceUUID(
        ComponentReference::SourceUUID(
            origamiFile->componentSourceUUID()->str()));
  }

  int32_t fileFormatVersion = origamiFile->version();
  int32_t compatibilityVersion = origamiFile->compatibilityVersion();

  readFileVersion = fileFormatVersion;

  auto recoveryURL = []() -> std::string {
    return "https://origami.design/releases/";
  };
  readFileCompatibilityVersion = compatibilityVersion;
  if (fileFormatVersion < OrigamiFileVersionMinimumWeCanOpen) {
    errCode = ErrorCode::FormatTooOld;
    errorDescription = _fileTooOldErrorDescription(fileFormatVersion);
    errorTitle = "Update file to open";
    errorRecoveryURL = recoveryURL();
    return false;
  } else if (compatibilityVersion > OrigamiFileVersionCurrent) {
    errCode = ErrorCode::FormatTooNew;
    errorDescription =
        "To view this file, download the latest version of Origami.";
    errorTitle = "Can't open this file";
    errorRecoveryURL = recoveryURL();
    return false;
  }

  const bool loadedBeforeNormalization = fileFormatVersion <
      to_underlying(diamond::engine::OrigamiFileVersion::NormalizedComponents);

  auto root = unpack(origamiFile->root());
  if (loadedBeforeNormalization) {
    // if the root in this old file has no inputs or outputs we consider it a
    // root (as in a regular prototype file) if it has inputs or outputs we
    // consider it a component main (as in as exported component, like user
    // library or system component)
    PatchKind kindForRoot = (root.inputs.empty() && root.outputs.empty())
        ? PatchKind::ROOT
        : PatchKind::COMPONENT;
    setInferredPatchKindsInContainer(root, kindForRoot);
  }

  rootValues = unpack(origamiFile->rootValues());

  composition->setRootPatch(root);
  composition->setValues(rootValues);

  composition->setFileId(fileId);
  composition->setStyleLibrary(unpack(origamiFile->styles()));

  if (origamiFile->documentComponents() != NULL) {
    auto documentComponents = unpack(origamiFile->documentComponents());
    for (auto& [prototype, documentComponent] : documentComponents) {
      auto& documentComponentContainer = documentComponent.patch;
      if (loadedBeforeNormalization) {
        // Stuff stored in documentComponents are always Component Mains
        setInferredPatchKindsInContainer(
            documentComponentContainer, PatchKind::COMPONENT);
      }
      // On version 117 we started saving the resources of document components
      setFilenamesOnResourceInfos(documentComponent.resources, serialized);
      composition->addOrUpdateDocumentComponent(
          std::move(prototype), std::move(documentComponent));
    }
  }

  {
    // External components
    diamond::map<std::string, ExternalComponent> cachedExternalComponents;

    const auto processFn = [&serialized](ExternalComponent& externalComponent) {
      setFilenamesOnResourceInfos(
          externalComponent.container.resources, serialized);
    };

    const auto packedCachedExternalComponents =
        origamiFile->cachedExternalComponents();
    const auto packedExternalComponents = origamiFile->externalComponents();
    const auto packedDirectExternalComponentReferences =
        origamiFile->directExternalComponentReferences();

    // On version 117 we started saving cachedExternalComponents
    if (packedCachedExternalComponents != NULL) {
      cachedExternalComponents = unpack(packedCachedExternalComponents);

      for (auto& cachedExternalComponentIt : cachedExternalComponents) {
        enumerateExternalComponentAndAllDependencies(
            cachedExternalComponentIt.second, processFn);
      }
    }
    if (packedExternalComponents != NULL &&
        packedDirectExternalComponentReferences != NULL) {
      // If the file has these properties defined, then it was deflated and
      // we will need to inflate the external components back to their full
      // components with dependencies.

      // Unpack the direct external components so we know what to start
      // inflating.
      folly::F14FastSet<ComponentReference> directExternalComponentReferences;
      for (dflatbuffers::uoffset_t i = 0;
           i < packedDirectExternalComponentReferences->size();
           ++i) {
        directExternalComponentReferences.emplace(
            unpack(packedDirectExternalComponentReferences->Get(i)));
      }

      // Unpack the external components and put them into a map keyed by
      // component reference.
      folly::F14FastMap<ComponentReference, ExternalComponent>
          storedExternalComponents;
      storedExternalComponents.reserve(packedExternalComponents->size());
      for (dflatbuffers::uoffset_t i = 0; i < packedExternalComponents->size();
           ++i) {
        auto externalComponent = unpack(packedExternalComponents->Get(i));
        storedExternalComponents[externalComponent.container.patch
                                     .componentReference] =
            std::move(externalComponent);
      }

      // Inflate all the direct external components, which will inflate all
      // dependencies for them recursively.
      folly::F14FastMap<ComponentReference, ExternalComponent>
          inflatedExternalComponents;
      inflatedExternalComponents.reserve(storedExternalComponents.size());
      for (const auto& externalComponentReference :
           directExternalComponentReferences) {
        auto externalComponent = inflateExternalComponent(
            externalComponentReference,
            storedExternalComponents,
            inflatedExternalComponents,
            processFn);
        const auto& patch = externalComponent.container.patch;
        if (patch.kind == PatchKind::UNKNOWN) {
          // Inflation failed, so ignore. Should report lower down.
        } else {
          cachedExternalComponents[patch.prototype] =
              std::move(externalComponent);
        }
      }
    }

    composition->setExternalComponents(std::move(cachedExternalComponents));
  }

  if (origamiFile->metadata() != NULL) {
    composition->setMetadata(unpack(origamiFile->metadata()));
  }

  if (auto variableValueItems =
          _unpackVector<VariableValueItem, VariableValueItemF>(
              origamiFile->variableValueItems());
      !variableValueItems.empty()) {
    composition->setVariableValueItems(std::move(variableValueItems));
  }

  if (origamiFile->rootResources()) {
    auto packedrootResources = origamiFile->rootResources();
    for (dflatbuffers::uoffset_t i = 0; i < packedrootResources->size(); i++) {
      ResourceInfo resourceInfo = unpack(packedrootResources->Get(i));
      rootResources[resourceInfo.opaque] = resourceInfo;
    }
    setFilenamesOnResourceInfos(rootResources, serialized);
  }

  // Perform any required migrations on the loaded composition.
  performRequiredMigrationsOnComposition(composition, fileFormatVersion);

  result = composition;

  return true;
}
} // namespace diamond::engine
