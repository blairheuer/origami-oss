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

#import "DESystemBuilderWritePatchOperation.h"

#import <Common/DDocument.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorLib/DESystemMakerCompositionBundle.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Log/DLog.h>
#import <Model/DEComposition.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEResourceInfo.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSString+DAdditions.h>

#import "DEPatchExporter.h"
#import "DESystemMakerComponentModel.h"

static NSString *const kDESystemBuilderWritePatchOperationErrorDomain = @"SystemWritePatchErrorDomain";

@implementation DESystemBuilderWritePatchOperation {
  DESystemMakerCompositionBundle *_compositionBundle;
  DEComponentAndValues *_rootPatch;
  DESystemMakerComponentModel *_componentToExport;
  NSURL *_cacheURL;
  DEPatchExporter *_patchExporter;
  NSString *_patchesPath;
}

- (DEPatchAndValuesModel *)copyByChangingIdentifiersInPatch:(DEPatchAndValuesModel *)model
                                          componentToExport:(DESystemMakerComponentModel *)component
                                          remappedComponent:(DESystemMakerComponentModel **)remapped
{
  DEIdentifierMap changedIdentifiers = DEIdentifierMapForReshufflingNotForLocalComponents();
  DEPatchAndValuesModel *updated = [model copyByChangingAllIdentifiersRecursivelyWithMap:changedIdentifiers];

  // Remap our component lookup model as well
  if (remapped) {
    *remapped = [DESystemMakerComponentModel modelWithIdentifier:changedIdentifiers(component.identifier)
                                                            name:component.name
                                                     documentURL:component.documentURL
                                                shouldBeExported:component.shouldBeExported];
  }

  return updated;
}

- (instancetype)initWithTempURL:(NSURL *)tempURL
                       cacheURL:(NSURL *)cacheURL
                    patchesPath:(NSString *)patchesPath
                     makerModel:(DESystemMakerModel *)makerModel
                           root:(DESystemMakerCompositionBundle *)root
              componentToExport:(DESystemMakerComponentModel *)component
{
  self = [super initWithTempURL:tempURL makerModel:makerModel];
  if (!self) {
    return nil;
  }
  _compositionBundle = root;
  NSString *prototype = [root.composition documentComponentWithID:component.identifier].prototype;
  _rootPatch = root.allDocumentComponentsOfTheComposition[prototype];
  DEReportMustFixIfNil(_rootPatch, @"Unable to get root patch for system component.");
  _componentToExport = [component copy];
  _cacheURL = [cacheURL copy];
  _patchesPath = [patchesPath copy];

  return self;
}

// Returns the underlying error if any, otherwise keeps the error.
static NSError *errorOrUnderlyingError(NSError *error)
{
  return error.userInfo[NSUnderlyingErrorKey] ?: error;
}

