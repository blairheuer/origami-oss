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

#include "text_layer_patches.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/keyboard_type.h>
#include <diamond/foundation/layer_defaults.h>
#include <diamond/foundation/render_text_input_generated.h>
#include <diamond/foundation/renderer_text_input.h>
#include "../util/layer_port_creation.h"
#include "PatchState.h"

namespace diamond::engine {
#pragma mark - Static Port Creation

const PortTag textAttributesPortForRelease = LayerPorts::TextAttributes;

static Port makeTextPort(PortTag referencePortTag = UnreferencedPortTag) {
  return makeLayerPortForTag(
      LayerPorts::Text,
      LayerDefaults::TEXT,
      PortEditorData{
          .category = LayerDefaults::Categories::TYPOGRAPHY,
          .hasReference = (referencePortTag != UnreferencedPortTag),
          .referencePortTag = referencePortTag,
      });
}

static Port makeLineHeightPort(PortTag referencePortTag = UnreferencedPortTag) {
  return makeLayerPortForTag(
      LayerPorts::LineHeight,
      LayerDefaults::LINE_HEIGHT,
      PortEditorData{
          .category = LayerDefaults::Categories::TYPOGRAPHY,
          .hasReference = (referencePortTag != UnreferencedPortTag),
          .referencePortTag = referencePortTag,
      });
}

static Port makeParagraphSpacingPort(
    PortTag referencePortTag = UnreferencedPortTag) {
  return makeLayerPortForTag(
      LayerPorts::ParagraphSpacing,
      LayerDefaults::PARAGRAPH_SPACING,
      PortEditorData{
          .category = LayerDefaults::Categories::TYPOGRAPHY,
          .hasReference = (referencePortTag != UnreferencedPortTag),
          .referencePortTag = referencePortTag,
      });
}

static Port makeHiddenTextAttributesPort() {
  return Port{
      .name = "Text Attributes",
      .tag = LayerPorts::TextAttributes,
      .typeInfo = {Type::TEXT_ATTRIBUTES},
      .defaultValue = TextAttributes::empty(),
      .editorData = PortEditorData{.hidden = true},
  };
}

static Port makeTextStyleOverridePort() {
  return Port{
      .name = "Style Override",
      .tag = LayerPorts::AttributesOverride,
      .typeInfo = {Type::TEXT_ATTRIBUTES},
      .defaultValue = TextAttributes::empty(),
      .editorData =
          PortEditorData{
              .category = LayerDefaults::Categories::TYPOGRAPHY,
              .doNotCopyValueAcrossDeletedConnection = true,
          },
  };
}


#pragma mark - TextLayerPatch

std::vector<Patch> TextLayerPatch::prototypePatches() const {
  // NOTE: When removing enableZIndexPort, move this back into the inline
  // declaration. Had to move it outside for compilation.
  Array<Port> inputs;
  if (diamond::engine::preferences::enableZIndexPort()) {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeZIndexPort(),
        makeAnchorPort(),
        makeAutoSizePort(),
        makeOpacityPort(),
// Category: Typography
        makeTextPort(textAttributesPortForRelease),
        makeFontPort(textAttributesPortForRelease),
        makeFontSizePort(textAttributesPortForRelease),
        makeHiddenTextAttributesPort(),
        makeForegroundColorPort(
            "Color",
            LayerDefaults::TEXT_COLOR,
            LayerDefaults::Categories::TYPOGRAPHY,
            textAttributesPortForRelease),
        makeBackgroundColorPort(
            "Background",
            true,
            LayerDefaults::Categories::TYPOGRAPHY,
            textAttributesPortForRelease),
        makeTextAlignmentPort(),
        makeVerticalAlignmentPort(),
        makeCharacterSpacingPort(textAttributesPortForRelease),
        makeLineHeightPort(textAttributesPortForRelease),
        makeParagraphSpacingPort(),
        makeTextDecoratorStylePort(textAttributesPortForRelease),
        makeTextTransformPort(textAttributesPortForRelease),
        makeTextTruncationPort(),
        makeTextStyleOverridePort(),
        CATEGORY_LAYOUT_CHILD

            // Category: Stroke
            makeStrokeColorPort(
                "Color",
                LayerDefaults::TEXT_STROKE_COLOR,
                textAttributesPortForRelease),
        makeStrokeWidthPort(
            "Width",
            LayerDefaults::TEXT_STROKE_WIDTH,
            textAttributesPortForRelease),

        CATEGORY_SHADOW CATEGORY_TRANSFORM CATEGORY_FILTERS};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeAnchorPort(),
        makeAutoSizePort(),
        makeOpacityPort(),
// Category: Typography
        makeTextPort(textAttributesPortForRelease),
        makeFontPort(textAttributesPortForRelease),
        makeFontSizePort(textAttributesPortForRelease),
        makeHiddenTextAttributesPort(),
        makeForegroundColorPort(
            "Color",
            LayerDefaults::TEXT_COLOR,
            LayerDefaults::Categories::TYPOGRAPHY,
            textAttributesPortForRelease),
        makeBackgroundColorPort(
            "Background",
            true,
            LayerDefaults::Categories::TYPOGRAPHY,
            textAttributesPortForRelease),
        makeTextAlignmentPort(),
        makeVerticalAlignmentPort(),
        makeCharacterSpacingPort(textAttributesPortForRelease),
        makeLineHeightPort(textAttributesPortForRelease),
        makeParagraphSpacingPort(),
        makeTextDecoratorStylePort(textAttributesPortForRelease),
        makeTextTransformPort(textAttributesPortForRelease),
        makeTextTruncationPort(),
        makeTextStyleOverridePort(),

        CATEGORY_LAYOUT_CHILD

            // Category: Stroke
            makeStrokeColorPort(
                "Color",
                LayerDefaults::TEXT_STROKE_COLOR,
                textAttributesPortForRelease),
        makeStrokeWidthPort(
            "Width",
            LayerDefaults::TEXT_STROKE_WIDTH,
            textAttributesPortForRelease),

        CATEGORY_SHADOW CATEGORY_TRANSFORM CATEGORY_FILTERS};
  }
  return {Patch{
      .builtin = Builtin::TEXT_LAYER,
      .name = "Text Layer",
      .inputs = std::move(inputs),
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryBasics,
                  },
          },
  }};
}

