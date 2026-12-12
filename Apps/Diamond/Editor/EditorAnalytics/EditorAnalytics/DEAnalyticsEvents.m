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

#import "DEAnalyticsEvents.h"

/**
 Here we define all the events we log. We use _ syntax so they match 1:1 with the backend
 */
const struct DEAnalyticsEventStruct DEAnalyticsEvent = {
  .AppOpen = @"app_open",
  .AppActive = @"app_active",
  .AppInactive = @"app_inactive",
  .AppClose = @"app_closed",

  .RemoteViewerAttached = @"remote_viewer_connected",
  .RemoteViewerUnattached = @"remote_viewer_disconnected",
  .SimulatedViewerPositionChanged = @"simulated_viewer_position_changed",
  .SimulatedViewerDeviceChanged = @"simulated_viewer_device_changed",

  .CompositionOpened = @"composition_opened",
  .CompositionClosed = @"composition_closed",
  .CompositionSaved = @"composition_saved",
  .CompositionSavedAs = @"composition_saved_as",
  .CompositionDuplicated = @"composition_duplicated",
  .CompositionMadeInvalidByEdit = @"invalid_edit",

  .LayerInsertionPopoverOpened = @"layer_insertion_popover_opened",
  .LayerInserted = @"layer_inserted",
  .LayerDeleted = @"layer_deleted",
  .LayerGrouped = @"layer_grouped",
  .LayerBindingCreated = @"layer_binding_created",
  .LayerUsedAsMask = @"layer_used_as_mask",
  .LayerAddedToMask = @"layer_added_to_mask",

  .ComponentCreated = @"component_created",
  .ComponentAddedToLibrary = @"component_added_to_library",
  .ComponentUnlink = @"component_unlink",
  .ComponentRelink = @"component_relink",

  .PatchPopoverOpened = @"patch_popover_opened",
  .PatchInserted = @"patch_inserted",
  .PatchDeleted = @"patch_deleted",
  .PatchGrouped = @"patch_grouped",
  .PatchUngrouped = @"patch_ungrouped",
  .PatchInfoOpened = @"patch_info_opened",
  .PatchInfoTabChanged = @"patch_info_tab_changed",
  .PatchInfoEdited = @"patch_info_edited",
  .PatchGroupEntered = @"patch_group_entered",
  .PatchAddedToLibrary = @"patch_added_to_library",
  .PatchFolderOpened = @"patch_library_folder_opened",
  .PatchPortsReorderedUsingShortcut = @"patch_ports_reordered_using_shortcut",

  .ConnectionCreated = @"connection_created",
  .ConnectionDestroyed = @"connection_destroyed",
  .ConnectionDestroyedDueToEditing = @"connection_destroyed_due_to_editing",

  .VideoInserted = @"video_inserted",
  .ImageInserted = @"image_inserted",
  .SoundInserted = @"sound_inserted",
  .VideoRecorded = @"video_recorded",
  .KeyframesInserted = @"keyframes_inserted",
  .JavascriptInserted = @"javascript_inserted",
  .JSONInserted = @"json_inserted",
  .LottieInserted = @"lottie_inserted",
  .PasteFromFigmaPrepared = @"paste_from_figma_prepared",

  .ShareServiceMenuShown = @"share_service_menu_shown",
  .ShareServiceSelected = @"share_service_selected",
  .ShareServiceSucceeded = @"share_service_succeeded",
  .ShareServiceCancelled = @"share_service_cancelled",
  .ShareServiceFailed = @"share_service_failed",

  .PixelcloudUploaderSelected = @"pixelcloud_uploader_selected",
  .PixelcloudUploaderNewPostSucceeded = @"pixelcloud_uploader_new_post_succeeded",
  .PixelcloudUploaderRevisePostSucceeded = @"pixelcloud_uploader_revise_post_succeeded",
  .PixelcloudUploaderCancelled = @"pixelcloud_uploader_cancelled",
  .PixelcloudUploaderFailed = @"pixelcloud_uploader_failed",

  .RecordingWindowOpened = @"recording_window_opened",
  .RecordingRecordSucceeded = @"recording_record_succeeded",
  .RecordingRecordFailed = @"recording_record_failed",
  .RecordingTrimSucceeded = @"recording_trim_succeeded",
  .RecordingTrimFailed = @"recording_trim_failed",
  .RecordingTrimCancelled = @"recording_trim_cancelled",
  .RecordingSaveToFileSucceeded = @"recording_save_to_file_succeeded",
  .RecordingSaveToFileFailed = @"recording_save_to_file_failed",
  .RecordingSaveToFileCancelled = @"recording_save_to_file_cancelled",
  .RecordingPostToPixelcloudSucceeded = @"recording_post_to_pixelcloud_succeeded",
  .RecordingRevisedPixelcloudPostSucceeded = @"recording_revised_pixelcloud_post_succeeded",
  .RecordingPostToPixelcloudFailed = @"recording_post_to_pixelcloud_failed",
  .RecordingPostToPixelcloudCancelled = @"recording_post_to_pixelcloud_cancelled",

  .ToolSelected = @"canvas_tool_selected",
  .ToolUsed = @"canvas_tool_used",
  .ArtboardCreated = @"canvas_artboard_created",
  .ArtboardDeleted = @"canvas_artboard_deleted",
  .StartedCreatingInteraction = @"canvas_started_creating_interaction",
  .CancelledCreatingInteraction = @"canvas_cancelled_creating_interaction",
  .CreatedInteraction = @"canvas_created_interaction",
  .ChangedInteractionType = @"canvas_changed_interaction_type",
  .ChangedInteractionTarget = @"canvas_changed_interaction_target",
  .ResizedLayer = @"canvas_resized_layer",
  .RotatedLayer = @"canvas_rotated_layer",
  .MovedLayer = @"canvas_moved_layer",

  .SwitchedToCanvas = @"navigated_to_canvas",
  .SwitchedToPatchEditor = @"navigated_to_patch_editor",

  .ToggledAllHitTargets = @"toggled_all_hit_targets",

  .LoopBuilderInspectorOpened = @"loop_builder_inspector_opened",

  .AddedLocalData = @"local_data_added",
  .CreatedLocalData = @"local_data_created",

  .AddedData = @"data_added",
  .EditedDataVariablesJSON = @"data_variables_json_changed",
  .DeletedData = @"data_deleted",
  .BoundDataToPort = @"data_bound",
  .RenamedData = @"data_renamed",

  .VisualLayoutOperationSetValue = @"visual_layout_operation_set_value",
  .VisualLayoutOperationForReorder = @"visual_layout_operation_for_reorder",
  .VisualLayoutOperationCommit = @"visual_layout_operation_commit",
  .VisualLayoutOperationCancel = @"visual_layout_operation_cancel",

  .TypeKitUsed = @"typekit_used",
  .Paste = @"paste",

  .UpgradePrompt = @"upgrade_prompt",
  .UpgradeFlowResult = @"upgrade_flow_result",

  .WelcomeWindowFilter = @"welcome_window_filter",
  .WelcomeWindowSelected = @"welcome_window_selected",

  .ComponentSystemPublishingComponentChoice = @"component_system_publishing_component_choice",
  .ComponentSystemPublishingSystemMetadata = @"component_system_publishing_system_metadata",
  .ComponentSystemPublishingExport = @"component_system_publishing_export",

  .PatchAutoLayout = @"patch_auto_layout",

  .MovedPatchesToMakeRoom = @"moved_patches_to_make_room",
  .DragOverConnectionInsertion = @"drag_over_connection_insertion",
  .PatchReplacedWithPatchFromLibrary = @"patch_replaced_with_patch_from_library",
  .PatchReplacedWithVariant = @"patch_replaced_with_variant",
  .ChangedPatchScope = @"changed_patch_scope",

  .LayoutSizeGrow = @"layout_size_grow",
  .LayoutSizePercentage = @"layout_size_percentage",
  .LayoutSizeFixed = @"layout_size_fixed",
  .LayoutSizeAuto = @"layout_size_auto",

  .OpenedGlyphKit = @"opened_glyphKit",

  .OpenedAssetManager = @"opened_asset_manager",
  .ClosedAssetManager = @"closed_asset_manager",
  .OpenedAssetManagerQuickLook = @"opened_asset_manager_quick_look",
  .ReplaceAsset = @"replace_asset",
};