- (void)start
{
  [super start];

  if (self.cancelled) {
    self.finished = YES;
    return;
  }

  self.executing = YES;

  // Skip if we shouldn't export this component
  if (!_componentToExport.shouldBeExported) {
    self.finished = YES;
    return;
  }

  // Helper block to log a warning and mark our operation as done
  void (^warnAndFinish)(NSString *message) = ^(NSString *message) {
    [self.delegate reportInformation:message logLevel:DESystemBuilderLogLevelWarning];
    self.finished = YES;
  };

  NSString *stepName =
    [NSString stringWithFormat:NSLocalizedString(@"Exporting %@\u2026", nil), _componentToExport.name];
  [self.delegate reportInformation:stepName logLevel:DESystemBuilderLogLevelIndeterminate];

  // If we didn't get a root patch just warn about it and finish exporting this component
  if (!_rootPatch) {
    warnAndFinish([NSString stringWithFormat:NSLocalizedString(@"Failed to find maker document %@.", nil),
                                             _componentToExport.documentURL.lastPathComponent]);
    return;
  }

  // Make sure we change the identifiers
  DEIdentifierMap changedIdentifiers = DEIdentifierMapForReshufflingNotForLocalComponents();
  DEComponent *remappedMain = [_rootPatch.component copyByApplyingIdentifierMap:changedIdentifiers];
  DIdentifierDictionary<DEValue *> *remappedValues =
    remapPortValuesWithPreviousPatchGraph(_rootPatch.staticValues,
                                          _rootPatch.component.patchGraph,
                                          changedIdentifiers,
                                          _rootPatch.identifier, // Remap any layer values referencing the old main...
                                          remappedMain.identifier // to the remapped main.
    );
  _rootPatch = [[DEComponentAndValues alloc] initWithMain:remappedMain
                                             staticValues:remappedValues
                                                resources:_rootPatch.resources];
  DESystemMakerComponentModel *updatedComponent =
    [DESystemMakerComponentModel modelWithIdentifier:changedIdentifiers(_componentToExport.identifier)
                                                name:_componentToExport.name
                                         documentURL:_componentToExport.documentURL
                                    shouldBeExported:_componentToExport.shouldBeExported];

  DEComponentAndValues *main = _rootPatch;
  NSDictionary<NSString *, DEComponentAndValues *> *localDependencies = @{};
  NSDictionary<NSString *, DEExternalComponent *> *externalDependencies = @{};

  NSDictionary<NSString *, DEComponent *> *localDepsWithoutValues = @{};
  [_compositionBundle.composition collectDirectAndTransitiveDependenciesOfComponentWithPrototype:main.prototype
                                                                               localDependencies:&localDepsWithoutValues
                                                                            externalDependencies:&externalDependencies];

  // now we need to add values and resources to the local deps
  localDependencies = [localDepsWithoutValues
    mapObjects:^DEComponentAndValues *(__unused NSString *key, DEComponent *component, __unused BOOL *stop) {
      return self->_compositionBundle.allDocumentComponentsOfTheComposition[component.prototype];
    }];

  NSString *const fileType = DDiamondBundleDocumentType;
  auto __weak weakSelf = self;
  _patchExporter = [DEPatchExporter new];
  [_patchExporter
     exportMainComponent:main
         asPreferredType:fileType
       localDependencies:localDependencies
    externalDependencies:externalDependencies
           patchExported:^(DEExternalComponent *exportedModel, DDocument *document, NSError *error) {
             auto strongSelf = weakSelf;
             if (!strongSelf) {
               return;
             }

             if (strongSelf.cancelled) {
               return;
             }

             if (error) {
               error = errorOrUnderlyingError(error);
               [strongSelf.delegate reportInformation:error.localizedDescription
                                             logLevel:DESystemBuilderLogLevelCriticalError];
               strongSelf.finished = YES;
               return;
             }

             NSURL *patchesURL = [strongSelf.tempURL URLByAppendingPathComponent:strongSelf->_patchesPath];

             // Write the serialized representation to a file
             NSString *uniqueName = preferredFileNameForPrototypeName(exportedModel.component.prototype, fileType);
             NSURL *componentURL = [patchesURL URLByAppendingPathComponent:uniqueName];

             // If this filename already exists then log a warning saying we will replace with the newer version
             if ([componentURL checkResourceIsReachableAndReturnError:nil]) {
               [strongSelf.delegate
                 reportInformation:
                   [NSString
                     stringWithFormat:
                       NSLocalizedString(
                         @"Component %1$@ has already been exported. It will be replaced with the version from %2$@.",
                         nil),
                       updatedComponent.name,
                       updatedComponent.documentURL.lastPathComponent]
                          logLevel:DESystemBuilderLogLevelWarning];
             }

             // Write the actual component
             NSError *writeComponentError = nil;
             if (![document writeToURL:componentURL error:&writeComponentError]) {
               writeComponentError = errorOrUnderlyingError(writeComponentError);
               [strongSelf.delegate reportInformation:writeComponentError.localizedDescription
                                             logLevel:DESystemBuilderLogLevelCriticalError];
               strongSelf.finished = YES;
               return;
             }

             [strongSelf.delegate reportInformation:[NSString stringWithFormat:NSLocalizedString(@"%@ exported.", nil),
                                                                               exportedModel.component.name]
                                           logLevel:DESystemBuilderLogLevelSuccess];
             strongSelf.finished = YES;
           }];
}

@end
