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

#import "DEAnalyticsWithPatchStatistics.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorAnalytics/DEAnalytics.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibrary.h>
#import <Model/DECompositionStatistics.h>
#import <PixelcloudPreferences/DEPixelcloudPreferences.h>

NS_ASSUME_NONNULL_BEGIN

struct DEAnalyticsStatsData {
  NSString *documentID;
  NSString *previousDocumentID;
  NSString *pixelcloudCode;
  DECompositionStatistics *compStats;
  NSMutableDictionary<NSString *, id> *legacyAnalyticsDictionary;
};

@implementation DEAnalyticsWithPatchStatistics {
  dispatch_queue_t _queue;
  __weak DEModelController *_modelController;
  DEFileMetadata *_fileMetadata;
}

- (instancetype)initWithModelController:(DEModelController *)modelController
{
  self = [super init];
  if (self) {
    _modelController = modelController;
    _queue = dispatch_queue_create("com.facebook.origami.analytics.patchstatistics", DISPATCH_QUEUE_SERIAL);
  }
  return self;
}

- (nullable NSString *)_pixelcloudCode
{
  return [DEPixelcloudPreferences shortCodeForFileIdentifier:_fileMetadata.identifier];
}

- (void)updateCompositionMetadata:(DEFileMetadata *)fileMetadata
{
  _fileMetadata = [fileMetadata copy];
}

- (DEAnalyticsStatsData)_prepareDataWithComposition:(DEComposition *)composition
                              externalClassificator:(id<DEExternalComponentClassificator>)externalClassificator
                                   portValuesReader:(id<DEPortValueReader>)portValueReader
                                         deviceName:(nullable NSString *)deviceName
                                                url:(nullable NSString *)url
                                       numArtboards:(nullable NSNumber *)numberOfArtboards
{
  DEReportMustFixIfNil(_fileMetadata, @"File metadata does not exists");
  NSMutableDictionary<NSString *, id> *mutableUserInfo = [NSMutableDictionary dictionary];
  if (deviceName) {
    mutableUserInfo[@"virtual_device_name"] = deviceName;
  }
  if (url) {
    mutableUserInfo[@"url"] = url;
  }

  if (nil != numberOfArtboards) {
    mutableUserInfo[@"number_of_artboards"] = numberOfArtboards;
  }

  DECompositionStatistics *compStats;
  if (composition) {
    compStats = [DECompositionStatistics statisticsForComposition:composition
                                                  withValueReader:portValueReader
                                   externalComponentClassificator:externalClassificator
                                                       mainLookup:nil];

    [mutableUserInfo addEntriesFromDictionary:[compStats legacyAnalyticsDictionary]];
  }

  return {.documentID = _fileMetadata.identifier,
          .previousDocumentID = _fileMetadata.previousIdentifier,
          .pixelcloudCode = [self _pixelcloudCode],
          .compStats = compStats,
          .legacyAnalyticsDictionary = mutableUserInfo};
}

- (void)_trackCompositionOpened:(NSString *)deviceName
                    composition:(DEComposition *)composition
          externalClassificator:(id<DEExternalComponentClassificator>)externalClassificator
               portValuesReader:(id<DEPortValueReader>)portValueReader
{
  DEAnalyticsStatsData d = [self _prepareDataWithComposition:composition
                                       externalClassificator:externalClassificator
                                            portValuesReader:portValueReader
                                                  deviceName:deviceName
                                                         url:nil
                                                numArtboards:nil];
  auto compStats = d.compStats;
  [[DEFalcoAnalytics sharedAnalytics] logCompositionOpened:deviceName
                                                documentId:d.documentID
                                        previousDocumentId:d.previousDocumentID
                                            pixelcloudCode:d.pixelcloudCode
                           dataPatchOutputConnectionsCount:compStats ? @(compStats.dataPatchOutputConnections) : nil
                                 systemComponentsInstances:compStats ? @(compStats.thirdPartyComponentInstances) : nil
                                  otherComponentsInstances:compStats ? @(compStats.coreSystemComponentInstances) : nil
                              localLayerComponentInstances:compStats ? @(compStats.localLayerComponentInstances) : nil
                              localPatchComponentInstances:compStats ? @(compStats.localPatchComponentInstances) : nil
                                  localMainLayerComponents:compStats ? @(compStats.localMainLayerComponents) : nil
                                  localMainPatchComponents:compStats ? @(compStats.localMainPatchComponents) : nil
                                            numberOfLayers:compStats ? @(compStats.layerPatchesCount) : nil
                                      numberOfLogicPatches:compStats ? @(compStats.logicPatchesCount) : nil
                                  numberOfDeviceApiPatches:compStats ? @(compStats.deviceAPIPatchesCount) : nil];

  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.CompositionOpened
                                           userInfo:d.legacyAnalyticsDictionary];
}

