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

#import "DEComponentPublishingSystemExporter.h"

#import <Common/DDocument.h>
#import <ComponentLibraryCommon/DESystemFileMakerConstants.h>
#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLoader.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorLib/DESystemBuilder.h>
#import <EditorLib/DESystemBuilderCreateDirectoryOperation.h>
#import <EditorLib/DESystemBuilderWriteColorStyleOperation.h>
#import <EditorLib/DESystemBuilderWriteIconsOperation.h>
#import <EditorLib/DESystemBuilderWriteManifestOperation.h>
#import <EditorLib/DESystemBuilderWritePatchOperation.h>
#import <EditorLib/DESystemBuilderWriteTextStyleOperation.h>
#import <EditorLib/DESystemBuilderWriteThumbnailsOperation.h>
#import <EditorLib/DESystemMakerComponentModel.h>
#import <EditorLib/DESystemMakerCompositionBundle.h>
#import <EditorLib/DESystemMakerModel.h>
#import <Log/DLog.h>
#import <Model/DComponentReference+Mutations.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEColorKitModel+JSON.h>
#import <Model/DEComponentAndValues+Utils.h>
#import <Model/DEComposition.h>
#import <Model/DEFileMetadata+Utils.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchAndValuesModel+Mutations.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DETypeKitModel+JSON.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSImage+DEAdditions.h>
#import <Utils/NSOperationQueue+DAdditions.h>
#import <Utils/NSURL+TempDirectory.h>
#import <diamond/foundation/defs.h>

NS_INLINE NSString *DEComponentSystemPublishingExportInteractionNameFromResult(
  DEComponentSystemPublishingExportInteractionResult interactionResult)
{
  switch (interactionResult) {
    case DEComponentSystemPublishingExportInteractionResultPressedSave:
      return @"pressed_save";
    case DEComponentSystemPublishingExportInteractionResultPressedCancel:
      return @"pressed_cancel";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEComponentSystemPublishingExportInteractionResult,
                                                  interactionResult);
  }
}

NS_INLINE NSString *
DEComponentSystemPublishingExportEntrypointNameFromResult(DEComponentSystemPublishingExportEntrypoint entrypoint)
{
  switch (entrypoint) {
    case DEComponentSystemPublishingExportEntrypointFlowContinuation:
      return @"continuation";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEComponentSystemPublishingExportEntrypoint, entrypoint);
  }
}

typedef void (^DESystemBuilderInformationBlock)(NSString *, DESystemBuilderLogLevel);
static NSString *kQueueOperationsChanged = @"kQueueOperationsChanged";

@interface DEComponentPublishingSystemExporter () <DESystemBuilderOperationDelegate>
@end

@implementation DEComponentPublishingSystemExporter {
  __weak DEModelController *_modelController;
  __weak id<DEComponentPublishingSystemExporterDelegate> _delegate;
  DEComponentSystemPublishingExportEntrypoint _entrypoint;
  DESystemInfoModel *_systemInfoModel;
  DESystemMakerModel *_systemMakerModel;
  NSDictionary<NSNumber *, DESystemMakerCompositionBundle *> *_patchLookup;
  BOOL _pendingLoad;
  NSURL *_cacheDirectory;
  NSOperationQueue *_exportQueue;
}

