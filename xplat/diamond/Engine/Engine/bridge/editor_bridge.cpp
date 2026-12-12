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

#include "editor_bridge.h"

#include <iostream>
#include <optional>
#include <sstream>
#include <unordered_set>

#include <EngineAPI/wire_transaction_serialization.h>
#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/core/didentifier.h>
#include <diamond/core/didentifier_component_mapping.h>
#include <diamond/foundation/DataFileResource.h>
#include <diamond/foundation/EffectResource.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/KeyframesResource.h>
#include <diamond/foundation/LottieResource.h>
#include <diamond/foundation/Model3DResource.h>
#include <diamond/foundation/ScriptResource.h>
#include <diamond/foundation/SoundResource.h>
#include <diamond/foundation/VideoResource.h>
#include <diamond/foundation/defs.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/prototypes.h>
#include <diamond/foundation/render_layer.h>
#include <diamond/foundation/touch.h>
#include <folly/MapUtil.h>
#include "../builtins/BuiltinRegistry.h"
#include "../core/engine.h"
#include "../evaluator/IEditorBridgeEvaluator.h"
#include "../execution/ExecComposition.h"
#include "../resource/ResourceManager.h"
#include "../serialization/flatbuffers_serializer.h"

namespace diamond::engine {
EditorBridge::EditorBridge(
    const std::shared_ptr<Engine>& engine,
    std::shared_ptr<EngineConfig> config,
    std::shared_ptr<Composition> composition,
    std::shared_ptr<ResourceManager> resourceManager,
    std::shared_ptr<ExecComposition> execComposition)
    : weakEngine_(engine),
      config_(std::move(config)),
      composition_(std::move(composition)),
      resourceManager_(std::move(resourceManager)),
      execComposition_(std::move(execComposition)) {}

#if ORIGAMI_TARGET_STUDIO
/// Helper to know if a component uses (or needs) an evaluator. This is only
/// true for components that show up in Canvas, which are layers but not virtual
/// sublayer prototypes. Eventually, Canvas should tell the engine to start an
/// evaluator for what it needs, but for now, this is better than starting one
/// for every single document component.
static bool componentUsesEvaluator(const Patch& component) {
  return component.builtin == Builtin::LAYER &&
      !prototypes::isVirtualSublayerPrototype(component.prototype);
}

#endif

void EditorBridge::setChannel(const EditorServerChannel::Ptr& channel) {
  channel_ = channel;

  channel_->onReceive(
      [this](const std::shared_ptr<const WireTransactionRequest>& request) {
        if (channel_ == nullptr) {
          return;
        }
        if (auto strongEngine = this->weakEngine_.lock()) {
          processRequest(strongEngine, request);
        }
      });

  // Make sure that we null out our channel when told to disconnect, so we don't
  // keep trying to send messages on the channel.
  channel_->onDisconnect([this]() { channel_ = nullptr; });
}

void EditorBridge::processRequest(
    const std::shared_ptr<Engine>& engine,
    const std::shared_ptr<const WireTransactionRequest>& transactionRequest) {
  auto transactionResponse = std::make_shared<WireTransactionResponse>();
  transactionResponse->transactionId = transactionRequest->transactionId;
  for (const WireEditorRequest& request : transactionRequest->requests) {
    WireEditorResponse response = {};
    response.requestId = request.requestId;
    response.requestType = request.requestType;
    switch (request.requestType) {
        // These request types are handled on macOS and iOS!

      case WireEditorRequestType::UNKNOWN:
        DEReportMustFix(
            "EditorBridge: Unrecognized request type: %hhu.",
            request.requestType);
        return;
      case WireEditorRequestType::SET_CONFIG:
        processSetConfig(
            engine, request.setConfigRequest, response.setConfigResponse);
        break;
      case WireEditorRequestType::DESERIALIZE:
        processDeserialize(
            engine, request.deserializeRequest, response.deserializeResponse);
        break;
      case WireEditorRequestType::RESET:
        processReset(engine);
        break;
      case WireEditorRequestType::UPDATE_PATCH:
        processUpdatePatch(
            engine, request.updatePatchRequest, response.updatePatchResponse);
        break;
      case WireEditorRequestType::SET_VALUES:
        processSetValues(
            engine, request.setValuesRequest, response.setValuesResponse);
        break;
      case WireEditorRequestType::UPDATE_VARIABLE_ITEMS:
        // DEPRECATED
        DEReportMustFix("Update variable items has been deprecated");
        break;
      case WireEditorRequestType::UPDATE_DOCUMENT_COMPONENTS:
        processUpdateDocumentComponents(
            engine,
            request.updateDocumentComponentsRequest,
            response.updateDocumentComponentsResponse);
        break;
      case WireEditorRequestType::UPDATE_EXTERNAL_COMPONENTS:
        processUpdateExternalComponents(
            engine,
            request.updateExternalComponentsRequest,
            response.updateExternalComponentsResponse);
        break;
        // These request types are ONLY handled on macOS!

#if ORIGAMI_TARGET_STUDIO

      case WireEditorRequestType::UPDATE_LIBRARY_PATCH: // deprecated
        DEReportMustFix("UPDATE_LIBRARY_PATCH is no longer supported");
        break;
      case WireEditorRequestType::CLEAR_VALUE:
        processClearValue(
            engine, request.clearValueRequest, response.clearValueResponse);
        break;
      case WireEditorRequestType::UPDATE_RESOURCE:
        processUpdateResource(
            engine,
            request.updateResourceRequest,
            response.updateResourceResponse);
        break;
      case WireEditorRequestType::GET_RESOURCE:
        processGetResource(
            engine, request.getResourceRequest, response.getResourceResponse);
        break;
      case WireEditorRequestType::SERIALIZE:
        processSerialize(
            engine, request.serializeRequest, response.serializeResponse);
        break;
      case WireEditorRequestType::GET_LAYERS:
        processGetLayers(
            engine, request.getLayersRequest, response.getLayersResponse);
        break;
      case WireEditorRequestType::UPDATE_DESIGN_SYSTEMS:
        processUpdateDesignSystem(
            engine,
            request.updateDesignSystemsRequest,
            response.updateDesignSystemsResponse);
        break;
      case WireEditorRequestType::UPDATE_COMPONENT_SOURCE_UUID:
        processUpdateComponentSourceUUID(
            engine,
            request.updateComponentSourceUUID,
            response.updateComponentSourceUUID);
        break;
#else

        // Throw an exception on any other request types on Viewer.

      default:
        DEReportMustFix(
            "EditorBridge: Unsupported viewer request type: %hhu.",
            request.requestType);
        return;

#endif
    }
    transactionResponse->responses.emplace_back(response);
  }
  channel_->send(transactionResponse);
}

#pragma mark - macOS and iOS Request Handlers

void EditorBridge::processSetConfig(
    const std::shared_ptr<Engine>& engine,
    const WireSetConfigRequest& request,
    WireSetConfigResponse& response) {
  config_->set(request.key, request.value);
}

void EditorBridge::processDeserialize(
    const std::shared_ptr<Engine>& engine,
    const WireDeserializeRequest& request,
    WireDeserializeResponse& response) {
  CompositionPtr newComposition = nullptr;
  ErrorCode errorCode;
  std::string errorDescription;
  std::string errorTitle;
  std::string errorRecoveryURL;
  uint32_t readFileVersion;
  uint32_t readFileCompatibilityVersion;
  DValueMap rootValues;
  folly::F14FastMap<ID, ResourceInfo> rootResources;
  std::vector<WireDeserializeWarning> warnings;
  const auto& serialized = request.serialized;

  const FlatbuffersSerializer deserializer = {};
  const bool ok = deserializer.deserialize(
      serialized,
      resourceManager_,
      newComposition,
      rootValues,
      rootResources,
      readFileVersion,
      readFileCompatibilityVersion,
      errorCode,
      errorDescription,
      errorTitle,
      errorRecoveryURL);
  if (!ok || !newComposition) {
    std::cout << "Could not deserialize: " << errorDescription << std::endl;
    response.errorCode = errorCode;
    response.errorDescription = errorDescription;
    response.errorTitle = errorTitle;
    response.errorRecoveryURL = errorRecoveryURL;
    return;
  }

  composition_->setRootPatch(newComposition->rootPatch());

  // Clear out the old values before setting our new ones to avoid orphaned
  // values.
  composition_->clearValues();
  engine->setValues(
      newComposition->values()); // Will set on composition_ for us as well.

  composition_->setFileId(newComposition->fileId());
  composition_->setComponentSourceUUID(newComposition->componentSourceUUID());
  composition_->setMetadata(newComposition->getMetadata());
  composition_->setStyleLibrary(newComposition->styleLibrary());
  composition_->setVariableValueItems(newComposition->getVariableValueItems());
  composition_->setDocumentComponents(newComposition->documentComponents());
  composition_->setExternalComponents(newComposition->externalComponents());

  // Update ExecComposition if we are using one.
  if (execComposition_) {
    if (preferences::enableComponentReferenceReads2() &&
        engine->type() == EngineType::Loader) {
      DEReportMustFix(
          "Should not be trying to setup ExecComposition when engine is just for loading.");
    } else {
      execComposition_->updateFromComposition(composition_);
    }
  }

#if ORIGAMI_TARGET_STUDIO
  // We only want to create Evaluators for components in the Editor.
  // Each document component has an Evaluator associated. Someday, it
  // would be nice to have Evaluator creation driven entirely by the
  // editor. We'd make sure that Evaluators are created / destroyed when
  // a DEEvaluatorGroup is created / destroyed. However, we don't currently
  // create a DEEvaluatorGroup for patch-only main components, so that is a
  // larger change.
  for (const auto& dc : newComposition->documentComponents()) {
    if (componentUsesEvaluator(dc.second.patch)) {
      engine->createComponentEvaluator(
          dc.second.patch.identifier,
          dc.first,
          dc.second.patch.componentReference);
    }
  }
#endif

  const auto& resourceManager = resourceManager_;

  // Process resources
  auto readResourceFileFromPath =
      [&resourceManager, &serialized](
          const ResourceInfo& resourceInfo,
          const ResourceFileType fileType) -> std::shared_ptr<ResourceFile> {
    // If the resource doesn't exist, then we just return an empty file, which
    // will be invalid.
    const auto sourcePath =
        resourceSourcePath(resourceInfo, fileType, serialized);
    if (!sourcePath.has_value()) {
      return nullptr;
    }

    const std::string cacheFileName =
        cacheFileNameForType(resourceInfo, fileType);

    std::shared_ptr<ResourceFile> file = std::make_shared<ResourceFile>();
    file->type = fileType;
    file->cacheFileName = cacheFileName;
    file->sourceFilePath = *sourcePath;

    // Check if we can copy this to a valid cache directory
    if (resourceManager->hasValidCacheDirectory()) {
      // Copy to our cache
      resourceManager->copyFileToCache(*sourcePath, cacheFileName);
      // Update our source to point to the file in the cache
      file->sourceFilePath = resourceManager->cachedFilePathForFile(file);
    }

    return file;
  };

  auto loadResourcesForContainer =
      [&resourceManager, &readResourceFileFromPath, &warnings](
          const folly::F14FastMap<ID, ResourceInfo>& resourcesById)
      -> folly::F14FastMap<ID, ResourceInfo> {
    folly::F14FastMap<ID, ResourceInfo> validResources;
    for (const auto& resourceRefIt : resourcesById) {
      const ResourceInfo& resourceInfo = resourceRefIt.second;
      ID identifier = resourceRefIt.first;
      std::string name = resourceInfo.name;
      Type type = resourceInfo.resourceType;
      if (name.length() == 0) {
        continue;
      }

      auto main =
          readResourceFileFromPath(resourceInfo, ResourceFileType::MAIN);
      if (!main) {
        std::ostringstream stringStream;
        stringStream << "Declared resource \"" << name
                     << "\" but couldn't find it! :(";
        auto warning = WireDeserializeWarning();
        warning.errorCode = ErrorCode::ResourceError;
        warning.errorDescription = stringStream.str();
        warnings.emplace_back(warning);
        continue;
      }

      auto bookmark =
          readResourceFileFromPath(resourceInfo, ResourceFileType::BOOKMARK);

      std::shared_ptr<const Resource> resource = nullptr;
      switch (type) {
        case Type::IMAGE: {
          const ImageFormat format = resourceInfo.imageFormat;
          if (format == ImageFormat::INVALID) {
            std::ostringstream stringStream;
            stringStream << "Image resource \"" << name
                         << "\" has unknown format.";
            auto warning = WireDeserializeWarning();
            warning.errorCode = ErrorCode::ResourceError;
            warning.errorDescription = stringStream.str();
            warnings.emplace_back(warning);
            continue;
          }

          resource = std::make_shared<const ImageResource>(
              std::move(name),
              std::move(main),
              std::move(bookmark),
              format,
              static_cast<Float>(resourceInfo.width),
              static_cast<Float>(resourceInfo.height),
              resourceInfo.scale);
          break;
        }

        case Type::VIDEO: {
          const MediaContainer format = resourceInfo.mediaContainer;
          if (format == MediaContainer::INVALID) {
            std::ostringstream stringStream;
            stringStream << "Video resource \"" << name
                         << "\" has unknown format.";
            auto warning = WireDeserializeWarning();
            warning.errorCode = ErrorCode::ResourceError;
            warning.errorDescription = stringStream.str();
            warnings.emplace_back(warning);
            continue;
          }

          resource = std::make_shared<const VideoResource>(
              std::move(name),
              std::move(main),
              std::move(bookmark),
              readResourceFileFromPath(resourceInfo, ResourceFileType::PREVIEW),
              format,
              resourceInfo.duration,
              static_cast<Float>(resourceInfo.width),
              static_cast<Float>(resourceInfo.height));
          break;
        }

        case Type::KEYFRAMES: {
          resource = std::make_shared<const KeyframesResource>(
              std::move(name),
              std::move(main),
              std::move(bookmark),
              KeyframesFileFormat::KF2_BINARY,
              resourceInfo.duration,
              static_cast<Float>(resourceInfo.width),
              static_cast<Float>(resourceInfo.height));
          break;
        }

        case Type::SOUND: {
          const MediaContainer format = resourceInfo.mediaContainer;
          if (format == MediaContainer::INVALID) {
            std::ostringstream stringStream;
            stringStream << "Sound resource \"" << name
                         << "\" has unknown format.";
            auto warning = WireDeserializeWarning();
            warning.errorCode = ErrorCode::ResourceError;
            warning.errorDescription = stringStream.str();
            warnings.emplace_back(warning);
            continue;
          }

          resource = std::make_shared<const SoundResource>(
              std::move(name),
              std::move(main),
              std::move(bookmark),
              format,
              resourceInfo.duration);
          break;
        }

        case Type::DATAFILE: {
          // Make sure we have the data available so we know the size and
          // contents.
          if (resourceManager->ensureDataInMemoryForResourceFile(main)) {
            resource = std::make_shared<const DataFileResource>(
                std::move(name),
                std::move(main),
                std::move(bookmark),
                DataFileFormat::JSON);
          } else {
            std::ostringstream stringStream;
            stringStream << "Data file resource \"" << name << "\" ("
                         << identifier << ") could not be loaded into memory.";
            auto warning = WireDeserializeWarning();
            warning.errorCode = ErrorCode::ResourceError;
            warning.errorDescription = stringStream.str();
            warnings.emplace_back(warning);
            continue;
          }
          break;
        }

        case Type::SCRIPT: {
          // Make sure we have the data available so we know the size and
          // contents.
          if (resourceManager->ensureDataInMemoryForResourceFile(main)) {
            resource = std::make_shared<const ScriptResource>(
                std::move(name), std::move(main), ScriptFileFormat::JAVASCRIPT);
          } else {
            std::ostringstream stringStream;
            stringStream << "Script resource \"" << name << "\" (" << identifier
                         << ") could not be loaded into memory.";
            auto warning = WireDeserializeWarning();
            warning.errorCode = ErrorCode::ResourceError;
            warning.errorDescription = stringStream.str();
            warnings.emplace_back(warning);
            continue;
            ;
          }
          break;
        }

        case Type::SPARK_EFFECT: {
          resource = std::make_shared<const EffectResource>(
              std::move(name), std::move(main), std::move(bookmark));
          break;
        }

        case Type::LOTTIE_ANIMATION: {
          resource = std::make_shared<const LottieResource>(
              std::move(name),
              std::move(main),
              std::move(bookmark),
              readResourceFileFromPath(resourceInfo, ResourceFileType::PREVIEW),
              LottieFileFormat::DOT_LOTTIE,
              resourceInfo.duration,
              static_cast<Float>(resourceInfo.width),
              static_cast<Float>(resourceInfo.height));
          break;
        }

        case Type::MODEL_3D: {
          resource = std::make_shared<const Model3DResource>(
              std::move(name),
              std::move(main),
              std::move(bookmark),
              model3DFileFormatForFileName(main->cacheFileName));
          break;
        }

        case Type::FLOAT:
        case Type::VEC2:
        case Type::VEC3:
        case Type::VEC4:
        case Type::BOOLEAN:
        case Type::INTEGER:
        case Type::STRING:
        case Type::UNSTRUCTURED:
        case Type::DIMENSION:
        case Type::DIMENSION_VEC2:
        case Type::TEXT_ATTRIBUTES:
        case Type::SPACING:
        case Type::SPACING_VEC2:
        case Type::PHOTO_LIBRARY_ASSET:
        case Type::PATCH_INDEX_PATH:
        case Type::PATH:
        case Type::COLOR:
        default: {
          if (to_underlying(type) == 22) { // Illustration
            // Deprecated, no warning to avoid failing to open document.
          } else {
            std::ostringstream stringStream;
            stringStream << "Declared resource \"" << name
                         << "\" is of unknown type ";
            auto warning = WireDeserializeWarning();
            warning.errorCode = ErrorCode::ResourceError;
            warning.errorDescription = stringStream.str();
            warnings.emplace_back(warning);
          }
          continue;
        }
      }
      if (resource) {
        resourceManager->addResource(identifier, std::move(resource));
        validResources[identifier] = resourceInfo;
      }
    }

    return validResources;
  };

  const auto validResourcesMap = loadResourcesForContainer(rootResources);
  for (const auto& docIt : composition_->documentComponents()) {
    loadResourcesForContainer(docIt.second.resources);
  }
  for (const auto& exIt : composition_->externalComponents()) {
    enumerateExternalComponentAndAllDependencies(
        exIt.second, [&](const ExternalComponent& externalComponent) {
          loadResourcesForContainer(externalComponent.container.resources);
        });
  }

  response.errorCode = ErrorCode::NoErr;
  response.warnings = warnings;
  response.rootPatch = *(composition_->rootPatch());
  response.rootValues = rootValues;
  response.rootResources = validResourcesMap;
  response.fileId = composition_->fileId();
  response.componentSourceUUID = composition_->componentSourceUUID();
  response.metadata = composition_->getMetadata();
  response.systemStyles = composition_->styleLibrary();
  response.variableValueItems = composition_->getVariableValueItems();
  response.documentComponents = composition_->documentComponents();
  response.fileVersion = readFileVersion;
  response.fileCompatibilityVersion = readFileCompatibilityVersion;
  response.cachedExternalComponents = composition_->externalComponents();

  // We just loaded a new composition, so reset everything, if desired.
  if (request.resetOnLoad) {
    engine->reset();
  }
}

void EditorBridge::processReset(const std::shared_ptr<Engine>& engine) {
  engine->reset();
}

void EditorBridge::processUpdatePatch(
    const std::shared_ptr<Engine>& engine,
    const WireUpdatePatchRequest& request,
    WireUpdatePatchResponse& response) {
  composition_->setRootPatch(request.patch);

  if (execComposition_) {
    execComposition_->setRoot(composition_->rootPatch());
  }
}

void EditorBridge::processSetValues(
    const std::shared_ptr<Engine>& engine,
    const WireSetValuesRequest& request,
    WireSetValuesResponse& response) {
  // This bridge API is called set values, but it is sending new/updated values
  // to the engine and thus should call addValues and not setValues.
  engine->addValues(request.portValues);
}

void EditorBridge::processUpdateDocumentComponents(
    const std::shared_ptr<Engine>& engine,
    const WireUpdateDocumentComponentsRequest& request,
    WireUpdateDocumentComponentsResponse& response) {
  // Delete components.
  if (!request.removeDocumentComponents.empty()) {
    auto documentComponents = composition_->documentComponents();
    for (const std::string& prototype : request.removeDocumentComponents) {
      // Make sure that the component we are trying to delete actually exists.
      if (auto component = folly::get_optional<std::optional>(
              documentComponents, prototype)) {
#if ORIGAMI_TARGET_STUDIO
        if (componentUsesEvaluator(component->patch)) {
          engine->deleteEvaluator(component->patch.identifier);
        }
#endif

        composition_->deleteDocumentComponent(prototype);
        if (execComposition_) {
          execComposition_->deleteDocumentComponent(prototype);
        }
      }
    }
  }

  // Add or update components.
  if (!request.documentComponents.empty()) {
    for (const auto& [prototype, component] : request.documentComponents) {
      // Update component in composition, but skip direct value setting, so we
      // can do it to observe the changed ports in Engine::setValues.
      const bool shouldSetValues = false;
      composition_->addOrUpdateDocumentComponent(
          prototype, component, shouldSetValues);
      // Add values via engine so that compositon and evaluation contexts are
      // updated.
      engine->addValues(component.values);
#if ORIGAMI_TARGET_STUDIO
      // We only want to create Evaluators for components in the Editor
      if (componentUsesEvaluator(component.patch)) {
        engine->createComponentEvaluator(
            component.patch.identifier,
            prototype,
            component.patch.componentReference);
      }
#endif
    }

    // Update document components in ExecComposition together in case there are
    // dependencies.
    if (execComposition_) {
      execComposition_->addOrUpdateDocumentComponents(
          request.documentComponents);
    }
  }

  // Note: In the response we could send back the document components, but that
  // isn't used so we don't
}

void EditorBridge::processUpdateExternalComponents(
    const std::shared_ptr<Engine>& engine,
    const WireUpdateExternalComponentsRequest& request,
    WireUpdateExternalComponentsResponse& response) {
  // Delete components.
  if (!request.removeExternalComponents.empty()) {
    for (const std::string& __unused prototype :
         request.removeExternalComponents) {
      composition_->deleteExternalComponent(prototype);
      // Skip updating ExecComposition here if using component reference reads.
      if (execComposition_ && !preferences::enableComponentReferenceReads2()) {
        execComposition_->deleteExternalComponent(prototype);
      }
    }
  }

  // Add or update components.
  if (!request.externalComponents.empty()) {
    for (const auto& [prototype, externalComponent] :
         request.externalComponents) {
      composition_->addOrUpdateExternalComponent(prototype, externalComponent);

      // Skip updating ExecComposition here if using component reference reads.
      if (execComposition_ && !preferences::enableComponentReferenceReads2()) {
        execComposition_->addOrUpdateExternalComponent(
            prototype, externalComponent);
      }
    }
  }

  // If using component reference reads and anything updated, update
  // ExecComposition now.
  if (preferences::enableComponentReferenceReads2() && execComposition_ &&
      (!request.removeExternalComponents.empty() ||
       !request.externalComponents.empty())) {
    const bool skipEmptyComponentReferences = false;
    execComposition_->rebuildExecExternalComponentsByReference(
        composition_, skipEmptyComponentReferences);
  }

  // Note: In the response we could send back the external components, but that
  // isn't used so we don't
}

#pragma mark - Studio-only Request Handlers

#if ORIGAMI_TARGET_STUDIO

void EditorBridge::processClearValue(
    const std::shared_ptr<Engine>& engine,
    const WireClearValueRequest& request,
    WireClearValueResponse& response) {
  engine->clearValue(request.port);
}

void EditorBridge::processUpdateResource(
    const std::shared_ptr<Engine>& engine,
    const WireUpdateResourceRequest& request,
    WireUpdateResourceResponse& response) {
  std::string resourceName = request.replacingOpaque
      ? request.name
      : resourceManager_->uniqueResourceName(request.name);

  switch (request.type) {
    case WireResourceType::IMAGE: {
      auto file = std::make_shared<ResourceFile>(request.image.file);
      auto bookmark = std::make_shared<ResourceFile>(request.image.bookmark);

      auto image = std::make_shared<ImageResource>(
          resourceName,
          std::move(file),
          std::move(bookmark),
          request.image.format,
          request.image.width,
          request.image.height,
          request.image.scale);
      resourceManager_->addResource(request.opaque, std::move(image));

      if (request.replacingOpaque != IDInvalid) {
        engine->replaceValue(
            Value::Image(request.replacingOpaque),
            Value::Image(request.opaque));
      }
      break;
    }

    case WireResourceType::VIDEO: {
      auto file = std::make_shared<ResourceFile>(request.video.file);
      auto bookmark = std::make_shared<ResourceFile>(request.video.bookmark);
      auto preview = std::make_shared<ResourceFile>(request.video.preview);

      auto video = std::make_shared<VideoResource>(
          resourceName,
          std::move(file),
          std::move(bookmark),
          std::move(preview),
          request.video.container,
          request.video.duration,
          static_cast<size_t>(request.video.width),
          static_cast<size_t>(request.video.height));

      resourceManager_->addResource(request.opaque, std::move(video));
      break;
    }

    case WireResourceType::SOUND: {
      auto file = std::make_shared<ResourceFile>(request.sound.file);
      auto bookmark = std::make_shared<ResourceFile>(request.sound.bookmark);

      auto sound = std::make_shared<SoundResource>(
          resourceName,
          std::move(file),
          std::move(bookmark),
          request.sound.container,
          request.sound.duration);

      resourceManager_->addResource(request.opaque, std::move(sound));
      break;
    }

    case WireResourceType::KEYFRAMES: {
      auto file = std::make_shared<ResourceFile>(request.keyframes.file);
      auto bookmark =
          std::make_shared<ResourceFile>(request.keyframes.bookmark);

      auto keyframes = std::make_shared<KeyframesResource>(
          resourceName,
          std::move(file),
          std::move(bookmark),
          request.keyframes.format,
          request.keyframes.duration,
          static_cast<size_t>(request.keyframes.width),
          static_cast<size_t>(request.keyframes.height));

      resourceManager_->addResource(request.opaque, std::move(keyframes));
      break;
    }

    case WireResourceType::SPARK_EFFECT: {
      break;
    }

    case WireResourceType::LOTTIE_ANIMATION: {
      auto file = std::make_shared<ResourceFile>(request.lottie.file);
      auto bookmark = std::make_shared<ResourceFile>(request.lottie.bookmark);
      auto preview = std::make_shared<ResourceFile>(request.lottie.preview);

      auto lottie = std::make_shared<LottieResource>(
          resourceName,
          std::move(file),
          std::move(bookmark),
          std::move(preview),
          request.lottie.format,
          request.lottie.duration,
          static_cast<size_t>(request.lottie.width),
          static_cast<size_t>(request.lottie.height));

      resourceManager_->addResource(request.opaque, std::move(lottie));
      break;
    }

    case WireResourceType::DATA_FILE: {
      auto file = std::make_shared<ResourceFile>(request.dataFile.file);

      // Make sure we have the data available so we know the size and contents.
      if (resourceManager_->ensureDataInMemoryForResourceFile(file)) {
        auto bookmark =
            std::make_shared<ResourceFile>(request.dataFile.bookmark);

        auto dataFile = std::make_shared<DataFileResource>(
            resourceName,
            std::move(file),
            std::move(bookmark),
            request.dataFile.format);

        resourceManager_->addResource(request.opaque, std::move(dataFile));

        if (request.replacingOpaque != IDInvalid) {
          // The version with it as ID is not == to the version with INTEGER and
          // we don't know which we'll get (NSNumber doesn't remember in the
          // editor)
          const std::vector<Value> oldValues = {
              Unstructured(ID(request.replacingOpaque)),
              Unstructured(Integer(request.replacingOpaque)),
              Value::DataFile(request.replacingOpaque)};
          const Value newValue = Value::DataFile(request.opaque);
          for (const auto& oldValue : oldValues) {
            engine->replaceValue(oldValue, newValue);
          }
        }
      } else {
        std::cout << "Error: Unable to update data file " << request.opaque
                  << " because it could not be loaded into memory."
                  << std::endl;
      }
      break;
    }

    case WireResourceType::SCRIPT: {
      auto file = std::make_shared<ResourceFile>(request.script.file);

      // Make sure we have the data available so we know the size and contents.
      if (resourceManager_->ensureDataInMemoryForResourceFile(file)) {
        auto script = std::make_shared<ScriptResource>(
            resourceName, std::move(file), request.script.format);

        resourceManager_->addResource(request.opaque, std::move(script));
      } else {
        std::cout << "Error: Unable to update script " << request.opaque
                  << " because it could not be loaded into memory."
                  << std::endl;
      }
      break;
    }

    case WireResourceType::MODEL_3D: {
      auto file = std::make_shared<ResourceFile>(request.model3D.file);
      auto bookmark = std::make_shared<ResourceFile>(request.model3D.bookmark);

      auto model3D = std::make_shared<Model3DResource>(
          resourceName,
          std::move(file),
          std::move(bookmark),
          request.model3D.format);
      resourceManager_->addResource(request.opaque, std::move(model3D));

      if (request.replacingOpaque != IDInvalid) {
        engine->replaceValue(
            Value::Model3D(request.replacingOpaque),
            Value::Model3D(request.opaque));
      }
      break;
    }
  }

  response.name = resourceName;
}

void EditorBridge::processGetResource(
    const std::shared_ptr<Engine>& engine,
    const WireEditorGetResourceRequest& request,
    WireEditorGetResourceResponse& response) {
  const auto& resource = resourceManager_->getResource(request.opaque);
  if (resource) {
    response.opaque = request.opaque;

    // NOTE: This should only ever send over the main file, not the bookmark or
    // preview, so we only need to make sure that the main file is in the cache
    // before generating it.
    resourceManager_->ensureDataInCacheForResourceFile(resource->file());

    response.resource = resourceInfoForResource(request.opaque, resource);
  } else {
    response.opaque = IDInvalid;
  }
}

void EditorBridge::processSerialize(
    const std::shared_ptr<Engine>& engine,
    const WireSerializeRequest& request,
    WireSerializeResponse& response) {
  std::shared_ptr<Composition> comp = nullptr;
  if (!request.container.has_value()) {
    // Serialize the entire composition if there wasn't a container sent down to
    // serialize
    composition_->setFileId(request.fileId);
    composition_->setMetadata(request.metadata);
    comp = composition_;
  } else {
    // Serialize the requested container (currently for making a library patch
    // from selection in editor)
    comp = std::make_shared<Composition>();
    comp->setRootPatch(request.container->patch);
    comp->setValues(request.container->values);
    // setting document and external components also adds their values to the
    // composition this is needed for now since that's were the serializer reads
    // values from
    comp->setDocumentComponents(request.localDependencies);
    comp->setExternalComponents(request.externalDependencies);
  }

  const FlatbuffersSerializer serializer = {};
  response.serialized = serializer.serialize(comp, resourceManager_);
}

void EditorBridge::processGetLayers(
    const std::shared_ptr<Engine>& engine,
    const WireEditorGetLayersRequest& request,
    WireEditorGetLayersResponse& response) {
  const auto* evaluator = engine->editorBridgeEvaluator(request.evaluatorID);
  if (!evaluator) {
    DEReportMustFix(
        "Unable to get editor bridge evaluator for evaluator in engine for request.");
    return;
  }

  if (channel_->canAcceptPointers()) {
    response.renderStatePtr = evaluator->renderStatePtr();
  } else {
    response.renderState = evaluator->renderState();
  }
}

void EditorBridge::processUpdateDesignSystem(
    const std::shared_ptr<Engine>& engine,
    const WireUpdateDesignSystemsRequest& request,
    WireUpdateDesignSystemsResponse& response) {
  for (auto& kv : request.designSystemsToAdd) {
    composition_->addOrUpdateDesignSystem(kv.first, kv.second);
  }

  for (auto& kv : request.designSystemsToRemove) {
    composition_->removeDesignSystem(kv);
  }
}

void EditorBridge::processUpdateComponentSourceUUID(
    const std::shared_ptr<Engine>& engine,
    const WireUpdateComponentSourceUUIDRequest& request,
    WireUpdateComponentSourceUUIDResponse& response) {
  composition_->setComponentSourceUUID(
      ComponentReference::SourceUUID(request.componentSourceUUID));
}

#endif
} // namespace diamond::engine