- (void)_trackCompositionSaved:(NSString *)deviceName
                   composition:(DEComposition *)composition
         externalClassificator:(id<DEExternalComponentClassificator>)externalClassificator
              portValuesReader:(id<DEPortValueReader>)portValueReader
{
  DEAnalyticsStatsData d = [self _prepareDataWithComposition:composition
                                       externalClassificator:externalClassificator
                                            portValuesReader:portValueReader
                                                  deviceName:deviceName
                                                         url:nil
                                                numArtboards:nil];
  auto compStats = d.compStats;
  [[DEFalcoAnalytics sharedAnalytics] logCompositionSaved:deviceName
                                               documentId:d.documentID
                                       previousDocumentId:d.previousDocumentID
                                           pixelcloudCode:d.pixelcloudCode
                          dataPatchOutputConnectionsCount:compStats ? @(compStats.dataPatchOutputConnections) : nil
                                systemComponentsInstances:compStats ? @(compStats.thirdPartyComponentInstances) : nil
                                 otherComponentsInstances:compStats ? @(compStats.coreSystemComponentInstances) : nil
                             localLayerComponentInstances:compStats ? @(compStats.localLayerComponentInstances) : nil
                             localPatchComponentInstances:compStats ? @(compStats.localPatchComponentInstances) : nil
                                 localMainLayerComponents:compStats ? @(compStats.localMainLayerComponents) : nil
                                 localMainPatchComponents:compStats ? @(compStats.localMainPatchComponents) : nil
                                           numberOfLayers:compStats ? @(compStats.layerPatchesCount) : nil
                                     numberOfLogicPatches:compStats ? @(compStats.logicPatchesCount) : nil
                                 numberOfDeviceApiPatches:compStats ? @(compStats.deviceAPIPatchesCount) : nil];

  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.CompositionSaved
                                           userInfo:d.legacyAnalyticsDictionary];
}

- (void)_trackCompositionSavedAs:(NSString *)deviceName
                            composition:(DEComposition *)composition
                  externalClassificator:(id<DEExternalComponentClassificator>)externalClassificator
                       portValuesReader:(id<DEPortValueReader>)portValueReader
  previousPrototypeTotalActiveTimeSpent:(NSTimeInterval)previousPrototypeTotalActiveTimeSpent
{
  DEAnalyticsStatsData d = [self _prepareDataWithComposition:composition
                                       externalClassificator:externalClassificator
                                            portValuesReader:portValueReader
                                                  deviceName:deviceName
                                                         url:nil
                                                numArtboards:nil];
  auto compStats = d.compStats;
  [[DEFalcoAnalytics sharedAnalytics] logCompositionSavedAs:deviceName
                                                 documentId:d.documentID
                                         previousDocumentId:d.previousDocumentID
                                             pixelcloudCode:d.pixelcloudCode
                            dataPatchOutputConnectionsCount:compStats ? @(compStats.dataPatchOutputConnections) : nil
                                  systemComponentsInstances:compStats ? @(compStats.thirdPartyComponentInstances) : nil
                                   otherComponentsInstances:compStats ? @(compStats.coreSystemComponentInstances) : nil
                               localLayerComponentInstances:compStats ? @(compStats.localLayerComponentInstances) : nil
                               localPatchComponentInstances:compStats ? @(compStats.localPatchComponentInstances) : nil
                                   localMainLayerComponents:compStats ? @(compStats.localMainLayerComponents) : nil
                                   localMainPatchComponents:compStats ? @(compStats.localMainPatchComponents) : nil
                                             numberOfLayers:compStats ? @(compStats.layerPatchesCount) : nil
                                       numberOfLogicPatches:compStats ? @(compStats.logicPatchesCount) : nil
                                   numberOfDeviceApiPatches:compStats ? @(compStats.deviceAPIPatchesCount) : nil
                      previousPrototypeTotalActiveTimeSpent:previousPrototypeTotalActiveTimeSpent];

  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.CompositionSavedAs
                                           userInfo:d.legacyAnalyticsDictionary];
}