// @TODO: deprecate old system maker and upgrade this code to work with new model instead
- (instancetype)initAndExportWithDocumentURL:(NSURL *)documentURL
                             modelController:(DEModelController *)modelController
                                directoryURL:(NSURL *)directoryURL
                                    delegate:(id<DEComponentPublishingSystemExporterDelegate>)delegate
                                  entrypoint:(DEComponentSystemPublishingExportEntrypoint)entrypoint
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _modelController = modelController;
  _delegate = delegate;
  _entrypoint = entrypoint;

  // create system info model
  NSMutableDictionary<NSString *, NSImage *> *iconImagesByScale = [NSMutableDictionary new];
  if (NSURL *const iconURL = _modelController.systemInfoModel.detailsModel.iconURL) {
    NSImage *const fullSizeImage = [[NSImage alloc] initWithContentsOfURL:iconURL];
    if (fullSizeImage != nil) {
      // halve the image to generate the 1x icon
      NSImage *const halfSizeImage = [fullSizeImage imageScaled:0.5];

      iconImagesByScale[DESystemFolderImagesLarge2XSuffix] = [fullSizeImage copy];
      iconImagesByScale[DESystemFolderImagesLarge1XSuffix] = [halfSizeImage copy];
    }
  }

  NSMutableDictionary<NSString *, NSImage *> *thumbnailImagesByScale = [NSMutableDictionary new];
  if (NSURL *const thumbnailURL = _modelController.systemInfoModel.detailsModel.thumbnailURL) {
    NSImage *const fullSizeImage = [[NSImage alloc] initWithContentsOfURL:thumbnailURL];
    if (fullSizeImage != nil) {
      // halve the image to generate the 1x icon
      NSImage *const halfSizeImage = [fullSizeImage imageScaled:0.5];

      thumbnailImagesByScale[DESystemFolderImagesLarge2XSuffix] = [fullSizeImage copy];
      thumbnailImagesByScale[DESystemFolderImagesLarge1XSuffix] = [halfSizeImage copy];
    }
  }

  _systemInfoModel = [DESystemInfoModel newWithName:_modelController.systemInfoModel.detailsModel.name
                                detailedDescription:_modelController.systemInfoModel.detailsModel.systemDescription
                                             author:_modelController.systemInfoModel.detailsModel.author
                                    semanticVersion:_modelController.systemInfoModel.detailsModel.version
                                           systemID:_modelController.systemInfoModel.detailsModel.systemID
                                     legacySystemID:_modelController.systemInfoModel.detailsModel.legacySystemID
                                        packageName:_modelController.systemInfoModel.detailsModel.name
                                             colors:nil
                                         textStyles:nil
                                  iconImagesByScale:[iconImagesByScale copy]
                             thumbnailImagesByScale:[thumbnailImagesByScale copy]];

  // load text styles, colors, and data to be exported
  NSDictionary<NSString *, id> *typeKit = nil;
  NSDictionary<NSString *, id> *colorKit = nil;

  DEComponentPublishingSystemInfoModel *systemInfo = _modelController.systemInfoModel;

  if (NSURL *textStylesURL = systemInfo.textStylesURL) {
    NSFileWrapper *textStylesFile = [[NSFileWrapper alloc] initWithURL:textStylesURL options:0 error:nil];
    typeKit = [NSJSONSerialization JSONObjectWithData:textStylesFile.regularFileContents options:0 error:nil];
  }
  if (NSURL *colorsURL = systemInfo.colorsURL) {
    NSFileWrapper *colorsFile = [[NSFileWrapper alloc] initWithURL:colorsURL options:0 error:nil];
    colorKit = [NSJSONSerialization JSONObjectWithData:colorsFile.regularFileContents options:0 error:nil];
  }

  // load components to be exported
  NSArray *components = [NSArray new];
  for (DEComponent *component in _modelController.systemInfoModel.components) {
    NSMutableDictionary<NSString *, NSObject *> *componentProperties = [NSMutableDictionary new];
    componentProperties[@"export"] = @YES;
    componentProperties[@"identifier"] = @(component.identifier);
    componentProperties[@"documentURL"] = documentURL.absoluteString;
    componentProperties[@"name"] = component.name;
    components =
      [components arrayByAddingObject:[DESystemMakerComponentModel modelWithRepresentation:[componentProperties copy]]];
  }

  // create the system maker model
  _systemMakerModel = [DESystemMakerModel newWithSystemInfo:_systemInfoModel
                                          makerDocumentURLs:nil
                                                 components:components
                                            typeKitFilename:nil
                                                    typeKit:typeKit
                                           colorKitFilename:nil
                                                   colorKit:colorKit];

  // load components from file for one-patch per file export
  _pendingLoad = YES;
  DEComposition *const composition = _modelController.composition;
  DIdentifierDictionary<DEValue *> *const rootValues = [[DIdentifierMutableDictionary
    identifierDictionaryFromNSDictionary:_modelController.portValuesManager.portValues] immutableCopy];

  DIdentifierMutableDictionary *rootResources = [DIdentifierMutableDictionary new];
  for (NSNumber *identifier in _modelController.portValuesManager.portValues) {
    DEValue *value = _modelController.portValuesManager.portValues[identifier];
    if (DEOpaque opaque = value.opaqueValue) {
      if (DEResourceInfo *resourceInfo = [_modelController.resourceManager resourceInfoForOpaque:opaque]) {
        [rootResources setObject:resourceInfo forIdentifier:identifier.longLongValue];
      }
    }
  }
  DIdentifierDictionary<DEResourceInfo *> *const immutableRootResources = [rootResources immutableCopy];

  // get all document components and values
  NSMutableArray<DEComponent *> *allDocumentComponents = [NSMutableArray new];
  if (DEComponent *component = DESafeCastToClass(composition.root, DEComponent)) {
    [allDocumentComponents addObject:component];
  }
  [allDocumentComponents addObjectsFromArray:composition.documentComponents.allObjects];

  DComponentReferenceSourceUUID *const componentSourceUUID = composition.componentSourceUUID;

  NSMutableSet<NSString *> *generatedPrototypes = [NSMutableSet set];
  auto *const prototypeReplacements = [DPrototypeReplacementMutableDictionary new];
  auto *const componentReferenceReplacements = [DComponentReferenceReplacementMutableDictionary new];
  NSMutableDictionary<NSString *, DEComponentAndValues *> *allDocumentComponentsAndValues = [NSMutableDictionary new];
  for (DEComponent *component in allDocumentComponents) {
    NSSet<NSNumber *> *resourceValues = nil;
    DIdentifierDictionary<DEValue *> *staticValues = findAllStaticValues(
      component, @{}, nil, _modelController.portValuesManager.staticPortValues, nil, &resourceValues);

    DIdentifierDictionary<DEResourceInfo *> *resources = [DIdentifierDictionary
      newUsingTemporaryMutableDictionary:^(DIdentifierMutableDictionary *_Nonnull scopedMutableDict) {
        for (NSNumber *resourceValue in resourceValues.objectEnumerator) {
          DEIdentifier resourceOpaque = resourceValue.deIdentifierValue;
          if (resourceOpaque) {
            scopedMutableDict[resourceOpaque] = [_modelController.resourceManager resourceInfoForOpaque:resourceOpaque];
          }
        }
      }];
    DEComponentAndValues *componentAndValues = [[DEComponentAndValues alloc] initWithMain:component
                                                                             staticValues:staticValues
                                                                                resources:resources];
    allDocumentComponentsAndValues[componentAndValues.prototype] = componentAndValues;

    // generate the new prototype name for this component
    NSString *publishedPrototype = nil;
    if (component.isVirtualLayer) {
      // We want to leave the prototype on virtual sublayers unchanged because the prefix here
      // is used to know that it is a virtual sublayer component.
      publishedPrototype = componentAndValues.prototype;
    } else {
      publishedPrototype =
        [componentAndValues publishedPrototypeUsingSystemID:_systemMakerModel.info.componentPrototypePrefix
                                                addPlatform:DEPreferences.addPlatformToSystemComponentPrototypes];

      // If two components have the same name they will generate the same prototype
      // we add the component identifier as a fallback when we detect duplicated
      // prototypes. This prototype shows in the UI so that the user can address it
      // It is important to keep prototypes unique otherwise we risk merging components
      if ([generatedPrototypes containsObject:publishedPrototype]) {
        publishedPrototype = [publishedPrototype stringByAppendingFormat:@"%llu", componentAndValues.identifier];
      }
      [generatedPrototypes addObject:publishedPrototype];

      // Store mapping of prototype replacement.
      prototypeReplacements[componentAndValues.prototype] = publishedPrototype;
    }

    // When publishing, we actually want to convert the document component references into external
    // component references (they will have the source and version encoded in the main and instances).
    // Note: We need to match the document main and document instances, so we provide a mapping for both.
    auto *const componentReference = componentAndValues.component.componentReference;
    if (!componentReference.isEmpty) {
      DEReportMustFixIfNot(componentReference.isDocumentComponentMain,
                           @"Component reference should start as a document component.");

      auto *const toComponentReference =
        [[componentReference withSourceUUID:componentSourceUUID] withLegacyPrototype:publishedPrototype];
      DEReportMustFixIfNot(
        toComponentReference.isExternalComponent,
        @"Component reference should be updated to be ready to be an external component before publishing.");

      {
        // Match all document mains.
        auto *const fromComponentReference = componentReference;
        DEReportMustFixIfNot(
          fromComponentReference.isDocumentComponentMain,
          @"Component reference should be updated to be ready to be an external component before publishing.");
        componentReferenceReplacements[fromComponentReference] = toComponentReference;
      }

      {
        // Match all document instances.
        auto *const fromComponentReference =
          [componentReference withVersionUUID:[DComponentReferenceVersionUUID empty]];
        DEReportMustFixIfNot(
          fromComponentReference.isDocumentComponentInstance,
          @"Component reference should be updated to be ready to be an external component before publishing.");
        componentReferenceReplacements[fromComponentReference] = toComponentReference;
      }
    } else {
      DEReportMustFix(
        @"Should have had a component reference on document component for publishing external component.");
    }
  }
  // replace the prototypes of all the components
  NSMutableDictionary<NSString *, DEComponentAndValues *> *updatedComponents = [NSMutableDictionary dictionary];
  for (DEComponentAndValues *c in allDocumentComponentsAndValues.objectEnumerator) {
    DEComponent *main = [c.component containerByReplacingPrototypes:prototypeReplacements
                                                componentReferences:componentReferenceReplacements];
    DEComponentAndValues *updated = [[DEComponentAndValues alloc] initWithMain:main
                                                                  staticValues:c.staticValues
                                                                     resources:c.resources];
    updatedComponents[updated.prototype] = updated;
  }

  // we'll update the composition just to keep it consistent
  DEComposition *const updatedComposition = [composition
    compositionWithLegacyDocumentComponents:[updatedComponents
                                              mapObjects:^id(NSString *key, DEComponentAndValues *obj, BOOL *stop) {
                                                return obj.component;
                                              }]];
  DESystemMakerCompositionBundle *const systemMakerCompositionBundle =
    [[DESystemMakerCompositionBundle alloc] initWithComposition:updatedComposition
                                                     rootValues:rootValues
                                                  rootResources:immutableRootResources
                                          allDocumentComponents:updatedComponents];

  NSMutableDictionary<NSNumber *, DESystemMakerCompositionBundle *> *componentsbyIdentifier =
    [NSMutableDictionary dictionary];
  for (DEComponentAndValues *component in systemMakerCompositionBundle.allDocumentComponentsOfTheComposition
         .objectEnumerator) {
    componentsbyIdentifier[@(component.identifier)] = systemMakerCompositionBundle;
  }
  self->_patchLookup = [componentsbyIdentifier copy];

  _cacheDirectory = [NSURL randomTempDirWithError:nil];

  _exportQueue = [NSOperationQueue new];
  _exportQueue.name = @"EditorLib.DEComponentPublishingSystemExporter.export";
  _exportQueue.suspended = YES; // Prevent running operations until we are ready
  [_exportQueue addObserver:self forKeyPath:@"operations" options:0 context:&kQueueOperationsChanged];

  // Save directory URL so next time the user exports it defaults the save dialog to the same directory.
  [self.class saveExportDirectoryURL:directoryURL forSystemIdentifier:systemInfo.detailsModel.systemID];

  return self;
}

