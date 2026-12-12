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

#import <Foundation/Foundation.h>

typedef __unsafe_unretained NSString *DEUnsafeString;

// Primary events sent via Origami Studio for Analytics
struct DEAnalyticsEventStruct {
  /* App Lifecycle events */
  DEUnsafeString const AppOpen;
  DEUnsafeString const AppActive;
  DEUnsafeString const AppInactive;
  DEUnsafeString const AppClose;

  /* Viewer */
  DEUnsafeString const RemoteViewerAttached;
  DEUnsafeString const RemoteViewerUnattached;
  DEUnsafeString const SimulatedViewerPositionChanged;
  DEUnsafeString const SimulatedViewerDeviceChanged;

  /* Compositions */
  DEUnsafeString const CompositionOpened;
  DEUnsafeString const CompositionClosed;
  DEUnsafeString const CompositionSaved;
  DEUnsafeString const CompositionSavedAs;
  DEUnsafeString const CompositionDuplicated;
  DEUnsafeString const CompositionMadeInvalidByEdit;

  /* Layers */
  DEUnsafeString const LayerInsertionPopoverOpened;
  DEUnsafeString const LayerInserted;
  DEUnsafeString const LayerDeleted;
  DEUnsafeString const LayerGrouped;
  DEUnsafeString const LayerBindingCreated;
  DEUnsafeString const LayerUsedAsMask;
  DEUnsafeString const LayerAddedToMask;

  /* Components */
  DEUnsafeString const ComponentCreated;
  DEUnsafeString const ComponentAddedToLibrary;
  DEUnsafeString const ComponentUnlink;
  DEUnsafeString const ComponentRelink;

  /* Graph */
  DEUnsafeString const PatchPopoverOpened;
  DEUnsafeString const PatchInserted;
  DEUnsafeString const PatchDeleted;
  DEUnsafeString const PatchGrouped;
  DEUnsafeString const PatchUngrouped;
  DEUnsafeString const PatchInfoOpened;
  DEUnsafeString const PatchInfoTabChanged;
  DEUnsafeString const PatchInfoEdited;
  DEUnsafeString const PatchGroupEntered;
  DEUnsafeString const PatchAddedToLibrary;
  DEUnsafeString const PatchFolderOpened;
  DEUnsafeString const PatchPortsReorderedUsingShortcut;

  /* Connections */
  DEUnsafeString const ConnectionCreated;
  DEUnsafeString const ConnectionDestroyed;
  DEUnsafeString const ConnectionDestroyedDueToEditing;

  /* Media */
  DEUnsafeString const VideoInserted;
  DEUnsafeString const ImageInserted;
  DEUnsafeString const SoundInserted;
  DEUnsafeString const VideoRecorded;
  DEUnsafeString const KeyframesInserted;
  DEUnsafeString const JavascriptInserted;
  DEUnsafeString const JSONInserted;
  DEUnsafeString const LottieInserted;
  DEUnsafeString const PasteFromFigmaPrepared;

  /* ShareService */
  DEUnsafeString const ShareServiceMenuShown;
  DEUnsafeString const ShareServiceSelected;
  DEUnsafeString const ShareServiceSucceeded;
  DEUnsafeString const ShareServiceCancelled;
  DEUnsafeString const ShareServiceFailed;

  /* Pixelcloud Uploader */
  DEUnsafeString const PixelcloudUploaderSelected;
  DEUnsafeString const PixelcloudUploaderNewPostSucceeded;
  DEUnsafeString const PixelcloudUploaderRevisePostSucceeded;
  DEUnsafeString const PixelcloudUploaderCancelled;
  DEUnsafeString const PixelcloudUploaderFailed;