- (void)_trackPixelcloudNewPostSucceeded:(FBPXAnalyticsUploadType)uploadType
                                     url:(NSString *)url
                        numberOfArboards:(nullable NSNumber *)numberOfArtboards
                              totalBytes:(nullable NSNumber *)totalBytes
                               totalTime:(CFTimeInterval)time
                             composition:(DEComposition *)composition
                   externalClassificator:(id<DEExternalComponentClassificator>)externalClassificator
                        portValuesReader:(id<DEPortValueReader>)portValueReader
{
  DEAnalyticsStatsData d = [self _prepareDataWithComposition:composition
                                       externalClassificator:externalClassificator
                                            portValuesReader:portValueReader
                                                  deviceName:nil
                                                         url:url
                                                numArtboards:numberOfArtboards];
  auto compStats = d.compStats;
  [[DEFalcoAnalytics sharedAnalytics]
    logPixelcloudUploaderNewPostSucceeded:url
                               documentId:d.documentID
                       previousDocumentId:d.previousDocumentID
                           pixelcloudCode:d.pixelcloudCode
          dataPatchOutputConnectionsCount:compStats ? @(compStats.dataPatchOutputConnections) : nil
                systemComponentsInstances:compStats ? @(compStats.thirdPartyComponentInstances) : nil
                 otherComponentsInstances:compStats ? @(compStats.coreSystemComponentInstances) : nil
             localLayerComponentInstances:compStats ? @(compStats.localLayerComponentInstances) : nil
             localPatchComponentInstances:compStats ? @(compStats.localPatchComponentInstances) : nil
                 localMainLayerComponents:compStats ? @(compStats.localMainLayerComponents) : nil
                 localMainPatchComponents:compStats ? @(compStats.localMainPatchComponents) : nil
                           numberOfLayers:compStats ? @(compStats.layerPatchesCount) : nil
                     numberOfLogicPatches:compStats ? @(compStats.logicPatchesCount) : nil
                 numberOfDeviceApiPatches:compStats ? @(compStats.deviceAPIPatchesCount) : nil
                        numberOfArtboards:numberOfArtboards
                     pixelcloudUploadType:uploadType
                               totalBytes:totalBytes
                                timeSpent:@(time)];
}

- (void)_trackPixelcloudRevisePostSucceeded:(FBPXAnalyticsUploadType)uploadType
                                        url:(NSString *)url
                          numberOfArtboards:(nullable NSNumber *)numberOfArtboards
                                 totalBytes:(nullable NSNumber *)totalBytes
                                  totalTime:(CFTimeInterval)time
                                composition:(DEComposition *)composition
                      externalClassificator:(id<DEExternalComponentClassificator>)externalClassificator
                           portValuesReader:(id<DEPortValueReader>)portValueReader
{
  DEAnalyticsStatsData d = [self _prepareDataWithComposition:composition
                                       externalClassificator:externalClassificator
                                            portValuesReader:portValueReader
                                                  deviceName:nil
                                                         url:url
                                                numArtboards:numberOfArtboards];
  auto compStats = d.compStats;
  [[DEFalcoAnalytics sharedAnalytics]
    logPixelcloudUploaderRevisePostSucceeded:url
                                  documentId:d.documentID
                          previousDocumentId:d.previousDocumentID
                              pixelcloudCode:d.pixelcloudCode
             dataPatchOutputConnectionsCount:compStats ? @(compStats.dataPatchOutputConnections) : nil
                   systemComponentsInstances:compStats ? @(compStats.thirdPartyComponentInstances) : nil
                    otherComponentsInstances:compStats ? @(compStats.coreSystemComponentInstances) : nil
                localLayerComponentInstances:compStats ? @(compStats.localLayerComponentInstances) : nil
                localPatchComponentInstances:compStats ? @(compStats.localPatchComponentInstances) : nil
                    localMainLayerComponents:compStats ? @(compStats.localMainLayerComponents) : nil
                    localMainPatchComponents:compStats ? @(compStats.localMainPatchComponents) : nil
                              numberOfLayers:compStats ? @(compStats.layerPatchesCount) : nil
                        numberOfLogicPatches:compStats ? @(compStats.logicPatchesCount) : nil
                    numberOfDeviceApiPatches:compStats ? @(compStats.deviceAPIPatchesCount) : nil
                           numberOfArtboards:numberOfArtboards
                        pixelcloudUploadType:uploadType
                                  totalBytes:totalBytes
                                   timeSpent:@(time)];
}

