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

#import <Model/DEIdentifier.h>
#import <Model/DEModelControllerForcedMigrations.h>
#import <Model/DEValue.h>
#import <Model/DIdentifierMutableDictionary.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <Engine/core/engine.h>
#import <Utils/DDefines.h>
#import <diamond/dispatch/IQueue.h>
#import <diamond/foundation/render_state.h>

#pragma clang diagnostic pop

@class DComponentReferenceSourceUUID;
@class DEComponent;
@class DEComponentAndValues;
@class DEComposition;
@class DEDeviceInfo;
@class DEExternalComponent;
@class DEFileMetadata;
@class DEPatchModel;
@class DEResourceInfo;
@class DEStyledSystemInfo;

NS_ASSUME_NONNULL_BEGIN

typedef void (^DEEngineResourceDownloadCompletion)(DEResourceInfo *_Nullable);

/**
 * Bridges commands between the editor and the engine, potentially across processes.
 */
@interface DEEngineBridge : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/**
Initializes an engine bridge that creates an engine with builtins included. This is
 usually what you want and is fully functional.

@return A new engine bridge with a fully functional engine
*/
+ (instancetype)newForExecution;

/**
 Initializes an engine bridge that creates an engine without any builtins. This uses less memory
 but isn't a 100% functional engine. It's sole purpose is for deserializing patches

 @return A new engine bridge with a lightweight engine
 */
+ (instancetype)newForPatchLoading;

/// Only call this when the app is terminating or our document is closing to make sure to deallocate the
/// engine so that it can do any necessary teardown.
- (void)tearDown;

- (void)beginTransaction;
- (void)commitTransactionWithCompletion:(void (^_Nullable)())completion;

// Allows the block to be executed on the engine queue for consistency
- (void)performOnEngineQueue:(void (^)())block;

// Pretty much any change to the structure of the file (CRUD connections, patches etc)
- (void)updatePatch:(DEPatchModel *)patch
         completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion;

// Change the runtime values set on ports
- (void)setValuesForPorts:(NSDictionary<NSNumber *, DEValue /* or NSNull */ *> *)valuesForPorts
               completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion;

/// Sets value for DEVICE_INFO in Config.
- (void)setDeviceInfo:(DEDeviceInfo *)deviceInfo
           completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion;
/// Sets value for RESOURCE_CACHE_PATH in Config.
- (void)setResourceCachePath:(NSURL *)resourceCachePath
                  completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion;
/// Sets value for PAUSED in Config.
- (void)setPaused:(BOOL)paused
       completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion;
/// Sets value for FB_GRAPH_ACCESS_TOKEN in Config.
- (void)setFBGraphAccessToken:(NSString *)fbGraphAccessToken
                   completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion;
/// Sets the desired frame rate for the evaluator methods to compute frame based functions like animations
/// Make sure to have this value in sync with DRDisplayLink which is actually the one driving the real stepping of frames.
- (void)setFrameRate:(NSInteger)frameRate
          completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion;
/// Set the config key to the specified value.
- (void)setConfig:(std::string)key
            value:(diamond::engine::Unstructured)value
       completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion;

/// Both adds or updates one or many document components and removes others by prototype.
- (void)addOrUpdateDocumentComponents:(nullable NSDictionary<NSString *, DEComponent *> *)addOrUpdateDocumentComponents
          andRemoveDocumentComponents:(nullable NSArray<NSString *> *)removeDocumentComponents
                           completion:
                             (void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion;

/// Both adds or updates one or many external components and removes other components by prototype.
- (void)addOrUpdateExternalComponents:
          (nullable NSDictionary<NSString *, DEExternalComponent *> *)addOrUpdateExternalComponents
          andRemoveExternalComponents:(nullable NSArray<NSString *> *)removeExternalComponents
                           completion:
                             (void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion;

/// Updates the componentSourceUUID stored on the Composition.
- (void)updateComponentSourceUUID:(DComponentReferenceSourceUUID *)componentSourceUUID
                       completion:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion;

- (void)restartEngine:(void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion;

- (void)createEvaluatorWithID:(DEIdentifier)evaluatorID completion:(void (^_Nullable)())completion;
- (void)deleteEvaluatorWithID:(DEIdentifier)evaluatorID;

// This should be the identifier of the cause patch for the artboard (e.g. a screen).
// We register these with the engine so that it can always render the artboard hierarchy, even if the layer is disabled
- (void)addArtboard:(DEIdentifier)identifier;
- (void)removeArtboard:(DEIdentifier)identifier;

/// The root (`main` DEIdentifierInvalid) or a document component's main laid out once as the canvas draws it, with the
/// artboard `artboard` (DEIdentifierInvalid for none) and `layers` laid out even when disabled: `Engine::layOutOnce`, for
/// measuring layers no renderer has laid out. Waits for the engine up to `timeout`, then returns null, as it does when
/// `main` is not a document component. Never call it on the engine queue.
- (std::shared_ptr<diamond::engine::RenderState>)renderStateLayingOutOnce:(DEIdentifier)main
                                                                 artboard:(DEIdentifier)artboard
                                                      forceEnablingLayers:(NSSet<NSNumber *> *)layers
                                                                  timeout:(NSTimeInterval)timeout;

- (void)uploadResourceInfo:(nullable DEResourceInfo *)info
           replacingOpaque:(DEIdentifier)opaque
                completion:(nullable void (^)(DEResourceInfo *))completion;
- (void)downloadResource:(DEIdentifier)opaque completion:(nullable DEEngineResourceDownloadCompletion)completion;

- (void)requestSerializedRepresentationWithFileMetadata:(nullable DEFileMetadata *)fileMetadata
                                             completion:(void (^)(NSDictionary<NSString *, id> *serialized,
                                                                  NSError *error))completion;

- (void)requestSerializedPatchForLibrary:(nullable DEComponentAndValues *)mainComponent
                       localDependencies:(NSDictionary<NSString *, DEComponentAndValues *> *)localDependencies
                    externalDependencies:(NSDictionary<NSString *, DEExternalComponent *> *)externalDependencies
                            fileMetadata:(nullable DEFileMetadata *)fileMetadata
                          withCompletion:
                            (nullable void (^)(NSDictionary<NSString *, id> *serialized, NSError *error))completion;

// Thread-safe
/**
 * @param resetOnLoad Whether to reset evaluators after loading. Should be done if this is a composition that will be run.
 */
- (void)
  loadFromSerializedRepresentation:(nullable NSDictionary<NSString *, id> *)serialized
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
                                         NSError *_Nullable error))completion;

// Kind of a hack here, trying to pass to the renderer
- (const std::shared_ptr<diamond::engine::Engine> &)engine;

- (std::shared_ptr<diamond::engine::IRendererBridge>)rendererBridgeForEvaluator:(const diamond::engine::ID)evaluator;
- (std::shared_ptr<diamond::dispatch::IQueue>)engineQueue;

- (void)renderStateForEvaluatorID:(DEIdentifier)evaluatorID
                       completion:(void (^_Nullable)(diamond::engine::RenderState renderState))completion;

- (void)updateDesignSystemWithAddedSystems:(NSArray<DEStyledSystemInfo *> *)addedSystems
                            removedSystems:(NSArray<DEStyledSystemInfo *> *)removedSystems
                                completion:
                                  (void (^_Nullable)(const diamond::engine::WireEditorResponse &response))completion;

@end

NS_ASSUME_NONNULL_END
