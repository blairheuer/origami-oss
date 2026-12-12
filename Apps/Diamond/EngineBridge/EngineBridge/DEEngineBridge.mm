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

#import <map>

#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <DEDevice/DEDeviceInfo.h>
#import <DEDevice/DEDeviceLibrary.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EngineBridge/DEBuiltinLibrary.h>
#import <EngineBridge/DEEngineBridge.h>
#import <EngineBridge/DEEngineValueObserverContext.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <EngineTypeAdapter/unstructuredToObjc.h>
#import <Log/DLog.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEComposition.h>
#import <Model/DECompositionUpgradeResult.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEFileMetadata+Utils.h>
#import <Model/DELogMessage.h>
#import <Model/DEModelControllerForcedMigrations.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEModelWireModel.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DESelectedDevice.h>
#import <Model/DEStyledSystemInfo.h>
#import <Model/DEValue+WireDefs.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSError+DEAdditions.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <Engine/bridge/editor_bridge.h>
#import <Engine/core/engine.h>
#import <Engine/core/type.h>
#import <EngineAPI/basic_message_channel.h>
#import <EngineAPI/wire_transaction_serialization.h>
#import <diamond/bridges/EngineBridge.h>
#import <diamond/core/map.h>
#import <diamond/dispatch/QueueApple.h>
#import <diamond/file/file_utils.h>
#import <diamond/foundation/Model3DResource.h>
#import <diamond/foundation/defs.h>
#import <folly/MapUtil.h>
#import <folly/container/F14Set.h>

#pragma clang diagnostic pop

#if TARGET_OS_IPHONE
#import <MobileCoreServices/UTCoreTypes.h>
#endif

using namespace diamond;
using namespace diamond::engine;

typedef void (^DEResponseBlock_t)(const engine::WireEditorResponse &);
typedef void (^DEResourceDownloadBlock)(DEResourceInfo *);

@interface DEEngineBridge ()

@end

static file::Serialized serializedToCPP(NSDictionary *serialized)
{
  folly::F14FastMap<std::string, std::vector<uint8_t>> serializedMap;
  for (NSString *filename in serialized) {
    if ([filename isEqualToString:@"graph"]) {
      NSData *fileContents = serialized[filename];
      const uint8_t *dataBytes = (const uint8_t *)fileContents.bytes;
      serializedMap[fromNSString(filename)] = std::vector<uint8_t>(dataBytes, dataBytes + fileContents.length);
    } else {
      std::string filePath = fromNSString(serialized[filename]);
      serializedMap[fromNSString(filename)] = std::vector<uint8_t>(filePath.begin(), filePath.end());
    }
  }
  return serializedMap;
};

static NSDictionary *serializedFromCPP(folly::F14FastMap<std::string, std::vector<uint8_t>> map)
{
  NSMutableDictionary *serialized = [NSMutableDictionary dictionaryWithCapacity:map.size()];
  for (std::pair<std::string, std::vector<uint8_t>> item : map) {
    id valueObj = nil;
    NSData *data = [NSData dataWithBytes:item.second.data() length:item.second.size()];
    // Leave the graph as data but convert filenames of resources to be strings
    if (item.first == "graph") {
      valueObj = data;
    } else {
      valueObj = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    }
    serialized[@(item.first.c_str())] = valueObj;
  }
  return serialized;
};

@implementation DEEngineBridge {
  // TODO: work queue as well for deserialization?
  dispatch_queue_t _workQueue;
  std::shared_ptr<dispatch::IQueue> _callbackQueue;
  std::shared_ptr<dispatch::IQueue> _engineQueue;

  std::shared_ptr<EngineBridge> _engineBridge;

  folly::F14FastSet<DEIdentifier> _downloadFailures;
  DIdentifierMutableDictionary<NSMutableArray<DEEngineResourceDownloadCompletion> *> *_downloadCompletionBlocks;

  NSURL *_resourceCachePath;
}

+ (instancetype)newForExecution
{
  // Include builtins when for execution.
  return [[DEEngineBridge alloc] initWithBuiltins:YES];
}

+ (instancetype)newForPatchLoading
{
  // Exclude builtins when for patch loading.
  return [[DEEngineBridge alloc] initWithBuiltins:NO];
}

- (instancetype)initWithBuiltins:(BOOL)loadEngineBuiltins
{
  self = [super init];
  if (!self) {
    return nil;
  }

  // Callback/work queue is not critical to engine/rendering smoothness
  _callbackQueue = dispatch::QueueApple::create("com.facebook.Diamond.engineCallback",
                                                dispatch::IQueue::Type::Serial,
                                                {
                                                  .marked = true,
                                                });

  _workQueue = dispatch_queue_create("com.facebook.Diamond.engineWork", DISPATCH_QUEUE_CONCURRENT);

  _engineQueue = dispatch::QueueApple::create(
    "com.facebook.Diamond.engine",
    dispatch::IQueue::Type::Serial,
    {
      .qos = loadEngineBuiltins ? dispatch::IQueue::QoS::UserInteraction : dispatch::IQueue::QoS::Default,
      .marked = true,
    });

  const EngineType engineType = loadEngineBuiltins ? EngineType::Execution : EngineType::Loader;
  _engineBridge = EngineBridge::create(engineType, _engineQueue, _callbackQueue);

  _downloadCompletionBlocks = [DIdentifierMutableDictionary new];

  return self;
}