- (void)_trackRecordingSaveToFileSucceeded:(DEComposition *)composition
                     externalClassificator:(id<DEExternalComponentClassificator>)externalClassificator
                          portValuesReader:(id<DEPortValueReader>)portValueReader
{
  DEAnalyticsStatsData d = [self _prepareDataWithComposition:composition
                                       externalClassificator:externalClassificator
                                            portValuesReader:portValueReader
                                                  deviceName:nil
                                                         url:nil
                                                numArtboards:nil];
  auto compStats = d.compStats;
  [[DEFalcoAnalytics sharedAnalytics]
    logRecordingSaveToFileSucceeded:d.documentID
                 previousDocumentId:d.previousDocumentID
                     pixelcloudCode:d.pixelcloudCode
    dataPatchOutputConnectionsCount:compStats ? @(compStats.dataPatchOutputConnections) : nil
          systemComponentsInstances:compStats ? @(compStats.thirdPartyComponentInstances) : nil
           otherComponentsInstances:compStats ? @(compStats.coreSystemComponentInstances) : nil
       localLayerComponentInstances:compStats ? @(compStats.localLayerComponentInstances) : nil
       localPatchComponentInstances:compStats ? @(compStats.localPatchComponentInstances) : nil
           localMainLayerComponents:compStats ? @(compStats.localMainLayerComponents) : nil
           localMainPatchComponents:compStats ? @(compStats.localMainPatchComponents) : nil
                     numberOfLayers:compStats ? @(compStats.layerPatchesCount) : nil
               numberOfLogicPatches:compStats ? @(compStats.logicPatchesCount) : nil
           numberOfDeviceApiPatches:compStats ? @(compStats.deviceAPIPatchesCount) : nil];

  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.RecordingSaveToFileSucceeded
                                           userInfo:d.legacyAnalyticsDictionary];
}

- (void)_trackRecordingRecordSuccededWithSource:(NSString *)source
                                    composition:(DEComposition *)composition
                          externalClassificator:(id<DEExternalComponentClassificator>)externalClassificator
                               portValuesReader:(id<DEPortValueReader>)portValueReader
{
  DEAnalyticsStatsData d = [self _prepareDataWithComposition:composition
                                       externalClassificator:externalClassificator
                                            portValuesReader:portValueReader
                                                  deviceName:nil
                                                         url:nil
                                                numArtboards:nil];
  auto compStats = d.compStats;
  [[DEFalcoAnalytics sharedAnalytics]
        logRecordingRecordSucceeded:source
                         documentId:d.documentID
                 previousDocumentId:d.previousDocumentID
                     pixelcloudCode:d.pixelcloudCode
    dataPatchOutputConnectionsCount:compStats ? @(compStats.dataPatchOutputConnections) : nil
          systemComponentsInstances:compStats ? @(compStats.thirdPartyComponentInstances) : nil
           otherComponentsInstances:compStats ? @(compStats.coreSystemComponentInstances) : nil
       localLayerComponentInstances:compStats ? @(compStats.localLayerComponentInstances) : nil
       localPatchComponentInstances:compStats ? @(compStats.localPatchComponentInstances) : nil
           localMainLayerComponents:compStats ? @(compStats.localMainLayerComponents) : nil
           localMainPatchComponents:compStats ? @(compStats.localMainPatchComponents) : nil
                     numberOfLayers:compStats ? @(compStats.layerPatchesCount) : nil
               numberOfLogicPatches:compStats ? @(compStats.logicPatchesCount) : nil
           numberOfDeviceApiPatches:compStats ? @(compStats.deviceAPIPatchesCount) : nil];

  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.RecordingRecordSucceeded
                                           userInfo:d.legacyAnalyticsDictionary];
}