- (void)packageAndWriteToURL:(NSURL *)url withCompletion:(nullable void (^)(NSError *_Nullable error))completion
{
  // At the end of this function, we move the file at tempURL to the "url" argument.
  // But we need tempURL to be truly unique, to avoid an error with moving a file to the same location.
  // This is because NSTemporaryDirectory will likely return the same path, until the OS purges it.
  NSURL *const temporaryDirectoryURL = [NSURL fileURLWithPath:NSTemporaryDirectory()];
  NSURL *const temporaryRandomDirectoryURL =
    [temporaryDirectoryURL URLByAppendingPathComponent:[NSUUID UUID].UUIDString];
  NSURL *const tempURL = [temporaryRandomDirectoryURL URLByAppendingPathComponent:url.lastPathComponent];

  void (^cleanupAndComplete)(NSError *error) = ^(NSError *error) {
    // Try and cleanup our old temp files
    NSError *cleanupError = nil;
    const BOOL deletionSucceeded = [[NSFileManager defaultManager] removeItemAtURL:temporaryRandomDirectoryURL
                                                                             error:&cleanupError];
    if (!deletionSucceeded || cleanupError) {
      DCLogDebug(@"Failed to cleanup temp files with error: %@", cleanupError.localizedDescription);
    }
    [self->_delegate closeProgressSheet];
    [self->_exportQueue removeObserver:self forKeyPath:@"operations" context:&kQueueOperationsChanged];

    DESafeCallBlock(completion, error);
  };

  // If our temp directory already exists then remove it first
  if ([tempURL checkResourceIsReachableAndReturnError:nil]) {
    [[NSFileManager defaultManager] removeItemAtURL:tempURL error:nil];
  }

  // Create the temp directory
  NSError *error = nil;
  if (![[NSFileManager defaultManager] createDirectoryAtURL:tempURL
                                withIntermediateDirectories:YES
                                                 attributes:nil
                                                      error:&error] &&
      error) {
    [DEComponentPublishingSystemExporter
      trackComponentSystemPublishingExport:DEComponentSystemPublishingExportInteractionResultPressedSave
                                entryPoint:_entrypoint
                                 succeeded:NO];
    [_delegate showErrorMessage:NSLocalizedString(@"Failed to create temp directory to export system", nil)];
    cleanupAndComplete(error);
    return;
  }

  NSString *const iconsPath = DESystemFolderIconsPath;
  NSString *const thumbnailsPath = DESystemFolderThumbnailsPath;
  NSString *const patchesPath = DESystemFolderPatchesPath;

  auto __weak weakSelf = self;
  DScheduleOperations(
    DSerialOperations({
      // Start by showing the Progress Sheet on main queue
      {[NSBlockOperation blockOperationWithBlock:^{
         if (auto strongSelf = weakSelf) {
           [strongSelf->_delegate showProgressSheet];
         }
       }],
       [NSOperationQueue mainQueue]},
      // Write all the parts concurrently.
      DConcurrentOperations({
        // Write the manifest
        [[DESystemBuilderWriteManifestOperation alloc] initWithTempURL:tempURL makerModel:_systemMakerModel],
        // Create icon directory and write icons
        DSerialOperations({
          [[DESystemBuilderCreateDirectoryOperation alloc] initWithTempURL:tempURL
                                                             directoryName:iconsPath
                                                                makerModel:_systemMakerModel],
          [[DESystemBuilderWriteIconsOperation alloc] initWithTempURL:tempURL
                                                             iconPath:iconsPath
                                                           makerModel:_systemMakerModel],
        }),
        // Create thumbnails directory and write thumbnails
        DSerialOperations({
          [[DESystemBuilderCreateDirectoryOperation alloc] initWithTempURL:tempURL
                                                             directoryName:thumbnailsPath
                                                                makerModel:_systemMakerModel],
          [[DESystemBuilderWriteThumbnailsOperation alloc] initWithTempURL:tempURL
                                                             thumbnailPath:thumbnailsPath
                                                                makerModel:_systemMakerModel],
        }),
        // Write ColorKit, if present.
        (_systemMakerModel.colorKit.count
           ? [[DESystemBuilderWriteColorStyleOperation alloc] initWithTempURL:tempURL makerModel:_systemMakerModel]
           : nil),
        // Write TypeKit, if present.
        (_systemMakerModel.typeKit.count
           ? [[DESystemBuilderWriteTextStyleOperation alloc] initWithTempURL:tempURL makerModel:_systemMakerModel]
           : nil),
        // Create patches directory and then write components concurrently.
        DSerialOperations({
          [[DESystemBuilderCreateDirectoryOperation alloc] initWithTempURL:tempURL
                                                             directoryName:patchesPath
                                                                makerModel:_systemMakerModel],
          DConcurrentOperations(DOperationsFromArray(
            [_systemMakerModel.components map:^id _Nullable(DESystemMakerComponentModel *_Nonnull component) {
              return [[DESystemBuilderWritePatchOperation alloc] initWithTempURL:tempURL
                                                                        cacheURL:_cacheDirectory
                                                                     patchesPath:patchesPath
                                                                      makerModel:_systemMakerModel
                                                                            root:_patchLookup[@(component.identifier)]
                                                               componentToExport:component];
            }])),
        }),
      }),
      // Completion
      [NSBlockOperation blockOperationWithBlock:^{
        // Copy our system to the final location
        NSError *copyError = nil;
        BOOL result = [[NSFileManager defaultManager] replaceItemAtURL:url
                                                         withItemAtURL:tempURL
                                                        backupItemName:@"systembackup"
                                                               options:0
                                                      resultingItemURL:nil
                                                                 error:&copyError];
        // Ensure our callbacks happen on the main queue
        dispatch_async(dispatch_get_main_queue(), ^{
          if (!result && copyError) {
            if (auto strongSelf = weakSelf) {
              [DEComponentPublishingSystemExporter
                trackComponentSystemPublishingExport:DEComponentSystemPublishingExportInteractionResultPressedSave
                                          entryPoint:strongSelf->_entrypoint
                                           succeeded:NO];
              [strongSelf->_delegate
                showErrorMessage:[NSString stringWithFormat:NSLocalizedString(@"Failed to export system: %@!", nil),
                                                            copyError.localizedDescription]];
            }
            cleanupAndComplete(copyError);
            return;
          }
          if (auto strongSelf = weakSelf) {
            [DEComponentPublishingSystemExporter
              trackComponentSystemPublishingExport:DEComponentSystemPublishingExportInteractionResultPressedSave
                                        entryPoint:strongSelf->_entrypoint
                                         succeeded:YES];
          }
          cleanupAndComplete(nil);
        });
      }],
    }),
    {.queue = _exportQueue, .eachFn = (^(NSOperation *const operation) {
                              // Set the delegate on all the operations before starting execution
                              if (auto *const builderOperation =
                                    DESafeCastToClass(operation, DESystemBuilderOperation)) {
                                [builderOperation setDelegate:self];
                              }
                            })});

  const int operationsCount = _exportQueue.operations.count;
  self->_exportQueue.progress.totalUnitCount = operationsCount;
  // Start executing
  self->_exportQueue.suspended = NO;
}

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary *)change
                       context:(void *)context
{
  if (object == _exportQueue && [keyPath isEqualToString:@"operations"] && !_exportQueue.suspended) {
    auto __weak weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
      if (auto strongSelf = weakSelf) {
        NSProgress *const progress = strongSelf->_exportQueue.progress;
        const double completedUnits = (double)progress.completedUnitCount;
        const double totalUnits = (double)progress.totalUnitCount;
        const double completedPercentage = ((completedUnits / totalUnits) * 100);

        [strongSelf->_delegate setProgress:completedPercentage];
      }
    });
  }
}