- (void)tearDown
{
  _engineBridge = nullptr;
}

- (void)dealloc
{
  [self tearDown];
}

- (std::shared_ptr<engine::IRendererBridge>)rendererBridgeForEvaluator:(const engine::ID)evaluator
{
  if (_engineBridge) {
    return _engineBridge->rendererBridge(evaluator);
  }
  return nullptr;
}

- (const std::shared_ptr<diamond::engine::Engine> &)engine
{
  static std::shared_ptr<engine::Engine> nullEngine = nullptr;
  if (_engineBridge) {
    return _engineBridge->engineForDebugPurposesOnly();
  }
  return nullEngine;
}

- (std::shared_ptr<diamond::dispatch::IQueue>)engineQueue
{
  return _engineQueue;
}

- (void)setValuesForPorts:(NSDictionary<NSNumber *, DEValue /* or NSNull */ *> *)valuesForPorts
               completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion
{
  std::vector<engine::WireEditorRequest> requests;
  requests.reserve(valuesForPorts.count);

  NSMutableDictionary<NSNumber *, DEValue *> *nonnullValues = [NSMutableDictionary new];
  NSMutableSet<NSNumber *> *nullPorts = [NSMutableSet new];
  [valuesForPorts enumerateKeysAndObjectsUsingBlock:^(NSNumber *_Nonnull key, DEValue *obj, BOOL *_Nonnull stop) {
    if ((id)obj == [NSNull null]) {
      [nullPorts addObject:key];
    } else {
      nonnullValues[key] = obj;
    }
  }];

  if (nonnullValues.count) {
    engine::WireEditorRequest request {};
    request.requestType = engine::WireEditorRequestType::SET_VALUES;
    engine::WireSetValuesRequest &setValuesRequest = request.setValuesRequest;
    setValuesRequest.portValues = NSDictionaryReader<folly::F14FastMap<engine::PortID, engine::Value>>(
      nonnullValues, [&](std::pair<NSNumber *, DEValue *> pair) {
        return std::make_pair([pair.first unsignedIntegerValue], [pair.second wireValue]);
      });
    requests.push_back(request);
  }

  if (nullPorts.count) {
    for (NSNumber *port in nullPorts) {
      engine::WireEditorRequest request {};
      request.requestType = engine::WireEditorRequestType::CLEAR_VALUE;
      request.clearValueRequest.port = [port unsignedIntegerValue];
      requests.push_back(request);
    }
  }

  [self _processRequests:requests completion:completion];
}

- (void)setDeviceInfo:(DEDeviceInfo *)deviceInfo
           completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion
{
  [self setConfig:diamond::engine::ConfigKeys::DEVICE_INFO
            value:diamond::engine::unstructuredFromObject(deviceInfo.serialized)
       completion:completion];
}

- (void)setResourceCachePath:(NSURL *)resourceCachePath
                  completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion
{
  _resourceCachePath = [resourceCachePath copy];
  [self setConfig:diamond::engine::ConfigKeys::RESOURCE_CACHE_PATH
            value:fromNSString(resourceCachePath.path)
       completion:completion];
}

- (void)setPaused:(BOOL)paused
       completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion
{
  [self setConfig:diamond::engine::ConfigKeys::PAUSED value:engine::Integer(paused) completion:completion];
}

- (void)setFBGraphAccessToken:(NSString *)fbGraphAccessToken
                   completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion
{
  [self setConfig:diamond::engine::ConfigKeys::FB_GRAPH_ACCESS_TOKEN
            value:fromNSString(fbGraphAccessToken)
       completion:completion];
}

- (void)setFrameRate:(NSInteger)frameRate
          completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion
{
  [self setConfig:diamond::engine::ConfigKeys::FRAME_RATE value:Integer(frameRate) completion:completion];
}

- (void)setConfig:(std::string)key
            value:(diamond::engine::Unstructured)value
       completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion
{
  engine::WireEditorRequest request {};
  request.requestType = engine::WireEditorRequestType::SET_CONFIG;
  request.setConfigRequest.key = key;
  request.setConfigRequest.value = value;
  [self _processRequest:std::move(request) completion:completion];
}

- (void)restartEngine:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion
{
  engine::WireEditorRequest request {};
  request.requestType = engine::WireEditorRequestType::RESET;
  [self _processRequest:std::move(request) completion:completion];
}