#pragma mark - TextInputLayerPatch

struct TextInputState : PatchState {
  String text_ = {};
  FrameNumber lastUpdated_ = 0;
  bool hasSetOrEditedText_ = false;
};

std::unique_ptr<PatchState> TextInputLayerPatch::initialState() const {
  return std::make_unique<TextInputState>();
}

const folly::F14FastSet<PatchObservedEvent>&
TextInputLayerPatch::observedEvents(void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ClientTextInput,
      PatchObservedEvent::TextInputStatus,
  };
  return observedEvents;
}

void TextInputLayerPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const FrameNumber currentFrame = ctx.frameNumber();
  const auto& status = ctx.textInputStatus();
  const std::optional<RendererTextInput>& input = ctx.textInput();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopText = ctx.readLoop(LayerPorts::Text);
  const Loop& inputLoopSetText = ctx.readLoop(LayerPorts::SetText);
  const Loop& inputLoopBeginEditing = ctx.readLoop(LayerPorts::BeginEditing);
  const Loop& inputLoopEndEditing = ctx.readLoop(LayerPorts::EndEditing);
  const Loop& inputLoopKeyboardType = ctx.readLoop(LayerPorts::KeyboardType);
  const Loop& inputLoopKeyboardTheme = ctx.readLoop(LayerPorts::KeyboardTheme);
  const Loop& inputLoopKeyboardSpellCheck =
      ctx.readLoop(LayerPorts::KeyboardSpellCheck);

  Loop outputLoopEditing = ctx.copyOutputLoop(Ports::Editing, inputLoopCount);
  Loop outputLoopTextOutput =
      ctx.copyOutputLoop(Ports::TextOutput, inputLoopCount);
  Loop outputLoopEnterPressed =
      ctx.copyOutputLoop(Ports::EnterPressed, inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    // Non-primary evaulators do not run text input, but they need to be
    // initialized on the first frame, so set values and bail to avoid doing
    // anything else.
    if (!ctx.isPrimaryEvaluator()) {
      outputLoopEditing[loopIndex] = false;
      outputLoopTextOutput[loopIndex] =
          valueAtLoopIndex(inputLoopText, loopIndex);
      outputLoopEnterPressed[loopIndex] = false;
      continue;
    }

    auto* const state =
        static_cast<TextInputState*>(ctx.stateAtLoopIndex(loopIndex));
    PatchIndexPath patchIndexPath = ctx.patchIndexPathAtLoopIndex(loopIndex);

    // Check "set text" input, or if we are in the initial state
    const bool setText = valueAtLoopIndex(inputLoopSetText, loopIndex) &&
        ctx.isDirtyAtLoopIndex(LayerPorts::SetText, loopIndex);
    if (setText || !state->hasSetOrEditedText_) {
      state->text_ =
          static_cast<String>(valueAtLoopIndex(inputLoopText, loopIndex));
      state->lastUpdated_ = currentFrame;
    }
    if (setText) {
      state->hasSetOrEditedText_ = true;
    }

    bool isFirstResponder = status.editingTextLayerPath == patchIndexPath;

    const bool beginEditing =
        valueAtLoopIndex(inputLoopBeginEditing, loopIndex) &&
        ctx.isDirtyAtLoopIndex(LayerPorts::BeginEditing, loopIndex);
    const bool endEditing = valueAtLoopIndex(inputLoopEndEditing, loopIndex) &&
        ctx.isDirtyAtLoopIndex(LayerPorts::EndEditing, loopIndex);

    const KeyboardType keyboardType =
        static_cast<KeyboardType>(static_cast<Integer>(
            valueAtLoopIndex(inputLoopKeyboardType, loopIndex)));
    const KeyboardTheme keyboardTheme =
        static_cast<KeyboardTheme>(static_cast<Integer>(
            valueAtLoopIndex(inputLoopKeyboardTheme, loopIndex)));
    const bool spellcheck =
        valueAtLoopIndex(inputLoopKeyboardSpellCheck, loopIndex);

    // Defaults to off unless pulsed on via input.
    bool enterPressed = false;

    // Starting editing, don't listen to client updates
    if (beginEditing && !endEditing) {
      // Can become if first responder has not already changed this frame and
      // not already first responder.
      const bool canBecome = !isFirstResponder &&
          status.editingTextLayerPathLastChangedFrame < currentFrame;
      if (canBecome) {
        isFirstResponder = true;
        state->hasSetOrEditedText_ = true;
        state->lastUpdated_ = currentFrame;
        ctx.updateTextInputStatus(
            patchIndexPath,
            state->text_,
            keyboardType,
            keyboardTheme,
            spellcheck);
      }
    } else if (isFirstResponder && endEditing) {
      // Can resign if is first responder.
      if (isFirstResponder) {
        ctx.clearTextInputStatus();
        isFirstResponder = false;
      }
    } else if (isFirstResponder) {
      // Continue editing. We are 1st responder, but be careful about suprious
      // updates from clients. If we want to setText, then use that and ignore
      // input on this frame.
      if (setText) {
        ctx.updateTextInputStatus(
            patchIndexPath,
            state->text_,
            keyboardType,
            keyboardTheme,
            spellcheck);
      } else if (
          input // There is a text update from a renderer. Is it for us?
          && input->layerPath == patchIndexPath) {
        // Is this update less recent than the most recent text update?
        // Apply text from client update unless we also set text later than the
        // update
        if (input->lastChangedFrame > state->lastUpdated_) {
          enterPressed = input->enterPressed;

          // If enter was pressed, then we just want to process that on this
          // tick and ignore the text.
          if (!enterPressed) {
            state->text_ = input->text;
            ctx.updateTextInputStatus(
                patchIndexPath,
                state->text_,
                keyboardType,
                keyboardTheme,
                spellcheck);
          }

          state->lastUpdated_ = currentFrame;
          state->hasSetOrEditedText_ = true;
        }
      }
    }

    // Write our current state back out.
    outputLoopEditing[loopIndex] = isFirstResponder;
    outputLoopTextOutput[loopIndex] = state->text_;
    outputLoopEnterPressed[loopIndex] = enterPressed;

    // Make sure we run on the next frame to turn off pulse.
    if (enterPressed) {
      needsScheduleOnRunLoopNextFrame = true;
    }
  }

  ctx.writeLoop(Ports::Editing, std::move(outputLoopEditing));
  ctx.writeLoop(Ports::TextOutput, std::move(outputLoopTextOutput));
  ctx.writeLoop(Ports::EnterPressed, std::move(outputLoopEnterPressed));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
};