- (void)cancelExport
{
  _exportQueue.suspended = YES;
  [_exportQueue cancelAllOperations];
  [_delegate closeProgressSheet];
}

+ (void)saveExportDirectoryURL:(nullable NSURL *)directoryURL forSystemIdentifier:(NSString *)systemIdentifier
{
  NSString *directoryURLString = directoryURL.absoluteString;

  if (directoryURLString.length == 0 || systemIdentifier == 0) {
    return;
  }

  NSDictionary<NSString *, NSString *> *dictionary =
    [[NSUserDefaults standardUserDefaults] dictionaryForKey:DESystemFileMakerLastSavedDirectoriesKey];
  if (dictionary == nil) {
    dictionary = [NSDictionary new];
  }
  dictionary = [dictionary dictionaryByAddingDictionary:@{systemIdentifier : directoryURLString}];

  [[NSUserDefaults standardUserDefaults] setObject:dictionary forKey:DESystemFileMakerLastSavedDirectoriesKey];
}

+ (nullable NSURL *)lastExportDirectoryURLForSystemIdentifier:(NSString *)systemIdentifier
{
  if (systemIdentifier.length == 0) {
    return nil;
  }

  NSDictionary<NSString *, NSString *> *dictionary =
    [[NSUserDefaults standardUserDefaults] dictionaryForKey:DESystemFileMakerLastSavedDirectoriesKey];
  NSString *const directoryURLString = DESafeString(dictionary[systemIdentifier]);
  return directoryURLString ? [NSURL URLWithString:directoryURLString] : nil;
}