- (void)createEvaluatorWithID:(DEIdentifier)evaluatorID completion:(void (^_Nullable)())completion
{
  if (_engineQueue == nullptr) {
    DEReportMustFix(@"Attempted to use null _engineQueue.");
    return;
  } else if (_callbackQueue == nullptr) {
    DEReportMustFix(@"Attempted to use null _callbackQueue.");
    return;
  }

  auto __weak weakSelf = self;
  _engineQueue->async([weakSelf, evaluatorID, completion] {
    if (auto strongSelf = weakSelf) {
      if (const auto engine = strongSelf.engine) {
        engine->createEvaluator(evaluatorID);

        strongSelf->_callbackQueue->async([completion] {
          if (completion) {
            completion();
          }
        });
      }
    }
  });
}

- (void)deleteEvaluatorWithID:(DEIdentifier)evaluatorID
{
  auto __weak weakSelf = self;
  if (_engineQueue == nullptr) {
    DEReportMustFix(@"Attempted to use null _engineQueue.");
    return;
  }

  _engineQueue->async([weakSelf, evaluatorID] {
    if (auto strongSelf = weakSelf) {
      if (const auto engine = strongSelf.engine) {
        engine->deleteEvaluator(evaluatorID);
      }
    }
  });
}

- (void)addArtboard:(DEIdentifier)identifier
{
  auto __weak weakSelf = self;
  if (_engineQueue == nullptr) {
    DEReportMustFix(@"Attempted to use null _engineQueue.");
    return;
  }
  _engineQueue->async([weakSelf, identifier] {
    if (auto strongSelf = weakSelf) {
      if (const auto engine = strongSelf.engine) {
        engine->addArtboard(identifier);
      }
    }
  });
}

- (void)removeArtboard:(DEIdentifier)identifier
{
  auto __weak weakSelf = self;
  if (_engineQueue == nullptr) {
    DEReportMustFix(@"Attempted to use null _engineQueue.");
    return;
  }
  _engineQueue->async([weakSelf, identifier] {
    if (auto strongSelf = weakSelf) {
      if (const auto engine = strongSelf.engine) {
        engine->removeArtboard(identifier);
      }
    }
  });
}

- (std::shared_ptr<engine::RenderState>)renderStateLayingOutOnce:(DEIdentifier)main
                                                        artboard:(DEIdentifier)artboard
                                             forceEnablingLayers:(NSSet<NSNumber *> *)layers
                                                         timeout:(NSTimeInterval)timeout
{
  if (_engineQueue == nullptr) {
    DEReportMustFix(@"Attempted to use null _engineQueue.");
    return nullptr;
  }
  // The engine may finish after the wait gave up, so the result outlives this call. Callers measure for synchronous
  // editing commands on the main thread; the engine answers on its own queue, and the wait is bounded.
  auto result = std::make_shared<std::shared_ptr<engine::RenderState>>();
  // ast-grep-ignore: common/objcpp/discourage-dispatch-semaphore
  dispatch_semaphore_t const done = dispatch_semaphore_create(0);
  folly::F14FastSet<engine::PatchID> layerIDs;
  for (NSNumber *layer in layers) {
    layerIDs.insert(layer.unsignedLongLongValue);
  }
  std::weak_ptr<engine::Engine> weakEngine = self.engine;
  _engineQueue->async([weakEngine, main, artboard, layerIDs = std::move(layerIDs), result, done] {
    if (const auto engine = weakEngine.lock()) {
      *result = engine->layOutOnce(main, artboard, layerIDs);
    }
    // ast-grep-ignore: common/objcpp/discourage-dispatch-semaphore
    dispatch_semaphore_signal(done);
  });
  // ast-grep-ignore: common/objcpp/discourage-dispatch-semaphore
  if (dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(timeout * NSEC_PER_SEC))) != 0) {
    return nullptr;
  }
  return *result;
}

- (void)updatePatch:(DEPatchModel *)patch
         completion:(void (^_Nullable)(const engine::WireEditorResponse &response))completion
{
  engine::WireEditorRequest request {};
  request.requestType = engine::WireEditorRequestType::UPDATE_PATCH;
  request.updatePatchRequest.patch = wirePatchFromPatchModel(patch);

  [self _processRequest:std::move(request) completion:completion];
}