std::vector<Patch> TextInputLayerPatch::prototypePatches() const {
  // NOTE: When removing enableZIndexPort, move this back into the inline
  // declaration. Had to move it outside for compilation.
  Array<Port> inputs;
  if (diamond::engine::preferences::enableZIndexPort()) {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeZIndexPort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main: Component
        makeTextPort(),
        makeFontPort(),
        makeFontSizePort(),
        Port{
            .name = "Set Text",
            .tag = LayerPorts::SetText,
            .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
        },
        Port{
            .name = "Begin Editing",
            .tag = LayerPorts::BeginEditing,
            .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
        },
        Port{
            .name = "End Editing",
            .tag = LayerPorts::EndEditing,
            .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
        },
        Port{
            .name = "Keyboard Type",
            .tag = LayerPorts::KeyboardType,
            .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
            .editorData =
                PortEditorData{
                    .enumOptions = keyboardTypes(),
                }},
        // Main: LF
        makeForegroundColorPort(
            "Color",
            LayerDefaults::TEXT_INPUT_COLOR,
            LayerDefaults::Categories::TYPOGRAPHY),
        makeOpacityPort(),
        // Category: Typography
        makeTextAlignmentPort(),
        makeVerticalAlignmentPort(),
        makeCharacterSpacingPort(),
        makeLineHeightPort(),
        makeParagraphSpacingPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS Port{
                .name = "Keyboard Theme",
                .tag = LayerPorts::KeyboardTheme,
                .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                .defaultValue = static_cast<Integer>(KeyboardTheme::Default),
                .editorData =
                    PortEditorData{
                        .enumOptions = keyboardThemes(),
                    },
            },
        Port{
            .name = "Enable Spellcheck",
            .tag = LayerPorts::KeyboardSpellCheck,
            .typeInfo = TypeInfo{Type::BOOLEAN},
            .defaultValue = false,
        },
    };
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main: Component
        makeTextPort(),
        makeFontPort(),
        makeFontSizePort(),
        Port{
            .name = "Set Text",
            .tag = LayerPorts::SetText,
            .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
        },
        Port{
            .name = "Begin Editing",
            .tag = LayerPorts::BeginEditing,
            .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
        },
        Port{
            .name = "End Editing",
            .tag = LayerPorts::EndEditing,
            .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
        },
        Port{
            .name = "Keyboard Type",
            .tag = LayerPorts::KeyboardType,
            .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
            .editorData =
                PortEditorData{
                    .enumOptions = keyboardTypes(),
                }},
        // Main: LF
        makeForegroundColorPort(
            "Color",
            LayerDefaults::TEXT_INPUT_COLOR,
            LayerDefaults::Categories::TYPOGRAPHY),
        makeOpacityPort(),
        // Category: Typography
        makeTextAlignmentPort(),
        makeVerticalAlignmentPort(),
        makeCharacterSpacingPort(),
        makeLineHeightPort(),
        makeParagraphSpacingPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS Port{
                .name = "Keyboard Theme",
                .tag = LayerPorts::KeyboardTheme,
                .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                .defaultValue = static_cast<Integer>(KeyboardTheme::Default),
                .editorData =
                    PortEditorData{
                        .enumOptions = keyboardThemes(),
                    },
            },
        Port{
            .name = "Enable Spellcheck",
            .tag = LayerPorts::KeyboardSpellCheck,
            .typeInfo = TypeInfo{Type::BOOLEAN},
            .defaultValue = false,
        },
    };
  }
  return {Patch{
      .builtin = Builtin::TEXT_INPUT_LAYER,
      .name = "Text Input",
      .inputs = std::move(inputs),
      .outputs =
          {
              Port{
                  .name = "Text",
                  .tag = TextInputLayerPatch::Ports::TextOutput,
                  .typeInfo = {Type::STRING},
              },
              Port{
                  .name = "Editing",
                  .tag = TextInputLayerPatch::Ports::Editing,
                  .typeInfo = {Type::BOOLEAN},
              },
              Port{
                  .name = "Enter Pressed",
                  .tag = TextInputLayerPatch::Ports::EnterPressed,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagHidden},
                      .category = kEditorDataLibraryInfoCategoryOther,
                  },
          },
  }};
}