- (void)_trackRecordingWindowOpened:(DEComposition *)composition
              externalClassificator:(id<DEExternalComponentClassificator>)externalClassificator
                   portValuesReader:(id<DEPortValueReader>)portValueReader
{
  DEAnalyticsStatsData d = [self _prepareDataWithComposition:composition
                                       externalClassificator:externalClassificator
                                            portValuesReader:portValueReader
                                                  deviceName:nil
                                                         url:nil
                                                numArtboards:nil];
  auto compStats = d.compStats;
  [[DEFalcoAnalytics sharedAnalytics]
           logRecordingWindowOpened:d.documentID
                 previousDocumentId:d.previousDocumentID
                     pixelcloudCode:d.pixelcloudCode
    dataPatchOutputConnectionsCount:compStats ? @(compStats.dataPatchOutputConnections) : nil
          systemComponentsInstances:compStats ? @(compStats.thirdPartyComponentInstances) : nil
           otherComponentsInstances:compStats ? @(compStats.coreSystemComponentInstances) : nil
       localLayerComponentInstances:compStats ? @(compStats.localLayerComponentInstances) : nil
       localPatchComponentInstances:compStats ? @(compStats.localPatchComponentInstances) : nil
           localMainLayerComponents:compStats ? @(compStats.localMainLayerComponents) : nil
           localMainPatchComponents:compStats ? @(compStats.localMainPatchComponents) : nil
                     numberOfLayers:compStats ? @(compStats.layerPatchesCount) : nil
               numberOfLogicPatches:compStats ? @(compStats.logicPatchesCount) : nil
           numberOfDeviceApiPatches:compStats ? @(compStats.deviceAPIPatchesCount) : nil];

  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.RecordingWindowOpened
                                           userInfo:d.legacyAnalyticsDictionary];
}

- (void)trackCompositionOpened:(NSString *)deviceName
{
  DEReportMustFixIfNotMainThread();
  DEComposition *composition = _modelController.composition;
  id<DEExternalComponentClassificator> externalClassificator = [DEPatchLibrary sharedLibrary];
  id<DEPortValueReader> portValueReader = _modelController.portValuesManager;
  auto __weak weakSelf = self;
  dispatch_async(_queue, ^() {
    [weakSelf _trackCompositionOpened:deviceName
                          composition:composition
                externalClassificator:externalClassificator
                     portValuesReader:portValueReader];
  });
}

- (void)trackSavedComposition:(NSString *)deviceName
{
  DEReportMustFixIfNotMainThread();
  DEComposition *composition = _modelController.composition;
  id<DEExternalComponentClassificator> externalClassificator = [DEPatchLibrary sharedLibrary];
  id<DEPortValueReader> portValueReader = _modelController.portValuesManager;
  auto __weak weakSelf = self;
  dispatch_async(_queue, ^() {
    [weakSelf _trackCompositionSaved:deviceName
                         composition:composition
               externalClassificator:externalClassificator
                    portValuesReader:portValueReader];
  });
}

- (void)trackSavedAsComposition:(NSString *)deviceName
  previousPrototypeTotalActiveTimeSpent:(NSTimeInterval)previousPrototypeTotalActiveTimeSpent
{
  DEReportMustFixIfNotMainThread();
  DEComposition *composition = _modelController.composition;
  id<DEExternalComponentClassificator> externalClassificator = [DEPatchLibrary sharedLibrary];
  id<DEPortValueReader> portValueReader = _modelController.portValuesManager;
  auto __weak weakSelf = self;
  dispatch_async(_queue, ^() {
    [weakSelf _trackCompositionSavedAs:deviceName
                                composition:composition
                      externalClassificator:externalClassificator
                           portValuesReader:portValueReader
      previousPrototypeTotalActiveTimeSpent:previousPrototypeTotalActiveTimeSpent];
  });
}