- (void)addOrUpdateDocumentComponents:(nullable NSDictionary<NSString *, DEComponent *> *)addOrUpdateDocumentComponents
          andRemoveDocumentComponents:(nullable NSArray<NSString *> *)removeDocumentComponents
                           completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion
{
  engine::WireEditorRequest request {};
  request.requestType = engine::WireEditorRequestType::UPDATE_DOCUMENT_COMPONENTS;

  if (addOrUpdateDocumentComponents.count) {
    // We could send down changed values as well, but today we just send down the patch
    auto *const documentComponentsAndValues =
      [addOrUpdateDocumentComponents mapObjects:^id(NSString *key, DEComponent *obj, BOOL *stop) {
        return [[DEComponentAndValues alloc] initWithMain:obj
                                             staticValues:[DIdentifierDictionary new]
                                                resources:[DIdentifierDictionary new]];
      }];
    request.updateDocumentComponentsRequest.documentComponents =
      wireDocumentComponentsFromDocumentComponentsDictionary(documentComponentsAndValues);
  }

  if (removeDocumentComponents.count) {
    request.updateDocumentComponentsRequest.removeDocumentComponents =
      NSArrayReader<std::string>(removeDocumentComponents, fromNSString);
  }

  [self _processRequest:std::move(request) completion:completion];
}

- (void)addOrUpdateExternalComponents:
          (nullable NSDictionary<NSString *, DEExternalComponent *> *)addOrUpdateExternalComponents
          andRemoveExternalComponents:(nullable NSArray<NSString *> *)removeExternalComponents
                           completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion
{
  engine::WireEditorRequest request {};
  request.requestType = engine::WireEditorRequestType::UPDATE_EXTERNAL_COMPONENTS;

  if (addOrUpdateExternalComponents.count) {
    request.updateExternalComponentsRequest.externalComponents =
      wireExternalComponentsFromExternalComponentsDictionary(addOrUpdateExternalComponents);
  }
  if (removeExternalComponents.count) {
    request.updateExternalComponentsRequest.removeExternalComponents =
      NSArrayReader<std::string>(removeExternalComponents, fromNSString);
  }

  [self _processRequest:std::move(request) completion:completion];
}

- (void)updateComponentSourceUUID:(DComponentReferenceSourceUUID *)componentSourceUUID
                       completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion
{
  engine::WireEditorRequest request {};
  request.requestType = engine::WireEditorRequestType::UPDATE_COMPONENT_SOURCE_UUID;
  request.updateComponentSourceUUID.componentSourceUUID = diamond::fromNSString(componentSourceUUID.UUID);
  [self _processRequest:std::move(request) completion:completion];
}

- (void)uploadResourceInfo:(DEResourceInfo *_Nullable)info
           replacingOpaque:(DEIdentifier)opaque
                completion:(void (^_Nullable)(DEResourceInfo *))completion
{
  if (info.type == DEResourceTypeSparkEffect) {
    _callbackQueue->async([completion, info] {
      if (completion) {
        completion(info);
      }
    });
    return;
  }

  NSString *cacheFileName = [[info URLForType:DEResourceInfoURLTypeFile] lastPathComponent];
  NSString *bookmarkFileName = [[info URLForType:DEResourceInfoURLTypeBookmark] lastPathComponent];
  NSString *previewFileName = [[info URLForType:DEResourceInfoURLTypePreview] lastPathComponent];

  if (!cacheFileName) {
    if (completion) {
      completion(nil);
    }
    return;
  }

  auto __weak weakSelf = self;
  dispatch_async(_workQueue, ^{
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }

    engine::WireEditorRequest request {};
    request.requestType = engine::WireEditorRequestType::UPDATE_RESOURCE;

    engine::WireUpdateResourceRequest &req = request.updateResourceRequest;
    req.name = fromNSString(info.name);
    req.opaque = (engine::ID)info.opaque;
    req.replacingOpaque = opaque;

    engine::ResourceFile file = {};
    if (cacheFileName) {
      file = {
        .type = engine::ResourceFileType::MAIN,
        .cacheFileName = fromNSString(cacheFileName),
      };
    }
    engine::ResourceFile bookmark = {};
    if (bookmarkFileName) {
      bookmark = {
        .type = engine::ResourceFileType::BOOKMARK,
        .cacheFileName = fromNSString(bookmarkFileName),
      };
    }
    engine::ResourceFile preview = {};
    if (previewFileName) {
      preview = {
        .type = engine::ResourceFileType::PREVIEW,
        .cacheFileName = fromNSString(previewFileName),
      };
    }

    switch (info.type) {
      case DEResourceTypeUnknown:
      case DEResourceTypeSparkEffect:
      default:
        break;
      case DEResourceTypeImage:
        req.type = engine::WireResourceType::IMAGE;
        req.image.format = (engine::ImageFormat)info.containerType;
        req.image.width = info.size.width;
        req.image.height = info.size.height;
        req.image.scale = info.scale;
        req.image.file = file;
        req.image.bookmark = bookmark;
        break;
      case DEResourceTypeVideo:
        req.type = engine::WireResourceType::VIDEO;
        req.video.container = (engine::MediaContainer)info.containerType;
        req.video.width = info.size.width;
        req.video.height = info.size.height;
        req.video.duration = info.duration;
        req.video.file = file;
        req.video.bookmark = bookmark;
        req.video.preview = preview;
        break;
      case DEResourceTypeSound:
        req.type = engine::WireResourceType::SOUND;
        req.sound.container = (engine::MediaContainer)info.containerType;
        req.sound.duration = info.duration;
        req.sound.file = file;
        req.sound.bookmark = bookmark;
        break;
      case DEResourceTypeKeyframes:
        req.type = engine::WireResourceType::KEYFRAMES;
        req.keyframes.width = info.size.width;
        req.keyframes.height = info.size.height;
        req.keyframes.duration = info.duration;
        req.keyframes.file = file;
        req.keyframes.bookmark = bookmark;
        break;
      case DEResourceTypeDataFile:
        req.type = engine::WireResourceType::DATA_FILE;
        req.dataFile.file = file;
        req.dataFile.format = engine::DataFileFormat::JSON;
        req.dataFile.bookmark = bookmark;
        break;
      case DEResourceTypeScript:
        req.type = engine::WireResourceType::SCRIPT;
        req.script.file = file;
        req.script.format = engine::ScriptFileFormat::JAVASCRIPT;
        break;
      case DEResourceTypeLottieAnimation:
        req.type = engine::WireResourceType::LOTTIE_ANIMATION;
        req.lottie.file = file;
        req.lottie.format = (engine::LottieFileFormat)info.containerType;
        req.lottie.duration = info.duration;
        req.lottie.width = info.size.width;
        req.lottie.height = info.size.height;
        req.lottie.preview = preview;
        break;
      case DEResourceTypeModel3D:
        req.type = engine::WireResourceType::MODEL_3D;
        req.model3D.file = file;
        req.model3D.bookmark = bookmark;
        req.model3D.format = model3DFileFormatForFileName(fromNSString(cacheFileName));
        break;
    }

    [strongSelf _processRequest:std::move(request)
                     completion:^(const engine::WireEditorResponse &response) {
                       if (completion) {
                         NSString *responseName = toNSString(response.updateResourceResponse.name);
                         completion([info infoWithName:responseName]);
                       }
                     }];
  });
}