#pragma mark - DESystemBuilderOperationDelegate

- (void)reportInformation:(NSString *)information logLevel:(DESystemBuilderLogLevel)logLevel
{
  if (logLevel == DESystemBuilderLogLevelCriticalError) {
    auto __weak weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
      if (auto strongSelf = weakSelf) {
        if (logLevel == DESystemBuilderLogLevelCriticalError) {
          [strongSelf cancelExport];
          [DEComponentPublishingSystemExporter
            trackComponentSystemPublishingExport:DEComponentSystemPublishingExportInteractionResultPressedSave
                                      entryPoint:strongSelf->_entrypoint
                                       succeeded:NO];
          [strongSelf->_delegate
            showErrorMessage:[NSString
                               stringWithFormat:NSLocalizedString(@"Failed to export system: %@", nil), information]];
        }
      }
    });
  }
}

#pragma mark - Analytics

+ (void)trackComponentSystemPublishingExport:(DEComponentSystemPublishingExportInteractionResult)interactionResult
                                  entryPoint:(DEComponentSystemPublishingExportEntrypoint)entrypoint
                                   succeeded:(BOOL)succeeded
{
  NSMutableDictionary<NSString *, id> *userInfo = [NSMutableDictionary new];
  userInfo[@"interaction_result"] = DEComponentSystemPublishingExportInteractionNameFromResult(interactionResult);
  userInfo[@"entrypoint"] = DEComponentSystemPublishingExportEntrypointNameFromResult(entrypoint);
  userInfo[@"succeeded"] = @(succeeded);

  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.ComponentSystemPublishingExport userInfo:userInfo];
  [[DEFalcoAnalytics sharedAnalytics]
    logComponentSystemPublishingExport:DEComponentSystemPublishingExportInteractionNameFromResult(interactionResult)
                            entrypoint:DEComponentSystemPublishingExportEntrypointNameFromResult(entrypoint)
                             succeeded:succeeded];
}

@end