- (void)trackPixelcloudNewPostSucceeded:(FBPXAnalyticsUploadType)uploadType
                                postURL:(nullable NSURL *)postURL
                       numberOfArboards:(nullable NSNumber *)artboards
                             totalBytes:(NSInteger)totalBytes
                              totalTime:(CFTimeInterval)time
{
  DEReportMustFixIfNotMainThread();
  DEComposition *composition = _modelController.composition;
  id<DEExternalComponentClassificator> externalClassificator = [DEPatchLibrary sharedLibrary];
  id<DEPortValueReader> portValueReader = _modelController.portValuesManager;
  auto __weak weakSelf = self;
  dispatch_async(_queue, ^() {
    NSNumber *totBytes = totalBytes > 0 ? @(totalBytes) : nil;
    [weakSelf _trackPixelcloudNewPostSucceeded:uploadType
                                           url:[postURL absoluteString] ?: @""
                              numberOfArboards:artboards
                                    totalBytes:totBytes
                                     totalTime:time
                                   composition:composition
                         externalClassificator:externalClassificator
                              portValuesReader:portValueReader];
  });
}

- (void)trackPixelcloudRevisePostSucceeded:(FBPXAnalyticsUploadType)uploadType
                                   postURL:(nullable NSURL *)postURL
                         numberOfArtboards:(nullable NSNumber *)artboards
                                totalBytes:(NSInteger)totalBytes
                                 totalTime:(CFTimeInterval)time
{
  DEReportMustFixIfNotMainThread();
  DEComposition *composition = _modelController.composition;
  id<DEExternalComponentClassificator> externalClassificator = [DEPatchLibrary sharedLibrary];
  id<DEPortValueReader> portValueReader = _modelController.portValuesManager;
  auto __weak weakSelf = self;
  dispatch_async(_queue, ^() {
    NSNumber *totBytes = totalBytes > 0 ? @(totalBytes) : nil;
    [weakSelf _trackPixelcloudRevisePostSucceeded:uploadType
                                              url:[postURL absoluteString] ?: @""
                                numberOfArtboards:artboards
                                       totalBytes:totBytes
                                        totalTime:time
                                      composition:composition
                            externalClassificator:externalClassificator
                                 portValuesReader:portValueReader];
  });
}

- (void)trackRecordingSaveToFileSucceeded
{
  DEReportMustFixIfNotMainThread();
  DEComposition *composition = _modelController.composition;
  id<DEExternalComponentClassificator> externalClassificator = [DEPatchLibrary sharedLibrary];
  id<DEPortValueReader> portValueReader = _modelController.portValuesManager;
  auto __weak weakSelf = self;
  dispatch_async(_queue, ^() {
    [weakSelf _trackRecordingSaveToFileSucceeded:composition
                           externalClassificator:externalClassificator
                                portValuesReader:portValueReader];
  });
}

- (void)trackRecordingRecordSuccededWithSource:(NSString *)source
{
  DEReportMustFixIfNotMainThread();
  DEComposition *composition = _modelController.composition;
  id<DEExternalComponentClassificator> externalClassificator = [DEPatchLibrary sharedLibrary];
  id<DEPortValueReader> portValueReader = _modelController.portValuesManager;
  auto __weak weakSelf = self;
  dispatch_async(_queue, ^() {
    [weakSelf _trackRecordingRecordSuccededWithSource:source
                                          composition:composition
                                externalClassificator:externalClassificator
                                     portValuesReader:portValueReader];
  });
}

- (void)trackRecordingWindowOpened
{
  DEReportMustFixIfNotMainThread();
  DEComposition *composition = _modelController.composition;
  id<DEExternalComponentClassificator> externalClassificator = [DEPatchLibrary sharedLibrary];
  id<DEPortValueReader> portValueReader = _modelController.portValuesManager;
  auto __weak weakSelf = self;
  dispatch_async(_queue, ^() {
    [weakSelf _trackRecordingWindowOpened:composition
                    externalClassificator:externalClassificator
                         portValuesReader:portValueReader];
  });
}

- (instancetype)copy
{
  DEReportMustFix(@"Should not copy this object as the values inside can be mutable");
  return self;
}

@end

NS_ASSUME_NONNULL_END