- (void)downloadResource:(DEIdentifier)opaque completion:(nullable DEEngineResourceDownloadCompletion)completion
{
  if (opaque == DEIdentifierInvalid) {
    completion(nil);
    return;
  }

  auto __weak weakSelf = self;
  dispatch_async(_workQueue, ^{
    auto strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }

    // If this resource has already failed, then just return nil and do not try.
    if (strongSelf->_downloadFailures.contains(opaque)) {
      completion(nil);
      return;
    }

    // Store the completion for this request.
    BOOL shouldMakeRequest = YES;
    if (completion) {
      if (NSMutableArray<DEEngineResourceDownloadCompletion> *const completions =
            strongSelf->_downloadCompletionBlocks[opaque]) {
        [completions addObject:completion];
        shouldMakeRequest = NO; // Pending completion, so request already made.
      } else {
        strongSelf->_downloadCompletionBlocks[opaque] = [NSMutableArray arrayWithObject:completion];
      }
    }

    if (shouldMakeRequest) {
      engine::WireEditorRequest request {};
      request.requestType = engine::WireEditorRequestType::GET_RESOURCE;
      request.getResourceRequest.opaque = (engine::ID)opaque;

      [strongSelf _processRequest:std::move(request)
                       completion:^(const engine::WireEditorResponse &response) {
                         [weakSelf finishDownloadResource:opaque withResponse:response];
                       }];
    }
  });
}

- (void)finishDownloadResource:(DEIdentifier)opaque withResponse:(const diamond::engine::WireEditorResponse &)response
{
  // Only attempt to load the resource info if it specifies an identifier.
  // Otherwise, this is considered a failure.
  DEResourceInfo *const info = response.getResourceResponse.opaque != DEIdentifierInvalid
    ? resourceInfoFromWire(response.getResourceResponse.resource, nil, _resourceCachePath)
    : nil;

  auto __weak weakSelf = self;
  dispatch_async(_workQueue, ^{
    auto strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }

    // If failed, mark as such so we avoid trying repeatedly.
    if (!info) {
      strongSelf->_downloadFailures.insert(opaque);
    }

    // See if we have any completion blocks.
    NSArray<DEEngineResourceDownloadCompletion> *const completions =
      [strongSelf->_downloadCompletionBlocks[opaque] copy];
    if (!completions) {
      return;
    }

    // Call all the completion blocks.
    for (DEEngineResourceDownloadCompletion completion in completions) {
      completion(info);
    }

    // Clear out completion blocks for this resource.
    strongSelf->_downloadCompletionBlocks[opaque] = nil;
  });
}

- (void)requestSerializedRepresentationWithFileMetadata:(nullable DEFileMetadata *)fileMetadata
                                             completion:(void (^)(NSDictionary<NSString *, id> *serialized,
                                                                  NSError *error))completion
{
  // Does the same thing with no id
  [self requestSerializedPatchForLibrary:nil
                       localDependencies:@{}
                    externalDependencies:@{}
                            fileMetadata:fileMetadata
                          withCompletion:^(NSDictionary<NSString *, id> *serialized, NSError *error) {
                            completion(serialized, error);
                          }];
}