  /* Recording */
  DEUnsafeString const RecordingWindowOpened;
  DEUnsafeString const RecordingRecordSucceeded;
  DEUnsafeString const RecordingRecordFailed;
  DEUnsafeString const RecordingTrimSucceeded;
  DEUnsafeString const RecordingTrimFailed;
  DEUnsafeString const RecordingTrimCancelled;
  DEUnsafeString const RecordingSaveToFileSucceeded;
  DEUnsafeString const RecordingSaveToFileFailed;
  DEUnsafeString const RecordingSaveToFileCancelled;
  DEUnsafeString const RecordingPostToPixelcloudSucceeded;
  DEUnsafeString const RecordingRevisedPixelcloudPostSucceeded;
  DEUnsafeString const RecordingPostToPixelcloudFailed;
  DEUnsafeString const RecordingPostToPixelcloudCancelled;

  /* Canvas */
  DEUnsafeString const ToolSelected;
  DEUnsafeString const ToolUsed;
  DEUnsafeString const ArtboardCreated;
  DEUnsafeString const ArtboardDeleted;
  DEUnsafeString const StartedCreatingInteraction;
  DEUnsafeString const CancelledCreatingInteraction;
  DEUnsafeString const CreatedInteraction;
  DEUnsafeString const ChangedInteractionType;
  DEUnsafeString const ChangedInteractionTarget;
  DEUnsafeString const ResizedLayer;
  DEUnsafeString const RotatedLayer;
  DEUnsafeString const MovedLayer;

  /* Navigating Studio */
  DEUnsafeString const SwitchedToCanvas;
  DEUnsafeString const SwitchedToPatchEditor;

  /* Misc Events */
  DEUnsafeString const ToggledAllHitTargets;
  DEUnsafeString const LoopBuilderInspectorOpened;

  /* Data */
  DEUnsafeString const AddedLocalData;
  DEUnsafeString const CreatedLocalData;

  DEUnsafeString const AddedData;
  DEUnsafeString const EditedDataVariablesJSON;
  DEUnsafeString const RenamedData;
  DEUnsafeString const DeletedData;
  DEUnsafeString const BoundDataToPort;

  /* Visual Layout */
  DEUnsafeString const VisualLayoutOperationSetValue;
  DEUnsafeString const VisualLayoutOperationForReorder;
  DEUnsafeString const VisualLayoutOperationCommit;
  DEUnsafeString const VisualLayoutOperationCancel;

  /* Kits */
  DEUnsafeString const TypeKitUsed;

  DEUnsafeString const Paste;

  DEUnsafeString const UpgradePrompt;
  DEUnsafeString const UpgradeFlowResult;

  /* Welcome Window */
  DEUnsafeString const WelcomeWindowFilter;
  DEUnsafeString const WelcomeWindowSelected;

  /* Component system publishing */
  DEUnsafeString const ComponentSystemPublishingComponentChoice;
  DEUnsafeString const ComponentSystemPublishingSystemMetadata;
  DEUnsafeString const ComponentSystemPublishingExport;

  /* Patch autolayout */
  DEUnsafeString const PatchAutoLayout;

  /* Patch insertion features */
  DEUnsafeString const MovedPatchesToMakeRoom;
  DEUnsafeString const DragOverConnectionInsertion;
  DEUnsafeString const PatchReplacedWithPatchFromLibrary;
  DEUnsafeString const PatchReplacedWithVariant;
  DEUnsafeString const ChangedPatchScope;

  // Auto layout sizing
  DEUnsafeString const LayoutSizeGrow;
  DEUnsafeString const LayoutSizeFixed;
  DEUnsafeString const LayoutSizePercentage;
  DEUnsafeString const LayoutSizeAuto;

  // Glyph Picker View
  DEUnsafeString const OpenedGlyphKit;

  // Asset Manager
  DEUnsafeString const OpenedAssetManager;
  DEUnsafeString const ClosedAssetManager;
  DEUnsafeString const OpenedAssetManagerQuickLook;
  DEUnsafeString const ReplaceAsset;
};
extern const struct DEAnalyticsEventStruct DEAnalyticsEvent;