#pragma mark - TextInputInfoPatch

const folly::F14FastSet<PatchObservedEvent>& TextInputInfoPatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::TextInputStatus,
  };
  return observedEvents;
}

void TextInputInfoPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const auto& status = ctx.textInputStatus();
  ctx.writeLoop(Ports::InfoInputKeyboardType, {(Integer)status.keyboard});
  const bool editing = !status.editingTextLayerPath.empty();
  ctx.writeLoop(Ports::InfoEditing, {editing});
}

Patch TextInputInfoPatch::prototypePatch() const {
  return {
      .builtin = Builtin::TEXT_INPUT_INFO,
      .name = "Text Input Info",
      .prototype = "builtin.layer.textInput.info",
      .outputs =
          {
              Port{
                  .name = "Editing",
                  .tag = Ports::InfoEditing,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = LayerDefaults::TEX_INPUT_EDITING,
              },
              Port{
                  .name = "Keyboard Type",
                  .tag = Ports::InfoInputKeyboardType,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                  .editorData =
                      PortEditorData{
                          .enumOptions = keyboardTypes(),
                      }},
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryDevice,
                  },
          },
  };
}

#pragma mark - KeyboardInfoPatch

const folly::F14FastSet<PatchObservedEvent>& KeyboardInfoPatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ClientTextInput,
      PatchObservedEvent::TextInputStatus,
  };
  return observedEvents;
}

void KeyboardInfoPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const std::optional<RendererTextInput>& input = ctx.textInput();

  // Update from text input status.
  const auto& status = ctx.textInputStatus();
  ctx.writeLoop(
      Ports::InfoKeyboardType, {static_cast<Integer>(status.keyboard)});
  ctx.writeLoop(Ports::InfoKeyboardTheme, {static_cast<Integer>(status.theme)});

  // Default to off unless told otherwise by textInput.
  bool fakeKeyboardTapped = false;

  // Update from text input. Only change if this has a value, as it is only
  // sent on frames where it has updates.
  if (input.has_value()) {
    ctx.writeLoop(Ports::InfoKeyboardHeight, {input->keyboardHeight});
    ctx.writeLoop(Ports::InfoKeyboardProgress, {input->keyboardProgress});

    fakeKeyboardTapped = input->fakeKeyboardTapped;
  }

  ctx.writeLoop(Ports::InfoKeyboardFakeTap, {fakeKeyboardTapped});

  if (fakeKeyboardTapped) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch KeyboardInfoPatch::prototypePatch() const {
  return {
      .builtin = Builtin::KEYBOARD_INFO,
      .name = "Keyboard Info",
      .prototype = "builtin.keyboard.info",
      .outputs =
          {
              Port{
                  .name = "Type",
                  .tag = Ports::InfoKeyboardType,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                  .editorData =
                      PortEditorData{
                          .enumOptions = keyboardTypes(),
                      }},
              Port{
                  .name = "Appearence",
                  .tag = Ports::InfoKeyboardTheme,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                  .editorData =
                      PortEditorData{
                          .enumOptions = keyboardThemes(),
                      }},
              Port{
                  .name = "Height",
                  .tag = Ports::InfoKeyboardHeight,
                  .typeInfo = {Type::FLOAT},
              },
              Port{
                  .name = "Progress",
                  .tag = Ports::InfoKeyboardProgress,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Percent},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Tap",
                  .tag = Ports::InfoKeyboardFakeTap,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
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
}
} // namespace diamond::engine