- (void)requestSerializedPatchForLibrary:(nullable DEComponentAndValues *)mainComponent
                       localDependencies:(NSDictionary<NSString *, DEComponentAndValues *> *)localDependencies
                    externalDependencies:(NSDictionary<NSString *, DEExternalComponent *> *)externalDependencies
                            fileMetadata:(nullable DEFileMetadata *)fileMetadata
                          withCompletion:
                            (nullable void (^)(NSDictionary<NSString *, id> *serialized, NSError *error))completion
{
  engine::WireEditorRequest request {};
  request.requestType = engine::WireEditorRequestType::SERIALIZE;
  // No main component == serialize everything
  if (mainComponent) {
    request.serializeRequest.container = wireComponentAndValuesFromComponentAndValuesModel(mainComponent);
    request.serializeRequest.localDependencies =
      wireDocumentComponentsFromDocumentComponentsDictionary(localDependencies);
    request.serializeRequest.externalDependencies =
      wireExternalComponentsFromExternalComponentsDictionary(externalDependencies);
  }

  request.serializeRequest.fileId = "";

  if (fileMetadata) {
    if (fileMetadata.identifier) {
      request.serializeRequest.fileId = fromNSString(fileMetadata.identifier);
    }
    request.serializeRequest.metadata = wireMetadataFile(fileMetadata);
  }

  [self _processRequest:std::move(request)
             completion:^(const engine::WireEditorResponse &response) {
               NSDictionary *serialized = serializedFromCPP(response.serializeResponse.serialized);

               if (completion) {
                 if (serialized) {
                   completion(serialized, nil);
                 } else {
                   // TODO: improve error reporting here
                   NSError *error =
                     [NSError errorWithDomain:engineErrorDomain
                                         code:-1
                                     userInfo:@ {NSLocalizedDescriptionKey : @"Unknown serialization error"}];
                   completion(nil, error);
                 }
               }
             }];
}

- (void)
  loadFromSerializedRepresentation:(nullable NSDictionary *)serialized
                      documentType:(nullable NSString *)documentType
                       resetOnLoad:(BOOL)resetOnLoad
      additionalForcedUpgradeBlock:(nullable DEForcedMigrationBlock)additionalForcedUpgradeBlock
                    withCompletion:
                      (nullable void (^)(DEFileMetadata *fileMetadata,
                                         DEComposition *composition,
                                         DEDeviceInfo *device,
                                         DIdentifierDictionary<DEValue *> *rootValues,
                                         DIdentifierDictionary<DEResourceInfo *> *rootResources,
                                         NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsAndValues,
                                         NSDictionary<NSString *, DEStyledSystemInfo *> *systemStyles,
                                         NSDictionary<id, id> *_Nullable oldEditorData,
                                         NSArray<NSError *> *_Nullable warnings,
                                         NSError *_Nullable error))completion
{
  engine::WireEditorRequest request {};
  request.requestType = engine::WireEditorRequestType::DESERIALIZE;
  request.deserializeRequest.resetOnLoad = resetOnLoad;
  request.deserializeRequest.serialized = serializedToCPP(serialized);

  NSURL *resourceCachePath = _resourceCachePath;
  auto __weak weakSelf = self;
  [self
    _processRequest:std::move(request)
         completion:^(const engine::WireEditorResponse &response) {
           // If there was an error, create a mac error from it and send to editor
           if (response.deserializeResponse.errorCode != engine::ErrorCode::NoErr) {
             NSString *description =
               [NSString stringWithUTF8String:response.deserializeResponse.errorDescription.c_str()] ?: @"";
             NSString *titleStr = [NSString stringWithUTF8String:response.deserializeResponse.errorTitle.c_str()];
             NSString *title = (titleStr.length > 0) ? titleStr : @"Could not open document";
             NSString *recoveryURL =
               [NSString stringWithUTF8String:response.deserializeResponse.errorRecoveryURL.c_str()];

             NSMutableDictionary *userInfo =
               [@ {NSLocalizedRecoverySuggestionErrorKey : description, NSLocalizedDescriptionKey : title} mutableCopy];
             if (recoveryURL.length > 0) {
               userInfo[NSURLErrorKey] = [NSURL URLWithString:recoveryURL];
             }

             NSError *error = [NSError errorWithDomain:engineErrorDomain
                                                  code:(NSInteger)response.deserializeResponse.errorCode
                                              userInfo:userInfo];
             if (completion) {
               completion(nil, nil, nil, nil, nil, nil, nil, nil, nil, error);
             }
             return;
           }

           NSMutableArray *warnings = [NSMutableArray new];
           for (const engine::WireDeserializeWarning warning : response.deserializeResponse.warnings) {
             NSString *description = [NSString stringWithUTF8String:warning.errorDescription.c_str()];
             [warnings addObject:[NSError errorWithDomain:engineErrorDomain
                                                     code:static_cast<NSInteger>(warning.errorCode)
                                                 userInfo:@ {
                                                   NSLocalizedRecoverySuggestionErrorKey : description,
                                                   NSLocalizedDescriptionKey : NSLocalizedString(
                                                     @"Error encountered while opening document", @"Alert text")
                                                 }]];
           }

           DEFileMetadata *metadata =
             metadataFileFromWireMetadata(response.deserializeResponse.metadata,
                                          response.deserializeResponse.fileId,
                                          response.deserializeResponse.fileVersion,
                                          response.deserializeResponse.fileCompatibilityVersion);

           DEPatchModel *root = patchModelFromWirePatch(response.deserializeResponse.rootPatch);
           DIdentifierDictionary<DEValue *> *rootValues = valuesFromWireValues(response.deserializeResponse.rootValues);
           DIdentifierDictionary<DEResourceInfo *> *rootResources =
             resourceInfosFromWire(response.deserializeResponse.rootResources, documentType, resourceCachePath);

           NSDictionary<id, id> *rootEditorData =
             objectFromUnstructured(response.deserializeResponse.rootPatch.editorData);

           // Load Document Components.
           NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsAndValues =
             documentComponentsFromWireDocumentComponents(response.deserializeResponse.documentComponents,
                                                          resourceCachePath);
           NSDictionary<NSString *, DEExternalComponent *> *cachedExternalComponents =
             externalComponentsFromWireExternalComponents(response.deserializeResponse.cachedExternalComponents,
                                                          resourceCachePath);

           NSDictionary<NSString *, DEStyledSystemInfo *> *systemsStyles =
             NSDictionaryWriter(response.deserializeResponse.systemStyles, [](const auto &pair) -> std::pair<id, id> {
               return std::pair<id, id> {toNSString(pair.first),
                                         styledSystemInfoFromWireDesignSystem(pair.first, pair.second)};
             });

           NSArray<DEVariableValueItem *> *variableValueItems =
             NSArrayWriter(response.deserializeResponse.variableValueItems, variableValueItemFromWireVariableValueItem);

           // Find the current device type and send back to engine
           NSString *key = root.editorData.selectedDevice.key;
           DEDeviceInfo *device = nil;
           if (key.length > 0) {
             device = [[DEDeviceLibrary sharedLibrary].devices
               de_firstObjectPassingTest:^BOOL(DEDeviceInfo *info, NSUInteger idx, BOOL *stop) {
                 return [info.key isEqualToString:key];
               }];
           }

           NSDictionary<NSString *, DEComponent *> *documentComponentsContainersOnly = [documentComponentsAndValues
             mapObjects:^DEComponent *(
               __unused NSString *prototype, DEComponentAndValues *componentAndValues, __unused BOOL *stop) {
               return componentAndValues.component;
             }];

           auto *const componentSourceUUID = [DComponentReferenceSourceUUID
             newWithUUID:diamond::toNSString(response.deserializeResponse.componentSourceUUID)];

           auto *composition = [[DEComposition alloc]
                         initWithRoot:(DERoot *)root // TODO: avoid casting
             legacyDocumentComponents:
               documentComponentsContainersOnly // note: eventually we want to put documentComponentsAndValues here.
             legacyExternalComponents:cachedExternalComponents
                  componentSourceUUID:componentSourceUUID];

           NSError *error = nil;
           DEForcedMigrationResult compositionUpgrade = performMigrationIfNeededAndValidate(
             composition,
             rootValues,
             documentComponentsAndValues,
             metadata,
             rootEditorData,
             variableValueItems,
             rootResources,
             [DEBuiltinLibrary sharedLibrary],
             { },
             additionalForcedUpgradeBlock,
             &error);
           if (error) {
             completion(nil, nil, nil, nil, nil, nil, nil, nil, nil, error);
             return;
           }

           composition = compositionUpgrade.composition;
           rootValues = compositionUpgrade.rootValues;
           rootResources = compositionUpgrade.rootResources;
           documentComponentsAndValues = compositionUpgrade.documentComponentsAndValues;

           void (^finish)() = ^() {
             completion(metadata,
                        composition,
                        device,
                        rootValues,
                        rootResources,
                        documentComponentsAndValues,
                        systemsStyles,
                        rootEditorData,
                        [warnings copy],
                        error);
           };

           if (__strong auto strongSelf = weakSelf) {
             if (compositionUpgrade.didAnythingChange) {
               // Send any changes from the migration back to the engine if any
               [strongSelf beginTransaction];
               if (compositionUpgrade.portValuesToAdd.count) {
                 [strongSelf setValuesForPorts:compositionUpgrade.portValuesToAdd completion:NULL];
               }
               [strongSelf updatePatch:composition.root completion:NULL];
               if (composition.documentComponents.count) {
                 [strongSelf addOrUpdateDocumentComponents:composition.legacyDocumentComponents
                               andRemoveDocumentComponents:nil
                                                completion:NULL];
               }
               if (composition.externalComponents.count || compositionUpgrade.externalComponentsToRemove.count) {
                 [strongSelf addOrUpdateExternalComponents:composition.legacyExternalComponents
                               andRemoveExternalComponents:compositionUpgrade.externalComponentsToRemove.allObjects
                                                completion:NULL];
               }
               if (resetOnLoad) {
                 [strongSelf restartEngine:nullptr];
               }
               [strongSelf commitTransactionWithCompletion:^{
                 finish();
               }];
             } else {
               // if the migration made no changes we can just bubble this up
               finish();
             }
           }
         }];
}

- (void)renderStateForEvaluatorID:(DEIdentifier)evaluatorID
                       completion:(void (^_Nullable)(diamond::engine::RenderState renderState))completion
{
  auto __weak weakSelf = self;
  dispatch_async(_workQueue, ^{
    if (auto strongSelf = weakSelf) {
      engine::WireEditorRequest request {};
      request.requestType = engine::WireEditorRequestType::GET_LAYERS;

      engine::WireEditorGetLayersRequest &req = request.getLayersRequest;
      req.evaluatorID = evaluatorID;

      [strongSelf _processRequest:std::move(request)
                       completion:^(const engine::WireEditorResponse &response) {
                         if (completion) {
                           if (response.getLayersResponse.renderStatePtr != nullptr) {
                             completion(*(response.getLayersResponse.renderStatePtr));
                           } else {
                             completion(response.getLayersResponse.renderState);
                           }
                         }
                       }];
    }
  });
}

- (void)updateDesignSystemWithAddedSystems:(NSArray<DEStyledSystemInfo *> *)addedSystems
                            removedSystems:(NSArray<DEStyledSystemInfo *> *)removedSystems
                                completion:
                                  (void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion
{
  diamond::map<std::string, DesignSystem> systemsToAdd;
  for (DEStyledSystemInfo *system in addedSystems) {
    systemsToAdd[fromNSString(system.identifier)] = wireDesignSystemFromStyledSystemInfo(system);
  }

  NSArray<NSString *> *removeSystemIds = [removedSystems map:^(DEStyledSystemInfo *info) {
    return info.identifier;
  }];

  engine::WireEditorRequest request {};
  request.requestType = engine::WireEditorRequestType::UPDATE_DESIGN_SYSTEMS;
  request.updateDesignSystemsRequest = engine::WireUpdateDesignSystemsRequest {
    .designSystemsToAdd = std::move(systemsToAdd),
    .designSystemsToRemove =
      NSSetReader<folly::F14FastSet<std::string>>([NSSet setWithArray:removeSystemIds], fromNSString),
  };

  [self _processRequest:std::move(request) completion:completion];
}

- (void)beginTransaction
{
  if (_engineBridge == nullptr) {
    DEReportMustFix(@"_engineBridge should not be null");
    return;
  }
  _engineBridge->beginTransaction();
}

- (void)commitTransactionWithCompletion:(void (^_Nullable)())completion
{
  if (_engineBridge == nullptr) {
    DEReportMustFix(@"_engineBridge should not be null");
    return;
  }
  if (completion) {
    _engineBridge->commitTransactionWithCompletion([completion] { completion(); });
  } else {
    _engineBridge->commitTransactionWithCompletion(nullptr);
  }
}

- (void)performOnEngineQueue:(void (^)())block
{
  NSParameterAssert(block);
  if (_engineQueue == nullptr) {
    DEReportMustFix(@"Attempted to use null _engineQueue.");
    return;
  }
  _engineQueue->async([block] { block(); });
}

- (void)_processRequest:(engine::WireEditorRequest &&)request
             completion:(void (^_Nullable)(const engine::WireEditorResponse &response))completion
{
  if (_engineBridge == nullptr) {
    DEReportMustFix(@"_engineBridge should not be null");
    return;
  }
  if (completion) {
    _engineBridge->processRequest(std::move(request),
                                  [completion](const engine::WireEditorResponse &r) { completion(r); });
  } else {
    _engineBridge->processRequest(std::move(request), nullptr);
  }
}

- (void)_processRequests:(std::vector<engine::WireEditorRequest> &)requests
              completion:(void (^_Nullable)(const engine::WireEditorResponse &response))completion
{
  if (_engineBridge == nullptr) {
    DEReportMustFix(@"_engineBridge should not be null");
    return;
  }
  if (completion) {
    _engineBridge->processRequests(requests, [completion](const engine::WireEditorResponse &r) { completion(r); });
  } else {
    _engineBridge->processRequests(requests, nullptr);
  }
}

@end
